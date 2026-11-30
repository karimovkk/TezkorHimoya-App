import Foundation
import Speech
import AVFoundation
let path = CommandLine.arguments[1]
let sem = DispatchSemaphore(value: 0)
Task {
  if #available(macOS 26, *) {
    let loc = await DictationTranscriber.supportedLocale(equivalentTo: Locale(identifier: "ru-RU"))!
    // 1) start() variant, full run
    do {
      let m = DictationTranscriber(locale: loc, contentHints: [], transcriptionOptions: [.punctuation], reportingOptions: [], attributeOptions: [.transcriptionConfidence])
      let f = try AVAudioFile(forReading: URL(fileURLWithPath: path))
      let an = SpeechAnalyzer(modules: [m])
      let t0 = Date()
      let c = Task { () -> (Int, Double) in var n = 0; var last = 0.0; for try await r in m.results where r.isFinal { n += r.text.characters.count; last = r.range.end.seconds }; return (n, last) }
      try await an.start(inputAudioFile: f, finishAfterFile: true)
      let startReturned = Date().timeIntervalSince(t0)
      let (chars, end) = try await c.value
      print(String(format: "start(): returned after %.2fs; results done after %.2fs; chars=%d lastEnd=%.1fs", startReturned, Date().timeIntervalSince(t0), chars, end))
    } catch { print("start variant ERROR \((error as NSError).code) \(error)") }
    // 2) cancel after 1 s
    do {
      let m = DictationTranscriber(locale: loc, contentHints: [], transcriptionOptions: [.punctuation], reportingOptions: [], attributeOptions: [])
      let f = try AVAudioFile(forReading: URL(fileURLWithPath: path))
      let an = SpeechAnalyzer(modules: [m])
      let t0 = Date()
      let c = Task { () -> Int in var n = 0; do { for try await r in m.results where r.isFinal { n += r.text.characters.count } } catch { print("results loop threw: \((error as NSError).domain) \((error as NSError).code)") }; return n }
      try await an.start(inputAudioFile: f, finishAfterFile: true)
      try await Task.sleep(nanoseconds: 1_000_000_000)
      await an.cancelAndFinishNow()
      let n = await c.value
      print(String(format: "cancelAndFinishNow(): loop ended %.2fs after start, chars so far=%d", Date().timeIntervalSince(t0), n))
    } catch { print("cancel variant ERROR \((error as NSError).code) \(error)") }
  }
  sem.signal()
}
sem.wait()
