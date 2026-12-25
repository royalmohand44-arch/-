import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'main_shell.dart';

/// Fast, clean static splash screen (Sapphire Blue & Deep Navy identity)
/// with zero looping animations so the app launches instantaneously.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 420), _goHome);
  }

  void _goHome() {
    if (_navigated || !mounted) return;
    _navigated = true;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: Duration.zero,
        pageBuilder: (_, __, ___) => const MainShell(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _goHome,
        child: const SizedBox.expand(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                stops: [0.0, 0.50, 1.0],
                colors: [
                  Color(0xFF0F2027),
                  Color(0xFF203A43),
                  Color(0xFF2C5364),
                ],
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _SplashEmblem(),
                SizedBox(height: 18),
                Text(
                  'طاعة',
                  style: TextStyle(
                    fontFamily: AppFonts.display,
                    fontSize: 40,
                    fontWeight: FontWeight.normal,
                    height: 1.26,
                    color: Color(0xFFD8E2F0),
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'الصلاة • القرآن • الأذكار',
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFD8E2F0),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SplashEmblem extends StatelessWidget {
  const _SplashEmblem();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 108,
      height: 108,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: const Color(0x66D8E2F0),
          width: 1.2,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/app_icon.png',
        fit: BoxFit.cover,
      ),
    );
  }
}
