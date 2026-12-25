import 'package:flutter/material.dart';
import '../app_state.dart';
import '../data/reciters.dart';
import '../theme/app_theme.dart';
import '../widgets/photo_card.dart';
import '../widgets/ambient_soft_backdrop.dart';

class AudioScreen extends StatefulWidget {
  const AudioScreen({super.key});

  @override
  State<AudioScreen> createState() => _AudioScreenState();
}

class _AudioScreenState extends State<AudioScreen> {
  ReciterOption _reciter = kReciters.first;
  int _tab = 0; // 0 = all surahs, 1 = downloaded offline, 2 = radios

  void _showSleepTimerSheet() {
    final audio = AppServices.of(context).audio;
    final c = context.appColors;

    showModalBottomSheet(
      context: context,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'مؤقت النوم التلقائي',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: c.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'سيتم إيقاف التلاوة تلقائياً بعد المدة المختارة.',
                style: TextStyle(fontSize: 12.5, color: c.muted),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [15, 30, 45, 60].map((m) {
                  return FilledButton.tonalIcon(
                    onPressed: () {
                      audio.setSleepTimer(m);
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                            content: Text('سيُوقف الصوت تلقائياً بعد $m دقيقة')),
                      );
                    },
                    icon: const Icon(Icons.bedtime_rounded, size: 16),
                    label: Text('$m دقيقة'),
                  );
                }).toList(),
              ),
              if (audio.sleepEndsAt != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () {
                    audio.cancelSleepTimer();
                    Navigator.pop(ctx);
                  },
                  icon: const Icon(Icons.timer_off_rounded, size: 16),
                  label: const Text('إلغاء المؤقت'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = AppServices.of(context);
    final audio = services.audio;
    final c = context.appColors;

    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final sleepLeft = audio.sleepRemaining;
        final downloadedList = services.repo.surahs
            .where((s) => audio.isSurahDownloaded(_reciter.id, s.id))
            .toList();
        final listToShow = _tab == 1 ? downloadedList : services.repo.surahs;

        return AmbientSoftBackdrop(
          child: Scaffold(
            backgroundColor: Colors.transparent,
          appBar: AppBar(
            title: const Text('التلاوات والإذاعات'),
            actions: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: FilledButton.tonalIcon(
                  onPressed: _showSleepTimerSheet,
                  icon: Icon(
                    sleepLeft != null
                        ? Icons.bedtime_rounded
                        : Icons.bedtime_outlined,
                    size: 16,
                  ),
                  label: Text(
                    sleepLeft != null
                        ? '${sleepLeft.inMinutes + 1} د'
                        : 'مؤقت',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                child: Column(
                  children: [
                    TaaaPhotoBackdrop(
                      assetPath: TaaaPhotos.audioRecitation,
                      fallbackIcon: Icons.headphones_rounded,
                      alignment: const Alignment(0.0, -0.2),
                      borderRadius: 18,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      scrimColors: [
                        const Color(0xFF0A1631).withValues(alpha: 0.48),
                        const Color(0xFF0A1631).withValues(alpha: 0.88),
                      ],
                      child: Row(
                        children: [
                          const Icon(Icons.headphones_rounded,
                              color: Color(0xFFD8E2F0), size: 22),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'التلاوات العطرة والإذاعات المباشرة',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'استمع مباشرة أو حمّل السور للعمل بدون إنترنت',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color:
                                        Colors.white.withValues(alpha: 0.80),
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            selected: _tab == 0,
                            showCheckmark: false,
                            selectedColor: c.main,
                            label: Text(
                              'السور (بث وتنزيل)',
                              style: TextStyle(
                                color: _tab == 0
                                    ? (c.isDark ? c.bg : Colors.white)
                                    : c.text,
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
                              'المحمّلة (${downloadedList.length})',
                              style: TextStyle(
                                color: _tab == 1
                                    ? (c.isDark ? c.bg : Colors.white)
                                    : c.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onSelected: (_) => setState(() => _tab = 1),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            selected: _tab == 2,
                            showCheckmark: false,
                            selectedColor: c.main,
                            label: Text(
                              'الإذاعات المباشرة',
                              style: TextStyle(
                                color: _tab == 2
                                    ? (c.isDark ? c.bg : Colors.white)
                                    : c.text,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onSelected: (_) => setState(() => _tab = 2),
                          ),
                        ],
                      ),
                    ),
                    if (_tab != 2) ...[
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: _reciter.id,
                        decoration:
                            const InputDecoration(labelText: 'القارئ'),
                        items: kReciters
                            .map((r) => DropdownMenuItem(
                                  value: r.id,
                                  child: Text(r.name),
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
                child: _tab == 2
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
                              audio.currentId == 'radio:${r.id}' &&
                                  audio.isPlaying;
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: playingThis ? c.main : c.soft,
                                foregroundColor: playingThis
                                    ? (c.isDark ? c.bg : Colors.white)
                                    : c.main,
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
                                  audio.stop();
                                } else {
                                  audio.playStream(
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
                    : listToShow.isEmpty
                        ? Center(
                            child: Text(
                              'لم تقم بتنزيل أي سورة لهذا القارئ بعد.\nاضغط زر التنزيل بجانب السورة للاستماع بدون إنترنت.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: c.muted, height: 1.7),
                            ),
                          )
                        : ListView.separated(
                            padding: EdgeInsets.fromLTRB(
                              16,
                              0,
                              16,
                              28 + MediaQuery.viewPaddingOf(context).bottom,
                            ),
                            itemCount: listToShow.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (context, i) {
                              final s = listToShow[i];
                              final id = 'surah:${_reciter.id}:${s.id}';
                              final key = audio.surahKey(_reciter.id, s.id);
                              final downloaded =
                                  audio.isSurahDownloaded(_reciter.id, s.id);
                              final pct = audio.surahDownloadProgress[key];
                              final playingThis =
                                  audio.currentId == id && audio.isPlaying;
                              final url = _reciter.surahUrl(s.id);

                              return Card(
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        playingThis ? c.main : c.soft,
                                    foregroundColor: playingThis
                                        ? (c.isDark ? c.bg : Colors.white)
                                        : c.main,
                                    child: Icon(playingThis
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded),
                                  ),
                                  title: Row(
                                    children: [
                                      Text('سورة ${s.name}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700)),
                                      if (downloaded) ...[
                                        const SizedBox(width: 6),
                                        Icon(Icons.offline_pin_rounded,
                                            size: 16, color: c.gold),
                                      ],
                                    ],
                                  ),
                                  subtitle: Text(
                                    downloaded
                                        ? '${_reciter.name} • جاهزة بدون إنترنت'
                                        : '${_reciter.name} • ${s.totalVerses} آية',
                                  ),
                                  trailing: pct != null
                                      ? SizedBox(
                                          width: 44,
                                          child: Text(
                                            '$pct%',
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w800,
                                              color: c.main,
                                              fontSize: 12,
                                            ),
                                          ),
                                        )
                                      : downloaded
                                          ? IconButton(
                                              tooltip: 'حذف الملف المحمّل',
                                              onPressed: () =>
                                                  audio.deleteSurah(
                                                reciterId: _reciter.id,
                                                surahId: s.id,
                                              ),
                                              icon: Icon(
                                                Icons.delete_outline_rounded,
                                                color: c.muted,
                                                size: 20,
                                              ),
                                            )
                                          : IconButton(
                                              tooltip: 'تنزيل للاستماع بدون نت',
                                              onPressed: () async {
                                                final ok =
                                                    await audio.downloadSurah(
                                                  reciterId: _reciter.id,
                                                  surahId: s.id,
                                                  url: url,
                                                );
                                                if (!ok && context.mounted) {
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                          'تعذر تحميل السورة — تحقق من الاتصال بالإنترنت'),
                                                    ),
                                                  );
                                                }
                                              },
                                              icon: Icon(
                                                Icons.download_rounded,
                                                color: c.main,
                                              ),
                                            ),
                                  onTap: () {
                                    if (playingThis) {
                                      audio.togglePlayPause();
                                    } else {
                                      audio.playSurah(
                                        reciterId: _reciter.id,
                                        surahId: s.id,
                                        title: 'سورة ${s.name}',
                                        subtitle: _reciter.name,
                                        url: url,
                                      );
                                    }
                                  },
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
        );
      },
    );
  }
}
