import AVFoundation
for p in CommandLine.arguments.dropFirst() {
  do { let f = try AVAudioFile(forReading: URL(fileURLWithPath: p))
    let buf = AVAudioPCMBuffer(pcmFormat: f.processingFormat, frameCapacity: AVAudioFrameCount(f.length))!
    try f.read(into: buf)
    var peak: Float = 0; if let ch = buf.floatChannelData?[0] { for i in 0..<Int(buf.frameLength) { peak = max(peak, abs(ch[i])) } }
    print("\(p.split(separator: "/").last!): OK frames=\(buf.frameLength) peak=\(peak)")
  } catch { print("\(p.split(separator: "/").last!): FAIL \((error as NSError).code)") }
}
