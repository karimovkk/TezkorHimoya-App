import SwiftUI
import WidgetKit

// Bosh ekran va ekran qulfi vidjetlarining ko'rinishlari (faqat chizish).
// Vidjet konfiguratsiyasi, fon va havolalar — `HomeWidgets.swift`
// (kengaytma); ilova (Runner) DEBUG'da shu ko'rinishlarni rasmga oladi
// (`WidgetPreviews`).
//
// `vivid` — to'liq rangli rejim (`widgetRenderingMode == .fullColor`).
// "Tusli" va "shaffof" rejimlarda (iOS 18+, 26+) tizim hamma narsani bir-ikki
// rangga bo'yaydi: oq plitka ustidagi ko'k yozuv plitka bilan qo'shilib
// ketmasin — u ham boshqalaridek shaffof plitka bo'ladi.

// MARK: - Kichik: Shoshilinch yordam

/// Kichik vidjet: butun vidjet — bitta tugma (SOS). Tepada logo va "24/7",
/// o'rtada SOS belgisi, pastda nomi va izohi.
@available(iOS 16.2, *)
struct SosSmallContent: View {
  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(alignment: .center, spacing: 6) {
        WidgetLogo(height: 16)
        Spacer(minLength: 4)
        WidgetBadge247()
      }
      Spacer(minLength: 2)
      WidgetGlyphImage(glyph: .sos)
        .frame(width: 52, height: 38, alignment: .leading)
        .widgetAccentable()
      Spacer(minLength: 2)
      WidgetText("Emergency help")
        .font(.system(size: 15, weight: .bold))
        .lineLimit(2)
        .minimumScaleFactor(0.8)
        .fixedSize(horizontal: false, vertical: true)
      WidgetText("Duty lawyer on call")
        .font(.system(size: 11, weight: .medium))
        .foregroundStyle(WidgetPalette.soft)
        .lineLimit(1)
        .minimumScaleFactor(0.85)
        .padding(.top, 2)
    }
    .foregroundStyle(.white)
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    .accessibilityElement(children: .combine)
  }
}

// MARK: - O'rta: Tezkor amallar

/// O'rta vidjet: sarlavha (logo, "Tezkor Himoya", "24/7") va uchta tugma —
/// AI'ga savol, Shoshilinch yordam (ajratilgan, oq plitka), Tezkor advokat.
@available(iOS 16.2, *)
struct ActionsMediumContent: View {
  var vivid = true

  var body: some View {
    VStack(alignment: .leading, spacing: 10) {
      HStack(alignment: .center, spacing: 6) {
        WidgetLogo(height: 16)
        Text(verbatim: "Tezkor Himoya")
          .font(.system(size: 13, weight: .semibold))
          .lineLimit(1)
        Spacer(minLength: 4)
        WidgetBadge247()
      }
      .accessibilityHidden(true)
      HStack(spacing: 8) {
        WidgetActionTile(key: .ai, glyph: .ai, title: "Ask AI", strong: false, vivid: vivid)
        WidgetActionTile(key: .sos, glyph: .sos, title: "Emergency help", strong: true, vivid: vivid)
        WidgetActionTile(key: .urgent, glyph: .urgent, title: "Duty lawyer", strong: false, vivid: vivid)
      }
    }
    .foregroundStyle(.white)
  }
}

/// Bitta tugma: tepada belgi, ostida nomi (ikki qatorga joy — belgilar bir
/// chiziqda turadi).
@available(iOS 16.2, *)
struct WidgetActionTile: View {
  let key: TezkorOpenLink.Key
  let glyph: WidgetGlyph
  let title: LocalizedStringKey
  let strong: Bool
  let vivid: Bool

  var body: some View {
    let solid = strong && vivid
    Link(destination: TezkorOpenLink.url(key)) {
      VStack(spacing: 6) {
        WidgetGlyphImage(glyph: glyph)
          .frame(width: 38, height: 30)
          .widgetAccentable()
        WidgetText(title)
          .font(.system(size: 12, weight: .semibold))
          .multilineTextAlignment(.center)
          .lineLimit(2, reservesSpace: true)
          .minimumScaleFactor(0.75)
      }
      .foregroundStyle(solid ? WidgetPalette.brand : Color.white)
      .padding(.horizontal, 6)
      .padding(.vertical, 8)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(tile(solid: solid))
    }
  }

  @ViewBuilder
  private func tile(solid: Bool) -> some View {
    let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
    if solid {
      shape.fill(Color.white)
    } else {
      shape
        .fill(WidgetPalette.tile)
        .overlay(shape.strokeBorder(WidgetPalette.tileStroke, lineWidth: 1))
    }
  }
}

// MARK: - Ekran qulfi

/// Doira: SOS belgisi va "SOS". Fon (`AccessoryWidgetBackground`) — chaqiruvchida.
@available(iOS 16.2, *)
struct SosCircularContent: View {
  @Environment(\.widgetStrings) private var strings

  var body: some View {
    VStack(spacing: 1) {
      WidgetGlyphImage(glyph: .sos)
        .frame(width: 30, height: 22)
        .widgetAccentable()
      Text(verbatim: "SOS")
        .font(.system(size: 11, weight: .bold, design: .rounded))
        .lineLimit(1)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text("Emergency help", bundle: strings))
  }
}

/// Bir qator (soat ustida): belgi va "Shoshilinch yordam".
@available(iOS 16.2, *)
struct SosInlineContent: View {
  var body: some View {
    Label {
      WidgetText("Emergency help")
    } icon: {
      Image(systemName: "sos")
    }
  }
}

/// Doira: AI belgisi va "AI".
@available(iOS 16.2, *)
struct AiCircularContent: View {
  var body: some View {
    VStack(spacing: 2) {
      WidgetGlyphImage(glyph: .ai)
        .frame(width: 22, height: 22)
        .widgetAccentable()
      Text(verbatim: "AI")
        .font(.system(size: 12, weight: .bold, design: .rounded))
        .lineLimit(1)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(verbatim: "TH AI"))
  }
}

/// To'rtburchak: AI belgisi, "TH AI" va "Savol bering".
@available(iOS 16.2, *)
struct AiRectangularContent: View {
  var body: some View {
    HStack(alignment: .center, spacing: 8) {
      WidgetGlyphImage(glyph: .ai)
        .frame(width: 26, height: 26)
        .widgetAccentable()
      VStack(alignment: .leading, spacing: 0) {
        Text(verbatim: "TH AI")
          .font(.headline)
          .lineLimit(1)
          .widgetAccentable()
        WidgetText("Ask a question")
          .font(.caption)
          .lineLimit(2)
          .minimumScaleFactor(0.85)
      }
      Spacer(minLength: 0)
    }
    .accessibilityElement(children: .combine)
  }
}
