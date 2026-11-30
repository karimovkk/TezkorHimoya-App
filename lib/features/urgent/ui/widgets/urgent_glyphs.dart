import 'package:material_ui/material_ui.dart';

import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_kinds.dart';
import 'package:tezkor_himoya_app/features/urgent/data/models/urgent_request.dart';

/// Tezkor advokat belgilari — rasm (asset) yo'llari. Hammasi bir rangli,
/// shaffof fonli glif ("Xizmatlar" uslubi): ekranda tema ko'kiga bo'yaladi
/// ([UrgentGlyph]), kvadrat fon yo'q.
///
/// - xizmat turi → Xizmatlar tabidagi navbatchi advokat belgilari bilan bir
///   xil rasm ([kind]);
/// - aloqa kanali → glif ([channel]): video, chat, audio (telefon);
/// - ish kartasining 4 qadami ([steps]): so'rov, advokat (2-qadam — "Advokat",
///   Buyurtmalardagi hamyon emas), konsultatsiya kanali, natija.
abstract final class UrgentGlyphs {
  static const _services = 'assets/images/services';
  static const _glyphs = 'assets/images/glyphs';
  static const _statuses = 'assets/images/statuses';

  /// Advokat bilan videokonsultatsiya (va video guruhi).
  static const video = '$_services/duty_video.png';

  /// Shoshilinch videokonsultatsiya — umumiy "Tezkor navbatchi advokat" belgisi.
  static const express = '$_services/urgent.png';
  static const chat = '$_services/duty_chat.png';
  static const traffic = '$_services/duty_traffic.png';

  /// Ikkinchi fikr — yakka advokat (tarozi: guruhdan ajralib tursin).
  static const secondSingle = '$_glyphs/scales.png';

  /// Ikkinchi fikr — advokatlar guruhi (va ikkinchi fikr guruhi).
  static const secondGroup = '$_services/duty_second_opinion.png';

  static const channelVideo = '$_glyphs/video.png';
  static const channelChat = '$_glyphs/chat.png';
  static const channelAudio = '$_glyphs/smartphone.png';

  static const stepRequest = '$_statuses/request.png';
  static const stepLawyer = '$_glyphs/lawyer.png';
  static const stepDone = '$_statuses/done.png';

  /// Muddati o'tgan so'rov (kulrang soat): ro'yxat va "Jarayon tarixi" —
  /// sahifa boshidagi belgi bilan bir xil.
  static const expired = '$_glyphs/clock.png';

  /// Hamma rasm (testlar: hammasi mavjud).
  static const all = [
    video,
    express,
    chat,
    traffic,
    secondSingle,
    secondGroup,
    channelVideo,
    channelChat,
    channelAudio,
    stepRequest,
    stepLawyer,
    stepDone,
    expired,
  ];

  /// Xizmat turi yoki guruh kaliti → belgi. Eski va noma'lum tur — umumiy
  /// "Tezkor navbatchi advokat" belgisi.
  static String kind(String key) => switch (key) {
    UrgentKinds.video || UrgentKinds.videoGroupKey => video,
    UrgentKinds.express => express,
    UrgentKinds.chat => chat,
    UrgentKinds.traffic => traffic,
    UrgentKinds.secondSingle => secondSingle,
    UrgentKinds.secondGroup || UrgentKinds.secondOpinionGroupKey => secondGroup,
    _ => express,
  };

  /// Aloqa kanali (`video` | `chat` | `audio`) → glif; noma'lumi — video.
  static String channel(String channel) => switch (channel) {
    UrgentChannels.chat => channelChat,
    UrgentChannels.audio => channelAudio,
    _ => channelVideo,
  };

  /// So'rovdagi konsultatsiya kanali: qo'ng'iroq audio bo'lsa — `audio`
  /// (shoshilinch va YTH — nomida video bo'lsa ham audio qo'ng'iroq; qo'ng'iroq
  /// hali ochilmagan bo'lsa ham), chat konsultatsiyasi — `chat`, qolgani — `video`.
  static String channelOf(UrgentRequest r) {
    if (r.joinsAsAudio || r.channel == UrgentChannels.audio) return UrgentChannels.audio;
    if (r.immediateCall && r.callChannel.isEmpty) return UrgentChannels.audio;
    if (r.callChannel == UrgentChannels.video) return UrgentChannels.video;
    if (r.channel == UrgentChannels.chat || r.serviceKind == UrgentKinds.chat) return UrgentChannels.chat;
    return UrgentChannels.video;
  }

  /// Ish kartasi qadamlari ([channel] — konsultatsiya kanali): so'rov,
  /// advokat, konsultatsiya, natija (`CaseStepTrack.images`).
  static List<String> steps(String channel) => [stepRequest, stepLawyer, UrgentGlyphs.channel(channel), stepDone];

  /// So'rovning ish kartasi qadamlari ([channelOf] bo'yicha).
  static List<String> stepsOf(UrgentRequest r) => steps(channelOf(r));
}

/// Bir rangli glif (fonsiz): tema ko'kiga bo'yaladi ([color] — boshqa rang,
/// masalan nofaol — kulrang). Rasm o'z nisbatida [width] × [height] ichiga
/// sig'adi. Ekran o'quvchi o'qimaydi (yonidagi nom o'qiladi).
class UrgentGlyph extends StatelessWidget {
  const UrgentGlyph(this.asset, {super.key, this.width = 46, this.height = 37, this.color});

  /// [UrgentGlyphs] dagi yo'l.
  final String asset;
  final double width;
  final double height;
  final Color? color;

  @override
  Widget build(BuildContext context) => Image.asset(
    asset,
    width: width,
    height: height,
    fit: BoxFit.contain,
    color: color ?? Theme.of(context).colorScheme.primary,
    colorBlendMode: BlendMode.srcIn,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
  );
}
