import Foundation
import Speech
import AVFoundation
let path = CommandLine.arguments[1]
let sem = DispatchSemaphore(value: 0)
Task {
  if #available(macOS 26, *) {
    let loc = await DictationTranscriber.supportedLocale(equivalentTo: Locale(identifier: "ru-RU"))!
    let configs: [(String, DictationTranscriber)] = [
      ("longDictation", DictationTranscriber(locale: loc, preset: .longDictation)),
      ("shortDictation", DictationTranscriber(locale: loc, preset: .shortDictation)),
      ("custom punctuation+farField", DictationTranscriber(locale: loc, contentHints: [], transcriptionOptions: [.punctuation], reportingOptions: [], attributeOptions: [.transcriptionConfidence])),
    ]
    for (name, tr) in configs {
      do {
        let f = try AVAudioFile(forReading: URL(fileURLWithPath: path))
        let c = Task { () -> (String, Double) in var t = AttributedString(""); var conf: [Double] = []
          for try await r in tr.results where r.isFinal { t += r.text; for run in r.text.runs { if let v = run.transcriptionConfidence { conf.append(v) } } }
          return (String(t.characters), conf.isEmpty ? -1 : conf.reduce(0, +) / Double(conf.count)) }
        _ = try await SpeechAnalyzer(inputAudioFile: f, modules: [tr], finishAfterFile: true)
        let (text, conf) = try await c.value
        print("\(name): conf=\(String(format: "%.2f", conf)) → \(text)")
      } catch { print("\(name): ERROR \((error as NSError).code) \(error.localizedDescription)") }
    }
  }
  sem.signal()
}
sem.wait()
