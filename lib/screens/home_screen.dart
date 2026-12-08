import 'package:flutter/material.dart';
import '../services/api.dart';
import '../utils/theme.dart';
import '../widgets/shared_widgets.dart';
import 'menu_screen.dart';
import 'my_feedbacks_screen.dart';
import 'submit_feedback_screen.dart';
import 'otp_screen.dart';
import 'order_history_screen.dart';

class HomeScreen extends StatefulWidget {
  final GuestSession session;
  const HomeScreen({super.key, required this.session});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  // Cart state lives here so it persists across tab switches
  final Map<String, CartItem> _cart = {};

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: kSurface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Check out?',
            style: TextStyle(color: kFg, fontWeight: FontWeight.w600)),
        content: const Text(
            'This will clear your session. You\'ll need to scan the QR again.',
            style: TextStyle(color: kFgDim, fontSize: 13, height: 1.5)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel', style: TextStyle(color: kMuted))),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(
                  backgroundColor: kError, foregroundColor: Colors.white,
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
              child: const Text('Check out')),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    await SessionStore.clear();
    Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (_) => const OtpScreen()));
  }

  int get _cartCount =>
      _cart.values.fold(0, (s, i) => s + i.quantity);

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    return Scaffold(
      backgroundColor: kBg,
      body: Column(
        children: [
          // ── Custom header ──
          _HomeHeader(
            propertyName: s.propertyName,
            roomNumber: s.roomNumber,
            cartCount: _cartCount,
            onCart: () => setState(() => _tab = 0),
            onLogout: _logout,
          ),
          // ── Tab content ──
          Expanded(
            child: IndexedStack(
              index: _tab,
              children: [
                MenuScreen(session: s, cart: _cart,
                    onCartChanged: () => setState(() {})),
                MyFeedbacksScreen(session: s),
                SubmitFeedbackScreen(session: s),
                OrderHistoryScreen(session: s),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        currentIndex: _tab,
        cartCount: _cartCount,
        onTap: (i) => setState(() => _tab = i),
      ),
    );
  }
}

class CartItem {
  final String variantId;
  final String name;
  final int pricePaise;
  int quantity;
  CartItem(
      {required this.variantId,
      required this.name,
      required this.pricePaise,
      this.quantity = 1});
}

// ── Custom header ─────────────────────────────────────────────────────────────
class _HomeHeader extends StatelessWidget {
  final String propertyName;
  final String roomNumber;
  final int cartCount;
  final VoidCallback onCart;
  final VoidCallback onLogout;

  const _HomeHeader({
    required this.propertyName,
    required this.roomNumber,
    required this.cartCount,
    required this.onCart,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: kSurface,
        border: const Border(bottom: BorderSide(color: kBorder)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 14),
          child: Row(children: [
            // Logo
            ShaderMask(
              shaderCallback: (b) => kGoldGrad.createShader(b),
              child: const Text('LuxeQR',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1)),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: kGold.withOpacity(0.08),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: kGold.withOpacity(0.2)),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.meeting_room_outlined,
                    color: kGoldDim, size: 12),
                const SizedBox(width: 4),
                Text(
                  'Room $roomNumber',
                  style: const TextStyle(
                      color: kGoldDim,
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                ),
              ]),
            ),
            const Spacer(),
            IconButton(
              onPressed: onLogout,
              icon: const Icon(Icons.logout, size: 20, color: kMuted),
              tooltip: 'Check out',
            ),
          ]),
        ),
      ),
    );
  }
}

// ── Bottom nav with cart badge ────────────────────────────────────────────────
class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final int cartCount;
  final void Function(int) onTap;

  const _BottomNav({
    required this.currentIndex,
    required this.cartCount,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: kSurface,
        border: Border(top: BorderSide(color: kBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              _NavItem(
                icon: Icons.restaurant_menu_outlined,
                activeIcon: Icons.restaurant_menu,
                label: 'Menu',
                active: currentIndex == 0,
                badge: cartCount > 0 ? cartCount : null,
                onTap: () => onTap(0),
              ),
              _NavItem(
                icon: Icons.inbox_outlined,
                activeIcon: Icons.inbox,
                label: 'My Feedback',
                active: currentIndex == 1,
                onTap: () => onTap(1),
              ),
              _NavItem(
                icon: Icons.rate_review_outlined,
                activeIcon: Icons.rate_review,
                label: 'Give Feedback',
                active: currentIndex == 2,
                onTap: () => onTap(2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final int? badge;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: active ? kGold.withOpacity(0.12) : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      active ? activeIcon : icon,
                      color: active ? kGold : kMuted,
                      size: 22,
                    ),
                  ),
                  if (badge != null && badge! > 0)
                    Positioned(
                      top: -2, right: -4,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                        decoration: const BoxDecoration(
                          color: kError, shape: BoxShape.circle),
                        child: Text('$badge',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w700)),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  color: active ? kGold : kMuted,
                  fontSize: 10,
                  fontWeight:
                      active ? FontWeight.w600 : FontWeight.w400,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
