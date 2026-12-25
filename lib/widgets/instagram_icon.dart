import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../app_info.dart';

/// Authentic rounded-square Instagram glyph painted with its signature gradient.
class InstagramGlyph extends StatelessWidget {
  final double size;
  const InstagramGlyph({super.key, this.size = 24});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _InstagramGlyphPainter(),
    );
  }
}

class _InstagramGlyphPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(s * 0.27));

    // Signature Instagram gradient backdrop
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [
          Color(0xFFFEDA75),
          Color(0xFFFA7E1E),
          Color(0xFFD62976),
          Color(0xFF962FBF),
          Color(0xFF4F5BD5),
        ],
        stops: [0.0, 0.25, 0.55, 0.78, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, bgPaint);

    // Inner camera outline
    final strokeW = s * 0.082;
    final strokePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW;

    final inset = s * 0.19;
    final innerRect = Rect.fromLTRB(inset, inset, s - inset, s - inset);
    canvas.drawRRect(
      RRect.fromRectAndRadius(innerRect, Radius.circular(s * 0.17)),
      strokePaint,
    );

    // Center lens ring
    canvas.drawCircle(Offset(s / 2, s / 2), s * 0.155, strokePaint);

    // Top-right flash dot
    canvas.drawCircle(
      Offset(s * 0.675, s * 0.325),
      s * 0.044,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Opens the developer's Instagram profile directly in the Instagram app or browser.
Future<void> openDeveloperInstagram(BuildContext context) async {
  final uri = Uri.parse(AppInfo.developerInstagramUrl);
  try {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      await launchUrl(uri, mode: LaunchMode.platformDefault);
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر فتح رابط إنستغرام حالياً')),
      );
    }
  }
}

/// Shares the ready-to-send promotional message with direct APK download link.
Future<void> shareTaaaApp(BuildContext context) async {
  await Share.share(
    AppInfo.shareMessage,
    subject: 'تطبيق ${AppInfo.appName} | ${AppInfo.appNameEn} — تحميل مباشر',
  );
}

/// Compact pill button showing the authentic Instagram icon + handle.
class InstagramProfileButton extends StatelessWidget {
  final bool onDarkSurface;
  final bool compact;

  const InstagramProfileButton({
    super.key,
    this.onDarkSurface = true,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = onDarkSurface
        ? Colors.white.withValues(alpha: 0.16)
        : Colors.black.withValues(alpha: 0.05);
    final border = onDarkSurface
        ? Colors.white.withValues(alpha: 0.28)
        : Colors.black.withValues(alpha: 0.10);
    final fg = onDarkSurface ? Colors.white : const Color(0xFF0A1631);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => openDeveloperInstagram(context),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 11,
            vertical: compact ? 5 : 6,
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              InstagramGlyph(size: compact ? 20 : 22),
              if (!compact) ...[
                const SizedBox(width: 7),
                Text(
                  AppInfo.developerInstagramHandle,
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: fg,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
