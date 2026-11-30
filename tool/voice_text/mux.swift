// Remux Opus packets from a CAF (Apple encoder) into WebM (like Chrome MediaRecorder:
// unknown-size Segment/Cluster, no Cues) and Ogg Opus (like Firefox MediaRecorder).
import Foundation
import AudioToolbox

func readOpus(_ path: String) -> (packets: [Data], channels: Int, preSkip: Int, framesPerPacket: Int) {
  var file: AudioFileID?
  precondition(AudioFileOpenURL(URL(fileURLWithPath: path) as CFURL, .readPermission, 0, &file) == noErr)
  var asbd = AudioStreamBasicDescription(); var sz = UInt32(MemoryLayout.size(ofValue: asbd))
  AudioFileGetProperty(file!, kAudioFilePropertyDataFormat, &sz, &asbd)
  var count: UInt64 = 0; sz = 8
  AudioFileGetProperty(file!, kAudioFilePropertyAudioDataPacketCount, &sz, &count)
  var pti = AudioFilePacketTableInfo(); sz = UInt32(MemoryLayout.size(ofValue: pti))
  let ptiErr = AudioFileGetProperty(file!, kAudioFilePropertyPacketTableInfo, &sz, &pti)
  var maxSize: UInt32 = 0; sz = 4
  AudioFileGetProperty(file!, kAudioFilePropertyMaximumPacketSize, &sz, &maxSize)
  var packets: [Data] = []
  for i in 0..<Int64(count) {
    var bytes = UInt32(maxSize); var n: UInt32 = 1
    var buf = [UInt8](repeating: 0, count: Int(maxSize)); var desc = AudioStreamPacketDescription()
    AudioFileReadPacketData(file!, false, &bytes, &desc, i, &n, &buf)
    packets.append(Data(buf[0..<Int(bytes)]))
  }
  AudioFileClose(file!)
  let pre = ptiErr == noErr ? Int(pti.mPrimingFrames) : 312
  FileHandle.standardError.write("\(path): fmt=\(asbd.mFormatID == kAudioFormatOpus ? "opus" : "?") sr=\(asbd.mSampleRate) ch=\(asbd.mChannelsPerFrame) fpp=\(asbd.mFramesPerPacket) packets=\(count) priming=\(pre)\n".data(using: .utf8)!)
  return (packets, Int(asbd.mChannelsPerFrame), pre, Int(asbd.mFramesPerPacket))
}

func opusHead(channels: Int, preSkip: Int) -> Data {
  var d = Data("OpusHead".utf8); d.append(1); d.append(UInt8(channels))
  d.append(UInt8(preSkip & 0xff)); d.append(UInt8(preSkip >> 8))
  let sr: UInt32 = 48000; withUnsafeBytes(of: sr.littleEndian) { d.append(contentsOf: $0) }
  d.append(contentsOf: [0, 0]); d.append(0); return d
}

// ---------- WebM ----------
func vint(_ v: UInt64) -> Data { // EBML size
  for len in 1...8 { let maxv = (UInt64(1) << (7 * UInt64(len))) - 2; if v <= maxv {
    var d = Data(); let marker = UInt64(1) << (7 * UInt64(len))
    let val = v | marker; for i in (0..<len).reversed() { d.append(UInt8((val >> (8 * UInt64(i))) & 0xff)) }; return d } }
  fatalError()
}
func idBytes(_ id: UInt32) -> Data { var d = Data(); var started = false
  for s in stride(from: 24, through: 0, by: -8) { let b = UInt8((id >> UInt32(s)) & 0xff); if b != 0 || started { d.append(b); started = true } }; return d }
func el(_ id: UInt32, _ payload: Data) -> Data { idBytes(id) + vint(UInt64(payload.count)) + payload }
func uintEl(_ id: UInt32, _ v: UInt64) -> Data { var p = Data(); var started = false
  for s in stride(from: 56, through: 0, by: -8) { let b = UInt8((v >> UInt64(s)) & 0xff); if b != 0 || started || s == 0 { p.append(b); started = true } }; return el(id, p) }
func strEl(_ id: UInt32, _ s: String) -> Data { el(id, Data(s.utf8)) }
func floatEl(_ id: UInt32, _ f: Double) -> Data { var p = Data(); withUnsafeBytes(of: f.bitPattern.bigEndian) { p.append(contentsOf: $0) }; return el(id, p) }
let unknownSize = Data([0x01, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff, 0xff])

func writeWebM(_ out: String, _ o: (packets: [Data], channels: Int, preSkip: Int, framesPerPacket: Int)) {
  var f = Data()
  f += el(0x1A45DFA3, uintEl(0x4286, 1) + uintEl(0x42F7, 1) + uintEl(0x42F2, 4) + uintEl(0x42F3, 8) + strEl(0x4282, "webm") + uintEl(0x4287, 4) + uintEl(0x4285, 2))
  f += idBytes(0x18538067) + unknownSize
  f += el(0x1549A966, uintEl(0x2AD7B1, 1_000_000) + strEl(0x4D80, "probe") + strEl(0x5741, "probe"))
  let audio = el(0xE1, floatEl(0xB5, 48000) + uintEl(0x9F, UInt64(o.channels)))
  let track = el(0xAE, uintEl(0xD7, 1) + uintEl(0x73C5, 1) + uintEl(0x83, 2) + strEl(0x86, "A_OPUS") + el(0x63A2, opusHead(channels: o.channels, preSkip: o.preSkip)) + audio)
  f += el(0x1654AE6B, track)
  // clusters of ~1 s like Chrome
  var t = 0 // ms
  var i = 0
  let msPerPacket = o.framesPerPacket * 1000 / 48000
  while i < o.packets.count {
    let clusterStart = t
    var cl = idBytes(0x1F43B675) + unknownSize + uintEl(0xE7, UInt64(clusterStart))
    while i < o.packets.count && t - clusterStart < 1000 {
      var blk = Data([0x81]); let rel = Int16(t - clusterStart)
      withUnsafeBytes(of: rel.bigEndian) { blk.append(contentsOf: $0) }; blk.append(0x80); blk += o.packets[i]
      cl += el(0xA3, blk); t += msPerPacket; i += 1
    }
    f += cl
  }
  try! f.write(to: URL(fileURLWithPath: out))
}

// ---------- Ogg ----------
var crcTable: [UInt32] = (0..<256).map { i -> UInt32 in var r = UInt32(i) << 24
  for _ in 0..<8 { r = (r & 0x80000000) != 0 ? (r << 1) ^ 0x04C11DB7 : r << 1 }; return r }
func oggCRC(_ d: Data) -> UInt32 { var c: UInt32 = 0; for b in d { c = (c << 8) ^ crcTable[Int(((c >> 24) & 0xff) ^ UInt32(b))] }; return c }
var seq: UInt32 = 0
func page(_ packets: [Data], granule: Int64, flags: UInt8) -> Data {
  var segs: [UInt8] = []; var body = Data()
  for p in packets { var n = p.count; while n >= 255 { segs.append(255); n -= 255 }; segs.append(UInt8(n)); body += p }
  var h = Data("OggS".utf8); h.append(0); h.append(flags)
  withUnsafeBytes(of: granule.littleEndian) { h.append(contentsOf: $0) }
  let serial: UInt32 = 0x1234ABCD; withUnsafeBytes(of: serial.littleEndian) { h.append(contentsOf: $0) }
  withUnsafeBytes(of: seq.littleEndian) { h.append(contentsOf: $0) }; seq += 1
  h.append(contentsOf: [0, 0, 0, 0]); h.append(UInt8(segs.count)); h.append(contentsOf: segs)
  var pg = h + body; let c = oggCRC(pg)
  pg.replaceSubrange(22..<26, with: withUnsafeBytes(of: c.littleEndian) { Data($0) }); return pg
}
func writeOgg(_ out: String, _ o: (packets: [Data], channels: Int, preSkip: Int, framesPerPacket: Int)) {
  seq = 0
  var f = page([opusHead(channels: o.channels, preSkip: o.preSkip)], granule: 0, flags: 0x02)
  var tags = Data("OpusTags".utf8); let vendor = Data("probe".utf8)
  withUnsafeBytes(of: UInt32(vendor.count).littleEndian) { tags.append(contentsOf: $0) }; tags += vendor
  withUnsafeBytes(of: UInt32(0).littleEndian) { tags.append(contentsOf: $0) }
  f += page([tags], granule: 0, flags: 0)
  var granule = Int64(0); var i = 0
  while i < o.packets.count {
    let chunk = Array(o.packets[i..<min(i + 50, o.packets.count)]); i += chunk.count
    granule += Int64(chunk.count * o.framesPerPacket)
    f += page(chunk, granule: granule, flags: i >= o.packets.count ? 0x04 : 0)
  }
  try! f.write(to: URL(fileURLWithPath: out))
}

for base in CommandLine.arguments.dropFirst() {
  let o = readOpus(base + ".opus.caf")
  writeWebM(base + ".webm", o)
  writeOgg(base + ".ogg", o)
}
