import 'package:flutter/material.dart';
import '../services/api.dart';
import '../utils/theme.dart';
import '../widgets/shared_widgets.dart';

class SubmitFeedbackScreen extends StatefulWidget {
  final GuestSession session;
  const SubmitFeedbackScreen({super.key, required this.session});
  @override
  State<SubmitFeedbackScreen> createState() => _SubmitFeedbackScreenState();
}

class _SubmitFeedbackScreenState extends State<SubmitFeedbackScreen>
    with AutomaticKeepAliveClientMixin {
  final _titleCtrl = TextEditingController();
  final _bodyCtrl  = TextEditingController();

  String _kind   = 'FEEDBACK';
  int    _rating = 5;
  bool   _share  = false;
  bool   _loading = false;
  bool   _success = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _bodyCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final body  = _bodyCtrl.text.trim();
    if (title.length < 2) {
      showSnack(context, 'Title must be at least 2 characters', error: true);
      return;
    }
    if (body.length < 2) {
      showSnack(context, 'Details must be at least 2 characters', error: true);
      return;
    }
    setState(() => _loading = true);
    try {
      await Api.submitFeedback(
        token: widget.session.token,
        roomNumber: widget.session.roomNumber,
        kind: _kind,
        title: title,
        body: body,
        rating: (_kind == 'FEEDBACK' || _kind == 'COMPLIMENT') ? _rating : null,
        shareWithOtherGuests: _share,
      );
      _titleCtrl.clear();
      _bodyCtrl.clear();
      setState(() { _loading = false; _success = true; _kind = 'FEEDBACK'; _rating = 5; _share = false; });
      await Future.delayed(const Duration(seconds: 3));
      if (mounted) setState(() => _success = false);
    } on ApiException catch (e) {
      setState(() => _loading = false);
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_success) return _SuccessView(kind: _kind);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          const Text('Share Your Experience',
              style: TextStyle(
                  color: kFg, fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          const Text('We read every message and use it to improve.',
              style: TextStyle(color: kMuted, fontSize: 13)),
          const SizedBox(height: 28),

          // Kind selector
          _KindSelector(
            selected: _kind,
            onChanged: (k) => setState(() => _kind = k),
          ),
          const SizedBox(height: 20),

          // Rating
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            child: (_kind == 'FEEDBACK' || _kind == 'COMPLIMENT')
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: _RatingPicker(
                      rating: _rating,
                      onChanged: (r) => setState(() => _rating = r),
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          // Title
          TextField(
            controller: _titleCtrl,
            decoration: InputDecoration(
              labelText: _kind == 'COMPLAINT' ? 'What was the issue?' : 'Subject',
              hintText: _kind == 'COMPLAINT'
                  ? 'e.g. No hot water in bathroom'
                  : 'e.g. Amazing room service',
              prefixIcon: const Icon(Icons.subject_outlined,
                  color: kMuted, size: 18),
            ),
          ),
          const SizedBox(height: 14),

          // Body
          TextField(
            controller: _bodyCtrl,
            maxLines: 5,
            decoration: InputDecoration(
              labelText: _kind == 'COMPLAINT' ? 'Describe the issue' : 'Tell us more',
              hintText: 'Please share as much detail as you can...',
              alignLabelWithHint: true,
              prefixIcon: const Padding(
                padding: EdgeInsets.only(bottom: 60),
                child: Icon(Icons.notes_outlined, color: kMuted, size: 18),
              ),
            ),
          ),

          // Share toggle
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            child: (_kind == 'FEEDBACK' || _kind == 'COMPLIMENT')
                ? Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: _ShareToggle(
                      value: _share,
                      onChanged: (v) => setState(() => _share = v),
                    ),
                  )
                : const SizedBox.shrink(),
          ),

          const SizedBox(height: 28),

          // Submit
          if (_loading)
            const Center(
              child: SizedBox(
                  width: 28, height: 28,
                  child: CircularProgressIndicator(
                      color: kGold, strokeWidth: 2.5)),
            )
          else
            ElevatedButton(
              onPressed: _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor:
                    _kind == 'COMPLAINT' ? kError : kGold,
                foregroundColor:
                    _kind == 'COMPLAINT' ? Colors.white : kBg,
              ),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(_kind == 'COMPLAINT'
                    ? Icons.send_rounded
                    : Icons.send_outlined, size: 18),
                const SizedBox(width: 8),
                Text(_kind == 'COMPLAINT'
                    ? 'Submit Complaint'
                    : 'Submit Feedback'),
              ]),
            ),

          if (_kind == 'COMPLAINT') ...[
            const SizedBox(height: 10),
            const Text(
              'Our team will review your complaint and respond promptly.',
              textAlign: TextAlign.center,
              style: TextStyle(color: kMuted, fontSize: 11),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Kind selector ─────────────────────────────────────────────────────────────
class _KindSelector extends StatelessWidget {
  final String selected;
  final void Function(String) onChanged;
  const _KindSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final kinds = [
      ('FEEDBACK',   'Feedback',   Icons.thumb_up_rounded,    kSuccess),
      ('COMPLAINT',  'Complaint',  Icons.thumb_down_rounded,  kError),
      ('SUGGESTION', 'Suggestion', Icons.lightbulb_rounded,   kInfo),
    ];
    return Row(children: kinds.map((k) => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: GestureDetector(
          onTap: () => onChanged(k.$1),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: selected == k.$1
                  ? k.$4.withOpacity(0.12)
                  : kSurface2,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected == k.$1
                    ? k.$4.withOpacity(0.5)
                    : kBorder,
                width: selected == k.$1 ? 1.5 : 1,
              ),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Icon(k.$3,
                  color: selected == k.$1 ? k.$4 : kMuted,
                  size: 22),
              const SizedBox(height: 6),
              Text(k.$2,
                  style: TextStyle(
                      color: selected == k.$1 ? k.$4 : kMuted,
                      fontSize: 11,
                      fontWeight: selected == k.$1
                          ? FontWeight.w700
                          : FontWeight.w400)),
            ]),
          ),
        ),
      ),
    )).toList());
  }
}

// ── Rating picker ─────────────────────────────────────────────────────────────
class _RatingPicker extends StatelessWidget {
  final int rating;
  final void Function(int) onChanged;
  const _RatingPicker({required this.rating, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    const labels = ['', 'Terrible', 'Poor', 'Average', 'Good', 'Excellent'];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kSurface2,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder),
      ),
      child: Column(children: [
        const Text('HOW WAS YOUR EXPERIENCE?',
            style: TextStyle(
                color: kMuted,
                fontSize: 10,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (i) {
            final star = i + 1;
            return GestureDetector(
              onTap: () => onChanged(star),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Icon(
                  star <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: star <= rating ? kGold : kMuted.withOpacity(0.3),
                  size: 36,
                ),
              ),
            );
          }),
        ),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(
            labels[rating],
            key: ValueKey(rating),
            style: const TextStyle(
                color: kGoldDim, fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
      ]),
    );
  }
}

// ── Share toggle ──────────────────────────────────────────────────────────────
class _ShareToggle extends StatelessWidget {
  final bool value;
  final void Function(bool) onChanged;
  const _ShareToggle({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: () => onChanged(!value),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: value ? kGold.withOpacity(0.06) : kSurface2,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: value ? kGold.withOpacity(0.3) : kBorder),
          ),
          child: Row(children: [
            Icon(Icons.group_outlined,
                color: value ? kGold : kMuted, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Share as a tip with other guests',
                    style: TextStyle(
                        color: value ? kGold : kFgDim,
                        fontSize: 13,
                        fontWeight: FontWeight.w500)),
                const Text('Best for 4–5★ experiences',
                    style: TextStyle(color: kMuted, fontSize: 11)),
              ],
            )),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44,
              height: 24,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: value ? kGold : kBorder2,
                borderRadius: BorderRadius.circular(12),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                alignment:
                    value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle, color: Colors.white),
                ),
              ),
            ),
          ]),
        ),
      );
}

// ── Success view ──────────────────────────────────────────────────────────────
class _SuccessView extends StatefulWidget {
  final String kind;
  const _SuccessView({required this.kind});
  @override
  State<_SuccessView> createState() => _SuccessViewState();
}

class _SuccessViewState extends State<_SuccessView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ac = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 600));
  late final Animation<double> _scale = CurvedAnimation(
      parent: _ac, curve: Curves.elasticOut);

  @override
  void initState() {
    super.initState();
    _ac.forward();
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isComplaint = widget.kind == 'COMPLAINT';
    return Center(
      child: ScaleTransition(
        scale: _scale,
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: (isComplaint ? kError : kSuccess).withOpacity(0.1),
                border: Border.all(
                    color: (isComplaint ? kError : kSuccess).withOpacity(0.3),
                    width: 2),
              ),
              child: Icon(
                isComplaint ? Icons.support_agent : Icons.check_rounded,
                color: isComplaint ? kError : kSuccess,
                size: 36,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isComplaint ? 'Complaint Received' : 'Thank You!',
              style: const TextStyle(
                  color: kFg, fontSize: 22, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              isComplaint
                  ? 'Our team has been notified and will look into this promptly.'
                  : 'Your feedback means a lot to us. We\'ll use it to keep improving.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: kFgDim, fontSize: 14, height: 1.6),
            ),
          ]),
        ),
      ),
    );
  }
}
