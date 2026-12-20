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
        if (audio.currentTitle == null) return const SizedBox.shrink();

        return Container(
          margin: const EdgeInsets.fromLTRB(14, 0, 14, 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: c.main.withValues(alpha: 0.35)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: c.main,
                  foregroundColor: c.isDark ? c.bg : Colors.white,
                  minimumSize: const Size(38, 38),
                ),
                onPressed: audio.isLoading ? null : audio.togglePlayPause,
                icon: audio.isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Icon(
                        audio.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                        size: 20,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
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
                        audio.currentSubtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 11, color: c.muted),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: audio.stop,
                icon: Icon(Icons.close_rounded, color: c.muted, size: 20),
              ),
            ],
          ),
        );
      },
    );
  }
}
