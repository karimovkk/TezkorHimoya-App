#if DEBUG
import SwiftUI
import UIKit
import WidgetKit

/// Dizayn tekshiruvi: bosh ekran va ekran qulfi vidjetlarini PNG qiladi.
///
/// Ko'rinishlar kengaytma bilan umumiy (`TezkorLiveActivity/HomeWidgetViews.swift`),
/// belgilar va tarjimalar — kengaytma to'plamidan
/// (`PlugIns/TezkorLiveActivity.appex`, `<til>.lproj`). Har til (uz, ru, en)
/// uchun bitta varaq: kichik va o'rta vidjet iPhone SE va Pro Max o'lchamida
/// (yorug', qorong'i, "tusli" — fon olib tashlangan, oq plitka shaffof), ekran
/// qulfi vidjetlari. Tizim chetlari (16 pt) va burchaklari taqlid qilinadi.
///
/// Chaqiruv: kanal `tezkor/launch` → `debugRenderWidgets`
/// (`integration_test/home_widgets_tour_test.dart`). Rasmlar ilovaning
/// `tmp/la_previews/` papkasiga yoziladi — `tool/design_tour.sh` `PULL:` bilan
/// oladi (papkadagi eski maketlar avval o'chiriladi).
enum WidgetPreviews {
  @MainActor
  static func render() -> [String] {
    guard #available(iOS 16.2, *) else { return [] }
    guard let url = Bundle.main.builtInPlugInsURL?.appendingPathComponent("TezkorLiveActivity.appex"),
          let appex = Bundle(url: url)
    else { return [] }
    let fm = FileManager.default
    let dir = fm.temporaryDirectory.appendingPathComponent("la_previews", isDirectory: true)
    try? fm.removeItem(at: dir)
    try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
    var out: [String] = []
    for lang in ["uz", "ru", "en"] {
      let strings = appex.path(forResource: lang, ofType: "lproj").flatMap { Bundle(path: $0) } ?? appex
      let sheet = WidgetPreviewSheet(lang: lang)
        .environment(\.widgetAssets, appex)
        .environment(\.widgetStrings, strings)
      let renderer = ImageRenderer(content: sheet)
      renderer.scale = 3
      guard let data = renderer.uiImage?.pngData() else { continue }
      let file = dir.appendingPathComponent("widgets_\(lang).png")
      if (try? data.write(to: file)) != nil { out.append(file.path) }
    }
    return out
  }
}

// MARK: - Varaq

@available(iOS 16.2, *)
private struct WidgetPreviewSheet: View {
  let lang: String

  private static let smallSE = CGSize(width: 148, height: 148)
  private static let smallMax = CGSize(width: 170, height: 170)
  private static let mediumSE = CGSize(width: 321, height: 148)
  private static let mediumMax = CGSize(width: 364, height: 170)

  var body: some View {
    VStack(alignment: .leading, spacing: 14) {
      Text(verbatim: "Tezkor Himoya — vidjetlar · \(lang)")
        .font(.system(size: 15, weight: .semibold))
        .foregroundStyle(Color(white: 0.25))
      panel(scheme: .light, wallpaper: [LAColor.rgb(0xE9EEF8), LAColor.rgb(0xD6DEEE)]) {
        row(scheme: .light, tinted: false)
      }
      panel(scheme: .dark, wallpaper: [LAColor.rgb(0x20232B), LAColor.rgb(0x0E0F13)]) {
        row(scheme: .dark, tinted: false)
      }
      panel(scheme: .dark, wallpaper: [LAColor.rgb(0x3A3F4B), LAColor.rgb(0x15171C)]) {
        row(scheme: .dark, tinted: true)
      }
      panel(scheme: .dark, wallpaper: [LAColor.rgb(0x2B3A67), LAColor.rgb(0x0B1020)]) {
        lockScreen
      }
    }
    .padding(20)
    .background(Color(white: 0.96))
  }

  private func row(scheme: ColorScheme, tinted: Bool) -> some View {
    HStack(alignment: .top, spacing: 16) {
      labeled(tinted ? "SE · tusli" : "SE · 148") {
        HomeFrame(size: Self.smallSE, scheme: scheme, tinted: tinted, watermark: true) { SosSmallContent() }
      }
      labeled(tinted ? "Pro Max · tusli" : "Pro Max · 170") {
        HomeFrame(size: Self.smallMax, scheme: scheme, tinted: tinted, watermark: true) { SosSmallContent() }
      }
      labeled("SE · 321×148") {
        HomeFrame(size: Self.mediumSE, scheme: scheme, tinted: tinted) { ActionsMediumContent(vivid: !tinted) }
      }
      labeled("Pro Max · 364×170") {
        HomeFrame(size: Self.mediumMax, scheme: scheme, tinted: tinted) { ActionsMediumContent(vivid: !tinted) }
      }
    }
  }

  private var lockScreen: some View {
    HStack(alignment: .center, spacing: 20) {
      labeled("SOS · 68") { LockFrame(size: CGSize(width: 68, height: 68), circle: true) { SosCircularContent() } }
      labeled("SOS · 76") { LockFrame(size: CGSize(width: 76, height: 76), circle: true) { SosCircularContent() } }
      labeled("AI · 76") { LockFrame(size: CGSize(width: 76, height: 76), circle: true) { AiCircularContent() } }
      labeled("AI · 160×72") { LockFrame(size: CGSize(width: 160, height: 72)) { AiRectangularContent() } }
      labeled("AI · 172×76") { LockFrame(size: CGSize(width: 172, height: 76)) { AiRectangularContent() } }
      labeled("SOS · qator") {
        LockFrame(size: CGSize(width: 240, height: 26)) {
          SosInlineContent().font(.system(size: 15, weight: .semibold))
        }
      }
    }
  }

  private func panel<Content: View>(
    scheme: ColorScheme,
    wallpaper: [Color],
    @ViewBuilder _ content: () -> Content
  ) -> some View {
    content()
      .padding(18)
      .background(LinearGradient(colors: wallpaper, startPoint: .top, endPoint: .bottom))
      .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
      .environment(\.colorScheme, scheme)
  }

  private func labeled<Content: View>(_ label: String, @ViewBuilder _ content: () -> Content) -> some View {
    VStack(spacing: 6) {
      content()
      Text(verbatim: label)
        .font(.system(size: 10, weight: .medium))
        .foregroundStyle(Color(white: 0.55))
    }
  }
}

/// Bosh ekran vidjeti maketi: tizim chetlari 16 pt, burchak 22 pt. "Tusli"
/// rejimda tizim fonni olib tashlab, o'rniga xira shisha qo'yadi.
@available(iOS 16.2, *)
private struct HomeFrame<Content: View>: View {
  let size: CGSize
  let scheme: ColorScheme
  var tinted = false
  var watermark = false
  @ViewBuilder let content: () -> Content

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
    content()
      .padding(16)
      .frame(width: size.width, height: size.height)
      .background {
        if tinted {
          shape.fill(Color.white.opacity(0.12))
        } else {
          WidgetBackdrop(scheme: scheme, watermark: watermark)
        }
      }
      .clipShape(shape)
  }
}

/// Ekran qulfi vidjeti maketi: oq (tizim "vibrant" rejimi), doira foni —
/// `AccessoryWidgetBackground` o'rnida.
@available(iOS 16.2, *)
private struct LockFrame<Content: View>: View {
  let size: CGSize
  var circle = false
  @ViewBuilder let content: () -> Content

  var body: some View {
    content()
      .frame(width: size.width, height: size.height)
      .background {
        if circle { Circle().fill(Color.white.opacity(0.22)) }
      }
      .foregroundStyle(.white)
  }
}
#endif
