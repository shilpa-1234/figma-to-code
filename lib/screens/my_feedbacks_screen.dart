import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api.dart';
import '../utils/theme.dart';
import '../widgets/shared_widgets.dart';

class MyFeedbacksScreen extends StatefulWidget {
  final GuestSession session;
  const MyFeedbacksScreen({super.key, required this.session});
  @override
  State<MyFeedbacksScreen> createState() => _MyFeedbacksScreenState();
}

class _MyFeedbacksScreenState extends State<MyFeedbacksScreen>
    with AutomaticKeepAliveClientMixin {
  List<dynamic> _list = [];
  bool _loading = true;
  String? _error;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final list = await Api.getMyFeedbacks(widget.session.token);
      setState(() { _list = list; _loading = false; });
    } on ApiException catch (e) {
      setState(() { _error = e.message; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_loading) return const AppLoader(label: 'Loading...');
    if (_error != null) return ErrorState(_error!, onRetry: _load);
    if (_list.isEmpty) {
      return const EmptyState(
        icon: Icons.inbox_outlined,
        title: 'No feedback yet',
        subtitle: 'Your submitted feedback and complaints will appear here.',
      );
    }

    return RefreshIndicator(
      color: kGold,
      backgroundColor: kSurface,
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        itemCount: _list.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _FeedbackCard(_list[i] as Map),
      ),
    );
  }
}

class _FeedbackCard extends StatefulWidget {
  final Map fb;
  const _FeedbackCard(this.fb);
  @override
  State<_FeedbackCard> createState() => _FeedbackCardState();
}

class _FeedbackCardState extends State<_FeedbackCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final fb     = widget.fb;
    final kind   = fb['kind'] as String? ?? '';
    final status = fb['status'] as String? ?? 'OPEN';
    final title  = fb['title'] as String? ?? '-';
    final body   = fb['body'] as String? ?? '';
    final rating = fb['rating'] as int?;
    final created = fb['createdAt'] as String?;
    final resNote = fb['resolutionNote'] as String?;
    final room   = fb['room'] as Map?;

    final (Color kindColor, IconData kindIcon, String kindLabel) =
        _kindCfg(kind);

    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _statusColor(status).withOpacity(0.3),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                Container(
                  width: 38, height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: kindColor.withOpacity(0.1),
                    border: Border.all(color: kindColor.withOpacity(0.25)),
                  ),
                  child: Icon(kindIcon, color: kindColor, size: 18),
                ),
                const SizedBox(width: 12),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            color: kFg, fontWeight: FontWeight.w600, fontSize: 14)),
                    const SizedBox(height: 2),
                    Row(children: [
                      Text(kindLabel,
                          style: TextStyle(color: kindColor, fontSize: 11)),
                      if (room != null) ...[
                        const Text(' · ',
                            style: TextStyle(color: kMuted, fontSize: 11)),
                        Text('Room ${room['roomNumber'] ?? '-'}',
                            style: const TextStyle(color: kMuted, fontSize: 11)),
                      ],
                    ]),
                  ],
                )),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  StatusBadge(status),
                  const SizedBox(height: 4),
                  Icon(_expanded ? Icons.expand_less : Icons.expand_more,
                      color: kMuted, size: 16),
                ]),
              ]),
            ),

            // ── Star rating ──
            if (rating != null && rating > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
                child: Row(children: List.generate(5, (i) => Padding(
                  padding: const EdgeInsets.only(right: 2),
                  child: Icon(
                    i < rating ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: i < rating ? kGold : kMuted.withOpacity(0.3),
                    size: 16,
                  ),
                ))),
              ),

            // ── Expanded details ──
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              child: _expanded
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (body.isNotEmpty) ...[
                            Text(body,
                                style: const TextStyle(
                                    color: kFgDim, fontSize: 13, height: 1.5)),
                            const SizedBox(height: 12),
                          ],
                          // Status timeline
                          _StatusTimeline(status: status, resolutionNote: resNote),
                          const SizedBox(height: 10),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),

            // ── Footer date ──
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
              child: Text(
                created != null ? _fmtDate(created) : '',
                style: const TextStyle(color: kMuted, fontSize: 10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String s) => switch (s) {
        'RESOLVED'     => kSuccess,
        'ACKNOWLEDGED' => kInfo,
        _              => kWarning,
      };

  (Color, IconData, String) _kindCfg(String k) => switch (k) {
        'FEEDBACK' || 'COMPLIMENT' => (kSuccess, Icons.thumb_up_rounded, 'Feedback'),
        'COMPLAINT'  => (kError, Icons.thumb_down_rounded, 'Complaint'),
        'SUGGESTION' => (kInfo, Icons.lightbulb_rounded, 'Suggestion'),
        _            => (kMuted, Icons.chat_bubble_outline, k),
      };

  String _fmtDate(String d) {
    try {
      return DateFormat('dd MMM yyyy  ·  hh:mm a')
          .format(DateTime.parse(d).toLocal());
    } catch (_) {
      return d;
    }
  }
}

class _StatusTimeline extends StatelessWidget {
  final String status;
  final String? resolutionNote;
  const _StatusTimeline({required this.status, this.resolutionNote});

  @override
  Widget build(BuildContext context) {
    final steps = [
      ('OPEN', 'Received', Icons.inbox_outlined, kWarning),
      ('ACKNOWLEDGED', 'In Review', Icons.manage_search_outlined, kInfo),
      ('RESOLVED', 'Resolved', Icons.check_circle_outline, kSuccess),
    ];
    final idx = switch (status) {
      'OPEN'         => 0,
      'ACKNOWLEDGED' => 1,
      'RESOLVED'     => 2,
      _              => 0,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: kBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: kBorder),
          ),
          child: Row(children: steps.asMap().entries.map((e) {
            final i    = e.key;
            final step = e.value;
            final done = i <= idx;
            final color = done ? step.$4 : kMuted.withOpacity(0.2);
            return Expanded(child: Row(children: [
              Column(mainAxisSize: MainAxisSize.min, children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? step.$4.withOpacity(0.15) : Colors.transparent,
                    border: Border.all(color: color, width: 1.5),
                  ),
                  child: Icon(step.$3, color: color, size: 13),
                ),
                const SizedBox(height: 4),
                Text(step.$2,
                    style: TextStyle(
                        color: color,
                        fontSize: 9,
                        fontWeight: done ? FontWeight.w600 : FontWeight.w400)),
              ]),
              if (i < steps.length - 1)
                Expanded(
                  child: Container(
                    height: 1.5,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        i < idx ? steps[i].$4 : kBorder,
                        i < idx ? steps[i + 1].$4 : kBorder,
                      ]),
                    ),
                  ),
                ),
            ]));
          }).toList()),
        ),

        // Resolution note
        if (status == 'RESOLVED' &&
            resolutionNote != null &&
            resolutionNote!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: kSuccess.withOpacity(0.06),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: kSuccess.withOpacity(0.15)),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.notes_rounded, color: kSuccess, size: 14),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(resolutionNote!,
                      style: const TextStyle(
                          color: kSuccess, fontSize: 12, height: 1.4))),
            ]),
          ),
        ],
      ],
    );
  }
}
