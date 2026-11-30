import AVFoundation
import Flutter
import Speech
import UIKit

/// Ovozli xabar → matn, telefonning o'zida (kanal `tezkor/voice_text`,
/// Dart: `lib/core/platform/voice_text_channel.dart`).
///
/// iOS 26+: Apple `SpeechAnalyzer` + `DictationTranscriber` — hammasi
/// qurilmada, ovoz hech qayerga yuborilmaydi; birinchi marta faqat Apple'ning
/// til modeli yuklanishi mumkin. iOS 15–18 — hozircha yo'q (`engine: none`,
/// tugma ko'rsatilmaydi; eski `SFSpeechRecognizer` yo'li 1.1-bosqichda va
/// faqat `supportsOnDeviceRecognition` bo'lsa).
///
/// - `capabilities` → `{engine: analyzer|none, langs: {uz, ru, en: ready|download|unsupported}}` —
///   Apple ro'yxatidan (qattiq yozilmagan: o'zbekcha qo'shilsa — o'zi ishlaydi).
/// - `transcribe {id, path, lang}` → `{text, confidence, seconds}`; jarayonda
///   `progress {id, phase: model|audio, fraction}` va `partial {id, text}`.
/// - `cancel {id}`; `openSettings` → bool.
///
/// Xato kodlari: `unsupported_language`, `model_download`, `format`, `empty`,
/// `too_long`, `permission`, `dictation_off`, `busy`, `cancelled`, `failed`.
/// Hech narsa log qilinmaydi (ovoz, matn, yo'l, til).
final class VoiceTextBridge: NSObject, FlutterPlugin {
  private let channel: FlutterMethodChannel

  /// Ishlar (id → ish); faqat asosiy oqimda o'qiladi va yoziladi.
  private var jobs: [Int: AnyObject] = [:]

  /// Native → Dart hodisalari orasidagi eng kichik oraliq (s) — kanal to'lib ketmasin.
  static let progressInterval: TimeInterval = 0.15

  /// O'girish chegarasi (s) — Dart tomonidagi bilan bir xil (15 daqiqa).
  static let maxSeconds: Double = 900

  /// Dart tillari → Apple lokallari.
  static let tags: [String: String] = ["uz": "uz-UZ", "ru": "ru-RU", "en": "en-US"]

  init(channel: FlutterMethodChannel) {
    self.channel = channel
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "tezkor/voice_text", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(VoiceTextBridge(channel: channel), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "capabilities":
      capabilities(result)
    case "transcribe":
      guard let id = (args["id"] as? NSNumber)?.intValue,
            let path = args["path"] as? String, !path.isEmpty,
            let lang = args["lang"] as? String
      else {
        result(Self.error("failed"))
        return
      }
      transcribe(id: id, path: path, lang: lang, result: result)
    case "cancel":
      let id = (args["id"] as? NSNumber)?.intValue ?? 0
      cancel(id: id)
      result(nil)
    case "openSettings":
      guard let url = URL(string: UIApplication.openSettingsURLString) else {
        result(false)
        return
      }
      UIApplication.shared.open(url, options: [:]) { ok in result(ok) }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  static func error(_ code: String) -> FlutterError {
    FlutterError(code: code, message: nil, details: nil)
  }

  // MARK: - Imkoniyatlar

  private func capabilities(_ result: @escaping FlutterResult) {
    guard #available(iOS 26, *) else {
      result(["engine": "none", "langs": ["uz": "unsupported", "ru": "unsupported", "en": "unsupported"]])
      return
    }
    Task {
      let langs = await Self.languageStates()
      DispatchQueue.main.async { result(["engine": "analyzer", "langs": langs]) }
    }
  }

  @available(iOS 26, *)
  private static func languageStates() async -> [String: String] {
    let installed = Set(await DictationTranscriber.installedLocales.map { $0.identifier(.bcp47) })
    var states: [String: String] = [:]
    for (code, tag) in tags {
      guard let locale = await DictationTranscriber.supportedLocale(equivalentTo: Locale(identifier: tag)) else {
        states[code] = "unsupported"
        continue
      }
      if installed.contains(locale.identifier(.bcp47)) {
        states[code] = "ready"
        continue
      }
      let module = DictationJob.module(for: locale)
      // So'rov yo'q — model allaqachon telefonda.
      let request = try? await AssetInventory.assetInstallationRequest(supporting: [module])
      states[code] = request == nil ? "ready" : "download"
    }
    return states
  }

  // MARK: - O'girish

  private func transcribe(id: Int, path: String, lang: String, result: @escaping FlutterResult) {
    guard #available(iOS 26, *) else {
      result(Self.error("unsupported_language"))
      return
    }
    guard jobs[id] == nil else {
      result(Self.error("busy"))
      return
    }
    guard let tag = Self.tags[lang] else {
      result(Self.error("unsupported_language"))
      return
    }
    let job = DictationJob(id: id, url: URL(fileURLWithPath: path), tag: tag) { [weak self] method, payload in
      DispatchQueue.main.async { self?.channel.invokeMethod(method, arguments: payload) }
    }
    jobs[id] = job
    // Ilova fonga o'tsa ham tugatishga urinadi; vaqt tugasa — to'xtatiladi.
    var background = UIBackgroundTaskIdentifier.invalid
    background = UIApplication.shared.beginBackgroundTask(withName: "voice_text") {
      job.cancel()
      if background != .invalid {
        UIApplication.shared.endBackgroundTask(background)
        background = .invalid
      }
    }
    job.start { [weak self] reply in
      DispatchQueue.main.async {
        self?.jobs[id] = nil
        if background != .invalid {
          UIApplication.shared.endBackgroundTask(background)
          background = .invalid
        }
        result(reply)
      }
    }
  }

  private func cancel(id: Int) {
    guard #available(iOS 26, *), let job = jobs[id] as? DictationJob else { return }
    job.cancel()
  }
}

/// Bitta ovozli xabarni o'girish (iOS 26+).
@available(iOS 26, *)
private final class DictationJob {
  typealias Emit = (_ method: String, _ payload: [String: Any]) -> Void

  let id: Int
  let url: URL
  let tag: String
  private let emit: Emit

  /// Faqat [lock] ostida.
  private var analyzer: SpeechAnalyzer?
  private var task: Task<Void, Never>?
  private var cancelled = false
  private let lock = NSLock()

  init(id: Int, url: URL, tag: String, emit: @escaping Emit) {
    self.id = id
    self.url = url
    self.tag = tag
    self.emit = emit
  }

  /// Tinish belgilari va ishonch bilan; tayyor `.shortDictation` qisqa faylda
  /// bo'sh matn qaytardi (2026-11-21 sinovi) — shuning uchun o'z sozlamasi.
  static func module(for locale: Locale) -> DictationTranscriber {
    DictationTranscriber(
      locale: locale,
      contentHints: [],
      transcriptionOptions: [.punctuation],
      reportingOptions: [],
      attributeOptions: [.transcriptionConfidence]
    )
  }

  func start(_ done: @escaping (Any?) -> Void) {
    let work = Task { [self] in
      do {
        done(try await run())
      } catch let failure as Failure {
        done(VoiceTextBridge.error(failure.code))
      } catch {
        if isCancelled {
          done(VoiceTextBridge.error("cancelled"))
          return
        }
        let code = Self.code(for: error)
        // Nutqni tanish ruxsati hali so'ralmagan bo'lsa — bir marta so'raladi va qayta urinadi.
        guard code == "failed", SFSpeechRecognizer.authorizationStatus() == .notDetermined else {
          done(VoiceTextBridge.error(code))
          return
        }
        let status = await Self.requestAuthorization()
        guard status == .authorized, !isCancelled else {
          done(VoiceTextBridge.error(isCancelled ? "cancelled" : "permission"))
          return
        }
        do {
          done(try await run())
        } catch let failure as Failure {
          done(VoiceTextBridge.error(failure.code))
        } catch {
          done(VoiceTextBridge.error(isCancelled ? "cancelled" : Self.code(for: error)))
        }
      }
    }
    lock.withLock { task = work }
  }

  private static func requestAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
    await withCheckedContinuation { continuation in
      SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
    }
  }

  func cancel() {
    let (analyzer, task) = lock.withLock { () -> (SpeechAnalyzer?, Task<Void, Never>?) in
      cancelled = true
      return (self.analyzer, self.task)
    }
    task?.cancel()
    if let analyzer {
      Task { await analyzer.cancelAndFinishNow() }
    }
  }

  private var isCancelled: Bool {
    lock.withLock { cancelled }
  }

  private struct Failure: Error {
    let code: String
  }

  private func run() async throws -> [String: Any] {
    guard let locale = await DictationTranscriber.supportedLocale(equivalentTo: Locale(identifier: tag)) else {
      throw Failure(code: "unsupported_language")
    }
    let module = Self.module(for: locale)
    try await ensureModel(module, locale: locale)
    if isCancelled { throw Failure(code: "cancelled") }

    let file: AVAudioFile
    do {
      file = try AVAudioFile(forReading: url)
    } catch {
      throw Failure(code: "format")
    }
    let rate = file.processingFormat.sampleRate
    let seconds = rate > 0 ? Double(file.length) / rate : 0
    if seconds > VoiceTextBridge.maxSeconds { throw Failure(code: "too_long") }
    if seconds <= 0 { throw Failure(code: "empty") }

    let analyzer = SpeechAnalyzer(modules: [module])
    let stop = lock.withLock { () -> Bool in
      self.analyzer = analyzer
      return cancelled
    }
    if stop { throw Failure(code: "cancelled") }

    // Natijalar: faqat yakuniy bo'laklar; matn va ishonch (belgilar soni bo'yicha o'rtacha).
    let id = self.id
    let emit = self.emit
    let collector = Task { () throws -> (String, Double) in
      var text = ""
      var weighted = 0.0
      var weight = 0
      var lastSent = Date.distantPast
      for try await result in module.results where result.isFinal {
        let piece = String(result.text.characters)
        if !text.isEmpty, !piece.isEmpty, !(text.last?.isWhitespace ?? true), !(piece.first?.isWhitespace ?? true) {
          text += " "
        }
        text += piece
        for run in result.text.runs {
          guard let confidence = run.transcriptionConfidence else { continue }
          let count = result.text[run.range].characters.count
          weighted += confidence * Double(count)
          weight += count
        }
        let now = Date()
        if now.timeIntervalSince(lastSent) >= VoiceTextBridge.progressInterval {
          lastSent = now
          let fraction = min(max(result.range.end.seconds / seconds, 0), 1)
          emit("partial", ["id": id, "text": text])
          emit("progress", ["id": id, "phase": "audio", "fraction": fraction.isFinite ? fraction : 0])
        }
      }
      return (text, weight > 0 ? weighted / Double(weight) : -1)
    }
    do {
      try await analyzer.start(inputAudioFile: file, finishAfterFile: true)
    } catch {
      collector.cancel()
      throw error
    }
    let (text, confidence) = try await withTaskCancellationHandler {
      try await collector.value
    } onCancel: {
      collector.cancel()
    }
    if isCancelled { throw Failure(code: "cancelled") }
    let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
    if trimmed.isEmpty { throw Failure(code: "empty") }
    return ["text": trimmed, "confidence": confidence, "seconds": seconds]
  }

  /// Til modeli telefonda yo'q bo'lsa — Apple'dan bir marta yuklab olinadi
  /// (ovoz yuborilmaydi). Ulush `progress {phase: model}` bilan boradi.
  private func ensureModel(_ module: DictationTranscriber, locale: Locale) async throws {
    let request: AssetInstallationRequest?
    do {
      request = try await AssetInventory.assetInstallationRequest(supporting: [module])
    } catch {
      throw Failure(code: Self.code(for: error, fallback: "model_download"))
    }
    guard let request else { return }
    try await reserve(locale)
    let id = self.id
    let emit = self.emit
    emit("progress", ["id": id, "phase": "model", "fraction": NSNull()])
    var lastSent = Date.distantPast
    let observation = request.progress.observe(\.fractionCompleted) { progress, _ in
      let now = Date()
      guard now.timeIntervalSince(lastSent) >= VoiceTextBridge.progressInterval else { return }
      lastSent = now
      let fraction = progress.fractionCompleted
      emit("progress", ["id": id, "phase": "model", "fraction": fraction.isFinite ? min(max(fraction, 0), 1) : NSNull()])
    }
    defer { observation.invalidate() }
    do {
      try await request.downloadAndInstall()
    } catch {
      if isCancelled { throw Failure(code: "cancelled") }
      throw Failure(code: "model_download")
    }
  }

  /// Lokalni ilovaga band qiladi; joy to'lgan bo'lsa — eng eskisini bo'shatadi.
  /// Boshqa xato yuklashni to'xtatmaydi (yuklash o'zi aniq xato beradi).
  private func reserve(_ locale: Locale) async throws {
    let reserved = await AssetInventory.reservedLocales
    if reserved.contains(where: { $0.identifier(.bcp47) == locale.identifier(.bcp47) }) { return }
    do {
      try await AssetInventory.reserve(locale: locale)
    } catch let error as SFSpeechError where error.code == .tooManyAssetLocalesAllocated {
      if let oldest = reserved.first {
        await AssetInventory.release(reservedLocale: oldest)
      }
      _ = try? await AssetInventory.reserve(locale: locale)
    } catch let error as SFSpeechError where error.code == .cannotAllocateUnsupportedLocale {
      throw Failure(code: "unsupported_language")
    } catch {
      // Yuklashga urinib ko'riladi.
    }
  }

  /// Apple xatosi → kanal kodi. Ma'lum bo'lmagan xato — [fallback].
  static func code(for error: Error, fallback: String = "failed") -> String {
    if error is CancellationError { return "cancelled" }
    if let speech = error as? SFSpeechError {
      switch speech.code {
      case .noModel, .assetLocaleNotAllocated, .tooManyAssetLocalesAllocated:
        return "model_download"
      case .cannotAllocateUnsupportedLocale:
        return "unsupported_language"
      case .insufficientResources:
        return "busy"
      case .audioReadFailed, .unexpectedAudioFormat, .incompatibleAudioFormats, .audioDisordered:
        return "format"
      default:
        break
      }
    }
    let ns = error as NSError
    // Eski nutq xizmati xatolari (qurilmada tekshiriladi): diktovka o'chiq,
    // model yo'q, ruxsat yo'q.
    switch (ns.domain, ns.code) {
    case ("kLSRErrorDomain", 201):
      return "dictation_off"
    case ("kLSRErrorDomain", 102), ("SFSpeechErrorDomain", 5):
      return "model_download"
    case ("kAFAssistantErrorDomain", 1110):
      return "empty"
    case ("kAFAssistantErrorDomain", 1700):
      return "permission"
    default:
      break
    }
    switch SFSpeechRecognizer.authorizationStatus() {
    case .denied, .restricted:
      return "permission"
    default:
      return fallback
    }
  }
}
