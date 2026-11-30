import Foundation
import Speech
import AVFoundation

func line(_ s: String) { print(s); fflush(stdout) }
let dir = CommandLine.arguments[1]

@available(macOS 26, *)
func dictate(_ file: String, _ localeId: String) async {
  let t0 = Date()
  do {
    guard let loc = await DictationTranscriber.supportedLocale(equivalentTo: Locale(identifier: localeId)) else { line("\(file) [\(localeId)]: locale unsupported"); return }
    let tr = DictationTranscriber(locale: loc, preset: .longDictation)
    let status = await AssetInventory.status(forModules: [tr])
    let audio = try AVAudioFile(forReading: URL(fileURLWithPath: dir + "/" + file))
    let collector = Task { () -> String in
      var text = AttributedString("")
      for try await r in tr.results where r.isFinal { text += r.text }
      return String(text.characters)
    }
    let analyzer = try await SpeechAnalyzer(inputAudioFile: audio, modules: [tr], finishAfterFile: true)
    _ = analyzer
    let text = try await collector.value
    line("DT \(file) [\(loc.identifier)] asset=\(status) \(String(format: "%.1f", Date().timeIntervalSince(t0)))s → \(text)")
  } catch {
    let e = error as NSError
    line("DT \(file) [\(localeId)] ERROR \(e.domain) \(e.code) \(e.localizedDescription)")
  }
}

@available(macOS 26, *)
func transcribeST(_ file: String, _ localeId: String) async {
  do {
    guard let loc = await SpeechTranscriber.supportedLocale(equivalentTo: Locale(identifier: localeId)) else { line("ST \(file) [\(localeId)]: locale unsupported by SpeechTranscriber"); return }
    let tr = SpeechTranscriber(locale: loc, preset: .transcription)
    let status = await AssetInventory.status(forModules: [tr])
    if let req = try await AssetInventory.assetInstallationRequest(supporting: [tr]) {
      line("ST \(loc.identifier): asset status=\(status); install request exists, progress total=\(req.progress.totalUnitCount) (not downloading in probe)")
    } else {
      line("ST \(loc.identifier): asset status=\(status); no install needed")
    }
  } catch {
    let e = error as NSError
    line("ST \(file) [\(localeId)] ERROR \(e.domain) \(e.code) \(e.localizedDescription)")
  }
}

let sem = DispatchSemaphore(value: 0)
Task {
  if #available(macOS 26, *) {
    line("authorizationStatus before = \(SFSpeechRecognizer.authorizationStatus().rawValue)")
    await dictate("ru.m4a", "ru-RU")
    await dictate("ru.ogg", "ru-RU")
    await dictate("en.m4a", "en-US")
    await dictate("en.opus.caf", "en-US")
    await dictate("kk_reading_uz.m4a", "ru-RU")
    await dictate("kk_reading_uz.m4a", "tr-TR")
    await transcribeST("en.m4a", "en-US")
    line("authorizationStatus after = \(SFSpeechRecognizer.authorizationStatus().rawValue)")
  }
  sem.signal()
}
sem.wait()
