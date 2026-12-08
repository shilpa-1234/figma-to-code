import 'package:flutter/material.dart';
import 'package:luxe_qr/utils/theme.dart';

// ── Gold gradient text ─────────────────────────────────────────────────────────
class GoldText extends StatelessWidget {
  final String text;
  final TextStyle? style;
  const GoldText(this.text, {super.key, this.style});

  @override
  Widget build(BuildContext context) => ShaderMask(
        shaderCallback: (b) => kGoldGrad.createShader(b),
        child: Text(text,
            style: (style ?? const TextStyle()).copyWith(color: Colors.white)),
      );
}

// ── Glass card ────────────────────────────────────────────────────────────────
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? borderColor;
  final double radius;
  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.borderColor,
    this.radius = 16,
  });

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: borderColor ?? kBorder),
        ),
        padding: padding ?? const EdgeInsets.all(16),
        child: child,
      );
}

// ── Pill badge ────────────────────────────────────────────────────────────────
class PillBadge extends StatelessWidget {
  final String text;
  final Color color;
  const PillBadge(this.text, {super.key, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withOpacity(0.35)),
        ),
        child: Text(text,
            style: TextStyle(
                color: color, fontSize: 10, fontWeight: FontWeight.w700,
                letterSpacing: 0.5)),
      );
}

// ── Status badge (order/feedback) ─────────────────────────────────────────────
class StatusBadge extends StatelessWidget {
  final String status;
  const StatusBadge(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final (Color c, String label, IconData icon) = _map(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: c.withOpacity(0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.withOpacity(0.3)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, color: c, size: 10),
        const SizedBox(width: 4),
        Text(label,
            style: TextStyle(
                color: c, fontSize: 10, fontWeight: FontWeight.w700)),
      ]),
    );
  }

  (Color, String, IconData) _map(String s) => switch (s) {
        'OPEN'         => (kWarning, 'Open', Icons.circle_outlined),
        'ACKNOWLEDGED' => (kInfo, 'In Review', Icons.manage_search),
        'RESOLVED'     => (kSuccess, 'Resolved', Icons.check_circle),
        'PENDING'      => (kWarning, 'Pending', Icons.schedule),
        'PREPARING'    => (kWarning, 'Preparing', Icons.restaurant),
        'DISPATCHED'   => (kInfo, 'On the way', Icons.delivery_dining),
        'DELIVERED'    => (kSuccess, 'Delivered', Icons.check_circle),
        'CANCELLED'    => (kError, 'Cancelled', Icons.cancel),
        _              => (kMuted, s, Icons.circle),
      };
}

// ── Snack helper ──────────────────────────────────────────────────────────────
void showSnack(BuildContext ctx, String msg, {bool error = false}) {
  ScaffoldMessenger.of(ctx).showSnackBar(
    SnackBar(
      content: Row(children: [
        Icon(error ? Icons.error_outline : Icons.check_circle_outline,
            color: Colors.white, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(msg, style: const TextStyle(color: Colors.white))),
      ]),
      backgroundColor: error ? kError : const Color(0xFF1A3A2A),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 3),
    ),
  );
}

// ── Loading shimmer ───────────────────────────────────────────────────────────
class AppLoader extends StatelessWidget {
  final String? label;
  const AppLoader({super.key, this.label});

  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(
            width: 40, height: 40,
            child: CircularProgressIndicator(
                color: kGold, strokeWidth: 2.5),
          ),
          if (label != null) ...[
            const SizedBox(height: 14),
            Text(label!, style: const TextStyle(color: kMuted, fontSize: 13)),
          ],
        ]),
      );
}

// ── Error state ───────────────────────────────────────────────────────────────
class ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const ErrorState(this.message, {super.key, this.onRetry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: kError.withOpacity(0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.error_outline, color: kError, size: 32),
            ),
            const SizedBox(height: 16),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: kFgDim, fontSize: 14)),
            if (onRetry != null) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: 140,
                child: OutlinedButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Try Again'),
                ),
              ),
            ],
          ]),
        ),
      );
}

// ── Empty state ───────────────────────────────────────────────────────────────
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  const EmptyState({super.key, required this.icon, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: kMuted.withOpacity(0.3), size: 64),
            const SizedBox(height: 16),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(color: kFgDim, fontSize: 16, fontWeight: FontWeight.w500)),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(subtitle!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kMuted, fontSize: 13)),
            ],
          ]),
        ),
      );
}

// ── Qty control ───────────────────────────────────────────────────────────────
class QtyControl extends StatelessWidget {
  final int qty;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  const QtyControl(
      {super.key, required this.qty, required this.onAdd, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    if (qty == 0) {
      return GestureDetector(
        onTap: onAdd,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(
            color: kGold.withOpacity(0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kGold.withOpacity(0.4)),
          ),
          child: const Text('ADD',
              style: TextStyle(
                  color: kGold, fontSize: 12, fontWeight: FontWeight.w700,
                  letterSpacing: 0.8)),
        ),
      );
    }
    return Container(
      decoration: BoxDecoration(
        color: kGold.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: kGold.withOpacity(0.3)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _Btn(icon: Icons.remove, onTap: onRemove),
        SizedBox(
          width: 28,
          child: Text('$qty',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: kFg, fontWeight: FontWeight.w700, fontSize: 15)),
        ),
        _Btn(icon: Icons.add, onTap: onAdd),
      ]),
    );
  }
}

class _Btn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _Btn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Icon(icon, color: kGold, size: 16),
        ),
      );
}
