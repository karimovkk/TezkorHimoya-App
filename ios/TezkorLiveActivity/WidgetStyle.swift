import SwiftUI
import WidgetKit

// Bosh ekran va ekran qulfi vidjetlari uslubi (2026-11-20): brend ko'ki
// gradienti, oq logo va oq belgilar. Gradient ilovadagi
// `AppColors.menuGradient` bilan bir xil (yon menyu, profil boshi):
// yorug' — #0055F0 → #003FB2, qorong'i — #224394 → #142757.
//
// Fayl ikki targetda: kengaytma (`TezkorLiveActivity` — vidjetlarning o'zi)
// va ilova (Runner — DEBUG'da vidjetlarni rasmga oluvchi `WidgetPreviews`).
// Vidjetlar ma'lumot ko'rsatmaydi (bepul Apple ID — App Group yo'q): faqat
// ilovaning kerakli sahifasini ochadi.

@available(iOS 16.2, *)
enum WidgetPalette {
  static let brand = LAColor.rgb(0x0055F0)
  static let brandDeep = LAColor.rgb(0x003FB2)
  static let night = LAColor.rgb(0x224394)
  static let nightDeep = LAColor.rgb(0x142757)

  /// Ko'k ustidagi ikkilamchi matn.
  static let soft = Color.white.opacity(0.75)

  /// Shaffof plitka, uning chizig'i va "24/7" kapsulasi.
  static let tile = Color.white.opacity(0.14)
  static let tileStroke = Color.white.opacity(0.18)
  static let chip = Color.white.opacity(0.18)

  /// Fon: chap yuqoridan o'ng pastga.
  static func gradient(_ scheme: ColorScheme) -> LinearGradient {
    LinearGradient(
      colors: scheme == .dark ? [night, nightDeep] : [brand, brandDeep],
      startPoint: .topLeading,
      endPoint: .bottomTrailing
    )
  }
}

/// Vidjet havolasi: `tezkorhimoya://open?to=<kalit>`. Ilova uni
/// `LaunchBridge` orqali qabul qiladi va Dart'dagi yagona darvozaga beradi
/// (sessiya, rol siyosati, roziliklar, ilova qulfi). Kalitlar — Dart'dagi
/// `LaunchKey` nomlari; havola faqat sahifani tanlaydi, hech narsa yubormaydi.
enum TezkorOpenLink {
  enum Key: String {
    case home, ai, sos, urgent
  }

  static func url(_ key: Key) -> URL {
    // Kalit faqat lotin harflaridan — havola doim to'g'ri.
    URL(string: "tezkorhimoya://open?to=\(key.rawValue)")!
  }
}

// MARK: - Matn va rasmlar to'plami

/// Kengaytmada — o'zi (`Bundle.main`). Ilovadagi DEBUG ko'rinishda —
/// kengaytma to'plami (belgilar) va uning `<til>.lproj` i (tarjimalar).
private struct WidgetAssetsKey: EnvironmentKey {
  static let defaultValue = Bundle.main
}

private struct WidgetStringsKey: EnvironmentKey {
  static let defaultValue = Bundle.main
}

extension EnvironmentValues {
  var widgetAssets: Bundle {
    get { self[WidgetAssetsKey.self] }
    set { self[WidgetAssetsKey.self] = newValue }
  }

  var widgetStrings: Bundle {
    get { self[WidgetStringsKey.self] }
    set { self[WidgetStringsKey.self] = newValue }
  }
}

/// Tarjima qilinadigan matn (`Localizable.xcstrings`, kalit — inglizcha).
@available(iOS 16.2, *)
struct WidgetText: View {
  private let key: LocalizedStringKey
  @Environment(\.widgetStrings) private var strings

  init(_ key: LocalizedStringKey) {
    self.key = key
  }

  var body: some View {
    Text(key, bundle: strings)
  }
}

// MARK: - Belgilar

/// Vidjet belgilari (`Assets.xcassets`, "template"): rangini `foregroundStyle`
/// beradi — vidjetda oq, "tusli" rejimda tizim rangi.
@available(iOS 16.2, *)
enum WidgetGlyph: String {
  case sos = "WidgetSos"
  case urgent = "WidgetUrgent"
  case ai = "WidgetAi"
}

@available(iOS 16.2, *)
struct WidgetGlyphImage: View {
  let glyph: WidgetGlyph
  @Environment(\.widgetAssets) private var assets

  var body: some View {
    Image(glyph.rawValue, bundle: assets)
      .renderingMode(.template)
      .resizable()
      .scaledToFit()
      .accessibilityHidden(true)
  }
}

/// Oq logo qalqoni (`LogoMark` — bo'laklari bir rangga bo'yaladi, oralari
/// fon rangida qoladi: "TH" ko'k fonda o'qiladi).
@available(iOS 16.2, *)
struct WidgetLogo: View {
  var height: CGFloat = 16
  @Environment(\.widgetAssets) private var assets

  var body: some View {
    Image("LogoMark", bundle: assets)
      .renderingMode(.template)
      .resizable()
      .scaledToFit()
      .frame(width: height * 460 / 512, height: height)
      .accessibilityHidden(true)
  }
}

/// "24/7" kapsulasi.
@available(iOS 16.2, *)
struct WidgetBadge247: View {
  var body: some View {
    Text(verbatim: "24/7")
      .font(.system(size: 10, weight: .bold, design: .rounded))
      .lineLimit(1)
      .fixedSize()
      .padding(.horizontal, 6)
      .padding(.vertical, 3)
      .background(Capsule().fill(WidgetPalette.chip))
  }
}

/// Vidjet foni: brend gradienti, kichik vidjetda burchakda xira logo qalqoni
/// (yon menyu va profil boshidagidek, oq 8 %).
@available(iOS 16.2, *)
struct WidgetBackdrop: View {
  let scheme: ColorScheme
  var watermark = false
  @Environment(\.widgetAssets) private var assets

  var body: some View {
    ZStack(alignment: .bottomTrailing) {
      WidgetPalette.gradient(scheme)
      if watermark {
        Image("LogoMark", bundle: assets)
          .renderingMode(.template)
          .resizable()
          .scaledToFit()
          .frame(width: 96, height: 107)
          .foregroundStyle(Color.white.opacity(0.08))
          .offset(x: 22, y: 20)
          .accessibilityHidden(true)
      }
    }
  }
}
