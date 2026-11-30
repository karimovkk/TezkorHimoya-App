import ActivityKit
import SwiftUI
import WidgetKit

/// Tezkor Himoya vidjetlar kengaytmasi:
/// - Live Activity (Dynamic Island, ekran qulfi, iOS 18+ da Apple Watch
///   Smart Stack va CarPlay): ma'lumotni ilova beradi
///   (`Runner/LiveActivityBridge.swift`), bu yerda faqat chiziladi
///   (`LiveActivityViews.swift`);
/// - bosh ekran va ekran qulfi vidjetlari (`HomeWidgets.swift`): ilovaning
///   kerakli sahifasini ochadi (SOS, AI, Tezkor advokat).
@main
struct TezkorLiveActivityBundle: WidgetBundle {
  var body: some Widget {
    TezkorLiveActivityChoice.widget()
    TezkorSosWidget()
    TezkorActionsWidget()
    TezkorAiWidget()
  }
}

/// Live Activity vidjeti iOS versiyasiga qarab: iOS 18+ da `.small` oilasi
/// ham (Apple Watch, CarPlay), undan pastda — oddiysi. `WidgetBundleBuilder`
/// da `if #available … else` yo'q (faqat `if #available`), shuning uchun
/// tanlov o'sha builder metodlari bilan qo'lda qilinadi — `if #available`
/// bilan bir xil yo'l (`buildLimitedAvailability` + `buildOptional`), ikkala
/// shoxda ham bitta Live Activity vidjeti.
enum TezkorLiveActivityChoice {
  static func widget() -> some Widget {
    let chosen: any Widget & _LimitedAvailabilityWidgetMarker
    if #available(iOS 18.0, *) {
      chosen = WidgetBundleBuilder.buildLimitedAvailability(TezkorLiveActivityWidgetWithSmall())
    } else {
      chosen = WidgetBundleBuilder.buildLimitedAvailability(TezkorLiveActivityWidget())
    }
    return WidgetBundleBuilder.buildOptional(chosen)
  }
}

struct TezkorLiveActivityWidget: Widget {
  var body: some WidgetConfiguration {
    Self.configuration()
  }

  static func configuration() -> ActivityConfiguration<TezkorActivityAttributes> {
    ActivityConfiguration(for: TezkorActivityAttributes.self) { context in
      let model = LiveModel(attributes: context.attributes, state: context.state, isStale: context.isStale)
      LAActivityContent(model: model)
        .activityBackgroundTint(LAColor.ink)
        .activitySystemActionForegroundColor(.white)
        .widgetURL(TezkorLiveLink.url(context.attributes))
    } dynamicIsland: { context in
      let model = LiveModel(attributes: context.attributes, state: context.state, isStale: context.isStale)
      return DynamicIsland {
        // Kamera yonida — logo va tur nomi; asosiy qator (belgi, matn,
        // taymer) pastda bitta chiziqda: markaziy hudud kamera ostiga
        // tushib, matnni belgidan pastga surardi.
        DynamicIslandExpandedRegion(.leading) {
          LAExpandedLeading(model: model)
        }
        DynamicIslandExpandedRegion(.trailing) {
          LAExpandedTrailing(model: model)
        }
        DynamicIslandExpandedRegion(.bottom) {
          LAExpandedBottom(model: model)
        }
      } compactLeading: {
        LACompactLeadingSlot(model: model)
      } compactTrailing: {
        LACompactTrailingSlot(model: model)
      } minimal: {
        LAMinimal(model: model)
      }
      .keylineTint(model.accent)
      .widgetURL(TezkorLiveLink.url(context.attributes))
    }
  }
}

/// iOS 18+: o'sha Live Activity, Apple Watch Smart Stack va CarPlay uchun
/// `.small` ko'rinishi bilan (`LASmallView`).
@available(iOS 18.0, *)
struct TezkorLiveActivityWidgetWithSmall: Widget {
  var body: some WidgetConfiguration {
    TezkorLiveActivityWidget.configuration()
      .supplementalActivityFamilies([.small])
  }
}

/// Ekran qulfi (va `.medium`) yoki iOS 18+ dagi `.small`.
@available(iOS 16.2, *)
struct LAActivityContent: View {
  let model: LiveModel

  var body: some View {
    if #available(iOS 18.0, *) {
      LAFamilySwitch(model: model)
    } else {
      LALockScreenView(model: model)
    }
  }
}

@available(iOS 18.0, *)
private struct LAFamilySwitch: View {
  @Environment(\.activityFamily) private var family
  let model: LiveModel

  var body: some View {
    if family == .small {
      LASmallView(model: model)
    } else {
      LALockScreenView(model: model)
    }
  }
}

/// iOS 27: orol tor bo'lsa (`isDynamicIslandLimitedInWidth`) "+2" yo'q.
@available(iOS 16.2, *)
struct LACompactLeadingSlot: View {
  let model: LiveModel

  var body: some View {
    if #available(iOS 27.0, *) {
      LALimitedLeading(model: model)
    } else {
      LACompactLeading(model: model)
    }
  }
}

/// iOS 27: orol tor bo'lsa taymer torroq va kichikroq.
@available(iOS 16.2, *)
struct LACompactTrailingSlot: View {
  let model: LiveModel

  var body: some View {
    if #available(iOS 27.0, *) {
      LALimitedTrailing(model: model)
    } else {
      LACompactTrailing(model: model)
    }
  }
}

@available(iOS 27.0, *)
private struct LALimitedLeading: View {
  @Environment(\.isDynamicIslandLimitedInWidth) private var limited
  let model: LiveModel

  var body: some View {
    LACompactLeading(model: model, limited: limited)
  }
}

@available(iOS 27.0, *)
private struct LALimitedTrailing: View {
  @Environment(\.isDynamicIslandLimitedInWidth) private var limited
  let model: LiveModel

  var body: some View {
    LACompactTrailing(model: model, limited: limited)
  }
}
