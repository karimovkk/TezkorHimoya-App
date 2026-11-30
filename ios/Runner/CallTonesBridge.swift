import AVFoundation
import AudioToolbox
import Flutter
import UIKit

/// Qo'ng'iroq ohanglari va tebranish — kanal `tezkor/call_tones` (Dart:
/// `lib/core/platform/call_tones.dart`; Android: `calls/CallTonesPlugin.kt`).
///
/// Ohanglar — `Runner.app/Sounds/*.wav` (`tool/call_tones.dart` yasaydi; Xcode'da papka havolasi).
///
/// - `ringtone {on}` — kiruvchi qo'ng'iroq jiringlashi: tizim ohangiga o'xshash yumshoq ohang
///   (`call_ring.wav`; egasi qarori 2026-11-21 — iPhone'da tizimnikiga o'xshash, alohida fayl
///   berilmaydi). Tizim ovozi sifatida chalinadi (`AudioServicesPlaySystemSound`): "Qo'ng'iroq
///   ohangi va ogohlantirishlar" balandligida, jim tugmasiga bo'ysunadi, qo'ng'iroq sessiyasiga
///   tegmaydi; har 3 s da qayta. Faol qo'ng'iroq yo'q bo'lsa jiringlash davomida `.soloAmbient`
///   sessiyasi yoqiladi — boshqa ilova musiqasi to'xtaydi (telefon qo'ng'irog'idek), tugagach
///   qaytadi. Qo'ng'iroq paytida (ikkinchi qo'ng'iroq) — o'sha qo'ng'iroq ovoz yo'lida past
///   ovozda, sessiya o'zgarmaydi. To'xtatilsa — darhol; 75 s da o'zi to'xtaydi (zaxira).
/// - `ringback {on}` — chaqiruvchiga gudok (`call_ringback.wav`: 425 Hz, 1,1 s / 2,4 s) joriy
///   qo'ng'iroq sessiyasida (playAndRecord: quloq karnayi, karnay yoki quloqchin), kategoriya
///   o'zgarmaydi; takrorlanadi, 75 s zaxira.
/// - `tone {kind: join|leave|end|newOrder|warning}` — qo'ng'iroq ovozi faol bo'lsa o'sha yo'lda
///   (AVAudioPlayer), aks holda tizim ovozi (jim tugmasiga bo'ysunadi, sessiyaga tegmaydi).
///   `end` qo'ng'iroq ovozi o'chishini (LiveKit sessiyani yopishini) 1,5 s gacha kutadi —
///   tovush yarmida kesilib qolmasin.
/// - `vibrate {pattern: ring|alert|stop}` — `kSystemSoundID_Vibrate` (tizimning "Teginish
///   javobi" sozlamalari bo'yicha, jim rejimda ham): `ring` — har 2 s (75 s zaxira), `alert` —
///   bir marta, `stop`.
/// - `stopAll` — hammasi.
///
/// "Qo'ng'iroq ovozi faol" — LiveKit (WebRTC) audio sessiyasi yoqilgan: `RTCAudioSession.isActive`
/// (WebRTC'ning o'z hisobi, LiveKit sessiyani shu orqali yoqadi va o'chiradi; sinf topilmasa —
/// faol emas). Kategoriyaning o'zi belgi emas: qo'ng'iroq tugagach ham `playAndRecord` qoladi.
///
/// Javob doim bool: `true` — bajarildi. iOS → Dart hodisasi yo'q. Hech narsa log qilinmaydi.
final class CallTonesBridge: NSObject, FlutterPlugin, AVAudioPlayerDelegate {
  /// Jiringlash davri: fayl 3 s (oxirgi 0,7 s — jimlik), oldingisi tugagach qayta chalinadi.
  private static let ringPeriod: TimeInterval = 3.05
  private static let vibratePeriod: TimeInterval = 2.0
  /// Dart to'xtatmasa — o'zi to'xtaydi (jiringlash va kutish 60 s).
  private static let capSeconds: TimeInterval = 75
  /// `end` ohangi qo'ng'iroq ovozi o'chishini kutadi.
  private static let endWait: TimeInterval = 1.5
  private static let maxTones = 3
  /// Qo'ng'iroq paytidagi ikkinchi qo'ng'iroq jiringlashi (suhbat yo'lida).
  private static let inCallRingVolume: Float = 0.3
  private static let toneFiles = [
    "join": "call_join",
    "leave": "call_leave",
    "end": "call_end",
    "newOrder": "call_new_order",
    "warning": "call_warning",
  ]

  // Jiringlash
  private var ringWanted = false
  private var ringTimer: Timer?
  private var ringCap: Timer?
  private var ringSound: SystemSoundID = 0
  private var inCallRing: AVAudioPlayer?
  /// `.soloAmbient` sessiyasini jiringlash uchun biz yoqdik.
  private var sessionOwned = false
  private var releaseWork: DispatchWorkItem?

  // Gudok
  private var ringbackWanted = false
  private var ringback: AVAudioPlayer?
  private var ringbackCap: Timer?

  // Qisqa ohanglar
  private var tones: [AVAudioPlayer] = []
  private var toneSounds: [String: SystemSoundID] = [:]
  private var endWaitTimer: Timer?

  // Tebranish
  private var vibrateTimer: Timer?
  private var vibrateCap: Timer?

  static func register(with registrar: FlutterPluginRegistrar) {
    let instance = CallTonesBridge()
    let channel = FlutterMethodChannel(name: "tezkor/call_tones", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(instance, channel: channel)
    let center = NotificationCenter.default
    center.addObserver(
      instance, selector: #selector(becameActive(_:)),
      name: UIApplication.didBecomeActiveNotification, object: nil)
    center.addObserver(
      instance, selector: #selector(interruption(_:)),
      name: AVAudioSession.interruptionNotification, object: nil)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "ringtone":
      result(ringtone(on: (args["on"] as? Bool) ?? false))
    case "ringback":
      result(ringback(on: (args["on"] as? Bool) ?? false))
    case "tone":
      result(tone(kind: args["kind"] as? String ?? ""))
    case "vibrate":
      result(vibrate(pattern: args["pattern"] as? String ?? ""))
    case "stopAll":
      stopAll()
      result(true)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - Jiringlash

  private func ringtone(on: Bool) -> Bool {
    guard on else {
      stopRing()
      return true
    }
    ringWanted = true
    ringCap?.invalidate()
    ringCap = Timer.scheduledTimer(withTimeInterval: Self.capSeconds, repeats: false) { [weak self] _ in
      self?.stopRing()
    }
    startRing()
    return Self.soundURL("call_ring") != nil
  }

  private func startRing() {
    guard ringWanted else { return }
    if Self.callAudioActive() {
      // Qo'ng'iroq paytida ikkinchi qo'ng'iroq: suhbat yo'lida, past ovozda (sessiyaga tegilmaydi).
      stopSystemRing()
      if inCallRing == nil {
        inCallRing = player("call_ring", loops: -1, volume: Self.inCallRingVolume)
      }
      if let ring = inCallRing, !ring.isPlaying { ring.play() }
      return
    }
    inCallRing?.stop()
    inCallRing = nil
    claimSession()
    if ringTimer == nil {
      playRingOnce()
      ringTimer = Timer.scheduledTimer(withTimeInterval: Self.ringPeriod, repeats: true) { [weak self] _ in
        self?.playRingOnce()
      }
    }
  }

  private func playRingOnce() {
    guard ringWanted, UIApplication.shared.applicationState != .background else { return }
    if ringSound == 0, let url = Self.soundURL("call_ring") {
      var id: SystemSoundID = 0
      if AudioServicesCreateSystemSoundID(url as CFURL, &id) == kAudioServicesNoError { ringSound = id }
    }
    if ringSound != 0 { AudioServicesPlaySystemSound(ringSound) }
  }

  private func stopSystemRing() {
    ringTimer?.invalidate()
    ringTimer = nil
    if ringSound != 0 {
      // Yo'q qilish chalinayotgan tovushni ham darhol to'xtatadi ("Qabul qilish" — darhol jim).
      AudioServicesDisposeSystemSoundID(ringSound)
      ringSound = 0
    }
  }

  private func stopRing() {
    ringWanted = false
    ringCap?.invalidate()
    ringCap = nil
    stopSystemRing()
    inCallRing?.stop()
    inCallRing = nil
    releaseSession()
  }

  /// Faol qo'ng'iroq yo'q: jiringlash davomida boshqa ilova musiqasi to'xtaydi.
  private func claimSession() {
    releaseWork?.cancel()
    releaseWork = nil
    guard !sessionOwned else { return }
    let session = AVAudioSession.sharedInstance()
    do {
      try session.setCategory(.soloAmbient, mode: .default, options: [])
      try session.setActive(true)
      sessionOwned = true
    } catch {
      // Musiqa to'xtamaydi — jiringlash (tizim ovozi) baribir chalinadi.
    }
  }

  /// Jiringlash tugagach (1 s dan keyin) sessiya bo'shatiladi, boshqa ilova musiqasi qaytadi.
  /// Bu orada qo'ng'iroq (LiveKit) sessiyani o'ziga olgan bo'lsa — tegilmaydi.
  private func releaseSession() {
    guard sessionOwned else { return }
    releaseWork?.cancel()
    let work = DispatchWorkItem { [weak self] in
      guard let self, self.sessionOwned, !self.ringWanted else { return }
      self.sessionOwned = false
      self.releaseWork = nil
      let session = AVAudioSession.sharedInstance()
      guard session.category == .soloAmbient, !Self.callAudioActive(), !self.anyPlayerPlaying else { return }
      try? session.setActive(false, options: .notifyOthersOnDeactivation)
    }
    releaseWork = work
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0, execute: work)
  }

  private var anyPlayerPlaying: Bool {
    ringback?.isPlaying == true || inCallRing?.isPlaying == true || tones.contains { $0.isPlaying }
  }

  // MARK: - Gudok

  private func ringback(on: Bool) -> Bool {
    ringbackCap?.invalidate()
    ringbackCap = nil
    guard on else {
      stopRingback()
      return true
    }
    ringbackWanted = true
    ringbackCap = Timer.scheduledTimer(withTimeInterval: Self.capSeconds, repeats: false) { [weak self] _ in
      self?.stopRingback()
    }
    if ringback == nil { ringback = player("call_ringback", loops: -1, volume: 1.0) }
    guard let player = ringback else { return false }
    // Joriy (qo'ng'iroq) sessiyasida: kategoriya va yo'l o'zgarmaydi.
    if !player.isPlaying { player.play() }
    return true
  }

  private func stopRingback() {
    ringbackWanted = false
    ringbackCap?.invalidate()
    ringbackCap = nil
    ringback?.stop()
    ringback = nil
  }

  // MARK: - Qisqa ohanglar

  private func tone(kind: String) -> Bool {
    guard let name = Self.toneFiles[kind], Self.soundURL(name) != nil else { return false }
    if kind == "end", Self.callAudioActive() {
      playAfterCallAudio(name)
    } else {
      playTone(name)
    }
    return true
  }

  /// Qo'ng'iroq ovozi o'chguncha (≤ 1,5 s) kutib chaladi.
  private func playAfterCallAudio(_ name: String) {
    endWaitTimer?.invalidate()
    let deadline = Date().addingTimeInterval(Self.endWait)
    endWaitTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] timer in
      guard let self else {
        timer.invalidate()
        return
      }
      guard !Self.callAudioActive() || Date() >= deadline else { return }
      timer.invalidate()
      self.endWaitTimer = nil
      self.playTone(name)
    }
  }

  private func playTone(_ name: String) {
    if Self.callAudioActive() {
      // Qo'ng'iroq yo'lida (quloq karnayi / karnay / quloqchin).
      guard let player = player(name, loops: 0, volume: 1.0) else { return }
      player.delegate = self
      while tones.count >= Self.maxTones { tones.removeFirst().stop() }
      tones.append(player)
      player.play()
      return
    }
    // Qo'ng'iroqdan tashqarida — tizim ovozi: jim tugmasiga bo'ysunadi, sessiyaga tegmaydi.
    if toneSounds[name] == nil, let url = Self.soundURL(name) {
      var id: SystemSoundID = 0
      if AudioServicesCreateSystemSoundID(url as CFURL, &id) == kAudioServicesNoError { toneSounds[name] = id }
    }
    if let id = toneSounds[name] { AudioServicesPlaySystemSound(id) }
  }

  func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    DispatchQueue.main.async { [weak self] in
      self?.tones.removeAll { $0 === player }
    }
  }

  // MARK: - Tebranish

  private func vibrate(pattern: String) -> Bool {
    switch pattern {
    case "ring":
      vibrateCap?.invalidate()
      vibrateCap = Timer.scheduledTimer(withTimeInterval: Self.capSeconds, repeats: false) { [weak self] _ in
        self?.stopVibration()
      }
      if vibrateTimer == nil {
        AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        vibrateTimer = Timer.scheduledTimer(withTimeInterval: Self.vibratePeriod, repeats: true) { _ in
          AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        }
      }
      return true
    case "alert":
      AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
      return true
    case "stop":
      stopVibration()
      return true
    default:
      return false
    }
  }

  private func stopVibration() {
    vibrateTimer?.invalidate()
    vibrateTimer = nil
    vibrateCap?.invalidate()
    vibrateCap = nil
  }

  // MARK: - Hammasi

  private func stopAll() {
    stopRing()
    stopRingback()
    endWaitTimer?.invalidate()
    endWaitTimer = nil
    for player in tones { player.stop() }
    tones.removeAll()
    stopVibration()
  }

  // MARK: - Ilova holati

  @objc private func becameActive(_ note: Notification) {
    // Fonda tizim ovozi chalinmaydi, `.soloAmbient` sessiyasini tizim to'xtatgan bo'lishi mumkin —
    // jiringlash davom etsa, sessiya qayta yoqiladi va ohang davom etadi.
    if ringWanted {
      if !Self.callAudioActive() { sessionOwned = false }
      startRing()
    }
    if ringbackWanted, let player = ringback, !player.isPlaying { player.play() }
  }

  @objc private func interruption(_ note: Notification) {
    guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
          let type = AVAudioSession.InterruptionType(rawValue: raw)
    else { return }
    DispatchQueue.main.async { [weak self] in
      guard let self else { return }
      switch type {
      case .began:
        // Tizim (masalan, GSM qo'ng'iroq) sessiyani to'xtatdi — endi biz egallamaymiz.
        self.sessionOwned = false
      case .ended:
        if self.ringWanted { self.startRing() }
        if self.ringbackWanted, let player = self.ringback, !player.isPlaying { player.play() }
      @unknown default:
        break
      }
    }
  }

  // MARK: - Yordamchilar

  private func player(_ name: String, loops: Int, volume: Float) -> AVAudioPlayer? {
    guard let url = Self.soundURL(name), let player = try? AVAudioPlayer(contentsOf: url) else { return nil }
    player.numberOfLoops = loops
    player.volume = volume
    player.prepareToPlay()
    return player
  }

  private static func soundURL(_ name: String) -> URL? {
    Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "Sounds")
  }

  /// LiveKit (WebRTC) qo'ng'iroq ovozi yoqilganmi: `RTCAudioSession.sharedInstance().isActive`.
  /// Sinf yoki xossa topilmasa — false (qo'ng'iroq yo'q deb hisoblanadi).
  static func callAudioActive() -> Bool {
    guard let cls = NSClassFromString("RTCAudioSession") as AnyObject? else { return false }
    let shared = NSSelectorFromString("sharedInstance")
    guard cls.responds(to: shared),
          let session = cls.perform(shared)?.takeUnretainedValue() as? NSObject,
          session.responds(to: NSSelectorFromString("isActive"))
    else { return false }
    return (session.value(forKey: "isActive") as? Bool) ?? false
  }
}
