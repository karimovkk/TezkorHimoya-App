import Foundation
import Speech
import AVFoundation
let path = CommandLine.arguments[1], lang = CommandLine.arguments[2]
let sem = DispatchSemaphore(value: 0)
Task {
  if #available(macOS 26, *) {
    do {
      let t0 = Date()
      guard let loc = await DictationTranscriber.supportedLocale(equivalentTo: Locale(identifier: lang)) else { print("unsupported_language"); sem.signal(); return }
      let tr = DictationTranscriber(locale: loc, contentHints: [], transcriptionOptions: [.punctuation], reportingOptions: [], attributeOptions: [.transcriptionConfidence])
      let f = try AVAudioFile(forReading: URL(fileURLWithPath: path))
      let c = Task { () -> String in var t = AttributedString(""); for try await r in tr.results where r.isFinal { t += r.text }; return String(t.characters) }
      _ = try await SpeechAnalyzer(inputAudioFile: f, modules: [tr], finishAfterFile: true)
      print("\(path.split(separator: "/").last!) [\(loc.identifier)] \(String(format: "%.2f", Date().timeIntervalSince(t0)))s → \(try await c.value)")
    } catch { print("ERROR \((error as NSError).domain) \((error as NSError).code)") }
  }
  sem.signal()
}
sem.wait()
