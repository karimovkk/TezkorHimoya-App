# VoiceTextBridge.swift dagi o'girish mantig'ini (DictationJob va tillar holati)
# shu Mac'da, Apple'ning haqiqiy nutq modellari bilan tekshiradi — iPhone'siz.
# Flutter/UIKit qismlari chiqarib tashlanadi; fiksturalar — test/fixtures/voice.
#
#   python3 tool/voice_text/bridge_mac_check.py [uzun_ruscha_fayl.m4a]
#
# Kutiladi: ru/en matni to'g'ri, kk_reading_uz (ruscha model) ishonchi < 0,5,
# uz-UZ → unsupported_language, bekor qilish ~0,1 s ichida, CAPS en/ru ready.
# Faqat macOS 26+ (Xcode 26+); natija faqat ekranga chiqadi.
import pathlib, subprocess, sys, tempfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
src = (ROOT / 'ios' / 'Runner' / 'VoiceTextBridge.swift').read_text()
caps_start = src.index('  @available(iOS 26, *)\n  private static func languageStates()')
caps_end = src.index("  // MARK: - O'girish")
caps = src[caps_start:caps_end].replace('private static func', 'static func').replace(
    'for (code, tag) in tags', 'for (code, tag) in ["uz": "uz-UZ", "ru": "ru-RU", "en": "en-US"]')
job = src[src.index("/// Bitta ovozli xabarni o'girish (iOS 26+)."):].replace(
    'private final class DictationJob', 'final class DictationJob')
harness = '''import Foundation
import Speech
import AVFoundation
enum VoiceTextBridge {
  static let maxSeconds: Double = 900
  static let progressInterval: TimeInterval = 0.15
  static func error(_ code: String) -> String { "ERR:" + code }
}
enum Caps {
''' + caps + '}\n' + job + '''
@available(macOS 26, *)
func transcribe(_ path: String, _ tag: String, cancelAfter: Double? = nil) async -> (Any?, Double) {
  let t0 = Date()
  let reply: Any? = await withCheckedContinuation { c in
    let job = DictationJob(id: 1, url: URL(fileURLWithPath: path), tag: tag) { _, _ in }
    job.start { r in c.resume(returning: r) }
    if let s = cancelAfter { DispatchQueue.global().asyncAfter(deadline: .now() + s) { job.cancel() } }
  }
  return (reply, Date().timeIntervalSince(t0))
}
let dir = CommandLine.arguments[1]
let sem = DispatchSemaphore(value: 0)
Task {
  if #available(macOS 26, *) {
    print("CAPS", await Caps.languageStates())
    for (file, tag) in [("ru_from_webm.caf", "ru-RU"), ("en_from_webm.caf", "en-US"), ("en.m4a", "en-US"),
                        ("kk_reading_uz.m4a", "ru-RU"), ("ru.m4a", "uz-UZ")] {
      let (r, t) = await transcribe(dir + "/" + file, tag)
      print(file, tag, String(format: "%.2fs", t), String(describing: r))
    }
    if CommandLine.arguments.count > 2 {
      let (r, t) = await transcribe(CommandLine.arguments[2], "ru-RU", cancelAfter: 1.0)
      print("CANCEL after 1.0s", String(describing: r), String(format: "total %.2fs", t))
    }
  }
  sem.signal()
}
sem.wait()
'''
with tempfile.TemporaryDirectory() as tmp:
    swift = pathlib.Path(tmp) / 'harness.swift'
    binary = pathlib.Path(tmp) / 'harness'
    swift.write_text(harness)
    subprocess.run(['xcrun', 'swiftc', '-O', '-target', 'arm64-apple-macos26.0', '-swift-version', '5',
                    str(swift), '-o', str(binary)], check=True)
    subprocess.run([str(binary), str(ROOT / 'test' / 'fixtures' / 'voice'), *sys.argv[1:2]], check=True)
