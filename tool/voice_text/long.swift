import Foundation
import Speech
import AVFoundation
let path = CommandLine.arguments[1]
let sem = DispatchSemaphore(value: 0)
Task {
  if #available(macOS 26, *) {
    let t0 = Date()
    let loc = await DictationTranscriber.supportedLocale(equivalentTo: Locale(identifier: "ru-RU"))!
    let tr = DictationTranscriber(locale: loc, preset: .longDictation)
    let f = try! AVAudioFile(forReading: URL(fileURLWithPath: path))
    let c = Task { () -> (Int, Int) in var n = 0; var chars = 0; for try await r in tr.results where r.isFinal { n += 1; chars += r.text.characters.count }; return (n, chars) }
    _ = try! await SpeechAnalyzer(inputAudioFile: f, modules: [tr], finishAfterFile: true)
    let (n, chars) = try! await c.value
    print("audio \(String(format: "%.0f", Double(f.length)/f.processingFormat.sampleRate)) s → \(n) final segments, \(chars) chars in \(String(format: "%.1f", Date().timeIntervalSince(t0))) s")
  }
  sem.signal()
}
sem.wait()
