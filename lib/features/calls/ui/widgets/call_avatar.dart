import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/core/theme/app_colors.dart';
import 'package:tezkor_himoya_app/core/theme/app_icons.dart';
import 'package:tezkor_himoya_app/core/theme/app_text.dart';
import 'package:tezkor_himoya_app/core/utils/links.dart';
import 'package:tezkor_himoya_app/core/utils/person_name.dart';
import 'package:tezkor_himoya_app/features/calls/ui/widgets/ring_pulse.dart';

/// Qo'ng'iroqdagi katta avatar (tasdiqlangan prototip `call_v1`): rasm bo'lsa
/// — rasm (`data:image/…` yoki https; ochilmasa — bosh harflar), bo'lmasa bosh
/// harflar ko'k gradient doirada (ism ham bo'lmasa — odam belgisi).
///
/// [rings] — atrofidagi halqalar ([RingPulse]); ular uchun joy doim
/// ajratiladi ([reserve]) — holat almashganda ism sakramaydi. [dim] —
/// qo'ng'iroq tugagan (kulrang, soyasiz).
class CallAvatar extends StatefulWidget {
  const CallAvatar({
    super.key,
    required this.name,
    this.photoUrl = '',
    this.size = 120,
    this.rings = RingStyle.none,
    this.dim = false,
    this.reserve = true,
  });

  final String name;
  final String photoUrl;
  final double size;
  final RingStyle rings;
  final bool dim;

  /// Halqalar uchun joy (katta ekranlar — ha; kapsulalar — yo'q).
  final bool reserve;

  /// Halqalar joyi: avatar diametriga nisbatan.
  static const ringBox = 1.56;

  @override
  State<CallAvatar> createState() => _CallAvatarState();
}

class _CallAvatarState extends State<CallAvatar> {
  late ImageProvider? _photo = _resolve(widget.photoUrl);

  @override
  void didUpdateWidget(CallAvatar old) {
    super.didUpdateWidget(old);
    if (old.photoUrl != widget.photoUrl) _photo = _resolve(widget.photoUrl);
  }

  /// Rasm bir marta o'qiladi (har chizishda base64 qayta ochilmasin).
  static ImageProvider? _resolve(String url) {
    final u = url.trim();
    if (u.isEmpty) return null;
    final lower = u.toLowerCase();
    if (lower.startsWith('data:image/') && !lower.startsWith('data:image/svg')) {
      try {
        return MemoryImage(UriData.parse(u).contentAsBytes());
      } catch (_) {
        return null;
      }
    }
    return Links.isHttps(u) ? NetworkImage(u) : null;
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    final dim = widget.dim;
    final letters = initials(widget.name.trim());
    final fg = AppColors.callOnDark.withValues(alpha: dim ? 0.82 : 1);
    final initialsFace = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dim ? AppColors.callAvatarDim : AppColors.callAvatar,
        ),
      ),
      child: letters.isEmpty
          ? Icon(AppIcons.personFill, size: size * 0.42, color: fg)
          : Text(
              letters,
              maxLines: 1,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontFamily: AppText.display,
                fontSize: size * 0.36,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.02 * size,
                color: fg,
              ),
            ),
    );
    final photo = _photo;
    Widget face = photo == null
        ? initialsFace
        : ClipOval(
            child: Image(
              image: photo,
              width: size,
              height: size,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              color: dim ? AppColors.callShade.withValues(alpha: 0.35) : null,
              colorBlendMode: dim ? BlendMode.darken : null,
              errorBuilder: (_, _, _) => initialsFace,
            ),
          );
    if (!dim && size >= 60) {
      face = DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppColors.dark.primary.withValues(alpha: 0.42),
              blurRadius: 36,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: face,
      );
    }
    face = ExcludeSemantics(child: face);
    if (!widget.reserve) return SizedBox.square(dimension: size, child: face);
    return RingPulse(style: widget.rings, avatar: size, box: size * CallAvatar.ringBox, child: face);
  }
}

/// Katta ism (iPhone'dagidek yirik, yengil): ikki qatorga sig'guncha
/// kichrayadi ([size] → [min]); so'z o'rtasidan bo'linmaydi va "…" bilan
/// kesilmaydi (juda uzun bo'lsa — uchinchi qator). Matn kattaligi bilan
/// ko'pi bilan ×1,3 o'sadi (ism allaqachon yirik — tugmalar joyidan chiqmasin).
class CallName extends StatelessWidget {
  const CallName(this.name, {super.key, this.size = 34, this.min = 24});

  final String name;
  final double size;
  final double min;

  static TextStyle style(double size) => TextStyle(
    fontFamily: AppText.display,
    fontSize: size,
    height: 1.14,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.02 * size,
    color: AppColors.callOnDark,
  );

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    return LayoutBuilder(
      builder: (context, box) {
        final dir = Directionality.of(context);
        bool fits(double s) {
          final st = style(s);
          for (final word in name.split(' ')) {
            if (word.isEmpty) continue;
            final w = TextPainter(
              text: TextSpan(text: word, style: st),
              textDirection: dir,
              textScaler: scaler,
              maxLines: 1,
            )..layout();
            final wide = w.width > box.maxWidth;
            w.dispose();
            if (wide) return false;
          }
          final all = TextPainter(
            text: TextSpan(text: name, style: st),
            textDirection: dir,
            textScaler: scaler,
            maxLines: 2,
            textAlign: TextAlign.center,
          )..layout(maxWidth: box.maxWidth);
          final ok = !all.didExceedMaxLines;
          all.dispose();
          return ok;
        }

        var s = size;
        while (s > min && !fits(s)) {
          s -= 1;
        }
        return Text(name, textAlign: TextAlign.center, textScaler: scaler, style: style(s));
      },
    );
  }
}

/// "[TH] Tezkor Himoya · audio qo'ng'iroq": kichik logo va qo'ng'iroq turi
/// (iPhone'dagi "WhatsApp Audio" kabi). Logo matnning birinchi qatori
/// yonida; matn alohida `Text` (ikki qatorga o'tishi mumkin).
class CallKindLine extends StatelessWidget {
  const CallKindLine({super.key, required this.text, this.style, this.align = TextAlign.center});

  final String text;
  final TextStyle? style;
  final TextAlign align;

  /// Katta ekrandagi uslub.
  static TextStyle defaultStyle({double size = 16, double alpha = 0.78}) => TextStyle(
    fontFamily: AppText.body,
    fontSize: size,
    height: 1.3,
    letterSpacing: -0.2,
    color: AppColors.callOnDark.withValues(alpha: alpha),
  );

  @override
  Widget build(BuildContext context) {
    final s = style ?? defaultStyle();
    final scaler = MediaQuery.textScalerOf(context);
    final font = scaler.scale(s.fontSize ?? 16);
    final logo = font * 1.1;
    final line = font * (s.height ?? 1.3);
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.only(top: (line - logo) / 2, end: 7),
          child: ExcludeSemantics(
            child: Image.asset('assets/images/logo/mark_dark.png', height: logo, width: logo * 460 / 512),
          ),
        ),
        // Qator eni — eng uzun qatorcha: ikki qatorga o'tsa ham logo matn yonida.
        Flexible(
          child: Text(text, textAlign: align, textWidthBasis: TextWidthBasis.longestLine, style: s),
        ),
      ],
    );
  }
}

/// Qo'ng'iroq foni (prototip): to'q ko'k → qora gradient va avatar ortida
/// yumshoq ko'k nur ([glowAt] — avatar joyi). [dim] — qo'ng'iroq tugagan, nur
/// so'nadi.
class CallBackdrop extends StatelessWidget {
  const CallBackdrop({super.key, this.glowAt = const Alignment(0, -0.5), this.dim = false});

  final Alignment glowAt;
  final bool dim;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: AppColors.callBackground,
              stops: const [0, 0.55, 1],
            ),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: glowAt,
              radius: 0.95,
              colors: [
                AppColors.callGlow.withValues(alpha: dim ? 0.08 : 0.3),
                AppColors.callGlow.withValues(alpha: 0),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
