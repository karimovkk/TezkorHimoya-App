import SwiftUI
import WidgetKit

// Bosh ekran va ekran qulfi vidjetlari (2026-11-20). Hammasi ilovani kerakli
// sahifada ochadi (`tezkorhimoya://open?to=<kalit>` → `LaunchBridge` →
// Dart'dagi yagona darvoza): ma'lumot ko'rsatmaydi va yangilanmaydi — bepul
// Apple ID'da App Group yo'q, ilova bilan umumiy ma'lumot bo'lmaydi.
//
// - "Shoshilinch yordam" (`TezkorSos`): kichik vidjet, ekran qulfida doira va
//   bir qator → SOS;
// - "Tezkor amallar" (`TezkorActions`): o'rta vidjet — AI'ga savol,
//   Shoshilinch yordam, Tezkor advokat (bo'sh joyi — bosh sahifa);
// - "TH AI" (`TezkorAi`): ekran qulfida doira va to'rtburchak → AI.
//
// Matnlar qurilma tilida (`Localizable.xcstrings`: en, ru, uz). Ko'rinishlar —
// `HomeWidgetViews.swift`, uslub — `WidgetStyle.swift`.

/// Bitta yozuv, hech qachon yangilanmaydi.
struct TezkorStaticEntry: TimelineEntry {
  let date: Date
}

struct TezkorStaticProvider: TimelineProvider {
  func placeholder(in context: Context) -> TezkorStaticEntry {
    TezkorStaticEntry(date: Date())
  }

  func getSnapshot(in context: Context, completion: @escaping (TezkorStaticEntry) -> Void) {
    completion(TezkorStaticEntry(date: Date()))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<TezkorStaticEntry>) -> Void) {
    completion(Timeline(entries: [TezkorStaticEntry(date: Date())], policy: .never))
  }
}

// MARK: - Shoshilinch yordam

struct TezkorSosWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "TezkorSos", provider: TezkorStaticProvider()) { _ in
      TezkorSosEntryView()
    }
    .configurationDisplayName("Emergency help")
    .description("Connect to the duty lawyer in one tap.")
    .supportedFamilies([.systemSmall, .accessoryCircular, .accessoryInline])
  }
}

struct TezkorSosEntryView: View {
  @Environment(\.widgetFamily) private var family
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    content.widgetURL(TezkorOpenLink.url(.sos))
  }

  @ViewBuilder private var content: some View {
    switch family {
    case .accessoryCircular:
      ZStack {
        AccessoryWidgetBackground()
        SosCircularContent()
      }
      .tezkorAccessoryBackground()
    case .accessoryInline:
      SosInlineContent()
        .tezkorAccessoryBackground()
    default:
      SosSmallContent()
        .tezkorWidgetBackground(padding: 16) {
          WidgetBackdrop(scheme: scheme, watermark: true)
        }
    }
  }
}

// MARK: - Tezkor amallar

struct TezkorActionsWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "TezkorActions", provider: TezkorStaticProvider()) { _ in
      TezkorActionsEntryView()
    }
    .configurationDisplayName("Quick actions")
    .description("AI, emergency help and the duty lawyer in one tap.")
    .supportedFamilies([.systemMedium])
  }
}

struct TezkorActionsEntryView: View {
  @Environment(\.colorScheme) private var scheme
  @Environment(\.widgetRenderingMode) private var renderingMode

  var body: some View {
    ActionsMediumContent(vivid: renderingMode == .fullColor)
      .tezkorWidgetBackground(padding: 14) {
        WidgetBackdrop(scheme: scheme)
      }
      // Tugmalar o'z havolasini ochadi (`Link`), qolgan joy — bosh sahifa.
      .widgetURL(TezkorOpenLink.url(.home))
  }
}

// MARK: - TH AI (ekran qulfi)

struct TezkorAiWidget: Widget {
  /// Brend nomi — tarjima qilinmaydi.
  private let name = "TH AI"

  var body: some WidgetConfiguration {
    StaticConfiguration(kind: "TezkorAi", provider: TezkorStaticProvider()) { _ in
      TezkorAiEntryView()
    }
    .configurationDisplayName(name)
    .description("Ask a legal question right from the Lock Screen.")
    .supportedFamilies([.accessoryCircular, .accessoryRectangular])
  }
}

struct TezkorAiEntryView: View {
  @Environment(\.widgetFamily) private var family

  var body: some View {
    content.widgetURL(TezkorOpenLink.url(.ai))
  }

  @ViewBuilder private var content: some View {
    switch family {
    case .accessoryRectangular:
      AiRectangularContent()
        .tezkorAccessoryBackground()
    default:
      ZStack {
        AccessoryWidgetBackground()
        AiCircularContent()
      }
      .tezkorAccessoryBackground()
    }
  }
}

// MARK: - Fon

extension View {
  /// Bosh ekran vidjeti foni. iOS 17+ — `containerBackground` (tizim chetlari;
  /// StandBy va "tusli" rejimda fonni tizim o'zi olib tashlaydi; usiz iOS 17+
  /// vidjet o'rnida "containerBackground" ogohlantirishini ko'rsatadi);
  /// iOS 16 — chet va fon o'zimizdan.
  @ViewBuilder
  func tezkorWidgetBackground<Background: View>(
    padding: CGFloat,
    @ViewBuilder _ background: () -> Background
  ) -> some View {
    if #available(iOS 17.0, *) {
      containerBackground(for: .widget, content: background)
    } else {
      self
        .padding(padding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(background())
    }
  }

  /// Ekran qulfi vidjeti: fon ko'rinishning o'zida (`AccessoryWidgetBackground`),
  /// iOS 17+ talab qiladigan `containerBackground` — shaffof.
  @ViewBuilder
  func tezkorAccessoryBackground() -> some View {
    if #available(iOS 17.0, *) {
      containerBackground(for: .widget) { Color.clear }
    } else {
      self
    }
  }
}
