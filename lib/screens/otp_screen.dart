import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/api.dart';
import '../utils/theme.dart';
import '../widgets/shared_widgets.dart';
import 'scan_screen.dart';
import 'home_screen.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key});
  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen>
    with SingleTickerProviderStateMixin {
  // We need property context before OTP — get it from QR scan
  // But user might also come here directly (no QR). In that case
  // they must scan first. We redirect to scan screen if no context.

  // If arrived from QR scan, slug + propertyId + roomNumber are pre-filled
  final String? preSlug;
  final String? prePropertyId;
  final String? prePropertyName;
  final String? preRoomNumber;

  _OtpScreenState()
      : preSlug = null,
        prePropertyId = null,
        prePropertyName = null,
        preRoomNumber = null;

  _OtpScreenState.withContext({
    required String slug,
    required String propertyId,
    required String propertyName,
    required String roomNumber,
  })  : preSlug = slug,
        prePropertyId = propertyId,
        prePropertyName = propertyName,
        preRoomNumber = roomNumber;

  final _mobileCtrl = TextEditingController();
  final _otpCtrl    = TextEditingController();
  final _focusOtp   = FocusNode();

  bool _consent = false;
  bool _loading = false;
  bool _otpSent = false;
  String? _error;
  String? _propertyId;
  String? _slug;
  String? _propertyName;
  String? _roomNumber;

  late final AnimationController _ac = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 600));
  late final Animation<double> _fade =
      CurvedAnimation(parent: _ac, curve: Curves.easeOut);

  @override
  void initState() {
    super.initState();
    _ac.forward();
    _propertyId   = prePropertyId;
    _slug         = preSlug;
    _propertyName = prePropertyName;
    _roomNumber   = preRoomNumber;
  }

  @override
  void dispose() {
    _mobileCtrl.dispose();
    _otpCtrl.dispose();
    _focusOtp.dispose();
    _ac.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    if (_propertyId == null) {
      showSnack(context, 'Please scan your room QR first', error: true);
      return;
    }
    final mobile = _mobileCtrl.text.trim();
    if (mobile.length < 10) {
      setState(() => _error = 'Enter a valid mobile number');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await Api.sendOtp(_propertyId!, mobile);
      setState(() { _otpSent = true; _loading = false; });
      await Future.delayed(const Duration(milliseconds: 100));
      _focusOtp.requestFocus();
      showSnack(context, 'OTP sent to $mobile');
    } on ApiException catch (e) {
      setState(() { _error = e.message; _loading = false; });
    }
  }

  Future<void> _verify() async {
    if (!_consent) {
      setState(() => _error = 'Please accept the consent checkbox to continue');
      return;
    }
    final otp = _otpCtrl.text.trim();
    if (otp.length < 4) {
      setState(() => _error = 'Enter the OTP');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final token = await Api.verifyOtp(
        propertyId: _propertyId!,
        mobile: _mobileCtrl.text.trim(),
        otp: otp,
      );
      final session = GuestSession(
        token: token,
        propertyId: _propertyId!,
        propertyName: _propertyName ?? 'Hotel',
        slug: _slug!,
        roomNumber: _roomNumber!,
      );
      await SessionStore.save(session);
      if (!mounted) return;
      Navigator.pushReplacement(
          context,
          PageRouteBuilder(
            pageBuilder: (_, a, __) => HomeScreen(session: session),
            transitionsBuilder: (_, a, __, child) =>
                FadeTransition(opacity: a, child: child),
            transitionDuration: const Duration(milliseconds: 400),
          ));
    } on ApiException catch (e) {
      setState(() { _error = e.message; _loading = false; });
    }
  }

  void _goToScan() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScanScreen(
          onScanned: (slug, propertyId, propertyName, roomNumber) {
            setState(() {
              _slug         = slug;
              _propertyId   = propertyId;
              _propertyName = propertyName;
              _roomNumber   = roomNumber;
              _error        = null;
            });
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasContext = _propertyId != null;
    return Scaffold(
      backgroundColor: kBg,
      body: FadeTransition(
        opacity: _fade,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 48),

                // ── Brand ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 44, height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [
                          kGold.withOpacity(0.2),
                          kGold.withOpacity(0.04),
                        ]),
                        border: Border.all(color: kGold.withOpacity(0.3)),
                      ),
                      child: const Icon(Icons.hotel, color: kGold, size: 22),
                    ),
                    const SizedBox(width: 12),
                    ShaderMask(
                      shaderCallback: (b) => kGoldGrad.createShader(b),
                      child: const Text('LuxeQR',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.5)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Welcome to your stay',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: kFgDim, fontSize: 14)),

                const SizedBox(height: 40),

                // ── Step 1: Scan QR ──
                _StepCard(
                  number: '1',
                  title: 'Scan Your Room QR',
                  done: hasContext,
                  child: hasContext
                      ? _ScannedRoomTile(
                          propertyName: _propertyName!,
                          roomNumber: _roomNumber!,
                          onRescan: _goToScan,
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const Text(
                              'Point your camera at the QR code in your room to get started.',
                              style: TextStyle(color: kMuted, fontSize: 13, height: 1.5),
                            ),
                            const SizedBox(height: 16),
                            _ScanButton(onTap: _goToScan),
                          ],
                        ),
                ),

                const SizedBox(height: 16),

                // ── Step 2: Mobile ──
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 300),
                  opacity: hasContext ? 1.0 : 0.35,
                  child: _StepCard(
                    number: '2',
                    title: 'Verify Your Mobile',
                    done: _otpSent,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          Expanded(
                            child: TextField(
                              controller: _mobileCtrl,
                              enabled: hasContext && !_otpSent,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                              ],
                              decoration: const InputDecoration(
                                labelText: 'Mobile number',
                                hintText: '+91 98765 43210',
                                prefixIcon: Icon(Icons.phone_outlined,
                                    color: kMuted, size: 18),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: _loading && !_otpSent
                                ? const SizedBox(
                                    width: 48, height: 48,
                                    child: Center(
                                        child: SizedBox(
                                      width: 22, height: 22,
                                      child: CircularProgressIndicator(
                                          color: kGold, strokeWidth: 2),
                                    )))
                                : SizedBox(
                                    height: 52,
                                    child: OutlinedButton(
                                      onPressed: hasContext ? _sendOtp : null,
                                      style: OutlinedButton.styleFrom(
                                        minimumSize: Size.zero,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16),
                                        side: BorderSide(
                                            color: _otpSent
                                                ? kSuccess
                                                : kBorder2),
                                      ),
                                      child: Text(
                                        _otpSent ? '✓' : 'Send OTP',
                                        style: TextStyle(
                                            color: _otpSent ? kSuccess : kFgDim,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ),
                          ),
                        ]),

                        // OTP field (animated in)
                        AnimatedSize(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                          child: _otpSent
                              ? Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: TextField(
                                    controller: _otpCtrl,
                                    focusNode: _focusOtp,
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly
                                    ],
                                    maxLength: 6,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: kFg,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 8),
                                    decoration: const InputDecoration(
                                      labelText: 'Enter OTP',
                                      counterText: '',
                                      prefixIcon: Icon(Icons.pin,
                                          color: kMuted, size: 18),
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // ── Step 3: Consent + Verify ──
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 300),
                  opacity: _otpSent ? 1.0 : 0.35,
                  child: _StepCard(
                    number: '3',
                    title: 'Confirm & Enter',
                    done: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Consent
                        GestureDetector(
                          onTap: () => setState(() => _consent = !_consent),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                width: 20,
                                height: 20,
                                margin: const EdgeInsets.only(top: 1),
                                decoration: BoxDecoration(
                                  color: _consent
                                      ? kGold.withOpacity(0.2)
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(5),
                                  border: Border.all(
                                      color: _consent ? kGold : kBorder2,
                                      width: 1.5),
                                ),
                                child: _consent
                                    ? const Icon(Icons.check,
                                        color: kGold, size: 14)
                                    : null,
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Text(
                                  'I consent to the processing of my personal data for in-room services under applicable privacy regulations.',
                                  style: TextStyle(
                                      color: kFgDim, fontSize: 12, height: 1.6),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Error
                        if (_error != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              color: kError.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: kError.withOpacity(0.25)),
                            ),
                            child: Row(children: [
                              const Icon(Icons.error_outline,
                                  color: kError, size: 15),
                              const SizedBox(width: 8),
                              Expanded(
                                  child: Text(_error!,
                                      style: const TextStyle(
                                          color: kError, fontSize: 12))),
                            ]),
                          ),
                        ],

                        // CTA
                        _loading && _otpSent
                            ? const Center(
                                child: SizedBox(
                                  width: 28, height: 28,
                                  child: CircularProgressIndicator(
                                      color: kGold, strokeWidth: 2),
                                ))
                            : ElevatedButton(
                                onPressed: _otpSent ? _verify : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _otpSent ? kGold : kBorder,
                                  foregroundColor:
                                      _otpSent ? kBg : kMuted,
                                ),
                                child: const Text('Enter Hotel Services'),
                              ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _StepCard extends StatelessWidget {
  final String number;
  final String title;
  final bool done;
  final Widget child;
  const _StepCard(
      {required this.number,
      required this.title,
      required this.done,
      required this.child});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: done ? kSuccess.withOpacity(0.3) : kBorder),
        ),
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done
                      ? kSuccess.withOpacity(0.15)
                      : kGold.withOpacity(0.12),
                  border: Border.all(
                      color: done ? kSuccess : kGold.withOpacity(0.4)),
                ),
                child: Center(
                  child: done
                      ? const Icon(Icons.check, color: kSuccess, size: 14)
                      : Text(number,
                          style: const TextStyle(
                              color: kGold,
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                ),
              ),
              const SizedBox(width: 10),
              Text(title,
                  style: TextStyle(
                      color: done ? kSuccess : kFg,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
            ]),
            const SizedBox(height: 14),
            child,
          ],
        ),
      );
}

class _ScanButton extends StatelessWidget {
  final VoidCallback onTap;
  const _ScanButton({required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [kGold.withOpacity(0.15), kGold.withOpacity(0.05)],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: kGold.withOpacity(0.4)),
          ),
          child: Column(children: [
            Icon(Icons.qr_code_scanner,
                color: kGold.withOpacity(0.9), size: 40),
            const SizedBox(height: 10),
            const Text('Tap to Scan QR Code',
                style: TextStyle(
                    color: kGold,
                    fontSize: 14,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            const Text('Point at the QR code in your room',
                style: TextStyle(color: kMuted, fontSize: 11)),
          ]),
        ),
      );
}

class _ScannedRoomTile extends StatelessWidget {
  final String propertyName;
  final String roomNumber;
  final VoidCallback onRescan;
  const _ScannedRoomTile(
      {required this.propertyName,
      required this.roomNumber,
      required this.onRescan});

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: kSuccess.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: kSuccess.withOpacity(0.25)),
          ),
          child: const Icon(Icons.meeting_room_outlined,
              color: kSuccess, size: 22),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(propertyName,
                  style: const TextStyle(
                      color: kFg, fontWeight: FontWeight.w600, fontSize: 14)),
              Text('Room $roomNumber',
                  style: const TextStyle(color: kMuted, fontSize: 12)),
            ],
          ),
        ),
        TextButton(
          onPressed: onRescan,
          style: TextButton.styleFrom(
              foregroundColor: kGold,
              padding: const EdgeInsets.symmetric(horizontal: 8)),
          child: const Text('Rescan', style: TextStyle(fontSize: 12)),
        ),
      ]);
}

// Re-export HomeScreen to avoid circular import issues