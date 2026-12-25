import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'main_shell.dart';

/// Fast, clean static splash screen showcasing the official **Deep Trench**
/// gradient (`#0F2027 → #203A43 → #2C5364`) with **Crystal Falls** highlight.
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
      backgroundColor: TaaaBrand.deepTrenchStart,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _goHome,
        child: const SizedBox.expand(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: AppGradients.deepTrench,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _SplashEmblem(),
                SizedBox(height: 18),
                Text(
                  'طاعة',
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: TaaaBrand.blueSteelEnd,
                    letterSpacing: 0.5,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'الصلاة • القرآن • الأذكار',
                  style: TextStyle(
                    fontFamily: 'Tajawal',
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: TaaaBrand.crystalFallsEnd,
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
          color: const Color(0x666DD5ED),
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
