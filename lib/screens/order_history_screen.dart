import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../services/api.dart';
import '../utils/theme.dart';
import '../widgets/shared_widgets.dart';

class OrderHistoryScreen extends StatefulWidget {
  final GuestSession session;
  const OrderHistoryScreen({super.key, required this.session});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen>
    with AutomaticKeepAliveClientMixin {
  List<dynamic> _orders = [];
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
      final list = await Api.getOrderHistory(widget.session.token);
      setState(() { _orders = list; _loading = false; });
    } on ApiException catch (e) {
      setState(() { _error = e.message; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_loading) return const AppLoader(label: 'Loading orders...');
    if (_error != null) return ErrorState(_error!, onRetry: _load);
    if (_orders.isEmpty) {
      return const EmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'No orders yet',
        subtitle: 'Your order history will appear here.',
      );
    }
    return RefreshIndicator(
      color: kGold,
      backgroundColor: kSurface,
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        itemCount: _orders.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, i) => _OrderCard(
          order: _orders[i] as Map,
          session: widget.session,
          onReordered: _load,
        ),
      ),
    );
  }
}

// ─── Order Card ───────────────────────────────────────────────────────────────
class _OrderCard extends StatefulWidget {
  final Map order;
  final GuestSession session;
  final VoidCallback onReordered;
  const _OrderCard({
    required this.order,
    required this.session,
    required this.onReordered,
  });

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  bool _expanded = false;
  bool _reordering = false;
  bool _sending = false;
  String? _actionMsg;

  String _fmt(int paise) => '₹${(paise / 100).toStringAsFixed(0)}';

  String _fmtDate(dynamic d) {
    if (d == null) return '';
    try {
      return DateFormat('dd MMM yyyy  ·  hh:mm a')
          .format(DateTime.parse(d.toString()).toLocal());
    } catch (_) {
      return d.toString();
    }
  }

  Future<void> _reorder() async {
    final o = widget.order;
    final items = (o['items'] as List? ?? [])
        .map((it) => {
              'variantId': it['variant']?['id'] ?? it['variantId'],
              'quantity': it['quantity'],
            })
        .where((it) => it['variantId'] != null)
        .toList();

    if (items.isEmpty) {
      showSnack(context, 'No reorderable items found', error: true);
      return;
    }

    final pm = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: kSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Place Reorder?',
            style: TextStyle(color: kFg, fontWeight: FontWeight.w600)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Same items will be reordered to Room ${widget.session.roomNumber}.',
              style: const TextStyle(color: kFgDim, fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 16),
            const Text('PAYMENT',
                style: TextStyle(
                    color: kMuted,
                    fontSize: 10,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            _PaymentOption(
                value: 'CHARGE_TO_ROOM', label: 'Charge to Room'),
            const SizedBox(height: 6),
            _PaymentOption(value: 'PAY_LATER', label: 'Pay Later'),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel',
                  style: TextStyle(color: kMuted))),
          ElevatedButton(
              onPressed: () =>
                  Navigator.pop(context, 'CHARGE_TO_ROOM'),
              child: const Text('Reorder')),
        ],
      ),
    );

    if (pm == null || !mounted) return;

    setState(() { _reordering = true; _actionMsg = null; });
    try {
      await Api.reorder(
        token: widget.session.token,
        propertyId: widget.session.propertyId,
        roomNumber: widget.session.roomNumber,
        items: items.cast<Map<String, dynamic>>(),
        paymentMethod: pm,
      );
      setState(() {
        _actionMsg = 'Reorder placed! We\'ll bring it shortly 🎉';
        _reordering = false;
      });
      widget.onReordered();
    } on ApiException catch (e) {
      setState(() {
        _actionMsg = e.message;
        _reordering = false;
      });
    }
  }

  Future<void> _viewInvoice() async {
    final o = widget.order;
    final orderId = o['id'] as String;
    // Check if invoice PDF URL already in data
    final existingPdf = o['invoice']?['pdfUrl'] as String?;
    if (existingPdf != null && existingPdf.isNotEmpty) {
      _showInvoiceDialog(existingPdf, o);
      return;
    }
    // Fetch invoice
    setState(() { _sending = true; _actionMsg = null; });
    try {
      final inv = await Api.getInvoice(
        token: widget.session.token,
        propertyId: widget.session.propertyId,
        orderId: orderId,
      );
      setState(() => _sending = false);
      if (mounted) _showInvoiceDialog(inv['pdfUrl'] as String?, o);
    } on ApiException catch (e) {
      setState(() { _actionMsg = e.message; _sending = false; });
    }
  }

  void _showInvoiceDialog(String? pdfUrl, Map o) {
    showDialog(
      context: context,
      builder: (_) => _InvoiceDialog(
        order: o,
        pdfUrl: pdfUrl,
        session: widget.session,
        fmt: _fmt,
        fmtDate: _fmtDate,
      ),
    );
  }

  Future<void> _sendWhatsApp() async {
    final orderId = widget.order['id'] as String;
    setState(() { _sending = true; _actionMsg = null; });
    try {
      await Api.sendInvoiceWhatsApp(
        token: widget.session.token,
        orderId: orderId,
      );
      setState(() {
        _actionMsg = 'Invoice sent to your WhatsApp ✓';
        _sending = false;
      });
    } on ApiException catch (e) {
      setState(() { _actionMsg = e.message; _sending = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.order;
    final status = o['status'] as String? ?? '';
    final items = (o['items'] as List? ?? []);
    final totalPaise = o['totalInrPaise'] as int? ?? 0;
    final created = o['createdAt'] as String?;
    final room = o['room'] as Map?;
    final hasInvoice = o['invoice']?['pdfUrl'] != null;
    final isDelivered = status == 'DELIVERED';

    return GestureDetector(
      onTap: () => setState(() => _expanded = !_expanded),
      child: Container(
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Order icon
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: kGold.withOpacity(0.08),
                      border: Border.all(color: kGold.withOpacity(0.2)),
                    ),
                    child: const Icon(Icons.receipt_outlined,
                        color: kGoldDim, size: 18),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Text(
                            items.length == 1
                                ? (items[0]['menuItem']?['name'] as String? ??
                                    'Order')
                                : '${items.length} items',
                            style: const TextStyle(
                                color: kFg,
                                fontWeight: FontWeight.w600,
                                fontSize: 14),
                          ),
                          const Spacer(),
                          ShaderMask(
                            shaderCallback: (b) =>
                                kGoldGrad.createShader(b),
                            child: Text(_fmt(totalPaise),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14)),
                          ),
                        ]),
                        const SizedBox(height: 2),
                        Row(children: [
                          if (room != null)
                            Text('Room ${room['roomNumber'] ?? '-'}  ·  ',
                                style: const TextStyle(
                                    color: kMuted, fontSize: 11)),
                          Text(_fmtDate(created),
                              style: const TextStyle(
                                  color: kMuted, fontSize: 11)),
                        ]),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      StatusBadge(status),
                      const SizedBox(height: 4),
                      Icon(
                        _expanded
                            ? Icons.expand_less
                            : Icons.expand_more,
                        color: kMuted,
                        size: 16,
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ── Expanded details ──
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              child: _expanded
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Divider(height: 1),
                        // Items list
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('ITEMS',
                                  style: TextStyle(
                                      color: kMuted,
                                      fontSize: 10,
                                      letterSpacing: 1,
                                      fontWeight: FontWeight.w700)),
                              const SizedBox(height: 8),
                              ...items.map((it) {
                                final name = it['menuItem']?['name'] as String? ?? '-';
                                final qty = it['quantity'] as int? ?? 1;
                                final line = it['lineInrPaise'] as int? ?? 0;
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(children: [
                                    Container(
                                      width: 24, height: 24,
                                      decoration: BoxDecoration(
                                        color: kGold.withOpacity(0.1),
                                        borderRadius:
                                            BorderRadius.circular(6),
                                      ),
                                      child: Center(
                                        child: Text('$qty',
                                            style: const TextStyle(
                                                color: kGold,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700)),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                        child: Text(name,
                                            style: const TextStyle(
                                                color: kFgDim,
                                                fontSize: 13))),
                                    Text(_fmt(line),
                                        style: const TextStyle(
                                            color: kFg,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w500)),
                                  ]),
                                );
                              }),
                              const Divider(height: 20),
                              Row(children: [
                                const Text('Total',
                                    style: TextStyle(
                                        color: kFg,
                                        fontWeight: FontWeight.w600)),
                                const Spacer(),
                                Text(_fmt(totalPaise),
                                    style: const TextStyle(
                                        color: kGold,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15)),
                              ]),
                            ],
                          ),
                        ),

                        // Action message
                        if (_actionMsg != null)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(14, 8, 14, 0),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: _actionMsg!.contains('✓') || _actionMsg!.contains('🎉')
                                    ? kSuccess.withOpacity(0.08)
                                    : kError.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                    color: _actionMsg!.contains('✓') || _actionMsg!.contains('🎉')
                                        ? kSuccess.withOpacity(0.25)
                                        : kError.withOpacity(0.25)),
                              ),
                              child: Text(_actionMsg!,
                                  style: TextStyle(
                                      color: _actionMsg!.contains('✓') || _actionMsg!.contains('🎉')
                                          ? kSuccess
                                          : kError,
                                      fontSize: 12)),
                            ),
                          ),

                        // Action buttons
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                          child: _reordering || _sending
                              ? const Center(
                                  child: SizedBox(
                                      width: 24, height: 24,
                                      child: CircularProgressIndicator(
                                          color: kGold, strokeWidth: 2)))
                              : Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    // Reorder
                                    if (isDelivered)
                                      _ActionChip(
                                        icon: Icons.replay_rounded,
                                        label: 'Reorder',
                                        color: kGold,
                                        onTap: _reorder,
                                      ),
                                    // View Invoice
                                    if (isDelivered)
                                      _ActionChip(
                                        icon: Icons.receipt_long_outlined,
                                        label: 'View Invoice',
                                        color: kInfo,
                                        onTap: _viewInvoice,
                                      ),
                                    // Send via WhatsApp
                                    if (isDelivered)
                                      _ActionChip(
                                        icon: Icons.send_outlined,
                                        label: 'Send to WhatsApp',
                                        color: const Color(0xFF25D366),
                                        onTap: _sendWhatsApp,
                                      ),
                                  ],
                                ),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Invoice Dialog ───────────────────────────────────────────────────────────
class _InvoiceDialog extends StatelessWidget {
  final Map order;
  final String? pdfUrl;
  final GuestSession session;
  final String Function(int) fmt;
  final String Function(dynamic) fmtDate;

  const _InvoiceDialog({
    required this.order,
    required this.pdfUrl,
    required this.session,
    required this.fmt,
    required this.fmtDate,
  });

  @override
  Widget build(BuildContext context) {
    final items = (order['items'] as List? ?? []);
    final totalPaise = order['totalInrPaise'] as int? ?? 0;
    final status = order['status'] as String? ?? '';
    final created = order['createdAt'];
    final room = order['room'] as Map?;
    final orderId = (order['id'] as String? ?? '').substring(0, 8).toUpperCase();

    return Dialog(
      backgroundColor: kSurface,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Row(children: [
              ShaderMask(
                shaderCallback: (b) => kGoldGrad.createShader(b),
                child: const Text('INVOICE',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2)),
              ),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.close, color: kMuted, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ]),
            const Divider(height: 20),

            // Property & Room
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(session.propertyName,
                      style: const TextStyle(
                          color: kFg, fontWeight: FontWeight.w600)),
                  Text('Room ${room?['roomNumber'] ?? session.roomNumber}',
                      style: const TextStyle(color: kMuted, fontSize: 12)),
                ]),
                Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Text('#$orderId',
                      style: const TextStyle(
                          color: kGoldDim,
                          fontWeight: FontWeight.w600,
                          fontSize: 13)),
                  Text(fmtDate(created),
                      style: const TextStyle(color: kMuted, fontSize: 11)),
                ]),
              ],
            ),
            const Divider(height: 20),

            // Items
            const Text('ITEMS',
                style: TextStyle(
                    color: kMuted,
                    fontSize: 10,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            ...items.map((it) {
              final name = it['menuItem']?['name'] as String? ?? '-';
              final qty = it['quantity'] as int? ?? 1;
              final unit = it['unitInrPaise'] as int? ?? 0;
              final line = it['lineInrPaise'] as int? ?? 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style: const TextStyle(
                                color: kFg, fontSize: 13)),
                        Text('$qty × ${fmt(unit)}',
                            style: const TextStyle(
                                color: kMuted, fontSize: 11)),
                      ],
                    ),
                  ),
                  Text(fmt(line),
                      style: const TextStyle(
                          color: kFg,
                          fontWeight: FontWeight.w500,
                          fontSize: 13)),
                ]),
              );
            }),

            const Divider(height: 20),
            Row(children: [
              const Text('TOTAL',
                  style: TextStyle(
                      color: kFg,
                      fontWeight: FontWeight.w700,
                      fontSize: 14)),
              const Spacer(),
              ShaderMask(
                shaderCallback: (b) => kGoldGrad.createShader(b),
                child: Text(fmt(totalPaise),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
              ),
            ]),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [StatusBadge(status)],
            ),

            if (pdfUrl != null && pdfUrl!.isNotEmpty) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () {
                  // pdfUrl available — caller can open with url_launcher if added
                  showSnack(context, 'PDF: $pdfUrl');
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.picture_as_pdf_outlined, size: 16),
                label: const Text('Download PDF'),
                style: OutlinedButton.styleFrom(
                    foregroundColor: kInfo,
                    side: const BorderSide(color: kInfo)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Small helpers ────────────────────────────────────────────────────────────

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionChip(
      {required this.icon,
      required this.label,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: color, size: 14),
            const SizedBox(width: 5),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w600)),
          ]),
        ),
      );
}

class _PaymentOption extends StatelessWidget {
  final String value, label;
  const _PaymentOption({required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: kBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: kBorder),
        ),
        child: Row(children: [
          const Icon(Icons.radio_button_checked,
              color: kGold, size: 14),
          const SizedBox(width: 8),
          Text(label,
              style: const TextStyle(color: kFgDim, fontSize: 13)),
        ]),
      );
}
