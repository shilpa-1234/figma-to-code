import 'package:flutter/material.dart';
import '../services/api.dart';
import '../utils/theme.dart';
import '../widgets/shared_widgets.dart';
import 'home_screen.dart' show CartItem;

class MenuScreen extends StatefulWidget {
  final GuestSession session;
  final Map<String, CartItem> cart;
  final VoidCallback onCartChanged;

  const MenuScreen({
    super.key,
    required this.session,
    required this.cart,
    required this.onCartChanged,
  });

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen>
    with AutomaticKeepAliveClientMixin {
  List<dynamic> _categories = [];
  bool _loading = true;
  String? _error;
  String _catFilter = '';
  bool _cartOpen = false;
  String _paymentMethod = 'CHARGE_TO_ROOM';
  bool _placing = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadMenu();
  }

  Future<void> _loadMenu() async {
    setState(() { _loading = true; _error = null; });
    try {
      final cats = await Api.getMenu(widget.session.slug);
      setState(() { _categories = cats; _loading = false; });
    } on ApiException catch (e) {
      setState(() { _error = e.message; _loading = false; });
    }
  }

  void _add(String variantId, String name, int pricePaise) {
    if (widget.cart.containsKey(variantId)) {
      widget.cart[variantId]!.quantity++;
    } else {
      widget.cart[variantId] = CartItem(
          variantId: variantId, name: name, pricePaise: pricePaise);
    }
    widget.onCartChanged();
    setState(() {});
  }

  void _remove(String variantId) {
    if (!widget.cart.containsKey(variantId)) return;
    if (widget.cart[variantId]!.quantity <= 1) {
      widget.cart.remove(variantId);
    } else {
      widget.cart[variantId]!.quantity--;
    }
    widget.onCartChanged();
    setState(() {});
  }

  int get _total =>
      widget.cart.values.fold(0, (s, i) => s + i.pricePaise * i.quantity);

  String _fmt(int paise) => '₹${(paise / 100).toStringAsFixed(0)}';

  Future<void> _placeOrder() async {
    if (widget.cart.isEmpty) return;
    setState(() => _placing = true);
    try {
      final items = widget.cart.values
          .map((i) => {'variantId': i.variantId, 'quantity': i.quantity})
          .toList();
      await Api.placeOrder(
        token: widget.session.token,
        propertyId: widget.session.propertyId,
        roomNumber: widget.session.roomNumber,
        items: items,
        paymentMethod: _paymentMethod,
      );
      widget.cart.clear();
      widget.onCartChanged();
      setState(() { _cartOpen = false; _placing = false; });
      if (mounted) {
        showSnack(context, 'Order placed! We\'ll bring it to your room 🎉');
      }
    } on ApiException catch (e) {
      setState(() => _placing = false);
      if (mounted) showSnack(context, e.message, error: true);
    }
  }

  List<dynamic> get _filteredCats => _catFilter.isEmpty
      ? _categories
      : _categories
          .where((c) => (c['name'] as String?) == _catFilter)
          .toList();

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_loading) return const AppLoader(label: 'Loading menu...');
    if (_error != null) return ErrorState(_error!, onRetry: _loadMenu);

    return Stack(children: [
      // ── Menu ──
      Column(children: [
        // Category filter chips
        if (_categories.length > 1)
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              children: [
                _CatChip(
                  label: 'All',
                  selected: _catFilter.isEmpty,
                  onTap: () => setState(() => _catFilter = ''),
                ),
                for (final c in _categories)
                  _CatChip(
                    label: c['name'] as String? ?? '',
                    selected: _catFilter == c['name'],
                    onTap: () =>
                        setState(() => _catFilter = c['name'] as String? ?? ''),
                  ),
              ],
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            color: kGold,
            backgroundColor: kSurface,
            onRefresh: _loadMenu,
            child: CustomScrollView(
              slivers: [
                for (final cat in _filteredCats) ...[
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                      child: Row(children: [
                        ShaderMask(
                          shaderCallback: (b) => kGoldGrad.createShader(b),
                          child: Text(
                            (cat['name'] as String? ?? '').toUpperCase(),
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.8),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                            child: Container(height: 1, color: kBorder)),
                      ]),
                    ),
                  ),
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) {
                        final items = (cat['items'] as List?) ?? [];
                        if (i >= items.length) return null;
                        return _MenuTile(
                          item: items[i] as Map,
                          cart: widget.cart,
                          onAdd: _add,
                          onRemove: _remove,
                        );
                      },
                      childCount: ((cat['items'] as List?) ?? []).length,
                    ),
                  ),
                ],
                const SliverToBoxAdapter(child: SizedBox(height: 100)),
              ],
            ),
          ),
        ),
      ]),

      // ── Cart button ──
      if (widget.cart.isNotEmpty && !_cartOpen)
        Positioned(
          bottom: 16, left: 16, right: 16,
          child: _CartButton(
            count: widget.cart.values.fold(0, (s, i) => s + i.quantity),
            total: _fmt(_total),
            onTap: () => setState(() => _cartOpen = true),
          ),
        ),

      // ── Dim overlay ──
      if (_cartOpen)
        GestureDetector(
          onTap: () => setState(() => _cartOpen = false),
          child: Container(color: Colors.black.withOpacity(0.6)),
        ),

      // ── Cart sheet ──
      if (_cartOpen)
        Positioned(
          bottom: 0, left: 0, right: 0,
          child: _CartSheet(
            cart: widget.cart,
            total: _total,
            paymentMethod: _paymentMethod,
            placing: _placing,
            onRemove: _remove,
            onAdd: _add,
            onPaymentChanged: (v) => setState(() => _paymentMethod = v),
            onClose: () => setState(() => _cartOpen = false),
            onPlaceOrder: _placeOrder,
            fmt: _fmt,
          ),
        ),
    ]);
  }
}

// ── Menu tile ─────────────────────────────────────────────────────────────────
class _MenuTile extends StatelessWidget {
  final Map item;
  final Map<String, CartItem> cart;
  final void Function(String, String, int) onAdd;
  final void Function(String) onRemove;

  const _MenuTile(
      {required this.item,
      required this.cart,
      required this.onAdd,
      required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final name    = item['name'] as String? ?? '';
    final desc    = item['description'] as String?;
    final veg     = item['isVeg'] as bool? ?? false;
    final variants = (item['variants'] as List?) ?? [];
    final v       = variants.isNotEmpty ? variants[0] as Map : null;
    final varId   = v?['id'] as String? ?? item['id'] as String? ?? '';
    final price   = (v?['priceInrPaise'] ?? 0) as int;
    final qty     = cart[varId]?.quantity ?? 0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: Container(
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: qty > 0 ? kGold.withOpacity(0.3) : kBorder,
          ),
        ),
        padding: const EdgeInsets.all(14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Left: text
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                // Veg/Non-veg indicator
                Container(
                  width: 14, height: 14,
                  decoration: BoxDecoration(
                    border: Border.all(
                        color: veg ? kSuccess : kError, width: 1.5),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: Center(
                    child: Container(
                      width: 7, height: 7,
                      decoration: BoxDecoration(
                        color: veg ? kSuccess : kError,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(name,
                      style: const TextStyle(
                          color: kFg,
                          fontWeight: FontWeight.w600,
                          fontSize: 14)),
                ),
              ]),
              if (desc != null && desc.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(desc,
                    style: const TextStyle(
                        color: kMuted, fontSize: 12, height: 1.4),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
              ],
              const SizedBox(height: 8),
              Text(
                '₹${(price / 100).toStringAsFixed(0)}',
                style: const TextStyle(
                    color: kGold, fontWeight: FontWeight.w700, fontSize: 15),
              ),
            ]),
          ),
          const SizedBox(width: 16),
          // Right: qty control
          QtyControl(
            qty: qty,
            onAdd: () => onAdd(varId, name, price),
            onRemove: () => onRemove(varId),
          ),
        ]),
      ),
    );
  }
}

// ── Category chip ─────────────────────────────────────────────────────────────
class _CatChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _CatChip({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: selected ? kGold.withOpacity(0.15) : kSurface2,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: selected ? kGold.withOpacity(0.5) : kBorder),
          ),
          child: Text(label,
              style: TextStyle(
                  color: selected ? kGold : kFgDim,
                  fontSize: 12,
                  fontWeight:
                      selected ? FontWeight.w600 : FontWeight.w400)),
        ),
      );
}

// ── Cart button ───────────────────────────────────────────────────────────────
class _CartButton extends StatelessWidget {
  final int count;
  final String total;
  final VoidCallback onTap;
  const _CartButton(
      {required this.count, required this.total, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFD4AF37), Color(0xFFFFD86B)],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: kGold.withOpacity(0.4),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: kBg.withOpacity(0.25),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text('$count item${count > 1 ? 's' : ''}',
                  style: const TextStyle(
                      color: kBg, fontSize: 12, fontWeight: FontWeight.w700)),
            ),
            const Expanded(
              child: Text('View Cart',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: kBg, fontSize: 15, fontWeight: FontWeight.w800)),
            ),
            Text(total,
                style: const TextStyle(
                    color: kBg, fontSize: 14, fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}

// ── Cart sheet ────────────────────────────────────────────────────────────────
class _CartSheet extends StatelessWidget {
  final Map<String, CartItem> cart;
  final int total;
  final String paymentMethod;
  final bool placing;
  final void Function(String) onRemove;
  final void Function(String, String, int) onAdd;
  final void Function(String) onPaymentChanged;
  final VoidCallback onClose;
  final VoidCallback onPlaceOrder;
  final String Function(int) fmt;

  const _CartSheet({
    required this.cart,
    required this.total,
    required this.paymentMethod,
    required this.placing,
    required this.onRemove,
    required this.onAdd,
    required this.onPaymentChanged,
    required this.onClose,
    required this.onPlaceOrder,
    required this.fmt,
  });

  @override
  Widget build(BuildContext context) {
    final items = cart.values.toList();
    return Container(
      decoration: const BoxDecoration(
        color: kSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: kBorder),
          left: BorderSide(color: kBorder),
          right: BorderSide(color: kBorder),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle + title
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
            child: Column(children: [
              Center(
                child: Container(
                  width: 36, height: 4,
                  decoration: BoxDecoration(
                    color: kBorder2,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(children: [
                const Text('Your Order',
                    style: TextStyle(
                        color: kFg, fontSize: 17, fontWeight: FontWeight.w700)),
                const Spacer(),
                IconButton(
                    icon: const Icon(Icons.close, color: kMuted, size: 20),
                    onPressed: onClose),
              ]),
            ]),
          ),

          // Items (scrollable)
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: items.map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(children: [
                    QtyControl(
                      qty: item.quantity,
                      onAdd: () => onAdd(item.variantId, item.name, item.pricePaise),
                      onRemove: () => onRemove(item.variantId),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(item.name,
                          style: const TextStyle(color: kFgDim, fontSize: 13)),
                    ),
                    Text(fmt(item.pricePaise * item.quantity),
                        style: const TextStyle(
                            color: kFg, fontWeight: FontWeight.w600)),
                  ]),
                )).toList(),
              ),
            ),
          ),

          // Divider + total
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: kBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kBorder),
            ),
            child: Row(children: [
              const Text('Total',
                  style: TextStyle(color: kFgDim, fontSize: 14)),
              const Spacer(),
              ShaderMask(
                shaderCallback: (b) => kGoldGrad.createShader(b),
                child: Text(fmt(total),
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
              ),
            ]),
          ),

          // Payment method
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('PAYMENT METHOD',
                    style: TextStyle(
                        color: kMuted,
                        fontSize: 10,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Row(children: [
                  for (final pm in [
                    ('CHARGE_TO_ROOM', 'Charge to Room', Icons.hotel_outlined),
                    ('PAY_LATER', 'Pay Later', Icons.schedule_outlined),
                  ])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => onPaymentChanged(pm.$1),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 10),
                            decoration: BoxDecoration(
                              color: paymentMethod == pm.$1
                                  ? kGold.withOpacity(0.1)
                                  : kSurface2,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: paymentMethod == pm.$1
                                    ? kGold.withOpacity(0.4)
                                    : kBorder,
                              ),
                            ),
                            child: Row(children: [
                              Icon(pm.$3,
                                  color: paymentMethod == pm.$1
                                      ? kGold
                                      : kMuted,
                                  size: 16),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(pm.$2,
                                    style: TextStyle(
                                        color: paymentMethod == pm.$1
                                            ? kGold
                                            : kFgDim,
                                        fontSize: 11,
                                        fontWeight:
                                            paymentMethod == pm.$1
                                                ? FontWeight.w600
                                                : FontWeight.w400)),
                              ),
                            ]),
                          ),
                        ),
                      ),
                    ),
                ]),
              ],
            ),
          ),

          // Place order
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: placing
                ? const Center(
                    child: SizedBox(
                      width: 28, height: 28,
                      child: CircularProgressIndicator(
                          color: kGold, strokeWidth: 2),
                    ))
                : ElevatedButton(
                    onPressed: onPlaceOrder,
                    child: const Text('Place Order'),
                  ),
          ),
        ],
      ),
    );
  }
}
