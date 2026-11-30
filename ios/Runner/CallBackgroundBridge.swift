import CoreImage
import Flutter
import Foundation
import ImageIO
import WebRTC
import flutter_webrtc

/// Uchrashuvdagi fon effekti — kanal `tezkor/call_background` (Dart: `lib/core/platform/call_background.dart`).
///
/// - `isSupported` → Bool: telefon odam niqobi va GPU'ni ko'taradi;
/// - `setEffect {mode: none|blur_light|blur|image, image?: bytes}` → Bool: hamma ulangan kameralar uchun bitta
///   effekt; rasm o'qilmasa — false va effekt o'zgarmaydi;
/// - `attach {trackId}` → Bool: flutter_webrtc kamera trekiga ishlovchi qo'shiladi (Dart'da LiveKit
///   `TrackProcessor` — trek qayta yaratilganda ham, yangi trek jo'natilishidan OLDIN chaqiriladi);
/// - `detach {trackId}`.
///
/// Kadrlar telefondan chiqmaydi, saqlanmaydi va log qilinmaydi; fon rasmi faqat xotirada.
final class CallBackgroundBridge: NSObject, FlutterPlugin {
  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "tezkor/call_background", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(CallBackgroundBridge(), channel: channel)
  }

  private var attached: [String: (track: LocalVideoTrack, processor: CallBackgroundProcessor)] = [:]

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "isSupported":
      result(CallBackgroundEngine.isSupported)
    case "setEffect":
      let mode = Self.mode(of: args["mode"] as? String)
      var image: CIImage?
      if mode == .image {
        guard let data = (args["image"] as? FlutterStandardTypedData)?.data, let decoded = CIImage(data: data),
          decoded.extent.width > 0, decoded.extent.height > 0
        else {
          result(false)
          return
        }
        image = decoded
      }
      CallBackgroundConfig.shared.set(mode, image: image)
      if mode != .none { CallBackgroundEngine.prewarm() }
      result(true)
    case "attach":
      guard let id = args["trackId"] as? String, !id.isEmpty else {
        result(false)
        return
      }
      result(attach(id))
    case "detach":
      if let id = args["trackId"] as? String { detach(id) }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func mode(of name: String?) -> CallBackgroundConfig.Mode {
    switch name {
    case "blur_light": return .blurLight
    case "blur": return .blur
    case "image": return .image
    default: return .none
    }
  }

  private func attach(_ id: String) -> Bool {
    if attached[id] != nil { return true }
    prune()
    guard let track = FlutterWebRTCPlugin.sharedSingleton()?.localTracks?[id] as? LocalVideoTrack else { return false }
    let processor = CallBackgroundProcessor()
    track.addProcessing(processor)
    attached[id] = (track, processor)
    return true
  }

  private func detach(_ id: String) {
    guard let entry = attached.removeValue(forKey: id) else { return }
    entry.track.removeProcessing(entry.processor)
  }

  /// Yopilgan treklar (flutter_webrtc ro'yxatidan chiqqan) tozalanadi.
  private func prune() {
    let live = FlutterWebRTCPlugin.sharedSingleton()?.localTracks
    for (id, entry) in attached where live?[id] == nil {
      entry.track.removeProcessing(entry.processor)
      attached.removeValue(forKey: id)
    }
  }
}

/// Bitta kamera treki uchun ishlovchi — flutter_webrtc `VideoProcessingAdapter` kadr navbatida chaqiradi.
/// Effekt o'chiq yoki kadr CVPixelBuffer emas — kadr o'zgarmasdan o'tadi.
final class CallBackgroundProcessor: NSObject, ExternalVideoProcessingDelegate {
  private let engine = CallBackgroundEngine()

  func onFrame(_ frame: RTCVideoFrame) -> RTCVideoFrame {
    guard let source = frame.buffer as? RTCCVPixelBuffer else { return frame }
    let orientation: CGImagePropertyOrientation
    switch frame.rotation.rawValue {
    case 90: orientation = .right
    case 180: orientation = .down
    case 270: orientation = .left
    default: orientation = .up
    }
    guard let out = engine.process(source.pixelBuffer, orientation: orientation) else { return frame }
    // Kesish va moslashtirish o'lchamlari asl kadrdagidek qoladi.
    let buffer = RTCCVPixelBuffer(
      pixelBuffer: out,
      adaptedWidth: source.width,
      adaptedHeight: source.height,
      cropWidth: source.cropWidth,
      cropHeight: source.cropHeight,
      cropX: source.cropX,
      cropY: source.cropY
    )
    return RTCVideoFrame(buffer: buffer, rotation: frame.rotation, timeStampNs: frame.timeStampNs)
  }
}
