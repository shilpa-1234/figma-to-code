import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io'; // For SocketException
import '../services/api.dart';
import '../utils/theme.dart';
import '../widgets/shared_widgets.dart';

typedef OnScanned = void Function(
    String slug,
    String propertyId,
    String propertyName,
    String roomNumber,
    );

class ScanScreen extends StatefulWidget {
  final OnScanned onScanned;
  const ScanScreen({super.key, required this.onScanned});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen>
    with SingleTickerProviderStateMixin {
  MobileScannerController? _ctrl;
  bool _hasPermission = false;
  bool _checking = true;
  bool _processing = false;
  String? _error;
  bool _torchEnabled = false;

  // Animated scanner line
  late final AnimationController _lineAc = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800))
    ..repeat(reverse: true);
  late final Animation<double> _lineY =
  Tween<double>(begin: 0.05, end: 0.85).animate(
      CurvedAnimation(parent: _lineAc, curve: Curves.easeInOut));

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final status = await Permission.camera.request();
      if (!mounted) return;

      if (status.isGranted) {
        _ctrl = MobileScannerController(
          detectionSpeed: DetectionSpeed.normal,
          facing: CameraFacing.back,
          returnImage: false,
          torchEnabled: false,
        );
        setState(() {
          _hasPermission = true;
          _checking = false;
        });
        print('✅ Camera initialized successfully');
      } else {
        setState(() {
          _hasPermission = false;
          _checking = false;
        });
        print('❌ Camera permission denied');
      }
    } catch (e) {
      print('❌ Camera init error: $e');
      setState(() {
        _hasPermission = false;
        _checking = false;
        _error = 'Failed to initialize camera';
      });
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    _lineAc.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_processing) {
      print('⏳ Already processing, ignoring new scan');
      return;
    }

    final barcode = capture.barcodes.firstOrNull;
    if (barcode == null) {
      print('⚠️ No barcode found in capture');
      return;
    }

    final raw = barcode.rawValue;
    print('📱 QR Scanned: $raw');

    if (raw == null || raw.isEmpty) {
      _showTempError('Empty QR code detected');
      return;
    }

    // Parse and validate QR
    final parsed = parseRoomQr(raw);
    print('🔍 Parsed QR: $parsed');

    if (parsed == null || parsed.slug.isEmpty || parsed.roomNumber.isEmpty) {
      _showTempError('Invalid room QR format');
      return;
    }

    await _verifyQr(parsed.slug, parsed.roomNumber, raw);
  }

  Future<void> _verifyQr(String slug, String roomNumber, String rawQr) async {
    setState(() {
      _processing = true;
      _error = null;
    });

    await _ctrl?.stop();
    print('🌐 Verifying slug: $slug, room: $roomNumber');

    try {
      // Verify with timeout
      final meta = await Api.getPropertyMeta(slug)
          .timeout(const Duration(seconds: 10), onTimeout: () {
        throw TimeoutException('Request timeout', const Duration(seconds: 10));
      });

      print('✅ API Response: $meta');

      final propertyId = meta['id']?.toString() ?? '';
      final propertyName = meta['name']?.toString() ?? 'Hotel';

      if (propertyId.isEmpty) {
        throw Exception('Property ID not found in response');
      }

      print('🎉 Verification successful!');
      widget.onScanned(slug, propertyId, propertyName, roomNumber);

    } on TimeoutException {
      print('⏰ API Timeout');
      setState(() {
        _error = 'Request timeout. Please check your connection and try again.';
        _processing = false;
      });
    } on ApiException catch (e) {
      print('🚫 API Error: ${e.message}');
      setState(() {
        _error = e.message;
        _processing = false;
      });
    } on FormatException catch (e) {
      print('📄 Format Error: $e');
      setState(() {
        _error = 'Invalid QR data format';
        _processing = false;
      });
    } on SocketException catch (e) {
      print('🌐 Network Error: $e');
      setState(() {
        _error = 'No internet connection. Please check your network.';
        _processing = false;
      });
    } catch (e, stackTrace) {
      print('💥 Unexpected Error: $e');
      print('Stack trace: $stackTrace');
      print('Raw QR: $rawQr');
      setState(() {
        _error = 'Verification failed. Please try scanning again.';
        _processing = false;
      });
    } finally {
      if (mounted) {
        await _ctrl?.start();
      }
    }
  }

  void _showTempError(String message) {
    if (!_processing) {
      setState(() => _error = message);
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted && _error == message) {
          setState(() => _error = null);
        }
      });
    }
  }

  Future<void> _toggleTorch() async {
    if (_ctrl != null) {
      await _ctrl!.toggleTorch();
      setState(() {
        _torchEnabled = !_torchEnabled;
      });
    }
  }

  Future<void> _testApiConnection() async {
    try {
      print('🧪 Testing API connection...');
      final result = await Api.getPropertyMeta('test').timeout(
        const Duration(seconds: 5),
      );
      print('✅ API Test: $result');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('API OK: ${result['name'] ?? 'Connected'}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('❌ API Test Failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('API Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ── Camera feed ──
          if (_hasPermission && _ctrl != null)
            MobileScanner(
              controller: _ctrl!,
              onDetect: _onDetect,
            ),

          // ── Dark vignette overlay ──
          CustomPaint(
            painter: _ScanOverlayPainter(),
            child: const SizedBox.expand(),
          ),

          // ── Scanning line (inside the cutout) ──
          if (_hasPermission && !_processing && _error == null)
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _lineY,
                builder: (_, __) {
                  return CustomPaint(
                    painter: _ScanLinePainter(_lineY.value),
                  );
                },
              ),
            ),

          // ── UI overlay ──
          SafeArea(
            child: Column(
              children: [
                // Top bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(children: [
                    // Back
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white24),
                        ),
                        child: const Icon(Icons.arrow_back_ios_new,
                            color: Colors.white, size: 16),
                      ),
                    ),
                    const Expanded(
                      child: Text('Scan Room QR',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600)),
                    ),
                    // Torch toggle
                    if (_ctrl != null)
                      GestureDetector(
                        onTap: _toggleTorch,
                        child: Container(
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white24),
                          ),
                          child: Icon(
                            _torchEnabled ? Icons.flashlight_off : Icons.flashlight_on_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ),
                    // Debug test button (REMOVE IN PRODUCTION)
                    if (kDebugMode)
                      GestureDetector(
                        onTap: _testApiConnection,
                        child: Container(
                          margin: const EdgeInsets.only(left: 8),
                          width: 40, height: 40,
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.8),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.network_check,
                              color: Colors.white, size: 18),
                        ),
                      ),
                  ]),
                ),

                const Spacer(),

                // Corner hint text
                if (!_processing && _error == null)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 60),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Point at the QR code in your room',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: Colors.white70, fontSize: 13, height: 1.4),
                    ),
                  ),

                const SizedBox(height: 40),

                // Error display
                if (_error != null)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: kError.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(children: [
                      const Icon(Icons.error_outline,
                          color: Colors.white, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                          child: Text(_error!,
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 13))),
                      // Dismiss error
                      if (!_processing)
                        IconButton(
                          icon: const Icon(Icons.close, size: 16, color: Colors.white70),
                          onPressed: () => setState(() => _error = null),
                        ),
                    ]),
                  ),

                // Processing indicator
                if (_processing)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 24),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: kGold.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 16, height: 16,
                          child: CircularProgressIndicator(
                              color: kBg, strokeWidth: 2),
                        ),
                        SizedBox(width: 10),
                        Text('Verifying room...',
                            style: TextStyle(
                                color: kBg,
                                fontWeight: FontWeight.w600,
                                fontSize: 13)),
                      ],
                    ),
                  ),

                const SizedBox(height: 48),
              ],
            ),
          ),

          // ── Permission denied ──
          if (!_checking && !_hasPermission)
            Container(
              color: kBg,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: kError.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.camera_alt_outlined,
                            color: kError, size: 40),
                      ),
                      const SizedBox(height: 20),
                      const Text('Camera Permission Required',
                          style: TextStyle(
                              color: kFg,
                              fontSize: 18,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      const Text(
                        'Please grant camera access to scan your room QR code.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: kMuted, fontSize: 13),
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: () async {
                          await openAppSettings();
                        },
                        child: const Text('Open Settings'),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Go Back'),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ── Loading ──
          if (_checking)
            Container(
              color: kBg,
              child: const AppLoader(label: 'Preparing camera...'),
            ),
        ],
      ),
    );
  }
}

// ── Custom painters (unchanged) ──────────────────────────────────────────────

class _ScanOverlayPainter extends CustomPainter {
  static const _cutSize = 260.0;
  static const _radius = 20.0;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.42;
    final rect = Rect.fromCenter(
        center: Offset(cx, cy), width: _cutSize, height: _cutSize);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(_radius));

    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(rrect)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, Paint()..color = Colors.black.withOpacity(0.75));

    // Gold corner brackets
    const bLen = 28.0;
    const bW = 3.5;
    final bp = Paint()
      ..color = kGold
      ..strokeWidth = bW
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final corners = [
      [rect.topLeft + const Offset(_radius, 0), rect.topLeft + Offset(bLen + _radius, 0)],
      [rect.topLeft + const Offset(0, _radius), rect.topLeft + Offset(0, bLen + _radius)],
      [rect.topRight - Offset(bLen + _radius, 0), rect.topRight - const Offset(_radius, 0)],
      [rect.topRight + const Offset(0, _radius), rect.topRight + Offset(0, bLen + _radius)],
      [rect.bottomLeft + const Offset(_radius, 0), rect.bottomLeft + Offset(bLen + _radius, 0)],
      [rect.bottomLeft - Offset(0, bLen + _radius), rect.bottomLeft - const Offset(0, _radius)],
      [rect.bottomRight - Offset(bLen + _radius, 0), rect.bottomRight - const Offset(_radius, 0)],
      [rect.bottomRight - Offset(0, bLen + _radius), rect.bottomRight - const Offset(0, _radius)],
    ];

    for (final c in corners) {
      canvas.drawLine(c[0] as Offset, c[1] as Offset, bp);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

class _ScanLinePainter extends CustomPainter {
  final double progress;
  static const _cutSize = 260.0;
  static const _radius = 20.0;

  _ScanLinePainter(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.42;
    final left  = cx - _cutSize / 2 + _radius;
    final right = cx + _cutSize / 2 - _radius;
    final top    = cy - _cutSize / 2;
    final bottom = cy + _cutSize / 2;
    final y = top + (bottom - top) * progress;

    final linePaint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.transparent, kGold.withOpacity(0.8), Colors.transparent],
      ).createShader(Rect.fromLTRB(left, y, right, y + 2))
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(left, y), Offset(right, y), linePaint);

    canvas.drawLine(
      Offset(left, y),
      Offset(right, y),
      Paint()
        ..color = kGold.withOpacity(0.15)
        ..strokeWidth = 12
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
  }

  @override
  bool shouldRepaint(_ScanLinePainter old) => old.progress != progress;
}