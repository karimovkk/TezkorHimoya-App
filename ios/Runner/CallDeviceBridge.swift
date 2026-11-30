import Flutter
import UIKit

/// Qo'ng'iroq paytida qurilma holati — kanal `tezkor/call_device` (Dart:
/// `lib/core/platform/call_device.dart`; Android: `calls/CallDevicePlugin.kt`).
///
/// iOS'da old fon xizmati va doimiy bildirishnoma yo'q: ovoz fonda `audio` fon rejimi
/// (Info.plist) bilan davom etadi, shuning uchun `start`/`update` faqat `true` qaytaradi.
///
/// - `keepScreenOn {on}` — `UIApplication.isIdleTimerDisabled` (video qo'ng'iroqda ekran
///   o'chmaydi). Tizim uni qayta tiklashi mumkin (kamera oynasi, fondan qaytish) —
///   ilova faollashganda istak qayta qo'llanadi.
/// - `proximity {on}` — `UIDevice.isProximityMonitoringEnabled` (audio qo'ng'iroqda
///   quloqqa tutganda ekran o'chadi, yonoq tugma bosmaydi). Sensor bo'lmasa (iPad) — `false`.
/// - `stop` — ikkalasi ham o'chadi (qo'ng'iroq tugadi).
/// - `start`, `update`, `ensureBluetoothPermission` (AirPods/quloqchinga ruxsat kerak emas),
///   `requestNotificationPermission` (qo'ng'iroq bildirishnomasi yo'q) — `true`.
///
/// Javob doim bool: `true` — bajarildi. iOS → Dart hodisasi yo'q. Hech narsa log qilinmaydi.
final class CallDeviceBridge: NSObject, FlutterPlugin {
  /// Dart istaklari: ilova faollashganda qayta qo'llanadi.
  private var keepAwake = false
  private var proximity = false

  static func register(with registrar: FlutterPluginRegistrar) {
    let instance = CallDeviceBridge()
    let channel = FlutterMethodChannel(name: "tezkor/call_device", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(instance, channel: channel)
    let center = NotificationCenter.default
    // Sahna (UIScene) va ilova darajasidagi faollashish — qaysi biri kelsa ham.
    center.addObserver(
      instance, selector: #selector(becameActive(_:)),
      name: UIScene.didActivateNotification, object: nil)
    center.addObserver(
      instance, selector: #selector(becameActive(_:)),
      name: UIApplication.didBecomeActiveNotification, object: nil)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "keepScreenOn":
      keepAwake = (args["on"] as? Bool) ?? false
      applyIdleTimer()
      result(true)
    case "proximity":
      proximity = (args["on"] as? Bool) ?? false
      result(applyProximity())
    case "stop":
      keepAwake = false
      proximity = false
      applyIdleTimer()
      _ = applyProximity()
      result(true)
    case "start", "update", "ensureBluetoothPermission", "requestNotificationPermission":
      result(true)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  @objc private func becameActive(_ note: Notification) {
    // Faqat yoqilgan istak tiklanadi: o'chiq holatda boshqalarning sozlamasiga tegilmaydi.
    if keepAwake { applyIdleTimer() }
    if proximity { _ = applyProximity() }
  }

  private func applyIdleTimer() {
    if UIApplication.shared.isIdleTimerDisabled != keepAwake {
      UIApplication.shared.isIdleTimerDisabled = keepAwake
    }
  }

  /// `true` — istak bajarildi (yoqishda: sensor bor va kuzatuv yoqildi).
  private func applyProximity() -> Bool {
    let device = UIDevice.current
    if device.isProximityMonitoringEnabled != proximity {
      device.isProximityMonitoringEnabled = proximity
    }
    // Sensor bo'lmasa tizim `true` ni qabul qilmaydi.
    return device.isProximityMonitoringEnabled == proximity
  }
}
