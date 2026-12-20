import 'package:flutter/material.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';
import 'reader_screen.dart';

class KhatmaScreen extends StatelessWidget {
  const KhatmaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppServices.of(context).settings;
    final c = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('خطة الختمة')),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          final done = settings.khatmaPages.length;
          final pct = (done / 604.0).clamp(0.0, 1.0);
          final dailyPages = (604 / settings.khatmaDays).ceil();

          return ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              24 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'التقدم: $done / 604 صفحة (${(pct * 100).toStringAsFixed(1)}%)',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: c.text,
                        ),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 10,
                          backgroundColor: c.soft,
                          valueColor: AlwaysStoppedAnimation(c.main),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'الورد اليومي المقترح: $dailyPages صفحة / يوم',
                        style: TextStyle(color: c.muted, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        children: [10, 15, 30, 60].map((d) {
                          final active = settings.khatmaDays == d;
                          return ChoiceChip(
                            selected: active,
                            showCheckmark: false,
                            selectedColor: c.main,
                            label: Text(
                              '$d يوماً',
                              style: TextStyle(
                                color: active ? Colors.white : c.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onSelected: (_) => settings.setKhatmaDays(d),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          ElevatedButton.icon(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) =>
                                    ReaderScreen(initialPage: settings.lastPage),
                              ),
                            ),
                            icon: const Icon(Icons.menu_book_rounded, size: 18),
                            label: const Text('فتح المصحف'),
                          ),
                          const SizedBox(width: 8),
                          OutlinedButton(
                            onPressed: settings.resetKhatma,
                            child: const Text('إعادة ضبط'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'الأجزاء (اضغط لتحديد الإنجاز)',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: c.text,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: List.generate(30, (i) {
                          final juzPageStart = i * 20 + 1;
                          final isDone =
                              settings.khatmaPages.contains(juzPageStart);
                          return FilterChip(
                            selected: isDone,
                            selectedColor: c.main,
                            checkmarkColor: Colors.white,
                            label: Text(
                              'جزء ${i + 1}',
                              style: TextStyle(
                                color: isDone ? Colors.white : c.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onSelected: (_) =>
                                settings.toggleKhatmaPage(juzPageStart),
                          );
                        }),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
