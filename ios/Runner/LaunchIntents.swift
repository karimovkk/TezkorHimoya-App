import AppIntents
import Foundation

// Siri, Shortcuts ilovasi, Spotlight, Action tugmasi va Back Tap uchun
// buyruqlar (iOS 16+ App Intents + App Shortcuts). Siri ruxsati (entitlement)
// shart emas — bepul Apple ID jamoasida ham ishlaydi.
//
// Har buyruq ilovani ochadi (`openAppWhenRun`) va so'rovni `LaunchInbox` ga
// qo'yadi; sahifani Dart tomoni yagona darvozadan o'tkazib ochadi (sessiya,
// rozilik, rol siyosati, ilova qulfi). Matnlar: `Localizable.xcstrings`
// (sarlavha va izohlar). Iboralar: inglizchasi shu faylda (`TezkorShortcuts`),
// ruschasi — `ru.lproj/AppShortcuts.strings` (Siri o'zbek tilini bilmaydi).
// `AppShortcuts.xcstrings` ga o'tkazmang: Runner deployment target iOS 15 —
// u bilan build to'xtaydi (.xcstrings iboralar jadvali faqat iOS 17+ uchun).

@available(iOS 16.0, *)
struct OpenEmergencyHelpIntent: AppIntent {
  static let title: LocalizedStringResource = "Emergency help"
  static let description = IntentDescription("Opens emergency help: connect to the duty lawyer.")
  static let openAppWhenRun = true

  @MainActor
  func perform() async throws -> some IntentResult {
    LaunchInbox.post(["to": "sos", "source": "intent"])
    return .result()
  }
}

@available(iOS 16.0, *)
struct OpenAiIntent: AppIntent {
  static let title: LocalizedStringResource = "TH AI"
  static let description = IntentDescription("Opens TH AI, the legal assistant.")
  static let openAppWhenRun = true

  @MainActor
  func perform() async throws -> some IntentResult {
    LaunchInbox.post(["to": "ai", "source": "intent"])
    return .result()
  }
}

/// Savol bilan: TH AI yangi chatda uni o'zi yuboradi. Savol Siri so'raydi
/// (iboraning ichida matn parametri bo'lishi mumkin emas). Bo'sh savol —
/// oddiy AI sahifasi.
@available(iOS 16.0, *)
struct AskAiIntent: AppIntent {
  static let title: LocalizedStringResource = "Ask TH AI"
  static let description = IntentDescription("Asks TH AI your legal question.")
  static let openAppWhenRun = true

  @Parameter(title: "Question", requestValueDialog: IntentDialog("What would you like to ask?"))
  var question: String

  @MainActor
  func perform() async throws -> some IntentResult {
    let text = String(question.trimmingCharacters(in: .whitespacesAndNewlines).prefix(2000))
    var payload = ["to": "ai", "source": "intent"]
    if !text.isEmpty { payload["q"] = text }
    LaunchInbox.post(payload)
    return .result()
  }
}

@available(iOS 16.0, *)
struct OpenDutyLawyerIntent: AppIntent {
  static let title: LocalizedStringResource = "Duty lawyer"
  static let description = IntentDescription("Opens the duty lawyer service.")
  static let openAppWhenRun = true

  @MainActor
  func perform() async throws -> some IntentResult {
    LaunchInbox.post(["to": "urgent", "source": "intent"])
    return .result()
  }
}

@available(iOS 16.0, *)
struct OpenOrdersIntent: AppIntent {
  static let title: LocalizedStringResource = "My orders"
  static let description = IntentDescription("Opens your orders.")
  static let openAppWhenRun = true

  @MainActor
  func perform() async throws -> some IntentResult {
    LaunchInbox.post(["to": "orders", "source": "intent"])
    return .result()
  }
}

@available(iOS 16.0, *)
struct OpenMessagesIntent: AppIntent {
  static let title: LocalizedStringResource = "Messages"
  static let description = IntentDescription("Opens your chats.")
  static let openAppWhenRun = true

  @MainActor
  func perform() async throws -> some IntentResult {
    LaunchInbox.post(["to": "chats", "source": "intent"])
    return .result()
  }
}

/// Siri iboralari (har birida ilova nomi bo'lishi shart). Shortcuts ilovasi,
/// Spotlight va Action tugmasida ham shu buyruqlar chiqadi.
@available(iOS 16.0, *)
struct TezkorShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: OpenEmergencyHelpIntent(),
      phrases: [
        "Get emergency help in \(.applicationName)",
        "Connect to a duty lawyer in \(.applicationName)",
        "\(.applicationName) SOS",
      ]
    )
    AppShortcut(intent: OpenAiIntent(), phrases: ["Open \(.applicationName) AI"])
    AppShortcut(
      intent: AskAiIntent(),
      phrases: [
        "Ask \(.applicationName) AI",
        "Ask \(.applicationName) a legal question",
      ]
    )
    AppShortcut(intent: OpenDutyLawyerIntent(), phrases: ["Open the duty lawyer in \(.applicationName)"])
    AppShortcut(intent: OpenOrdersIntent(), phrases: ["Show my orders in \(.applicationName)"])
    AppShortcut(intent: OpenMessagesIntent(), phrases: ["Open my messages in \(.applicationName)"])
  }
}
