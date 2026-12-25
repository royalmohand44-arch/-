import 'package:flutter/material.dart';
import '../app_state.dart';
import '../theme/app_theme.dart';

class MiniAudioBar extends StatelessWidget {
  const MiniAudioBar({super.key});

  @override
  Widget build(BuildContext context) {
    final audio = AppServices.of(context).audio;
    final c = context.appColors;

    return ListenableBuilder(
      listenable: audio,
      builder: (context, _) {
        final visible = audio.currentTitle != null;
        if (!visible) return const SizedBox.shrink();
        final totalMs = audio.duration.inMilliseconds;
        final progress = totalMs > 0
            ? (audio.position.inMilliseconds / totalMs).clamp(0.0, 1.0)
            : 0.0;

        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Container(
              decoration: BoxDecoration(
                color: c.isDark
                    ? const Color(0xF0252830)
                    : const Color(0xF8FFFFFF),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: c.main.withValues(alpha: 0.30),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Row(
                      children: [
                        IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: c.main,
                            foregroundColor: c.isDark ? c.bg : Colors.white,
                            minimumSize: const Size(38, 38),
                          ),
                                    onPressed: audio.isLoading
                                        ? null
                                        : audio.togglePlayPause,
                                    icon: audio.isLoading
                                        ? SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: c.isDark
                                                  ? c.bg
                                                  : Colors.white,
                                            ),
                                          )
                                        : AnimatedSwitcher(
                                            duration: const Duration(
                                                milliseconds: 180),
                                            child: Icon(
                                              audio.isPlaying
                                                  ? Icons.pause_rounded
                                                  : Icons.play_arrow_rounded,
                                              key: ValueKey(audio.isPlaying),
                                              size: 20,
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          audio.currentTitle ?? '',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: c.text,
                                          ),
                                        ),
                                        if (audio.currentSubtitle != null)
                                          Text(
                                            audio.sleepRemaining != null
                                                ? '${audio.currentSubtitle!} • نوم بعد ${audio.sleepRemaining!.inMinutes + 1}د'
                                                : audio.currentSubtitle!,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                                fontSize: 11, color: c.muted),
                                          ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: audio.stop,
                                    icon: Icon(Icons.close_rounded,
                                        color: c.muted, size: 20),
                                  ),
                                ],
                              ),
                            ),
                            if (totalMs > 0)
                              LinearProgressIndicator(
                                value: progress,
                                minHeight: 2.5,
                                backgroundColor: c.soft,
                                valueColor: AlwaysStoppedAnimation(c.main),
                              ),
                          ],
                        ),
                      ),
                    ),
        );
      },
    );
  }
}
