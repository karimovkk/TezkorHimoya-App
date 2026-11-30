import CryptoKit
import Flutter
import LocalAuthentication
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "TabBarFx") {
      TabBarFx.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LiveActivityBridge") {
      LiveActivityBridge.register(with: registrar)
    }
    // Vidjetlar va Siri (App Intent) ochishlari — kanal `tezkor/launch`.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "IncomingFilesBridge") {
      IncomingFilesBridge.register(with: registrar)
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "LaunchBridge") {
      LaunchBridge.register(with: registrar)
    }
    // Ilova qulfi: fondagi parda, biometrika holati — kanal `tezkor/app_lock`.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "AppLockShield") {
      AppLockShield.register(with: registrar)
    }
    // Hujjat namunasi: ekran rasmi va yozuvdan himoya — kanal `tezkor/screen_privacy`.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ScreenPrivacyBridge") {
      ScreenPrivacyBridge.register(with: registrar)
    }
    // Hujjat ko'ruvchisi: PDF varaqlari asl ko'rinishda (PDFKit) — kanal `tezkor/pdf_pages`.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PdfPagesBridge") {
      PdfPagesBridge.register(with: registrar)
    }
    // Uchrashuv yozuvlari: papka iCloud/iTunes zaxirasidan chiqariladi — kanal `tezkor/recordings`
    // (yozib olishdan OLDIN ro'yxatda bo'lsin; Dart ombori `true` kelguncha qayta uradi).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "RecordingsBridge") {
      RecordingsBridge.register(with: registrar)
    }
    // Mijozdan so'ralgan hujjatni skanerlash (VisionKit → PDF) — kanal `tezkor/doc_scanner`.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "DocScannerBridge") {
      DocScannerBridge.register(with: registrar)
    }
    // Pasport / ID-karta MRZ ni jonli o'qish (VisionKit `DataScannerViewController`) — kanal `tezkor/mrz_scanner`.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "MrzScannerBridge") {
      MrzScannerBridge.register(with: registrar)
    }
    // Ovozli xabar → matn (telefonda, iOS 26+ `SpeechAnalyzer`) — kanal `tezkor/voice_text`.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "VoiceTextBridge") {
      VoiceTextBridge.register(with: registrar)
    }
    // Chatdagi ovozli xabar: yozish (AAC .m4a) va tinglash (1–2×) — kanal `tezkor/voice_note`.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "VoiceNoteBridge") {
      VoiceNoteBridge.register(with: registrar)
    }
    // Qo'ng'iroq: video'da ekran o'chmaydi, audio'da yaqinlik sensori — kanal `tezkor/call_device`.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "CallDeviceBridge") {
      CallDeviceBridge.register(with: registrar)
    }
    // Qo'ng'iroq ohanglari: jiringlash (tizimnikiga o'xshash), gudok, qisqa ohanglar, tebranish —
    // kanal `tezkor/call_tones` (fayllar `Sounds/`, `tool/call_tones.dart`).
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "CallTonesBridge") {
      CallTonesBridge.register(with: registrar)
    }
    // Uchrashuvdagi fon effekti: xiralashtirish va virtual fon (Vision + Core Image) — kanal `tezkor/call_background`.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "CallBackgroundBridge") {
      CallBackgroundBridge.register(with: registrar)
    }
  }
}

/// Pastki menyu (tizimning o'z `UITabBar`'i, iOS 26+) belgilariga bosilganda
/// silliq animatsiya (foydalanuvchi so'rovi, 2026-11-15).
///
/// Menyu paketi (`cupertino_native_better`) bunday imkon bermaydi: tanlangan
/// bo'limning belgisi (UIImageView) menyuning ichidan topiladi va Core
/// Animation bilan harakatlantiriladi. Menyuning o'zi, shishasi va linzasi
/// o'zgarmaydi. "Harakatni kamaytirish" yoqilgan bo'lsa — animatsiyasiz.
final class TabBarFx: NSObject, FlutterPlugin {
  private static let key = "tezkor.tabfx"

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "tezkor/tab_bar_fx", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(TabBarFx(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "animate",
          let args = call.arguments as? [String: Any],
          let index = args["index"] as? Int,
          let effect = args["effect"] as? String
    else {
      result(FlutterMethodNotImplemented)
      return
    }
    // Menyu tanlovni o'zgartirib ulgursin (yangi belgi joyiga tushsin).
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) {
      result(TabBarFx.play(index: index, effect: effect))
    }
  }

  /// true — animatsiya qo'yildi.
  static func play(index: Int, effect: String) -> Bool {
    if UIAccessibility.isReduceMotionEnabled { return false }
    guard let bar = visibleTabBar() else { return false }
    let icons = iconViews(in: bar)
    guard index >= 0, index < icons.count else { return false }
    for icon in icons[index] {
      icon.layer.removeAnimation(forKey: key)
      icon.layer.add(animation(for: effect), forKey: key)
    }
    return true
  }

  // MARK: - Menyu va belgilarni topish

  private static func visibleTabBar() -> UITabBar? {
    let windows = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .filter { !$0.isHidden }
    for window in windows {
      if let bar = firstVisible(UITabBar.self, in: window) { return bar }
    }
    return nil
  }

  private static func firstVisible<T: UIView>(_ type: T.Type, in view: UIView) -> T? {
    if view.isHidden || view.alpha < 0.01 { return nil }
    if let match = view as? T { return match }
    for sub in view.subviews {
      if let found = firstVisible(type, in: sub) { return found }
    }
    return nil
  }

  /// Har bo'lim uchun belgi(lar): menyudagi belgi o'lchamidagi ko'rinib
  /// turgan rasmlar, chapdan o'ngga, x bo'yicha guruhlangan (tanlangan
  /// bo'limda linza ichidagi nusxasi ham bo'lishi mumkin).
  private static func iconViews(in bar: UITabBar) -> [[UIImageView]] {
    var all: [UIImageView] = []
    collect(in: bar, into: &all)
    let icons = all.filter { iv in
      let w = iv.bounds.width, h = iv.bounds.height
      return iv.image != nil && w >= 12 && w <= 40 && h >= 12 && h <= 40
    }
    let sorted = icons.sorted { center(of: $0, in: bar) < center(of: $1, in: bar) }
    var groups: [[UIImageView]] = []
    var lastX = -CGFloat.greatestFiniteMagnitude
    for iv in sorted {
      let x = center(of: iv, in: bar)
      if abs(x - lastX) < 18, !groups.isEmpty {
        groups[groups.count - 1].append(iv)
      } else {
        groups.append([iv])
      }
      lastX = x
    }
    return groups
  }

  private static func collect(in view: UIView, into out: inout [UIImageView]) {
    if view.isHidden || view.alpha < 0.01 { return }
    if let iv = view as? UIImageView { out.append(iv) }
    for sub in view.subviews { collect(in: sub, into: &out) }
  }

  private static func center(of view: UIView, in bar: UIView) -> CGFloat {
    view.convert(view.bounds, to: bar).midX
  }


  // MARK: - Animatsiyalar

  private static func animation(for effect: String) -> CAAnimation {
    switch effect {
    case "bounce":
      // Uy: yengil sakraydi va o'z joyiga tushadi.
      return group(0.62, [
        keyframes("transform.translation.y", [0, -7, 0, -2.5, 0], [0, 0.32, 0.6, 0.8, 1]),
        keyframes("transform.scale", [1, 1.1, 0.97, 1.02, 1], [0, 0.32, 0.6, 0.8, 1]),
      ])
    case "wiggle":
      // Tarozi: u yoq-bu yoqqa chayqalib, muvozanatga keladi.
      return keyframes("transform.rotation.z", [0, -0.32, 0.26, -0.16, 0.08, 0], [0, 0.18, 0.4, 0.62, 0.82, 1], duration: 0.7)
    case "spin":
      // AI: aylanib, yarqirab kattalashadi.
      let turn = CABasicAnimation(keyPath: "transform.rotation.z")
      turn.fromValue = 0
      turn.toValue = Double.pi
      turn.timingFunction = CAMediaTimingFunction(controlPoints: 0.33, 0, 0.2, 1)
      return group(0.75, [
        turn,
        keyframes("transform.scale", [1, 1.24, 0.96, 1], [0, 0.45, 0.78, 1]),
      ])
    case "shake":
      // Xabarlar: yangi xabar kelgandek titraydi.
      return group(0.55, [
        keyframes("transform.translation.x", [0, -3.5, 3.5, -2.5, 2, 0], [0, 0.18, 0.38, 0.58, 0.78, 1]),
        keyframes("transform.rotation.z", [0, -0.12, 0.12, -0.08, 0.04, 0], [0, 0.18, 0.38, 0.58, 0.78, 1]),
      ])
    default:
      // Profil va boshqalar: biroz botib, keyin "otilib" chiqadi.
      return keyframes("transform.scale", [1, 0.8, 1.14, 0.97, 1], [0, 0.25, 0.55, 0.8, 1], duration: 0.55)
    }
  }

  private static func keyframes(_ path: String, _ values: [Double], _ times: [Double], duration: Double? = nil) -> CAKeyframeAnimation {
    let a = CAKeyframeAnimation(keyPath: path)
    a.values = values
    a.keyTimes = times.map { NSNumber(value: $0) }
    a.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: max(values.count - 1, 1))
    if let duration { a.duration = duration }
    return a
  }

  private static func group(_ duration: Double, _ animations: [CAAnimation]) -> CAAnimationGroup {
    let g = CAAnimationGroup()
    g.animations = animations
    g.duration = duration
    for a in animations { a.duration = duration }
    return g
  }
}

/// Ilova qulfining iOS qismi (kanal `tezkor/app_lock`, Dart:
/// `lib/core/security/lock_native_bridge.dart`).
///
/// - Qulf yoqilgan bo'lsa ([setArmed]) ilova fonga o'tganda (rasm olinishidan
///   oldin, sinxron) oyna ustiga ko'k parda qo'yiladi: ilovalar almashtirgichida
///   kontent ko'rinmaydi. Qaytganda Dart pardani olib tashlaydi ([reveal]);
///   bo'lmasa 1 s dan keyin o'zi olinadi (zaxira).
/// - Qulflanganda ilova ustidagi tizim oynalari (Safari, QuickLook, ulashish) yopiladi.
/// - Biometrika turi va holati, biometrik ma'lumotlar o'zgarganini bilish
///   uchun holat belgisi (SHA-256), telefon sozlamalari.
///
/// Hech narsa log qilinmaydi; xatoda — standart javob.
final class AppLockShield: NSObject, FlutterPlugin {
  private let registrar: FlutterPluginRegistrar
  private var armed = false
  private var colors: [UIColor] = [
    UIColor(red: 0, green: 0x55 / 255.0, blue: 0xF0 / 255.0, alpha: 1),
    UIColor(red: 0, green: 0x3F / 255.0, blue: 0xB2 / 255.0, alpha: 1),
  ]
  private var cover: UIView?
  private lazy var marks: (UIImage, UIImage?)? = loadMarks()

  /// Belgi: 56 pt, xavfsiz balandlikning 42 % ida (Flutter'dagi `coverMarkRect` bilan bir xil).
  private static let markHeight: CGFloat = 56
  private static let markAspect: CGFloat = 460.0 / 512.0

  /// Suv belgisi eni (Flutter'dagi `lockWatermarkWidth` bilan bir xil): 300 pt,
  /// chap tepada (−96, −36); qisqa ekranda klaviaturaning birinchi qatoridan
  /// (eng katta tugma, 80 pt, bilan) kamida 16 pt yuqorida tugaydi.
  private static func watermarkWidth(bounds: CGRect, insets: UIEdgeInsets) -> CGFloat {
    if bounds.width > bounds.height && bounds.height < 560 { return 300 }
    let keysTop = bounds.height - insets.bottom - 48 - 12 - 4.6 * 80
    return max(0, min(300, (keysTop - 16 + 36) * markAspect))
  }

  init(registrar: FlutterPluginRegistrar) {
    self.registrar = registrar
    super.init()
  }

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "tezkor/app_lock", binaryMessenger: registrar.messenger())
    let instance = AppLockShield(registrar: registrar)
    registrar.addMethodCallDelegate(instance, channel: channel)
    // Selektorli kuzatuvchi sinxron chaqiriladi — ilovalar almashtirgichi rasmidan oldin.
    NotificationCenter.default.addObserver(
      instance, selector: #selector(sceneDidEnterBackground(_:)),
      name: UIScene.didEnterBackgroundNotification, object: nil)
    NotificationCenter.default.addObserver(
      instance, selector: #selector(sceneDidActivate(_:)),
      name: UIScene.didActivateNotification, object: nil)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case "setArmed":
      armed = (args?["armed"] as? Bool) ?? false
      if let list = args?["colors"] as? [NSNumber], list.count >= 2 {
        colors = list.map { Self.color(argb: $0.uint32Value) }
      }
      if !armed { removeCover() }
      result(nil)
    case "reveal":
      reveal(animated: (args?["animated"] as? Bool) ?? true)
      result(nil)
    case "dismissPresented":
      dismissPresented()
      result(nil)
    case "biometry":
      result(biometry())
    case "enrollmentCapture":
      result(currentToken())
    case "enrollmentCheck":
      result(check(token: args?["token"] as? String))
    case "enrollmentForget":
      result(nil)
    case "openSettings":
      if let url = URL(string: UIApplication.openSettingsURLString) {
        UIApplication.shared.open(url, options: [:], completionHandler: nil)
        result(true)
      } else {
        result(false)
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  // MARK: - Parda

  @objc private func sceneDidEnterBackground(_ note: Notification) {
    guard armed else { return }
    addCover(in: note.object as? UIWindowScene)
  }

  @objc private func sceneDidActivate(_ note: Notification) {
    // Zaxira: Dart pardani olmasa (masalan, kanal javob bermasa) — 1 s dan keyin.
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
      guard let self, self.cover != nil else { return }
      self.reveal(animated: false)
    }
  }

  private func mainWindow(in scene: UIWindowScene?) -> UIWindow? {
    let scenes: [UIWindowScene] = scene.map { [$0] }
      ?? UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let windows = scenes.flatMap { $0.windows }
    return windows.first { $0.rootViewController is FlutterViewController }
      ?? windows.first { $0.isKeyWindow }
      ?? windows.first
  }

  private func addCover(in scene: UIWindowScene?) {
    guard cover == nil, let window = mainWindow(in: scene) else { return }
    let view = GradientView(frame: window.bounds)
    view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    view.isUserInteractionEnabled = true
    view.gradient.colors = colors.map { $0.cgColor }
    view.gradient.startPoint = CGPoint(x: 0.5, y: 0)
    view.gradient.endPoint = CGPoint(x: 0.5, y: 1)
    if let loaded = marks {
      let (silhouette, white) = loaded
      let insets = window.safeAreaInsets
      // Suv belgisi — Flutter pardasi va qulf paneli bilan bir xil (qaytganda almashinuv sezilmaydi).
      let markWidth = Self.watermarkWidth(bounds: window.bounds, insets: insets)
      if markWidth > 0 {
        let watermark = UIImageView(image: silhouette)
        watermark.frame = CGRect(x: -96, y: -36, width: markWidth, height: markWidth / Self.markAspect)
        watermark.contentMode = .scaleAspectFit
        watermark.tintColor = .white
        watermark.alpha = 0.07
        view.addSubview(watermark)
      }
      let height = Self.markHeight
      let width = height * Self.markAspect
      let safeHeight = window.bounds.height - insets.top - insets.bottom
      let center = CGPoint(x: window.bounds.midX, y: insets.top + 0.42 * safeHeight)
      let frame = CGRect(x: center.x - width / 2, y: center.y - height / 2, width: width, height: height)
      let base = UIImageView(image: silhouette)
      base.frame = frame
      base.contentMode = .scaleAspectFit
      base.tintColor = .white
      base.alpha = 0.6
      base.autoresizingMask = [.flexibleLeftMargin, .flexibleRightMargin, .flexibleTopMargin, .flexibleBottomMargin]
      view.addSubview(base)
      if let white {
        let top = UIImageView(image: white)
        top.frame = frame
        top.contentMode = .scaleAspectFit
        top.autoresizingMask = base.autoresizingMask
        view.addSubview(top)
      }
    }
    window.addSubview(view)
    cover = view
  }

  private func reveal(animated: Bool) {
    guard let view = cover else { return }
    cover = nil
    if animated {
      // Qisqa: ostidagi qulf paneli shu kadrda pardaning aynan o'zi (M11 180 ms dan keyin boshlanadi).
      UIView.animate(withDuration: 0.08, delay: 0, options: [.curveEaseOut], animations: {
        view.alpha = 0
      }, completion: { _ in view.removeFromSuperview() })
    } else {
      view.removeFromSuperview()
    }
  }

  private func removeCover() {
    cover?.removeFromSuperview()
    cover = nil
  }

  private func dismissPresented() {
    for scene in UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }) {
      for window in scene.windows {
        window.rootViewController?.presentedViewController?.dismiss(animated: false)
      }
    }
  }

  /// Qorong'i tema belgisi: butun shakli (shablon, oq 60 %) va oq qismlari (qalqon tepasi va "T").
  private func loadMarks() -> (UIImage, UIImage?)? {
    let key = registrar.lookupKey(forAsset: "assets/images/logo/mark_dark.png")
    guard let path = Bundle.main.path(forResource: key, ofType: nil),
          let image = UIImage(contentsOfFile: path)
    else { return nil }
    return (image.withRenderingMode(.alwaysTemplate), Self.whiteParts(of: image))
  }

  /// Faqat oq piksellar: alfa = R + A − 255 (Flutter'dagi `LockMark` filtri bilan bir xil).
  private static func whiteParts(of image: UIImage) -> UIImage? {
    guard let cg = image.cgImage else { return nil }
    let width = cg.width, height = cg.height
    var pixels = [UInt8](repeating: 0, count: width * height * 4)
    guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
    let made: CGImage? = pixels.withUnsafeMutableBytes { buffer -> CGImage? in
      guard let base = buffer.baseAddress,
            let ctx = CGContext(
              data: base, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
              space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
      else { return nil }
      ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
      let p = buffer.bindMemory(to: UInt8.self)
      for i in stride(from: 0, to: p.count, by: 4) {
        let a = Int(p[i + 3])
        // Premultiplied → asl qizil qiymat.
        let r = a == 0 ? 0 : min(255, Int(p[i]) * 255 / a)
        let alpha = UInt8(max(0, min(255, r + a - 255)))
        p[i] = alpha
        p[i + 1] = alpha
        p[i + 2] = alpha
        p[i + 3] = alpha
      }
      return ctx.makeImage()
    }
    guard let out = made else { return nil }
    return UIImage(cgImage: out, scale: image.scale, orientation: image.imageOrientation)
  }

  private static func color(argb: UInt32) -> UIColor {
    UIColor(
      red: CGFloat((argb >> 16) & 0xFF) / 255,
      green: CGFloat((argb >> 8) & 0xFF) / 255,
      blue: CGFloat(argb & 0xFF) / 255,
      alpha: CGFloat((argb >> 24) & 0xFF) / 255)
  }

  // MARK: - Biometrika

  private func biometry() -> [String: String] {
    let ctx = LAContext()
    var error: NSError?
    let ok = ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    let type: String
    switch ctx.biometryType {
    case .faceID: type = "face"
    case .touchID: type = "touch"
    default:
      if #available(iOS 17.0, *), ctx.biometryType == .opticID {
        type = "optic"
      } else {
        type = "none"
      }
    }
    let status: String
    if ok {
      status = "ready"
    } else if let code = error.map({ LAError.Code(rawValue: $0.code) }) ?? nil {
      switch code {
      case .biometryNotEnrolled, .passcodeNotSet: status = "notEnrolled"
      case .biometryLockout: status = "lockedOut"
      case .biometryNotAvailable: status = type == "none" ? "noHardware" : "permissionDenied"
      default: status = "unknown"
      }
    } else {
      status = "unknown"
    }
    return ["type": type, "status": status]
  }

  /// Biometrik ma'lumotlar holati belgisi: manba prefiksi (`d:` — iOS 18+
  /// `domainState`, `e:` — `evaluatedPolicyDomainState`) va holat ma'lumotining
  /// SHA-256 (base64). [source] berilsa — aynan o'sha manbadan (tekshiruvda
  /// saqlangan belgi bilan bir xil manba). Bilib bo'lmasa — nil.
  private func currentToken(source: String? = nil) -> String? {
    let ctx = LAContext()
    var error: NSError?
    _ = ctx.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error)
    let prefix: String
    if let source {
      prefix = source
    } else if #available(iOS 18.0, *) {
      prefix = "d:"
    } else {
      prefix = "e:"
    }
    let data: Data?
    switch prefix {
    case "d:":
      if #available(iOS 18.0, *) {
        data = ctx.domainState.biometry.stateHash
      } else {
        data = nil
      }
    case "e:":
      // iOS 18 da eskirgan, lekin ishlaydi: OS yangilangach ham eski belgi
      // bilan solishtiriladi (aks holda "noma'lum" bo'lib, o'zgarish sezilmasdi).
      data = ctx.evaluatedPolicyDomainState
    default:
      data = nil
    }
    guard let state = data else { return nil }
    return prefix + Data(SHA256.hash(data: state)).base64EncodedString()
  }

  private func check(token: String?) -> String {
    guard let token, token.count > 2 else { return "unknown" }
    // Saqlangan belgi qaysi manbadan bo'lsa — joriysi ham o'shandan.
    guard let current = currentToken(source: String(token.prefix(2))) else { return "unknown" }
    return token == current ? "same" : "changed"
  }
}

/// Gradient foni o'lcham bilan birga o'zgaradi (qatlam sinfi — `CAGradientLayer`).
private final class GradientView: UIView {
  override class var layerClass: AnyClass { CAGradientLayer.self }

  var gradient: CAGradientLayer {
    // swiftlint:disable:next force_cast
    layer as! CAGradientLayer
  }
}
