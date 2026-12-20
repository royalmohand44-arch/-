import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';

class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  final List<String> _phrases = [
    'سبحان الله',
    'الحمد لله',
    'لا إله إلا الله',
    'الله أكبر',
    'أستغفر الله العظيم',
    'لا حول ولا قوة إلا بالله',
  ];
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final settings = AppServices.of(context).settings;
    final c = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('السبحة الإلكترونية')),
      body: ListenableBuilder(
        listenable: settings,
        builder: (context, _) {
          final count = settings.tasbihCount;
          final target = settings.tasbihTarget;
          final progress = target > 0 ? (count % target) / target : 0.0;

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(_phrases.length, (i) {
                      final active = _selected == i;
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(end: 8),
                        child: ChoiceChip(
                          selected: active,
                          showCheckmark: false,
                          selectedColor: c.main,
                          label: Text(
                            _phrases[i],
                            style: TextStyle(
                              color: active ? Colors.white : c.text,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onSelected: (_) => setState(() => _selected = i),
                        ),
                      );
                    }),
                  ),
                ),
                const Spacer(),
                Text(
                  _phrases[_selected],
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: c.main,
                  ),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    settings.setTasbih(count + 1);
                  },
                  child: SizedBox(
                    width: 220,
                    height: 220,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox(
                          width: 220,
                          height: 220,
                          child: CircularProgressIndicator(
                            value: progress == 0 && count > 0 ? 1.0 : progress,
                            strokeWidth: 10,
                            backgroundColor: c.soft,
                            valueColor: AlwaysStoppedAnimation(c.main),
                          ),
                        ),
                        Container(
                          width: 186,
                          height: 186,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: c.card,
                            border: Border.all(color: c.line),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$count',
                                style: TextStyle(
                                  fontSize: 52,
                                  fontWeight: FontWeight.w800,
                                  color: c.text,
                                ),
                              ),
                              Text(
                                'الهدف: $target',
                                style: TextStyle(fontSize: 13, color: c.muted),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ...[33, 99, 100].map(
                      (t) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          selected: target == t,
                          showCheckmark: false,
                          selectedColor: c.main,
                          label: Text(
                            '$t',
                            style: TextStyle(
                              color: target == t ? Colors.white : c.text,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onSelected: (_) => settings.setTasbihTarget(t),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => settings.setTasbih(0),
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('تصفير'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }
}
