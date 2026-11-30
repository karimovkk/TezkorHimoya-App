import CoreImage
import CoreVideo
import Foundation
import ImageIO
import Metal
import QuartzCore
import Vision

/// Uchrashuvdagi fon effekti — tanlangan effekt. Hamma kamera ishlovchilari uchun bitta: kanaldan (asosiy oqim)
/// yoziladi, kadr navbatidan o'qiladi.
final class CallBackgroundConfig {
  enum Mode: Equatable {
    case none
    case blurLight
    case blur
    case image
  }

  struct Snapshot {
    let mode: Mode
    let image: CIImage?
    let version: Int
  }

  static let shared = CallBackgroundConfig()

  private let lock = NSLock()
  private var mode: Mode = .none
  private var image: CIImage?
  private var version = 0

  func set(_ mode: Mode, image: CIImage?) {
    lock.lock()
    defer { lock.unlock() }
    self.mode = mode
    self.image = mode == .image ? image : nil
    version &+= 1
  }

  func snapshot() -> Snapshot {
    lock.lock()
    defer { lock.unlock() }
    return Snapshot(mode: mode, image: image, version: version)
  }
}

/// Uchrashuvdagi fon effekti (2026-11-28, egasi: "Google Meet'dagidek fon — xiralashtirish, virtual fon, har xil
/// effektlar, tiniq, xatosiz") — kadr ishlovchisi. WebRTC va Flutter'siz (macOS'da ham sinaladi).
///
/// Kamera kadri (`CVPixelBuffer`, odatda NV12) → odam niqobi (Vision `VNGeneratePersonSegmentationRequest`) → fon
/// xiralashtiriladi yoki rasm bilan almashadi (Core Image, GPU) → xuddi shu format va o'lchamdagi yangi kadr.
///
/// - Niqob tik ko'rinishda olinadi: kadr burilishi bo'yicha avval tik qilinadi, kichik nusxasi Vision'ga beriladi,
///   natija qaytadan sensor yo'nalishiga buriladi — Vision niqobining yo'nalishi taxmin qilinmaydi.
/// - Chet tiniq: niqob yengil yumshatilib, keyin kontrasti oshiriladi (soch va yelka chizig'i zinapoyasiz).
/// - Xiralashtirishda odam rangi fonga "oqib" chiqmaydi: fon odamsiz xiralashtiriladi (fon / fon og'irligi).
/// - Niqob hali yo'q (birinchi kadr, Vision xatosi) — butun kadr kuchli xira: haqiqiy fon hech qachon ochilmaydi.
/// - Sekin telefonda sifat o'zi pasayadi: balanced → fast → niqob har ikkinchi kadrda.
///
/// Bitta navbatdan chaqiriladi (kamera kadri navbati). Kadrlar saqlanmaydi va log qilinmaydi.
final class CallBackgroundEngine {
  /// Telefon fon effektini ko'tara oladimi (GPU bor; odam niqobi — iOS 15+).
  static var isSupported: Bool { MTLCreateSystemDefaultDevice() != nil }

  /// Vision'ga beriladigan nusxaning uzun tomoni.
  static let segmentSide: CGFloat = 512

  /// Niqob chetini tiniqlash: shu oraliq 0…1 ga cho'ziladi.
  static let edgeLow: CGFloat = 0.3
  static let edgeHigh: CGFloat = 0.8

  /// Xiralik kuchi (qisqa tomonga nisbatan): yengil ≈ 8 px, kuchli ≈ 22 px (360p da).
  static let blurScale: CGFloat = 0.062
  static let lightStrength: CGFloat = 0.36

  private let config: CallBackgroundConfig
  private let context: CIContext
  private let request: VNGeneratePersonSegmentationRequest
  private var sequence = VNSequenceRequestHandler()

  private var outPool: CVPixelBufferPool?
  private var outKey = (w: 0, h: 0, format: OSType(0))
  private var segPool: CVPixelBufferPool?
  private var segKey = (w: 0, h: 0)
  private var lastMask: CVPixelBuffer?
  private var backdrop: (version: Int, w: Int, h: Int, image: CIImage)?

  private var frame = 0
  private var samples = 0
  private var averageMs = 0.0
  private(set) var segmentEvery = 1

  var quality: VNGeneratePersonSegmentationRequest.QualityLevel { request.qualityLevel }

  init(config: CallBackgroundConfig = .shared, device: MTLDevice? = MTLCreateSystemDefaultDevice()) {
    self.config = config
    // Rang boshqaruvi yo'q: kamera qiymatlari o'zgarmasdan qaytadi (rang siljimaydi, tezroq).
    let options: [CIContextOption: Any] = [
      .workingColorSpace: NSNull(),
      .outputColorSpace: NSNull(),
      .cacheIntermediates: false,
    ]
    if let device {
      context = CIContext(mtlDevice: device, options: options)
    } else {
      context = CIContext(options: options)
    }
    request = VNGeneratePersonSegmentationRequest()
    request.qualityLevel = .balanced
    request.outputPixelFormat = kCVPixelFormatType_OneComponent8
  }

  /// Kadrni ishlaydi. nil — effekt o'chiq yoki yangi kadr yasab bo'lmadi (asl kadr ketadi).
  func process(_ source: CVPixelBuffer, orientation: CGImagePropertyOrientation) -> CVPixelBuffer? {
    let snap = config.snapshot()
    guard snap.mode != .none else {
      lastMask = nil
      return nil
    }
    let started = CACurrentMediaTime()
    let width = CVPixelBufferGetWidth(source)
    let height = CVPixelBufferGetHeight(source)
    guard width > 0, height > 0,
      let out = output(width: width, height: height, format: CVPixelBufferGetPixelFormatType(source))
    else { return nil }

    let upright = Self.atOrigin(CIImage(cvPixelBuffer: source).oriented(orientation))
    let extent = upright.extent
    let composed: CIImage
    if let mask = segmentationMask(of: upright) {
      let background: CIImage
      switch snap.mode {
      case .image:
        background = backdropImage(snap, size: extent.size) ?? blurredBackground(upright, mask: mask, strength: 1)
      case .blurLight:
        background = blurredBackground(upright, mask: mask, strength: Self.lightStrength)
      default:
        background = blurredBackground(upright, mask: mask, strength: 1)
      }
      composed = upright.applyingFilter(
        "CIBlendWithRedMask",
        parameters: [kCIInputBackgroundImageKey: background, kCIInputMaskImageKey: mask]
      )
    } else {
      // Niqob yo'q — haqiqiy fon ochilmasin: butun kadr kuchli xira.
      composed = Self.blur(upright, sigma: Self.sigma(extent, strength: 1.4), extent: extent)
    }
    let final = Self.atOrigin(composed.cropped(to: extent).oriented(Self.inverse(orientation)))
    // Rang matritsasi (709/601, diapazon) manbadagidek — RGB → YCbCr to'g'ri qaytadi.
    CVBufferPropagateAttachments(source, out)
    context.render(final, to: out, bounds: CGRect(x: 0, y: 0, width: width, height: height), colorSpace: nil)
    adapt(ms: (CACurrentMediaTime() - started) * 1000)
    return out
  }

  // MARK: - Niqob

  private func segmentationMask(of upright: CIImage) -> CIImage? {
    frame &+= 1
    if lastMask == nil || frame % segmentEvery == 0, let small = smallCopy(of: upright) {
      do {
        try sequence.perform([request], on: small, orientation: .up)
        if let mask = request.results?.first?.pixelBuffer { lastMask = mask }
      } catch {
        // Shu kadr — oldingi niqob bilan (bo'lmasa — butun kadr xira).
      }
    }
    guard let buffer = lastMask else { return nil }
    let extent = upright.extent
    var mask = CIImage(cvPixelBuffer: buffer)
    guard mask.extent.width > 0, mask.extent.height > 0 else { return nil }
    mask = Self.atOrigin(mask).transformed(
      by: CGAffineTransform(scaleX: extent.width / mask.extent.width, y: extent.height / mask.extent.height)
    )
    let soft = max(0.8, min(extent.width, extent.height) / 360 * 1.1)
    let gain = 1 / (Self.edgeHigh - Self.edgeLow)
    mask = mask.clampedToExtent().applyingGaussianBlur(sigma: soft).cropped(to: extent)
    return mask.applyingFilter(
      "CIColorMatrix",
      parameters: [
        "inputRVector": CIVector(x: gain, y: 0, z: 0, w: 0),
        "inputGVector": CIVector(x: gain, y: 0, z: 0, w: 0),
        "inputBVector": CIVector(x: gain, y: 0, z: 0, w: 0),
        "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1),
        "inputBiasVector": CIVector(x: -Self.edgeLow * gain, y: -Self.edgeLow * gain, z: -Self.edgeLow * gain, w: 0),
      ]
    ).applyingFilter("CIColorClamp")
  }

  /// Vision uchun kichik tik nusxa (uzun tomoni [segmentSide]).
  private func smallCopy(of upright: CIImage) -> CVPixelBuffer? {
    let e = upright.extent
    let k = min(1, Self.segmentSide / max(e.width, e.height))
    let w = max(16, Int((e.width * k).rounded()))
    let h = max(16, Int((e.height * k).rounded()))
    if segPool == nil || segKey != (w, h) {
      segPool = Self.makePool(w, h, kCVPixelFormatType_32BGRA)
      segKey = (w, h)
      // O'lcham o'zgardi (telefon burildi) — ketma-ketlik yangidan.
      sequence = VNSequenceRequestHandler()
      lastMask = nil
    }
    guard let pool = segPool, let buffer = Self.makeBuffer(pool) else { return nil }
    let scaled = upright.transformed(by: CGAffineTransform(scaleX: CGFloat(w) / e.width, y: CGFloat(h) / e.height))
    context.render(scaled, to: buffer, bounds: CGRect(x: 0, y: 0, width: w, height: h), colorSpace: nil)
    return buffer
  }

  // MARK: - Fon

  /// Odamsiz xiralashtirilgan fon: (kadr × fon og'irligi) va og'irlikning o'zi xiralashtirilib, bir-biriga
  /// bo'linadi — odam rangi fonga yoyilmaydi (chetida "soya" qolmaydi).
  private func blurredBackground(_ image: CIImage, mask: CIImage, strength: CGFloat) -> CIImage {
    let extent = image.extent
    let sigma = Self.sigma(extent, strength: strength)
    let weight = mask.applyingFilter(
      "CIColorMatrix",
      parameters: [
        "inputRVector": CIVector(x: -1, y: 0, z: 0, w: 0),
        "inputGVector": CIVector(x: -1, y: 0, z: 0, w: 0),
        "inputBVector": CIVector(x: -1, y: 0, z: 0, w: 0),
        "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1),
        "inputBiasVector": CIVector(x: 1, y: 1, z: 1, w: 0),
      ]
    )
    let backOnly = image.applyingFilter("CIMultiplyCompositing", parameters: [kCIInputBackgroundImageKey: weight])
    let numerator = Self.blur(backOnly, sigma: sigma, extent: extent)
    // Nolga bo'linmasin (odamning ichida og'irlik 0): kichik qo'shimcha.
    let denominator = Self.blur(weight, sigma: sigma, extent: extent).applyingFilter(
      "CIColorMatrix",
      parameters: ["inputBiasVector": CIVector(x: 0.004, y: 0.004, z: 0.004, w: 0)]
    )
    return Self.divide(numerator, by: denominator).applyingFilter("CIColorClamp").cropped(to: extent)
  }

  /// a / b (har kanal). `CIDivideBlendMode` — fon / rasm.
  static func divide(_ a: CIImage, by b: CIImage) -> CIImage {
    b.applyingFilter("CIDivideBlendMode", parameters: [kCIInputBackgroundImageKey: a])
  }

  /// Fon rasmi kadr o'lchamiga to'liq yoyiladi (o'rtadan kesiladi) va bir marta tayyor buferga chiziladi —
  /// har kadrda katta rasm qayta o'qilmaydi.
  private func backdropImage(_ snap: CallBackgroundConfig.Snapshot, size: CGSize) -> CIImage? {
    let w = Int(size.width.rounded())
    let h = Int(size.height.rounded())
    if let b = backdrop, b.version == snap.version, b.w == w, b.h == h { return b.image }
    guard let raw = snap.image, raw.extent.width > 0, raw.extent.height > 0, w > 0, h > 0 else { return nil }
    let source = Self.atOrigin(raw)
    let k = max(size.width / source.extent.width, size.height / source.extent.height)
    let scaled = source.transformed(by: CGAffineTransform(scaleX: k, y: k))
    let dx = (size.width - scaled.extent.width) / 2
    let dy = (size.height - scaled.extent.height) / 2
    let fitted = scaled.transformed(by: CGAffineTransform(translationX: dx, y: dy))
      .cropped(to: CGRect(origin: .zero, size: size))
    guard let pool = Self.makePool(w, h, kCVPixelFormatType_32BGRA), let buffer = Self.makeBuffer(pool) else {
      return fitted
    }
    context.render(fitted, to: buffer, bounds: CGRect(x: 0, y: 0, width: w, height: h), colorSpace: nil)
    let image = CIImage(cvPixelBuffer: buffer)
    backdrop = (snap.version, w, h, image)
    return image
  }

  // MARK: - Tezlik

  private func adapt(ms: Double) {
    samples += 1
    averageMs = samples == 1 ? ms : averageMs * 0.9 + ms * 0.1
    guard samples > 20 else { return }
    if averageMs > 26, request.qualityLevel == .balanced {
      request.qualityLevel = .fast
      samples = 0
    } else if averageMs > 30, segmentEvery == 1 {
      segmentEvery = 2
      samples = 0
    }
  }

  // MARK: - Yordamchilar

  private func output(width: Int, height: Int, format: OSType) -> CVPixelBuffer? {
    if outPool == nil || outKey.w != width || outKey.h != height || outKey.format != format {
      outPool = Self.makePool(width, height, format)
      outKey = (width, height, format)
    }
    guard let pool = outPool else { return nil }
    return Self.makeBuffer(pool)
  }

  /// Chorak o'lchamda xiralashtirish — tez va ko'zga farqsiz; keyin silliq kattalashadi.
  static func blur(_ image: CIImage, sigma: CGFloat, extent: CGRect) -> CIImage {
    let k: CGFloat = 0.25
    let small = image.transformed(by: CGAffineTransform(scaleX: k, y: k))
    let blurred = small.clampedToExtent().applyingGaussianBlur(sigma: max(0.5, sigma * k))
    return blurred.transformed(by: CGAffineTransform(scaleX: 1 / k, y: 1 / k)).cropped(to: extent)
  }

  static func sigma(_ extent: CGRect, strength: CGFloat) -> CGFloat {
    min(extent.width, extent.height) * blurScale * strength
  }

  static func atOrigin(_ image: CIImage) -> CIImage {
    let o = image.extent.origin
    return o == .zero ? image : image.transformed(by: CGAffineTransform(translationX: -o.x, y: -o.y))
  }

  /// Teskari burilish: `.right` (90° soat yo'nalishida) ↔ `.left`; 0° va 180° — o'ziga teskari.
  static func inverse(_ o: CGImagePropertyOrientation) -> CGImagePropertyOrientation {
    switch o {
    case .right: return .left
    case .left: return .right
    default: return o
    }
  }

  static func makePool(_ w: Int, _ h: Int, _ format: OSType) -> CVPixelBufferPool? {
    let attributes: [String: Any] = [
      kCVPixelBufferPixelFormatTypeKey as String: format,
      kCVPixelBufferWidthKey as String: w,
      kCVPixelBufferHeightKey as String: h,
      kCVPixelBufferIOSurfacePropertiesKey as String: [String: Any](),
      kCVPixelBufferMetalCompatibilityKey as String: true,
    ]
    let poolAttributes: [String: Any] = [kCVPixelBufferPoolMinimumBufferCountKey as String: 3]
    var pool: CVPixelBufferPool?
    CVPixelBufferPoolCreate(kCFAllocatorDefault, poolAttributes as CFDictionary, attributes as CFDictionary, &pool)
    return pool
  }

  static func makeBuffer(_ pool: CVPixelBufferPool) -> CVPixelBuffer? {
    var buffer: CVPixelBuffer?
    CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &buffer)
    return buffer
  }

  private static var warmed = false

  /// Model va GPU yo'llari oldindan yuklanadi — birinchi kamera kadrida qotish bo'lmasin. Ilova ishga tushgandan
  /// keyin bir marta (asosiy oqimdan chaqiriladi).
  static func prewarm(config: CallBackgroundConfig = .shared) {
    guard !warmed else { return }
    warmed = true
    DispatchQueue.global(qos: .utility).async {
      let engine = CallBackgroundEngine(config: config)
      guard let pool = makePool(320, 180, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange),
        let buffer = makeBuffer(pool)
      else { return }
      _ = engine.process(buffer, orientation: .right)
    }
  }
}
