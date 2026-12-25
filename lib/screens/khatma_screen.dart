import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/photo_card.dart';
import 'reader_screen.dart';

class KhatmaScreen extends StatelessWidget {
  const KhatmaScreen({super.key});

  static const List<int> _juzStartPages = [
    1, 22, 42, 62, 82, 102, 121, 142, 162, 182,
    201, 222, 242, 262, 282, 302, 322, 342, 362, 382,
    402, 422, 442, 462, 482, 502, 522, 542, 562, 582,
  ];

  static const List<String> _juzNames = [
    'الم', 'سيقول', 'تلك الرسل', 'لن تنالوا', 'والمحصنات',
    'لا يحب الله', 'وإذا سمعوا', 'ولو أننا', 'قال الملأ', 'واعلموا',
    'يعتذرون', 'وما من دابة', 'وما أبرئ', 'ربما', 'سبحان الذي',
    'قال ألم', 'اقترب للناس', 'قد أفلح', 'وقال الذين', 'أمن خلق',
    'اتل ما أوحي', 'ومن يقنت', 'وما لي', 'فمن أظلم', 'إليه يرد',
    'حم', 'قال فما خطبكم', 'قد سمع الله', 'تبارك الذي', 'عم',
  ];

  static String _juzCountLabel(int count) {
    if (count == 1) return 'جزء واحد';
    if (count == 2) return 'جزآن';
    if (count >= 3 && count <= 10) return '$count أجزاء';
    return '$count جزءاً';
  }

  static String _dayCountLabel(int count) {
    if (count == 1) return 'يوماً واحداً';
    if (count == 2) return 'يومين';
    if (count >= 3 && count <= 10) return '$count أيام';
    return '$count يوماً';
  }

  static String _durationLabel(int count) {
    if (count == 2) return 'يومان';
    if (count >= 3 && count <= 10) return '$count أيام';
    return '$count يوماً';
  }

  Future<void> _confirmReset(BuildContext context, dynamic settings) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('إعادة ضبط الختمة؟'),
        content: const Text('سيتم مسح علامات الأجزاء المنجزة والبدء من جديد.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('إعادة ضبط'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await settings.resetKhatma();
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = AppServices.of(context).settings;
    final c = context.appColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('خطة الختمة'),
        actions: [
          ListenableBuilder(
            listenable: settings,
            builder: (_, __) {
              final hasAny =
                  _juzStartPages.any((p) => settings.khatmaPages.contains(p));
              if (!hasAny) return const SizedBox.shrink();
              return IconButton(
                tooltip: 'إعادة ضبط الختمة',
                onPressed: () => _confirmReset(context, settings),
                icon: const Icon(Icons.refresh_rounded),
              );
            },
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          final doneJuz = _juzStartPages
              .where((p) => settings.khatmaPages.contains(p))
              .length;
          final remainingJuz = 30 - doneJuz;
          final pct = (doneJuz / 30.0).clamp(0.0, 1.0);
          final dailyPages = (604 / settings.khatmaDays).ceil();
          final remainingPages = (remainingJuz / 30.0 * 604).ceil();
          final estDaysLeft =
              dailyPages > 0 ? (remainingPages / dailyPages).ceil() : 0;

          // Next uncompleted Juz for instant jump CTA
          final nextIdx = _juzStartPages
              .indexWhere((p) => !settings.khatmaPages.contains(p));
          final targetPage =
              nextIdx >= 0 ? _juzStartPages[nextIdx] : settings.lastPage;
          final targetJuzLabel =
              nextIdx >= 0 ? 'الجزء ${nextIdx + 1} (${_juzNames[nextIdx]})' : 'مراجعة المصحف';

          return ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              12,
              16,
              28 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              // Luxury photo-backed Hero with circular golden completion ring
              TaaaPhotoBackdrop(
                assetPath: TaaaPhotos.khatmaSunlight,
                fallbackIcon: Icons.track_changes_rounded,
                alignment: const Alignment(0.0, 0.1),
                borderRadius: 24,
                padding: const EdgeInsets.all(18),
                border: Border.all(
                  color: const Color(0xFFEFC87B).withValues(alpha: 0.35),
                ),
                scrimColors: [
                  const Color(0xFF212328).withValues(alpha: 0.50),
                  const Color(0xFF1A1B1E).withValues(alpha: 0.90),
                ],
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        // Circular progress ring
                        SizedBox(
                          width: 82,
                          height: 82,
                          child: CustomPaint(
                            painter: _KhatmaRingPainter(progress: pct),
                            child: Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${(pct * 100).round()}%',
                                    style: const TextStyle(
                                      color: Color(0xFFEFC87B),
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      fontFeatures: [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '$doneJuz/30',
                                    style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.80),
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures()
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                doneJuz >= 30
                                    ? 'ما شاء الله! أتممت الختمة'
                                    : 'الورد اليومي: $dailyPages صفحة',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                doneJuz >= 30
                                    ? 'تقبّل الله منك وبارك في وقتك'
                                    : 'متبقٍ: ${_juzCountLabel(remainingJuz)} • قرابة ${_dayCountLabel(estDaysLeft)}',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.82),
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'التالي: $targetJuzLabel',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFEFC87B),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Duration preset pills
                    Row(
                      children: [7, 15, 30, 60].map((d) {
                        final active = settings.khatmaDays == d;
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                settings.setKhatmaDays(d);
                              },
                              child: Container(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 8),
                                decoration: BoxDecoration(
                                  color: active
                                      ? const Color(0xFFEFC87B)
                                      : Colors.black.withValues(alpha: 0.34),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: active
                                        ? const Color(0xFFFFE59A)
                                        : Colors.white.withValues(alpha: 0.22),
                                  ),
                                ),
                                child: Text(
                                  _durationLabel(d),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: active
                                        ? const Color(0xFF212328)
                                        : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    // Primary CTA: jump straight into today's recommended Juz
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEFC87B),
                        foregroundColor: const Color(0xFF212328),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ReaderScreen(initialPage: targetPage),
                        ),
                      ),
                      icon: const Icon(Icons.menu_book_rounded, size: 19),
                      label: Text(
                        doneJuz >= 30
                            ? 'فتح المصحف (ص ${settings.lastPage})'
                            : 'ابدأ وردك الآن • صفحة $targetPage',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Section header for 30 Juz interactive grid
              Row(
                children: [
                  Text(
                    'أجزاء القرآن الكريم (30 جزءاً)',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: c.text,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'اضغط للإنهاء • مطوّلاً للقراءة',
                    style: TextStyle(fontSize: 11, color: c.muted),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 9,
                  crossAxisSpacing: 9,
                  childAspectRatio: 1.18,
                ),
                itemCount: 30,
                itemBuilder: (context, i) {
                  final startPage = _juzStartPages[i];
                  final isDone = settings.khatmaPages.contains(startPage);
                  final isCurrent = i == nextIdx;

                  return Material(
                    color: isDone
                        ? c.main
                        : (isCurrent ? c.soft : c.card),
                    borderRadius: BorderRadius.circular(16),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        HapticFeedback.lightImpact();
                        settings.toggleKhatmaPage(startPage);
                      },
                      onLongPress: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) =>
                              ReaderScreen(initialPage: startPage),
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDone
                                ? c.gold.withValues(alpha: 0.7)
                                : (isCurrent ? c.main : c.line),
                            width: isCurrent ? 1.5 : 0.9,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (isDone)
                                  const Padding(
                                    padding: EdgeInsetsDirectional.only(end: 3),
                                    child: Icon(
                                      Icons.verified_rounded,
                                      size: 13,
                                      color: Color(0xFFEFC87B),
                                    ),
                                  ),
                                Text(
                                  'جزء ${i + 1}',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: isDone
                                        ? Colors.white
                                        : (isCurrent ? c.main : c.text),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _juzNames[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.2,
                                color: isDone
                                    ? Colors.white.withValues(alpha: 0.82)
                                    : c.muted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'ص $startPage',
                              style: TextStyle(
                                fontSize: 9.8,
                                fontWeight: FontWeight.w700,
                                color: isDone
                                    ? const Color(0xFFEFC87B)
                                    : (isCurrent ? c.main : c.muted),
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _KhatmaRingPainter extends CustomPainter {
  final double progress;
  const _KhatmaRingPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 5;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5,
    );

    if (progress > 0) {
      final sweep = progress * math.pi * 2;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        Paint()
          ..shader = const LinearGradient(
            colors: [Color(0xFFC4C8D0), Color(0xFFEFC87B)],
          ).createShader(Rect.fromCircle(center: center, radius: radius))
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = 6.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _KhatmaRingPainter old) =>
      old.progress != progress;
}
