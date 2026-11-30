// Uchrashuv fon effekti — native yadroni (ios/Runner/CallBackgroundEngine.swift) Mac'da tekshiradi:
// haqiqiy suratdagi odam, kamera kadridagidek NV12 bufer va 4 xil burilish, ilovaning o'z fonlari (PNG).
// Ishga tushirish: tool/call_background/run.sh  (natija — build/call_background/*.png).
import CoreImage
import CoreVideo
import Foundation
import ImageIO

let args = CommandLine.arguments
guard args.count >= 4 else {
  print("usage: harness <photo> <outDir> <backdropDir>")
  exit(2)
}
let photoURL = URL(fileURLWithPath: args[1])
let outDir = URL(fileURLWithPath: args[2])
let backdropDir = URL(fileURLWithPath: args[3])
let raw = CIContext(options: [.workingColorSpace: NSNull(), .outputColorSpace: NSNull()])
var failures = 0

func check(_ ok: Bool, _ what: String) {
  if !ok {
    failures += 1
    print("FAIL: \(what)")
  }
}

func save(_ image: CIImage, _ name: String) {
  let url = outDir.appendingPathComponent(name)
  try? CIContext().writePNGRepresentation(
    of: CallBackgroundEngine.atOrigin(image), to: url, format: .RGBA8,
    colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!)
}

/// Kamera kadridagidek NV12 (420f, BT.709 belgilari bilan).
func nv12(_ image: CIImage) -> CVPixelBuffer {
  let img = CallBackgroundEngine.atOrigin(image)
  let w = Int(img.extent.width), h = Int(img.extent.height)
  let pool = CallBackgroundEngine.makePool(w, h, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange)!
  let buffer = CallBackgroundEngine.makeBuffer(pool)!
  CVBufferSetAttachment(buffer, kCVImageBufferYCbCrMatrixKey, kCVImageBufferYCbCrMatrix_ITU_R_709_2, .shouldPropagate)
  CVBufferSetAttachment(buffer, kCVImageBufferColorPrimariesKey, kCVImageBufferColorPrimaries_ITU_R_709_2, .shouldPropagate)
  CVBufferSetAttachment(
    buffer, kCVImageBufferTransferFunctionKey, kCVImageBufferTransferFunction_ITU_R_709_2, .shouldPropagate)
  raw.render(img, to: buffer, bounds: CGRect(x: 0, y: 0, width: w, height: h), colorSpace: nil)
  return buffer
}

func fitted(_ image: CIImage, _ crop: CGRect, _ w: CGFloat, _ h: CGFloat) -> CIImage {
  var img = CallBackgroundEngine.atOrigin(image.cropped(to: crop.intersection(image.extent)))
  img = img.transformed(by: CGAffineTransform(scaleX: w / img.extent.width, y: h / img.extent.height))
  return CallBackgroundEngine.atOrigin(img).cropped(to: CGRect(x: 0, y: 0, width: w, height: h))
}

// 1) a / b tartibi (CIDivideBlendMode).
do {
  let a = CIImage(color: CIColor(red: 0.2, green: 0.2, blue: 0.2)).cropped(to: CGRect(x: 0, y: 0, width: 4, height: 4))
  let b = CIImage(color: CIColor(red: 0.5, green: 0.5, blue: 0.5)).cropped(to: CGRect(x: 0, y: 0, width: 4, height: 4))
  var px = [Float](repeating: 0, count: 4)
  raw.render(
    CallBackgroundEngine.divide(a, by: b), toBitmap: &px, rowBytes: 16, bounds: CGRect(x: 0, y: 0, width: 1, height: 1),
    format: .RGBAf, colorSpace: nil)
  check(abs(px[0] - 0.4) < 0.02, "divide 0.2/0.5 = \(px[0])")
}

guard let photo = CIImage(contentsOf: photoURL) else {
  print("FAIL: photo")
  exit(1)
}
// Bannerdagi odam (tik kadr 360×640) va ikkalasi (yotiq kadr 640×360).
let portrait = fitted(photo, CGRect(x: 1255, y: 0, width: 408, height: photo.extent.height), 360, 640)
let landscape = fitted(photo, CGRect(x: 1100, y: 0, width: 1070, height: photo.extent.height), 640, 360)
save(portrait, "call_bg_input.png")

var modes: [(String, CallBackgroundConfig.Mode, CIImage?)] = [
  ("blur_light", .blurLight, nil), ("blur", .blur, nil),
]
for name in ["studio", "office", "brand", "warm"] {
  let url = backdropDir.appendingPathComponent("\(name).png")
  guard let data = try? Data(contentsOf: url), let image = CIImage(data: data) else {
    check(false, "backdrop \(name)")
    continue
  }
  modes.append(("bg_\(name)", .image, image))
}

let config = CallBackgroundConfig()
// 2) Effekt o'chiq — kadr o'zgarmasdan o'tadi.
config.set(.none, image: nil)
check(CallBackgroundEngine(config: config).process(nv12(portrait.oriented(.left)), orientation: .right) == nil, "none")

// 3) Har effekt, tik telefon (sensor kadri yotiq, burilish 90°).
let sensor = nv12(portrait.oriented(.left))
for (name, mode, image) in modes {
  config.set(mode, image: image)
  let engine = CallBackgroundEngine(config: config)
  var out: CVPixelBuffer?
  for _ in 0..<3 { out = engine.process(sensor, orientation: .right) }
  guard let o = out else {
    check(false, "\(name): no frame")
    continue
  }
  check(CVPixelBufferGetWidth(o) == 640 && CVPixelBufferGetHeight(o) == 360, "\(name): size")
  check(CVPixelBufferGetPixelFormatType(o) == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, "\(name): format")
  save(CIImage(cvPixelBuffer: o).oriented(.right), "call_bg_\(name).png")
}

// 4) Burilishlar: 0° (yotiq), 180° (teskari yotiq), 270° (teskari tik) — odam tik va o'z joyida.
config.set(.blur, image: nil)
for (name, source, orientation) in [
  ("rot0", landscape, CGImagePropertyOrientation.up),
  ("rot180", landscape.oriented(.down), .down),
  ("rot270", portrait.oriented(.right), .left),
] {
  let engine = CallBackgroundEngine(config: config)
  let buffer = nv12(source)
  var out: CVPixelBuffer?
  for _ in 0..<3 { out = engine.process(buffer, orientation: orientation) }
  guard let o = out else {
    check(false, "\(name): no frame")
    continue
  }
  check(CVPixelBufferGetWidth(o) == CVPixelBufferGetWidth(buffer), "\(name): size")
  save(CIImage(cvPixelBuffer: o).oriented(orientation), "call_bg_\(name).png")
}

// 5) Tezlik (bu Mac'da; iPhone'da yadro sekin bo'lsa sifatni o'zi pasaytiradi).
for (name, mode, image) in modes where name == "blur" || name == "bg_office" {
  config.set(mode, image: image)
  let engine = CallBackgroundEngine(config: config)
  for _ in 0..<5 { _ = engine.process(sensor, orientation: .right) }
  let started = CFAbsoluteTimeGetCurrent()
  for _ in 0..<60 { _ = engine.process(sensor, orientation: .right) }
  print(String(format: "%@: %.1f ms/kadr", name, (CFAbsoluteTimeGetCurrent() - started) * 1000 / 60))
}

print(failures == 0 ? "OK" : "FAILURES: \(failures)")
exit(failures == 0 ? 0 : 1)
