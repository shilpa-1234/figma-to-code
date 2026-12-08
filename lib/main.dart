import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'utils/theme.dart';
import 'services/api.dart';
import 'screens/otp_screen.dart';
import 'screens/scan_screen.dart';
import 'screens/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const LuxeQRGuestApp());
}

class LuxeQRGuestApp extends StatelessWidget {
  const LuxeQRGuestApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'LuxeQR',
        debugShowCheckedModeBanner: false,
        theme: buildGuestTheme(),
        home: const _Splash(),
      );
}

class _Splash extends StatefulWidget {
  const _Splash();
  @override
  State<_Splash> createState() => _SplashState();
}

class _SplashState extends State<_Splash> with SingleTickerProviderStateMixin {
  late final AnimationController _ac = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200));
  late final Animation<double> _fade = CurvedAnimation(
      parent: _ac, curve: const Interval(0.0, 0.6, curve: Curves.easeOut));
  late final Animation<double> _slide = Tween<double>(begin: 24, end: 0).animate(
      CurvedAnimation(
          parent: _ac, curve: const Interval(0.0, 0.6, curve: Curves.easeOut)));

  @override
  void initState() {
    super.initState();
    _ac.forward();
    _route();
  }

  Future<void> _route() async {
    await Future.delayed(const Duration(milliseconds: 1600));
    final session = await SessionStore.read();
    if (!mounted) return;
    Widget dest;
    if (session != null) {
      dest = HomeScreen(session: session);
    } else {
      dest = const OtpScreen();
    }
    Navigator.pushReplacement(
        context,
        PageRouteBuilder(
          pageBuilder: (_, a, __) => dest,
          transitionsBuilder: (_, a, __, child) =>
              FadeTransition(opacity: a, child: child),
          transitionDuration: const Duration(milliseconds: 500),
        ));
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Ambient glow
          Positioned(
            top: -100,
            left: -100,
            child: Container(
              width: 300,
              height: 300,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  kGold.withOpacity(0.07),
                  Colors.transparent,
                ]),
              ),
            ),
          ),
          Center(
            child: AnimatedBuilder(
              animation: _ac,
              builder: (_, __) => Opacity(
                opacity: _fade.value,
                child: Transform.translate(
                  offset: Offset(0, _slide.value),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Icon
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(colors: [
                            kGold.withOpacity(0.2),
                            kGold.withOpacity(0.05),
                          ]),
                          border: Border.all(
                              color: kGold.withOpacity(0.4), width: 1.5),
                        ),
                        child: const Icon(Icons.hotel, color: kGold, size: 36),
                      ),
                      const SizedBox(height: 20),
                      ShaderMask(
                        shaderCallback: (b) => kGoldGrad.createShader(b),
                        child: const Text(
                          'LuxeQR',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'YOUR IN-ROOM EXPERIENCE',
                        style: TextStyle(
                          color: kMuted,
                          fontSize: 10,
                          letterSpacing: 3,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 48),
                      const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                            color: kGold, strokeWidth: 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
