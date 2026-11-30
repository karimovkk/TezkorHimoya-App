import Foundation
import AVFoundation
import AudioToolbox
import UniformTypeIdentifiers

func line(_ s: String) { print(s); fflush(stdout) }
let types = AVURLAsset.audiovisualTypes().map { $0.rawValue }
line("AVURLAsset.audiovisualTypes count=\(types.count); webm/ogg/opus/matroska related: \(types.filter { $0.lowercased().contains("webm") || $0.lowercased().contains("ogg") || $0.lowercased().contains("opus") || $0.lowercased().contains("matroska") || $0.lowercased().contains("mkv") })")
let mimes = AVURLAsset.audiovisualMIMETypes()
line("AVURLAsset MIME related: \(mimes.filter { $0.contains("webm") || $0.contains("ogg") || $0.contains("opus") || $0.contains("matroska") })")
line("AVURLAsset.isPlayableExtendedMIMEType audio/webm;codecs=opus = \(AVURLAsset.isPlayableExtendedMIMEType("audio/webm; codecs=\"opus\""))  audio/ogg;codecs=opus = \(AVURLAsset.isPlayableExtendedMIMEType("audio/ogg; codecs=\"opus\""))  audio/mp4;codecs=mp4a.40.2 = \(AVURLAsset.isPlayableExtendedMIMEType("audio/mp4; codecs=\"mp4a.40.2\""))  audio/mp4;codecs=opus = \(AVURLAsset.isPlayableExtendedMIMEType("audio/mp4; codecs=\"opus\""))")
// AudioFile readable types
var size: UInt32 = 0
AudioFileGetGlobalInfoSize(kAudioFileGlobalInfo_ReadableTypes, 0, nil, &size)
var arr = [UInt32](repeating: 0, count: Int(size) / 4)
AudioFileGetGlobalInfo(kAudioFileGlobalInfo_ReadableTypes, 0, nil, &size, &arr)
func fourcc(_ v: UInt32) -> String { String(bytes: [24, 16, 8, 0].map { UInt8((v >> $0) & 0xff) }, encoding: .ascii) ?? "\(v)" }
line("AudioFile readable types: \(arr.map(fourcc).joined(separator: ","))")
var extSize: UInt32 = 0
AudioFileGetGlobalInfoSize(kAudioFileGlobalInfo_AllExtensions, 0, nil, &extSize)
var exts: Unmanaged<CFArray>?
var s2 = UInt32(MemoryLayout<Unmanaged<CFArray>?>.size)
AudioFileGetGlobalInfo(kAudioFileGlobalInfo_AllExtensions, 0, nil, &s2, &exts)
if let e = exts?.takeRetainedValue() as? [String] { line("AudioFile extensions: \(e.sorted().joined(separator: ","))") }

let dir = CommandLine.arguments[1]
let sem = DispatchSemaphore(value: 0)
Task {
  for name in ["ru.m4a", "ru.wav", "ru.opus.caf", "ru.ogg", "ru.webm", "ru.aiff"] {
    let url = URL(fileURLWithPath: dir + "/" + name)
    var r = "\(name): "
    do {
      let f = try AVAudioFile(forReading: url)
      r += "AVAudioFile OK fmt=\(f.fileFormat.settings[AVFormatIDKey] ?? "?") sr=\(f.processingFormat.sampleRate) frames=\(f.length) (\(String(format: "%.1f", Double(f.length)/f.processingFormat.sampleRate)) s)"
    } catch { r += "AVAudioFile FAIL (\((error as NSError).domain) \((error as NSError).code))" }
    let asset = AVURLAsset(url: url)
    do {
      let tracks = try await asset.loadTracks(withMediaType: .audio)
      let dur = try await asset.load(.duration)
      r += " | AVURLAsset audio tracks=\(tracks.count) dur=\(String(format: "%.1f", dur.seconds))"
      if let t = tracks.first {
        let reader = try AVAssetReader(asset: asset)
        let out = AVAssetReaderTrackOutput(track: t, outputSettings: [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 16000, AVNumberOfChannelsKey: 1, AVLinearPCMBitDepthKey: 16, AVLinearPCMIsFloatKey: false, AVLinearPCMIsBigEndianKey: false, AVLinearPCMIsNonInterleaved: false])
        reader.add(out); reader.startReading()
        var bytes = 0
        while let sb = out.copyNextSampleBuffer() { bytes += CMSampleBufferGetTotalSampleSize(sb) }
        r += " AVAssetReader PCM16k=\(bytes / 2) samples status=\(reader.status.rawValue)"
      }
    } catch { r += " | AVURLAsset FAIL (\((error as NSError).domain) \((error as NSError).code) \(error.localizedDescription))" }
    line(r)
  }
  sem.signal()
}
sem.wait()
