import Foundation
import Speech
import AVFoundation

func line(_ s: String) { print(s); fflush(stdout) }

let wanted = ["uz-UZ", "uz", "uz-Latn-UZ", "uz-Cyrl-UZ", "ru-RU", "ru", "en-US", "en-GB", "kk-KZ", "tr-TR", "uk-UA", "ky-KG", "tg-TJ"]

line("== OS: \(ProcessInfo.processInfo.operatingSystemVersionString)")
line("== SFSpeechRecognizer.authorizationStatus = \(SFSpeechRecognizer.authorizationStatus().rawValue) (0 notDetermined,1 denied,2 restricted,3 authorized)")
let sf = SFSpeechRecognizer.supportedLocales().map { $0.identifier }.sorted()
line("== SFSpeechRecognizer.supportedLocales (\(sf.count)): \(sf.joined(separator: ", "))")
let sfLangs = Set(SFSpeechRecognizer.supportedLocales().compactMap { $0.language.languageCode?.identifier })
line("== SF language codes: \(sfLangs.sorted().joined(separator: ","))")
for id in wanted {
  if let r = SFSpeechRecognizer(locale: Locale(identifier: id)) {
    line("SF \(id): exists, locale=\(r.locale.identifier) onDevice=\(r.supportsOnDeviceRecognition) isAvailable=\(r.isAvailable)")
  } else {
    line("SF \(id): nil (unsupported)")
  }
}
// on-device subset
var onDev: [String] = []
for loc in SFSpeechRecognizer.supportedLocales() {
  if let r = SFSpeechRecognizer(locale: loc), r.supportsOnDeviceRecognition { onDev.append(loc.identifier) }
}
line("== SF on-device locales (\(onDev.count)): \(onDev.sorted().joined(separator: ", "))")

let sem = DispatchSemaphore(value: 0)
Task {
  if #available(macOS 26, *) {
    line("== SpeechTranscriber.isAvailable = \(SpeechTranscriber.isAvailable)")
    let st = await SpeechTranscriber.supportedLocales.map { $0.identifier(.bcp47) }.sorted()
    line("== SpeechTranscriber.supportedLocales (\(st.count)): \(st.joined(separator: ", "))")
    let sti = await SpeechTranscriber.installedLocales.map { $0.identifier(.bcp47) }.sorted()
    line("== SpeechTranscriber.installedLocales (\(sti.count)): \(sti.joined(separator: ", "))")
    let dt = await DictationTranscriber.supportedLocales.map { $0.identifier(.bcp47) }.sorted()
    line("== DictationTranscriber.supportedLocales (\(dt.count)): \(dt.joined(separator: ", "))")
    let dti = await DictationTranscriber.installedLocales.map { $0.identifier(.bcp47) }.sorted()
    line("== DictationTranscriber.installedLocales (\(dti.count)): \(dti.joined(separator: ", "))")
    for id in wanted {
      let loc = Locale(identifier: id)
      let eqS = await SpeechTranscriber.supportedLocale(equivalentTo: loc)
      let eqD = await DictationTranscriber.supportedLocale(equivalentTo: loc)
      var sStatus = "-"
      if let e = eqS {
        let t = SpeechTranscriber(locale: e, preset: .transcription)
        sStatus = "\(await AssetInventory.status(forModules: [t]))"
      }
      var dStatus = "-"
      if let e = eqD {
        let t = DictationTranscriber(locale: e, preset: .longDictation)
        dStatus = "\(await AssetInventory.status(forModules: [t]))"
      }
      line("ST \(id): equiv=\(eqS?.identifier ?? "nil") asset=\(sStatus) | DT equiv=\(eqD?.identifier ?? "nil") asset=\(dStatus)")
    }
    line("== AssetInventory.maximumReservedLocales = \(AssetInventory.maximumReservedLocales)")
    let reserved = await AssetInventory.reservedLocales.map { $0.identifier }
    line("== AssetInventory.reservedLocales = \(reserved)")
  } else {
    line("SpeechAnalyzer API not available on this OS")
  }
  sem.signal()
}
sem.wait()
