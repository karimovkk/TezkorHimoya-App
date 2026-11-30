import AVFoundation
import CoreImage
import Flutter
import ImageIO
import UIKit
import Vision
import VisionKit

/// Hujjatni skanerlash (VisionKit `VNDocumentCameraViewController` — iPhone'dagi "Notes" va
/// "Files" ilovalaridagi skanerning o'zi: chetlarni o'zi topadi, o'zi suratga oladi, kesish,
/// filtrlar — rangli / kulrang / oq-qora / surat, qayta olish, ko'p varaq) — kanal
/// `tezkor/doc_scanner` (Dart: `lib/core/doc_requests/doc_scanner.dart`).
///
/// - `isAvailable` → Bool (simulyatorda va kamerasiz qurilmada false).
/// - `scan {maxPages, quality}` → `{path, pages}` (bitta PDF, ilovaning vaqtinchalik
///   papkasida: `tmp/doc_scans/<uuid>/scan.pdf`) yoki nil (bekor qilindi). "Mijozdan hujjat
///   so'rash" (2026-11-21) shuni ishlatadi — javob shakli o'zgarmagan.
/// - `scanPages {maxPages, quality, maxSide}` → `{pages: [{path, width, height, bytes}], total}` —
///   har varaq alohida JPEG (`tmp/scan_pages/<uuid>/page_01.jpg`), ilova ularni ko'rib
///   chiqadi (tartib, burish, o'chirish), keyin o'zi PDF qiladi ("Hujjatni skanerlash",
///   sarlavhadagi kamera, 2026-11-21). `total` — skanerda olingan varaqlar (VisionKit'da
///   varaq chegarasi yo'q: `maxPages` dan ortig'i olinmaydi, ilova buni aytadi). Kamera
///   yopilib, varaqlar yozilayotganda Dart'ga `captured {pages, total}` yuboriladi — ilova
///   darhol ko'rib chiqish sahifasini ochadi (varaqlar o'rnida skelet).
/// - `importImages {paths, maxSide, quality, maxPages}` → `{pages: [...], total}` — galereyadan
///   tanlangan suratlar (Android ML Kit skanerida galereya tugmasi bor — iPhone'da ham shu
///   imkoniyat): surat ImageIO bilan kichraytirib o'qiladi (HEIC, 48 MP ham xotirani
///   to'ldirmaydi, EXIF burilishi qo'llanadi), hujjat chetlari Vision bilan topilsa
///   (`VNDetectDocumentSegmentationRequest`) — kesilib, perspektivasi to'g'rilanadi va
///   varaqda `original` (kesilmagan nusxa) ham bo'ladi; topilmasa — surat o'zi.
///   2026-11-24: kesilgan varaqda `corners` ham — topilgan chetlar asl suratda (0…1, chap yuqori
///   boshlang'ich; ilovadagi "Kesish"ning «Avto»si).
/// - `recognizeText {path, turns}` → `{text}` — sahifa matni (Vision `VNRecognizeTextRequest`,
///   telefonning o'zida; ilovadagi "Matnni olish").
/// - `segmentPerson {path, maxSide, outDir}` → `{image, mask, width, height, face?}` — hujjat uchun
///   surat (2026-11-24, "ID foto"): surat tik JPEG bo'lib, odam niqobi esa PNG (oq, alfa — odam;
///   Vision `VNGeneratePersonSegmentationRequest`, `.accurate`) bo'lib [outDir] ga yoziladi; `face` —
///   eng katta yuz qutisi (0…1, chap yuqori boshlang'ich). Odam topilmasa — `no_person`.
/// - `openSettings` → Bool: ilovaning tizim sozlamalari (kamera ruxsati uchun).
///
/// Kamera ruxsati skaner ochilishidan oldin tekshiriladi: so'ralmagan bo'lsa — tizim oynasi;
/// rad etilgan — `camera_denied`, cheklangan (ota-ona nazorati) — `camera_restricted`
/// (VisionKit ruxsatsiz qora ekran ko'rsatib qolardi).
///
/// Skaner bizsiz yopilsa (ilova qulfi qaytishda `dismissPresented` bilan yopadi — delegat
/// chaqirilmaydi), kutayotgan javob "bekor qilindi" (nil) bo'ladi — aks holda keyingi har
/// skan `busy` bo'lib qolardi.
///
/// Har varaq uzun tomoni bo'yicha kichraytiriladi (`scan` — ≤ 2200 px, `scanPages` —
/// `maxSide`, standart 2500 px; iPhone 11 Pro xotirasi), yo'nalishi "tik" qilib (EXIF
/// burilishsiz), sRGB'da yoziladi va JPEG (`quality`) bilan siqiladi; varaqlar navbat bilan,
/// bittadan ishlanadi (to'liq o'lchamdagi suratlar xotirada to'planmaydi). Xatolar: `busy`
/// (skaner allaqachon ochiq), `unavailable`, `no_window`, `camera_denied`,
/// `camera_restricted`, `write` (faylga yozib bo'lmadi), `scan` (skaner xatosi), `import`
/// (surat o'qilmadi). Hech narsa log qilinmaydi.
/// Ro'yxatdan o'tkazish — `AppDelegate.didInitializeImplicitFlutterEngine`.
final class DocScannerBridge: NSObject, FlutterPlugin, VNDocumentCameraViewControllerDelegate {
  private enum Mode { case pdf, pages }

  private var channel: FlutterMethodChannel?
  private var pending: FlutterResult?

  /// Ochiq skaner (kuchsiz havola: yopilgach o'zi yo'qoladi).
  private weak var scanner: VNDocumentCameraViewController?

  /// Skaner yopilgan, varaqlar fonda yozilmoqda — [pending] eskirgan emas.
  private var processing = false

  /// Kamera ruxsati so'ralmoqda (tizim oynasi ochiq).
  private var asking = false
  private var mode: Mode = .pdf
  private var maxPages = 20
  private var quality: CGFloat = 0.7
  private var maxSide: CGFloat = maxSidePx

  /// `scan` (PDF) varag'i rasmining eng uzun tomoni (piksel).
  static let maxSidePx: CGFloat = 2200

  /// `scanPages` varag'ining standart eng uzun tomoni (piksel).
  static let pageSidePx: CGFloat = 2500

  /// PDF varag'i eni (A4, pt).
  static let pageWidthPt: CGFloat = 595

  /// Varaqlarni yozish navbati (bittadan — xotira va issiqlik uchun).
  private static let work = DispatchQueue(label: "uz.tezkorhimoya.doc_scanner", qos: .userInitiated)

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "tezkor/doc_scanner", binaryMessenger: registrar.messenger())
    let bridge = DocScannerBridge()
    bridge.channel = channel
    registrar.addMethodCallDelegate(bridge, channel: channel)
    NotificationCenter.default.addObserver(
      bridge, selector: #selector(sceneDidActivate(_:)),
      name: UIScene.didActivateNotification, object: nil)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isAvailable":
      result(VNDocumentCameraViewController.isSupported)
    case "scan", "scanPages":
      start(call, result: result)
    case "importImages":
      importImages(call, result: result)
    case "recognizeText":
      recognizeText(call, result: result)
    case "segmentPerson":
      segmentPerson(call, result: result)
    case "openSettings":
      guard let url = URL(string: UIApplication.openSettingsURLString) else {
        result(false)
        return
      }
      UIApplication.shared.open(url, options: [:]) { ok in result(ok) }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func error(_ code: String) -> FlutterError { FlutterError(code: code, message: nil, details: nil) }

  private func start(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard VNDocumentCameraViewController.isSupported else {
      result(Self.error("unavailable"))
      return
    }
    dropStalePending()
    guard pending == nil, !asking else {
      result(Self.error("busy"))
      return
    }
    let args = call.arguments as? [String: Any] ?? [:]
    let pages = call.method == "scanPages"
    let options = (
      mode: pages ? Mode.pages : Mode.pdf,
      maxPages: max(1, min(50, (args["maxPages"] as? NSNumber)?.intValue ?? (pages ? 30 : 20))),
      quality: CGFloat(max(0.3, min(0.95, (args["quality"] as? NSNumber)?.doubleValue ?? (pages ? 0.8 : 0.7)))),
      maxSide: pages ? Self.side(args["maxSide"]) : Self.maxSidePx
    )
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized:
      present(options, result: result)
    case .notDetermined:
      asking = true
      AVCaptureDevice.requestAccess(for: .video) { granted in
        DispatchQueue.main.async {
          self.asking = false
          if granted {
            self.present(options, result: result)
          } else {
            result(Self.error("camera_denied"))
          }
        }
      }
    case .denied:
      result(Self.error("camera_denied"))
    case .restricted:
      result(Self.error("camera_restricted"))
    @unknown default:
      present(options, result: result)
    }
  }

  private func present(
    _ o: (mode: Mode, maxPages: Int, quality: CGFloat, maxSide: CGFloat),
    result: @escaping FlutterResult
  ) {
    guard pending == nil else {
      result(Self.error("busy"))
      return
    }
    guard Self.topController() != nil else {
      result(Self.error("no_window"))
      return
    }
    mode = o.mode
    maxPages = o.maxPages
    quality = o.quality
    maxSide = o.maxSide
    pending = result
    processing = false
    let vc = VNDocumentCameraViewController()
    vc.delegate = self
    vc.modalPresentationStyle = .fullScreen
    scanner = vc
    show(vc, attempt: 0)
  }

  /// Skanerni ko'rsatadi. Ustida hali yopilayotgan oyna bo'lsa (hozirgina yopilgan skaner, ulashish oynasi)
  /// UIKit yangi oynani jim rad etadi va delegat chaqirilmaydi: javob abadiy kutilib, keyingi har bosish
  /// e'tiborsiz qolardi (2026-11-23, egasi: "skaner goh ishlaydi, goh yo'q"). Shuning uchun yopilish tugashi
  /// kutiladi, taqdimot tekshiriladi va ≤ 4 marta qayta uriniladi; bo'lmasa — `no_window` (ilova "ochib
  /// bo'lmadi" deydi va keyingi bosish yana ishlaydi).
  private func show(_ vc: VNDocumentCameraViewController, attempt: Int) {
    guard scanner === vc, pending != nil, !processing else { return }
    guard let top = Self.topController() else {
      finish(Self.error("no_window"))
      return
    }
    // [topController] yopilayotgan oynada to'xtaydi — u hali "taqdim etilgan": tugashini kutamiz.
    if let closing = top.presentedViewController {
      if let coordinator = closing.transitionCoordinator {
        coordinator.animate(alongsideTransition: nil) { [weak self] _ in
          DispatchQueue.main.async { self?.show(vc, attempt: attempt) }
        }
      } else {
        retry(vc, attempt: attempt)
      }
      return
    }
    top.present(vc, animated: true)
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { [weak self] in
      guard let self, self.scanner === vc, self.pending != nil, !self.processing else { return }
      if vc.presentingViewController == nil && !vc.isBeingPresented { self.retry(vc, attempt: attempt) }
    }
  }

  private func retry(_ vc: VNDocumentCameraViewController, attempt: Int) {
    guard attempt < 4 else {
      finish(Self.error("no_window"))
      return
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in self?.show(vc, attempt: attempt + 1) }
  }

  /// `maxSide` argumenti: 800…4000 px (yo'q — [pageSidePx]).
  private static func side(_ raw: Any?) -> CGFloat {
    CGFloat(max(800, min(4000, (raw as? NSNumber)?.doubleValue ?? Double(pageSidePx))))
  }

  private static func topController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let foreground = scenes.filter { $0.activationState == .foregroundActive }
    let window = (foreground + scenes).flatMap { $0.windows }.first { $0.isKeyWindow }
      ?? (foreground + scenes).first?.windows.first
    var top = window?.rootViewController
    while let next = top?.presentedViewController, !next.isBeingDismissed { top = next }
    return top
  }

  private func finish(_ value: Any?) {
    let r = pending
    pending = nil
    processing = false
    scanner = nil
    r?(value)
  }

  /// Skaner delegatsiz yopilgan bo'lsa — kutayotgan javob nil ("bekor qilindi").
  private func dropStalePending() {
    guard pending != nil, !processing else { return }
    if let vc = scanner, vc.presentingViewController != nil || vc.isBeingPresented { return }
    finish(nil)
  }

  /// Ilova qaytdi: qulf skanerni yopgan bo'lishi mumkin (Dart'dan `dismissPresented` biroz
  /// keyin keladi) — ikki marta tekshiriladi.
  @objc private func sceneDidActivate(_ note: Notification) {
    for delay in [0.8, 2.0] {
      DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in self?.dropStalePending() }
    }
  }

  func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
    processing = true
    controller.dismiss(animated: true) { self.finish(nil) }
  }

  func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) {
    processing = true
    controller.dismiss(animated: true) { self.finish(Self.error("scan")) }
  }

  func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
    let total = scan.pageCount
    let count = min(total, maxPages)
    let quality = self.quality
    let side = maxSide
    processing = true
    guard count > 0 else {
      controller.dismiss(animated: true) { self.finish(nil) }
      return
    }
    if mode == .pages {
      // Ilova ko'rib chiqish sahifasini darhol ochadi (varaqlar o'rnida skelet) — kamera
      // yopilishi bilan foydalanuvchi bo'sh ekranga qarab qolmaydi.
      channel?.invokeMethod("captured", arguments: ["pages": count, "total": total])
    }
    let pagesMode = mode == .pages
    controller.dismiss(animated: true)
    // VisionKit natijasi o'zgarmas — varaqlar fonda olinadi (Apple namunasidagidek), har biri
    // o'z autoreleasepool'ida: to'liq o'lchamdagi suratlar xotirada to'planmaydi (avval `scan`
    // 20 varaqni kichraytirib, hammasini xotirada ushlab turardi — ≈ 26 MB × 20).
    Self.work.async {
      let value: Any
      if pagesMode {
        let out = Self.writePages(count: count, quality: quality, maxSide: side) { i, _, _ in scan.imageOfPage(at: i) }
        value = out.map { ["pages": $0, "total": total] as [String: Any] } ?? Self.error("write")
      } else {
        let out = Self.writePdf(count: count, quality: quality) { scan.imageOfPage(at: $0) }
        value = out.map { ["path": $0, "pages": count] as [String: Any] } ?? Self.error("write")
      }
      DispatchQueue.main.async { self.finish(value) }
    }
  }

  // MARK: - Varaqlar (JPEG)

  /// [count] ta varaqni `tmp/scan_pages/<uuid>/page_NN.jpg` ga yozadi. [image] — i-varaq va
  /// (galereyada) kesilmagan nusxasi; chaqiruvchi navbat bilan beradi. O'qilmagan surat
  /// (galereyadagi buzilgan fayl) o'tkazib yuboriladi — qolganlari varaq bo'ladi; faylga
  /// yozib bo'lmasa yoki birorta varaq chiqmasa — papka o'chiriladi va nil.
  private static func writePages(
    count: Int,
    quality: CGFloat,
    maxSide: CGFloat,
    image: (Int, inout UIImage?, inout [Double]?) -> UIImage?
  ) -> [[String: Any]]? {
    let dir = FileManager.default.temporaryDirectory
      .appendingPathComponent("scan_pages/\(UUID().uuidString)", isDirectory: true)
    do { try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true) } catch { return nil }
    var out: [[String: Any]] = []
    out.reserveCapacity(count)
    for i in 0..<count {
      var page: [String: Any]?
      var unreadable = false
      autoreleasepool {
        var original: UIImage?
        var corners: [Double]?
        guard let source = image(i, &original, &corners) else {
          unreadable = true
          return
        }
        guard var p = write(source, to: dir.appendingPathComponent(String(format: "page_%02d.jpg", i + 1)),
                            quality: quality, maxSide: maxSide) else { return }
        if let o = original,
           let op = write(o, to: dir.appendingPathComponent(String(format: "page_%02d_original.jpg", i + 1)),
                          quality: quality, maxSide: maxSide) {
          p["original"] = op
          // Topilgan chetlar asl suratda (0…1, chap yuqori boshlang'ich) — ilovadagi "Kesish"ning «Avto»si.
          if let c = corners, c.count == 8 { p["corners"] = c }
        }
        page = p
      }
      if unreadable { continue }
      guard let p = page else {
        try? FileManager.default.removeItem(at: dir)
        return nil
      }
      out.append(p)
    }
    if out.isEmpty {
      try? FileManager.default.removeItem(at: dir)
      return nil
    }
    return out
  }

  /// Bitta varaq: tik, sRGB, ≤ [maxSide] px, JPEG. Yozilmasa — nil.
  private static func write(_ source: UIImage, to url: URL, quality: CGFloat, maxSide: CGFloat) -> [String: Any]? {
    let upright = normalized(source, maxSide: maxSide)
    guard let data = upright.jpegData(compressionQuality: quality) else { return nil }
    do { try data.write(to: url, options: .atomic) } catch { return nil }
    return [
      "path": url.path,
      "width": Int((upright.size.width * upright.scale).rounded()),
      "height": Int((upright.size.height * upright.scale).rounded()),
      "bytes": data.count,
    ]
  }

  /// Tik ("up") yo'nalishli, `scale = 1`, uzun tomoni ≤ [maxSide] px rasm, sRGB (8 bit).
  /// Shart bajarilgan rasm o'zi qaytadi; aks holda qayta chiziladi (JPEG'ga EXIF burilishi
  /// yozilmasin — Dart'dagi PDF yozuvchi va ko'rinishlar rasmni piksellari bo'yicha joylaydi).
  private static func normalized(_ image: UIImage, maxSide: CGFloat) -> UIImage {
    let w = image.size.width * image.scale
    let h = image.size.height * image.scale
    let longest = max(w, h)
    guard longest > 0 else { return image }
    let k = longest > maxSide ? maxSide / longest : 1
    if k == 1, image.imageOrientation == .up, image.scale == 1, isPlainSRGB(image.cgImage) { return image }
    let size = CGSize(width: max(1, (w * k).rounded()), height: max(1, (h * k).rounded()))
    let format = UIGraphicsImageRendererFormat.default()
    format.scale = 1
    format.opaque = true
    // Keng rang (P3) yoki HDR telefonlarda ham oddiy 8 bitli sRGB: xotira ikki baravar kam,
    // PDF'dagi DeviceRGB ranglari o'zgarmaydi.
    format.preferredRange = .standard
    return UIGraphicsImageRenderer(size: size, format: format).image { _ in
      image.draw(in: CGRect(origin: .zero, size: size))
    }
  }

  /// 8 bitli sRGB rasmmi (qayta chizish shart emas).
  private static func isPlainSRGB(_ cg: CGImage?) -> Bool {
    guard let cg, cg.bitsPerComponent == 8, let space = cg.colorSpace else { return false }
    return space.name == CGColorSpace.sRGB
  }

  // MARK: - Galereyadan (iPhone'da ham ML Kit'dagidek)

  private func importImages(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    let paths = (args["paths"] as? [String] ?? []).filter { !$0.isEmpty }
    guard !paths.isEmpty else {
      result(Self.error("import"))
      return
    }
    let side = Self.side(args["maxSide"])
    let quality = CGFloat(max(0.3, min(0.95, (args["quality"] as? NSNumber)?.doubleValue ?? 0.8)))
    let limit = max(1, min(50, (args["maxPages"] as? NSNumber)?.intValue ?? 30))
    let count = min(paths.count, limit)
    // Chetlarni topish uchun surat biroz kattaroq o'qiladi (kesilgan qism ham aniq qolsin),
    // lekin 48 MP surat ham ≤ ~3250 px — bitta varaq ≈ 40 MB dan oshmaydi.
    let decodeSide = max(side * 1.3, 2800)
    Self.work.async {
      let out = Self.writePages(count: count, quality: quality, maxSide: side) { i, original, corners in
        guard let photo = Self.decode(path: paths[i], maxSide: decodeSide) else { return nil }
        let full = UIImage(cgImage: photo, scale: 1, orientation: .up)
        guard let found = Self.documentCrop(photo) else { return full }
        original = full
        corners = found.corners
        return UIImage(cgImage: found.image, scale: 1, orientation: .up)
      }
      DispatchQueue.main.async {
        result(out.map { ["pages": $0, "total": paths.count] as [String: Any] } ?? Self.error("import"))
      }
    }
  }

  /// Suratni (JPEG, HEIC, PNG …) uzun tomoni ≤ [maxSide] qilib o'qiydi: to'liq o'lchamda
  /// ochilmaydi (48 MP surat ≈ 190 MB bo'lardi), EXIF burilishi qo'llanadi. O'qilmasa — nil.
  private static func decode(path: String, maxSide: CGFloat) -> CGImage? {
    let url = URL(fileURLWithPath: path)
    guard let src = CGImageSourceCreateWithURL(url as CFURL, [kCGImageSourceShouldCache: false] as CFDictionary)
    else { return nil }
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceCreateThumbnailWithTransform: true,
      kCGImageSourceShouldCacheImmediately: true,
      kCGImageSourceThumbnailMaxPixelSize: Int(maxSide),
    ]
    return CGImageSourceCreateThumbnailAtIndex(src, 0, options as CFDictionary)
  }

  /// Core Image konteksti (bir marta yaratiladi; bir necha oqimdan ishlatish xavfsiz).
  private static let ciContext = CIContext(options: [.useSoftwareRenderer: false])

  /// Suratdagi hujjat (qog'oz varag'i): Vision chetlarini ishonchli topsa — kesilgan va
  /// perspektivasi to'g'rilangan rasm; topilmasa, ishonchsiz bo'lsa, juda kichik yoki
  /// suratning deyarli o'zi bo'lsa (allaqachon kesilgan skan, ekran rasmi) — nil (surat
  /// o'zgarmaydi). [cg] — tik.
  private static func documentCrop(_ cg: CGImage) -> (image: CGImage, corners: [Double])? {
    let request = VNDetectDocumentSegmentationRequest()
    let handler = VNImageRequestHandler(cgImage: cg, options: [:])
    do { try handler.perform([request]) } catch { return nil }
    guard let quad = request.results?.first, quad.confidence >= 0.8 else { return nil }
    let w = CGFloat(cg.width)
    let h = CGFloat(cg.height)
    // Vision — normallashgan, chap-past boshlang'ichli; Core Image ham pastdan sanaydi.
    func point(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x * w, y: p.y * h) }
    let tl = point(quad.topLeft), tr = point(quad.topRight)
    let bl = point(quad.bottomLeft), br = point(quad.bottomRight)
    let area = abs((tl.x * tr.y - tr.x * tl.y) + (tr.x * br.y - br.x * tr.y)
      + (br.x * bl.y - bl.x * br.y) + (bl.x * tl.y - tl.x * bl.y)) / 2
    let share = area / max(1, w * h)
    guard share >= 0.2, share <= 0.92 else { return nil }
    guard let filter = CIFilter(name: "CIPerspectiveCorrection") else { return nil }
    filter.setValue(CIImage(cgImage: cg), forKey: kCIInputImageKey)
    filter.setValue(CIVector(cgPoint: tl), forKey: "inputTopLeft")
    filter.setValue(CIVector(cgPoint: tr), forKey: "inputTopRight")
    filter.setValue(CIVector(cgPoint: bl), forKey: "inputBottomLeft")
    filter.setValue(CIVector(cgPoint: br), forKey: "inputBottomRight")
    guard let output = filter.outputImage, output.extent.width >= 64, output.extent.height >= 64,
          let srgb = CGColorSpace(name: CGColorSpace.sRGB),
          let image = ciContext.createCGImage(output, from: output.extent, format: .RGBA8, colorSpace: srgb)
    else { return nil }
    // Ilovaga: chap yuqori boshlang'ichli, 0…1 — chap yuqori, o'ng yuqori, o'ng past, chap past.
    func norm(_ p: CGPoint) -> [Double] { [Double(p.x), Double(1 - p.y)] }
    let corners = norm(quad.topLeft) + norm(quad.topRight) + norm(quad.bottomRight) + norm(quad.bottomLeft)
    return (image, corners.map { min(1, max(0, $0)) })
  }

  // MARK: - Matnni olish (`recognizeText`)

  /// Matn o'qish navbati (skaner varaqlarini yozishga xalal bermasin).
  private static let ocrQueue = DispatchQueue(label: "uz.tezkorhimoya.doc_scanner.ocr", qos: .userInitiated)

  /// `recognizeText {path, turns}` → `{text}`: sahifadagi matn (Apple Vision, telefonning o'zida,
  /// internetsiz). [turns] — sahifa ekranda soat yo'nalishida necha chorak burilgan. Satrlar
  /// o'qish tartibida (tepadan pastga, chapdan o'ngga). Xatolar: `read` (rasm ochilmadi), `ocr`.
  /// Matn hech qayerga yozilmaydi va log qilinmaydi.
  private func recognizeText(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    guard let path = args["path"] as? String, !path.isEmpty else {
      result(Self.error("read"))
      return
    }
    let turns = (((args["turns"] as? NSNumber)?.intValue ?? 0) % 4 + 4) % 4
    Self.ocrQueue.async {
      let value: Any = autoreleasepool { Self.readText(path: path, turns: turns) }
      DispatchQueue.main.async { result(value) }
    }
  }

  private static func readText(path: String, turns: Int) -> Any {
    guard let image = decode(path: path, maxSide: 3000) else { return error("read") }
    let orientations: [CGImagePropertyOrientation] = [.up, .right, .down, .left]
    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = true
    if #available(iOS 16.0, *) {
      request.revision = VNRecognizeTextRequestRevision3
      request.automaticallyDetectsLanguage = true
    }
    // O'zbekcha alohida yo'q: lotin yozuvi ingliz/turk/nemis modellari bilan, kirill — rus modeli bilan o'qiladi.
    let wanted = ["ru-RU", "en-US", "tr-TR", "de-DE", "uk-UA", "fr-FR"]
    if let supported = try? request.supportedRecognitionLanguages() {
      let langs = wanted.filter { supported.contains($0) }
      if !langs.isEmpty { request.recognitionLanguages = langs }
    }
    let handler = VNImageRequestHandler(cgImage: image, orientation: orientations[turns], options: [:])
    do { try handler.perform([request]) } catch { return self.error("ocr") }
    let pieces: [(box: CGRect, text: String)] = (request.results ?? []).compactMap { obs in
      guard let text = obs.topCandidates(1).first?.string.trimmingCharacters(in: .whitespacesAndNewlines),
            !text.isEmpty else { return nil }
      return (obs.boundingBox, text)
    }
    return ["text": readingOrder(pieces)]
  }

  /// Bo'laklarni satrlarga yig'adi: Vision koordinatasi pastdan — tepadagisi (katta `midY`) oldin;
  /// o'rta chizig'i yarim balandlikdan yaqin bo'laklar bitta satrda, chapdan o'ngga.
  private static func readingOrder(_ pieces: [(box: CGRect, text: String)]) -> String {
    let sorted = pieces.sorted { $0.box.midY > $1.box.midY }
    var lines: [[(box: CGRect, text: String)]] = []
    for piece in sorted {
      if let last = lines.last?.last,
         abs(last.box.midY - piece.box.midY) < min(last.box.height, piece.box.height) / 2 {
        lines[lines.count - 1].append(piece)
      } else {
        lines.append([piece])
      }
    }
    return lines
      .map { $0.sorted { $0.box.minX < $1.box.minX }.map(\.text).joined(separator: " ") }
      .joined(separator: "\n")
  }

  // MARK: - Hujjat uchun surat (`segmentPerson`)

  /// `segmentPerson {path, maxSide, outDir}`: surat ≤ [maxSide] px tik JPEG, odam niqobi (PNG,
  /// alfa) va yuz qutisi. Hammasi telefonda; fayllar faqat [outDir] da (ilovaning vaqtinchalik
  /// papkasi), hech narsa log qilinmaydi. Xatolar: `read`, `write`, `no_person`.
  private func segmentPerson(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    guard let path = args["path"] as? String, !path.isEmpty,
          let outDir = args["outDir"] as? String, !outDir.isEmpty else {
      result(Self.error("read"))
      return
    }
    let side = CGFloat(max(600, min(3000, (args["maxSide"] as? NSNumber)?.intValue ?? 2000)))
    Self.ocrQueue.async {
      let value: Any = autoreleasepool { Self.cutout(path: path, maxSide: side, outDir: outDir) }
      DispatchQueue.main.async { result(value) }
    }
  }

  private static func cutout(path: String, maxSide: CGFloat, outDir: String) -> Any {
    guard let photo = decode(path: path, maxSide: maxSide) else { return error("read") }
    let dir = URL(fileURLWithPath: outDir, isDirectory: true)
    do { try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true) } catch {
      return Self.error("write")
    }
    let stem = UUID().uuidString
    let imageURL = dir.appendingPathComponent("photo_\(stem).jpg")
    let maskURL = dir.appendingPathComponent("mask_\(stem).png")
    // Surat: tik, sRGB JPEG (Dart tomoni EXIF'siz o'qiydi).
    let full = UIImage(cgImage: photo, scale: 1, orientation: .up)
    guard let jpeg = normalized(full, maxSide: maxSide).jpegData(compressionQuality: 0.92) else { return error("write") }
    do { try jpeg.write(to: imageURL, options: .atomic) } catch { return Self.error("write") }

    let segmentation = VNGeneratePersonSegmentationRequest()
    segmentation.qualityLevel = .accurate
    segmentation.outputPixelFormat = kCVPixelFormatType_OneComponent8
    let faces = VNDetectFaceRectanglesRequest()
    let handler = VNImageRequestHandler(cgImage: photo, options: [:])
    do { try handler.perform([segmentation, faces]) } catch {
      try? FileManager.default.removeItem(at: imageURL)
      return Self.error("read")
    }
    guard let buffer = segmentation.results?.first?.pixelBuffer,
          let mask = maskPng(buffer, width: photo.width, height: photo.height) else {
      try? FileManager.default.removeItem(at: imageURL)
      return error("no_person")
    }
    guard mask.coverage >= 0.02 else {
      try? FileManager.default.removeItem(at: imageURL)
      return error("no_person")
    }
    do { try mask.png.write(to: maskURL, options: .atomic) } catch {
      try? FileManager.default.removeItem(at: imageURL)
      return Self.error("write")
    }
    var out: [String: Any] = [
      "image": imageURL.path, "mask": maskURL.path, "width": photo.width, "height": photo.height,
    ]
    // Eng katta yuz; Vision — chap-past boshlang'ich, ilovaga — chap yuqori.
    if let face = (faces.results ?? []).max(by: { $0.boundingBox.width * $0.boundingBox.height
      < $1.boundingBox.width * $1.boundingBox.height })?.boundingBox {
      out["face"] = [Double(face.minX), Double(1 - face.maxY), Double(face.width), Double(face.height)]
    }
    return out
  }

  /// Vision niqobi (bir kanal, kichikroq) → surat o'lchamidagi PNG: oq rang, alfa — odam. [coverage] —
  /// odam egallagan ulush (juda kichik bo'lsa — odam yo'q).
  private static func maskPng(_ buffer: CVPixelBuffer, width: Int, height: Int) -> (png: Data, coverage: Double)? {
    CVPixelBufferLockBaseAddress(buffer, .readOnly)
    defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
    let mw = CVPixelBufferGetWidth(buffer)
    let mh = CVPixelBufferGetHeight(buffer)
    let stride = CVPixelBufferGetBytesPerRow(buffer)
    guard mw > 0, mh > 0, let base = CVPixelBufferGetBaseAddress(buffer) else { return nil }
    let src = base.assumingMemoryBound(to: UInt8.self)
    var sum = 0
    for y in 0..<mh { for x in 0..<mw { sum += Int(src[y * stride + x]) } }
    let coverage = Double(sum) / Double(mw * mh * 255)
    // Kichik niqob — alfa kanalli kichik rasm, keyin silliq kattalashtiriladi (chetlari yumshoq).
    var rgba = [UInt8](repeating: 255, count: mw * mh * 4)
    for y in 0..<mh {
      for x in 0..<mw {
        let a = src[y * stride + x]
        let i = (y * mw + x) * 4
        // Oldindan ko'paytirilgan alfa: rang = alfa (oq).
        rgba[i] = a; rgba[i + 1] = a; rgba[i + 2] = a; rgba[i + 3] = a
      }
    }
    guard let space = CGColorSpace(name: CGColorSpace.sRGB),
          let small = rgba.withUnsafeMutableBytes({ raw -> CGImage? in
            guard let ctx = CGContext(data: raw.baseAddress, width: mw, height: mh, bitsPerComponent: 8,
                                      bytesPerRow: mw * 4, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
            return ctx.makeImage()
          }),
          let ctx = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                              space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
    else { return nil }
    ctx.interpolationQuality = .high
    ctx.draw(small, in: CGRect(x: 0, y: 0, width: width, height: height))
    guard let big = ctx.makeImage(), let png = UIImage(cgImage: big).pngData() else { return nil }
    return (png, coverage)
  }

  // MARK: - Bitta PDF (`scan`)

  /// Har varaq — A4 eniga (595 pt) mos, nisbati saqlangan; rasm ≤ [maxSidePx] gacha
  /// kichraytirilib, JPEG bilan siqiladi. Varaqlar bittadan olinadi va darhol yoziladi.
  private static func writePdf(count: Int, quality: CGFloat, image: (Int) -> UIImage) -> String? {
    guard count > 0 else { return nil }
    let dir = FileManager.default.temporaryDirectory.appendingPathComponent("doc_scans/\(UUID().uuidString)", isDirectory: true)
    do { try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true) } catch { return nil }
    let url = dir.appendingPathComponent("scan.pdf")
    let width = pageWidthPt
    let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: width, height: width * 297 / 210))
    do {
      try renderer.writePDF(to: url) { ctx in
        for i in 0..<count {
          autoreleasepool {
            let img = normalized(image(i), maxSide: maxSidePx)
            let h = width * img.size.height / max(img.size.width, 1)
            let rect = CGRect(x: 0, y: 0, width: width, height: h)
            ctx.beginPage(withBounds: rect, pageInfo: [:])
            // JPEG'dan ochilgan rasm PDF'ga JPEG bo'lib yoziladi (fayl kichik).
            if let data = img.jpegData(compressionQuality: quality), let jpg = UIImage(data: data) {
              jpg.draw(in: rect)
            } else {
              img.draw(in: rect)
            }
          }
        }
      }
    } catch {
      try? FileManager.default.removeItem(at: dir)
      return nil
    }
    return url.path
  }
}

// MARK: - Pasport / ID-karta MRZ o'quvchisi

/// Pasport yoki ID-kartaning pastki qatorlarini (MRZ) jonli o'qish — kanal `tezkor/mrz_scanner`
/// (Dart: `lib/core/platform/passport_reader.dart`). "Mijozlarim → Mijoz qo'shish → Pasportdan to'ldirish".
///
/// - `isAvailable` → Bool: iOS 16+ va VisionKit `DataScannerViewController` shu qurilmada ishlaydi.
/// - `scan {title, hint, reading, done, close, torch}` → `true` (Dart natijani qabul qildi) yoki nil
///   (yopildi). Kamera ochiq turganda topilgan matn satrlari Dart'ga `mrzText {lines}` bilan
///   yuboriladi (≤ 4 marta/s); Dart nazorat raqamlarini tekshiradi va mos kelsa `accept` chaqiradi —
///   ramka ko'karib, ✓ chiqadi, tebranish va oyna yopiladi.
/// - `accept` → Bool.
///
/// Hammasi telefonda, internetsiz. Surat olinmaydi va saqlanmaydi, matn log qilinmaydi.
/// Xatolar: `unavailable`, `busy`, `no_window`, `camera_denied`, `camera_restricted`.
final class MrzScannerBridge: NSObject, FlutterPlugin {
  private var channel: FlutterMethodChannel?
  private var pending: FlutterResult?
  private weak var controller: UIViewController?

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "tezkor/mrz_scanner", binaryMessenger: registrar.messenger())
    let bridge = MrzScannerBridge()
    bridge.channel = channel
    registrar.addMethodCallDelegate(bridge, channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isAvailable":
      Task { @MainActor in
        if #available(iOS 16.0, *) {
          result(DataScannerViewController.isSupported)
        } else {
          result(false)
        }
      }
    case "scan":
      let args = call.arguments as? [String: Any] ?? [:]
      Task { @MainActor in self.start(args, result: result) }
    case "accept":
      Task { @MainActor in
        if #available(iOS 16.0, *), let vc = self.controller as? MrzScannerController {
          vc.succeed { [weak self] in self?.finish(true) }
          result(true)
        } else {
          result(false)
        }
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func error(_ code: String) -> FlutterError { FlutterError(code: code, message: nil, details: nil) }

  @MainActor
  private func start(_ args: [String: Any], result: @escaping FlutterResult) {
    guard #available(iOS 16.0, *), DataScannerViewController.isSupported else {
      result(Self.error("unavailable"))
      return
    }
    if pending != nil, controller == nil { finish(nil) }
    guard pending == nil else {
      result(Self.error("busy"))
      return
    }
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized:
      present(args, result: result)
    case .notDetermined:
      AVCaptureDevice.requestAccess(for: .video) { granted in
        Task { @MainActor in
          if granted { self.present(args, result: result) } else { result(Self.error("camera_denied")) }
        }
      }
    case .restricted:
      result(Self.error("camera_restricted"))
    default:
      result(Self.error("camera_denied"))
    }
  }

  @MainActor
  private func present(_ args: [String: Any], result: @escaping FlutterResult) {
    guard #available(iOS 16.0, *) else {
      result(Self.error("unavailable"))
      return
    }
    guard DataScannerViewController.isAvailable else {
      result(Self.error("unavailable"))
      return
    }
    guard let top = Self.topController() else {
      result(Self.error("no_window"))
      return
    }
    let texts = MrzScannerController.Texts(
      title: args["title"] as? String ?? "",
      hint: args["hint"] as? String ?? "",
      reading: args["reading"] as? String ?? "",
      done: args["done"] as? String ?? "",
      close: args["close"] as? String ?? "",
      torch: args["torch"] as? String ?? "")
    let vc = MrzScannerController(texts: texts)
    vc.onLines = { [weak self] lines in self?.channel?.invokeMethod("mrzText", arguments: ["lines": lines]) }
    vc.onClose = { [weak self] in self?.finish(nil) }
    pending = result
    controller = vc
    top.present(vc, animated: true)
  }

  private func finish(_ value: Any?) {
    let r = pending
    pending = nil
    let vc = controller
    controller = nil
    if let vc, vc.presentingViewController != nil {
      vc.dismiss(animated: true) { r?(value) }
    } else {
      r?(value)
    }
  }

  private static func topController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let foreground = scenes.filter { $0.activationState == .foregroundActive }
    let window = (foreground + scenes).flatMap { $0.windows }.first { $0.isKeyWindow }
      ?? (foreground + scenes).first?.windows.first
    var top = window?.rootViewController
    while let next = top?.presentedViewController, !next.isBeingDismissed { top = next }
    return top
  }
}

/// Kamera sahifasi: to'liq ekran kamera, ustida xira parda va hujjat ramkasi (pastida MRZ chizig'i),
/// tepada yopish, pastda yo'riqnoma va chiroq. MRZ ga o'xshash satr ko'rinsa ramka ko'k bo'lib
/// "nafas oladi", Dart qabul qilsa — to'liq ko'k, ✓, tebranish. "Harakatni kamaytirish"da harakatsiz.
@available(iOS 16.0, *)
final class MrzScannerController: UIViewController, DataScannerViewControllerDelegate {
  struct Texts {
    let title: String
    let hint: String
    let reading: String
    let done: String
    let close: String
    let torch: String
  }

  var onLines: (([String]) -> Void)?
  var onClose: (() -> Void)?

  private let texts: Texts
  private let scanner = DataScannerViewController(
    recognizedDataTypes: [.text()],
    qualityLevel: .accurate,
    recognizesMultipleItems: true,
    isHighFrameRateTrackingEnabled: false,
    isPinchToZoomEnabled: false,
    isGuidanceEnabled: false,
    isHighlightingEnabled: false)
  private let dim = CAShapeLayer()
  private let frameLayer = CAShapeLayer()
  private let mrzBand = CAShapeLayer()
  private let hintLabel = UILabel()
  private let titleLabel = UILabel()
  private let check = UIImageView()
  private let closeButton = UIButton(type: .system)
  private let torchButton = UIButton(type: .system)
  private var lastSent = Date.distantPast
  private var reading = false
  private var finished = false
  private var torchOn = false
  private static let blue = UIColor(red: 0, green: 0x55 / 255.0, blue: 0xF0 / 255.0, alpha: 1)

  init(texts: Texts) {
    self.texts = texts
    super.init(nibName: nil, bundle: nil)
    modalPresentationStyle = .fullScreen
    modalTransitionStyle = .crossDissolve
  }

  required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

  override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .black
    addChild(scanner)
    scanner.view.frame = view.bounds
    scanner.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    view.addSubview(scanner.view)
    scanner.didMove(toParent: self)
    scanner.delegate = self

    dim.fillRule = .evenOdd
    dim.fillColor = UIColor.black.withAlphaComponent(0.55).cgColor
    view.layer.addSublayer(dim)
    frameLayer.fillColor = UIColor.clear.cgColor
    frameLayer.strokeColor = UIColor.white.cgColor
    frameLayer.lineWidth = 3
    view.layer.addSublayer(frameLayer)
    mrzBand.fillColor = UIColor.white.withAlphaComponent(0.10).cgColor
    mrzBand.strokeColor = UIColor.white.withAlphaComponent(0.55).cgColor
    mrzBand.lineWidth = 1
    mrzBand.lineDashPattern = [6, 5]
    view.layer.addSublayer(mrzBand)

    titleLabel.text = texts.title
    titleLabel.textColor = .white
    titleLabel.font = .systemFont(ofSize: 20, weight: .bold)
    titleLabel.textAlignment = .center
    titleLabel.numberOfLines = 2
    titleLabel.adjustsFontForContentSizeCategory = true
    view.addSubview(titleLabel)

    hintLabel.text = texts.hint
    hintLabel.textColor = .white
    hintLabel.font = .preferredFont(forTextStyle: .callout)
    hintLabel.adjustsFontForContentSizeCategory = true
    hintLabel.textAlignment = .center
    hintLabel.numberOfLines = 0
    view.addSubview(hintLabel)

    let symbol = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
    closeButton.setImage(UIImage(systemName: "xmark", withConfiguration: symbol), for: .normal)
    closeButton.tintColor = .white
    closeButton.backgroundColor = UIColor.white.withAlphaComponent(0.18)
    closeButton.layer.cornerRadius = 24
    closeButton.accessibilityLabel = texts.close
    closeButton.addTarget(self, action: #selector(closeTapped), for: .touchUpInside)
    view.addSubview(closeButton)

    torchButton.setImage(UIImage(systemName: "flashlight.off.fill", withConfiguration: symbol), for: .normal)
    torchButton.tintColor = .white
    torchButton.backgroundColor = UIColor.white.withAlphaComponent(0.18)
    torchButton.layer.cornerRadius = 28
    torchButton.accessibilityLabel = texts.torch
    torchButton.addTarget(self, action: #selector(torchTapped), for: .touchUpInside)
    torchButton.isHidden = !(AVCaptureDevice.default(for: .video)?.hasTorch ?? false)
    view.addSubview(torchButton)

    check.image = UIImage(systemName: "checkmark.circle.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 64, weight: .bold))
    check.tintColor = .white
    check.alpha = 0
    view.addSubview(check)
  }

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    try? scanner.startScanning()
  }

  override func viewWillDisappear(_ animated: Bool) {
    super.viewWillDisappear(animated)
    setTorch(false)
    scanner.stopScanning()
  }

  /// Hujjat ramkasi: eni ekranning 88 %i (≤ 520), ID-karta nisbati (85,6 × 54), ekranning o'rtasidan biroz tepada.
  private var cardRect: CGRect {
    let safe = view.safeAreaLayoutGuide.layoutFrame
    let w = min(safe.width * 0.88, 520)
    let h = w * 54 / 85.6
    return CGRect(x: safe.midX - w / 2, y: safe.minY + max(96, (safe.height - h) * 0.40), width: w, height: h)
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    let card = cardRect
    let safe = view.safeAreaLayoutGuide.layoutFrame
    let path = UIBezierPath(rect: view.bounds)
    path.append(UIBezierPath(roundedRect: card, cornerRadius: 16))
    dim.path = path.cgPath
    dim.frame = view.bounds
    frameLayer.path = UIBezierPath(roundedRect: card, cornerRadius: 16).cgPath
    let band = CGRect(x: card.minX + 10, y: card.maxY - card.height * 0.36, width: card.width - 20, height: card.height * 0.30)
    mrzBand.path = UIBezierPath(roundedRect: band, cornerRadius: 8).cgPath
    // O'qish faqat ramka ichida (fondagi boshqa matnlar chalg'itmasin).
    scanner.regionOfInterest = card.insetBy(dx: -8, dy: -8)

    closeButton.frame = CGRect(x: safe.minX + 16, y: safe.minY + 8, width: 48, height: 48)
    let titleWidth = safe.width - 2 * 72
    let titleHeight = titleLabel.sizeThatFits(CGSize(width: titleWidth, height: .greatestFiniteMagnitude)).height
    titleLabel.frame = CGRect(x: safe.minX + 72, y: closeButton.frame.midY - titleHeight / 2, width: titleWidth, height: titleHeight)
    let hintSize = hintLabel.sizeThatFits(CGSize(width: card.width, height: .greatestFiniteMagnitude))
    hintLabel.frame = CGRect(x: card.minX, y: card.maxY + 20, width: card.width, height: hintSize.height)
    torchButton.frame = CGRect(x: safe.midX - 28, y: min(safe.maxY - 72, hintLabel.frame.maxY + 24), width: 56, height: 56)
    check.frame = CGRect(x: card.midX - 40, y: card.midY - 40, width: 80, height: 80)
  }

  // MARK: DataScannerViewControllerDelegate

  func dataScanner(_ dataScanner: DataScannerViewController, didAdd addedItems: [RecognizedItem], allItems: [RecognizedItem]) {
    consider(allItems)
  }

  func dataScanner(_ dataScanner: DataScannerViewController, didUpdate updatedItems: [RecognizedItem], allItems: [RecognizedItem]) {
    consider(allItems)
  }

  private func consider(_ items: [RecognizedItem]) {
    guard !finished else { return }
    // Tepadan pastga tartibda satrlar.
    let texts: [(y: CGFloat, text: String)] = items.compactMap {
      if case .text(let t) = $0 { return (t.bounds.topLeft.y, t.transcript) }
      return nil
    }
    let lines = texts.sorted { $0.y < $1.y }.flatMap { $0.text.components(separatedBy: .newlines) }
    let looksLikeMrz = lines.contains { line in
      let s = line.replacingOccurrences(of: " ", with: "")
      return s.count >= 26 && s.contains("<")
    }
    setReading(looksLikeMrz)
    guard looksLikeMrz, Date().timeIntervalSince(lastSent) >= 0.25 else { return }
    lastSent = Date()
    onLines?(lines)
  }

  private var reduceMotion: Bool { UIAccessibility.isReduceMotionEnabled }

  private func setReading(_ value: Bool) {
    guard value != reading, !finished else { return }
    reading = value
    hintLabel.text = value ? texts.reading : texts.hint
    view.setNeedsLayout()
    frameLayer.strokeColor = (value ? Self.blue : UIColor.white).cgColor
    frameLayer.removeAnimation(forKey: "pulse")
    if value && !reduceMotion {
      let pulse = CABasicAnimation(keyPath: "lineWidth")
      pulse.fromValue = 3
      pulse.toValue = 6
      pulse.duration = 0.6
      pulse.autoreverses = true
      pulse.repeatCount = 4
      pulse.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
      frameLayer.add(pulse, forKey: "pulse")
    }
  }

  /// Dart qabul qildi: ramka ko'k va qalin, ✓ kattalashib chiqadi, tebranish, ~0,5 s dan keyin yopiladi.
  func succeed(_ completion: @escaping () -> Void) {
    guard !finished else { return }
    finished = true
    scanner.stopScanning()
    frameLayer.removeAllAnimations()
    frameLayer.strokeColor = Self.blue.cgColor
    frameLayer.lineWidth = 6
    hintLabel.text = texts.done
    view.setNeedsLayout()
    UINotificationFeedbackGenerator().notificationOccurred(.success)
    let fill = UIView(frame: cardRect)
    fill.backgroundColor = Self.blue.withAlphaComponent(0.35)
    fill.layer.cornerRadius = 16
    fill.alpha = 0
    view.insertSubview(fill, belowSubview: check)
    check.transform = reduceMotion ? .identity : CGAffineTransform(scaleX: 0.4, y: 0.4)
    UIView.animate(
      withDuration: reduceMotion ? 0 : 0.35, delay: 0, usingSpringWithDamping: 0.6, initialSpringVelocity: 0.8
    ) {
      self.check.alpha = 1
      self.check.transform = .identity
      fill.alpha = 1
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0.3 : 0.6), execute: completion)
  }

  @objc private func closeTapped() {
    guard !finished else { return }
    finished = true
    onClose?()
  }

  @objc private func torchTapped() {
    setTorch(!torchOn)
  }

  private func setTorch(_ on: Bool) {
    guard let device = AVCaptureDevice.default(for: .video), device.hasTorch else { return }
    do {
      try device.lockForConfiguration()
      device.torchMode = on ? .on : .off
      device.unlockForConfiguration()
      torchOn = on
      let name = on ? "flashlight.on.fill" : "flashlight.off.fill"
      torchButton.setImage(UIImage(systemName: name, withConfiguration: UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)), for: .normal)
      torchButton.backgroundColor = on ? Self.blue : UIColor.white.withAlphaComponent(0.18)
    } catch {}
  }
}
