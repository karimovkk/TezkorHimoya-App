import Flutter
import Foundation

/// Uchrashuv yozuvlari papkasi — kanal `tezkor/recordings`
/// (Dart: `lib/core/recording/recordings_platform.dart`).
///
/// - `excludeFromBackup {path}` → `Bool`: papka (va ichidagi fayllar) iCloud
///   zaxirasiga kirmaydi (`URLResourceValues.isExcludedFromBackup`). Yozuvlar
///   faqat shu telefonda qoladi — ilova o'chirilsa yo'qoladi (ataylab).
///
/// Ma'lumotlarni himoyalash darajasi standart qoladi
/// (`CompleteUntilFirstUserAuthentication`): ekran qulflanganda ham yozuv
/// davom etadi. Yo'llar va fayl nomlari log qilinmaydi.
final class RecordingsBridge: NSObject, FlutterPlugin {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "tezkor/recordings", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(RecordingsBridge(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "excludeFromBackup":
      let args = call.arguments as? [String: Any] ?? [:]
      guard let path = args["path"] as? String, !path.isEmpty else {
        result(false)
        return
      }
      result(Self.excludeFromBackup(path: path))
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  static func excludeFromBackup(path: String) -> Bool {
    var url = URL(fileURLWithPath: path, isDirectory: true)
    var values = URLResourceValues()
    values.isExcludedFromBackup = true
    do {
      try url.setResourceValues(values)
      return true
    } catch {
      return false
    }
  }
}
