import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data/reciters.dart';
import '../theme/app_theme.dart';

class AudioScreen extends StatefulWidget {
  const AudioScreen({super.key});

  @override
  State<AudioScreen> createState() => _AudioScreenState();
}

class _AudioScreenState extends State<AudioScreen> {
  ReciterOption _reciter = kReciters.first;
  int _tab = 0; // 0 = surahs, 1 = radio

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final c = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('التلاوات والإذاعات')),
      body: ListenableBuilder(
        listenable: services.audio,
        builder: (context, _) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        ChoiceChip(
                          selected: _tab == 0,
                          showCheckmark: false,
                          selectedColor: c.main,
                          label: Text(
                            'السور الكاملة',
                            style: TextStyle(
                              color: _tab == 0 ? Colors.white : c.text,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onSelected: (_) => setState(() => _tab = 0),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          selected: _tab == 1,
                          showCheckmark: false,
                          selectedColor: c.main,
                          label: Text(
                            'إذاعات مباشرة',
                            style: TextStyle(
                              color: _tab == 1 ? Colors.white : c.text,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onSelected: (_) => setState(() => _tab = 1),
                        ),
                      ],
                    ),
                    if (_tab == 0) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: _reciter.id,
                        decoration:
                            const InputDecoration(labelText: 'اختر القارئ'),
                        items: kReciters
                            .map((r) => DropdownMenuItem(
                                  value: r.id,
                                  child: Text('${r.name} — ${r.subtitle}'),
                                ))
                            .toList(),
                        onChanged: (id) {
                          if (id == null) return;
                          setState(() {
                            _reciter = kReciters.firstWhere((r) => r.id == id);
                          });
                        },
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: _tab == 1
                    ? ListView.separated(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          28 + MediaQuery.viewPaddingOf(context).bottom,
                        ),
                        itemCount: kRadios.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final r = kRadios[i];
                          final playingThis =
                              services.audio.currentId == 'radio:${r.id}' &&
                                  services.audio.isPlaying;
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: playingThis ? c.main : c.soft,
                                foregroundColor:
                                    playingThis ? Colors.white : c.main,
                                child: Icon(playingThis
                                    ? Icons.pause_rounded
                                    : Icons.radio_rounded),
                              ),
                              title: Text(r.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              subtitle: Text(playingThis
                                  ? 'قيد البث المباشر'
                                  : 'بث مباشر على مدار الساعة'),
                              onTap: () {
                                if (playingThis) {
                                  services.audio.stop();
                                } else {
                                  services.audio.playStream(
                                    id: 'radio:${r.id}',
                                    title: r.name,
                                    subtitle: 'بث مباشر',
                                    url: r.url,
                                  );
                                }
                              },
                            ),
                          );
                        },
                      )
                    : ListView.separated(
                        padding: EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          28 + MediaQuery.viewPaddingOf(context).bottom,
                        ),
                        itemCount: services.repo.surahs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, i) {
                          final s = services.repo.surahs[i];
                          final id = 'surah:${_reciter.id}:${s.id}';
                          final playingThis = services.audio.currentId == id &&
                              services.audio.isPlaying;
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: playingThis ? c.main : c.soft,
                                foregroundColor:
                                    playingThis ? Colors.white : c.main,
                                child: Icon(playingThis
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded),
                              ),
                              title: Text('سورة ${s.name}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              subtitle: Text(_reciter.name),
                              onTap: () {
                                if (playingThis) {
                                  services.audio.togglePlayPause();
                                } else {
                                  services.audio.playStream(
                                    id: id,
                                    title: 'سورة ${s.name}',
                                    subtitle: _reciter.name,
                                    url: _reciter.surahUrl(s.id),
                                  );
                                }
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
