import Flutter
import PDFKit
import UIKit

/// PDF varaqlarini rasm qilib chizish — ilova ichidagi hujjat ko'ruvchisi uchun
/// (kanal `tezkor/pdf_pages`, Dart: `lib/core/widgets/doc_viewer/files/pdf_page_images.dart`).
///
/// - `open {path}` → `{handle, pageCount, sizes: [w0, h0, w1, h1, …], memory}` — varaq
///   o'lchamlari pt'da, ko'rinadigan maydon (`cropBox`) va burilish hisobga olingan;
///   `memory` — telefonning umumiy xotirasi (bayt): kam bo'lsa Dart kesh va rasm
///   o'lchamini kichraytiradi.
/// - `render {handle, page, width}` → PNG: oq fonda, `width` piksel enida.
/// - `close {handle}`.
///
/// Xatolar (`FlutterError.code`): `encrypted` — parol bilan himoyalangan;
/// `invalid` — PDF emas yoki buzilgan; `closed` — hujjat yopilgan; `range` —
/// bunday varaq yo'q; `render` — chizib bo'lmadi (xotira). Hujjat PDFKit bilan
/// ochiladi, varaq CoreGraphics bilan chiziladi; hammasi bitta ketma-ket
/// navbatda (PDFKit oqimlararo xavfsiz emas), natija asosiy oqimda.
/// Hech narsa log qilinmaydi.
final class PdfPagesBridge: NSObject, FlutterPlugin {
  private let queue = DispatchQueue(label: "uz.tezkorhimoya.pdf_pages", qos: .userInitiated)

  /// Faqat [queue] ichida o'qiladi va yoziladi.
  private var documents: [Int: PDFDocument] = [:]
  private var nextHandle = 1

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "tezkor/pdf_pages", binaryMessenger: registrar.messenger())
    registrar.addMethodCallDelegate(PdfPagesBridge(), channel: channel)
  }

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "open":
      guard let path = args["path"] as? String, !path.isEmpty else {
        result(Self.error("invalid"))
        return
      }
      run(result) { try self.open(path: path) }
    case "render":
      guard let handle = (args["handle"] as? NSNumber)?.intValue,
            let page = (args["page"] as? NSNumber)?.intValue,
            let width = (args["width"] as? NSNumber)?.intValue
      else {
        result(Self.error("range"))
        return
      }
      run(result) { try self.render(handle: handle, page: page, width: width) }
    case "close":
      let handle = (args["handle"] as? NSNumber)?.intValue ?? 0
      run(result) {
        self.documents.removeValue(forKey: handle)
        return nil
      }
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private struct Failure: Error {
    let code: String
  }

  private static func error(_ code: String) -> FlutterError {
    FlutterError(code: code, message: nil, details: nil)
  }

  /// Ishni navbatda bajaradi, natijani asosiy oqimda qaytaradi.
  private func run(_ result: @escaping FlutterResult, _ work: @escaping () throws -> Any?) {
    queue.async {
      var value: Any?
      autoreleasepool {
        do {
          value = try work()
        } catch let failure as Failure {
          value = Self.error(failure.code)
        } catch {
          value = Self.error("render")
        }
      }
      let reply = value
      DispatchQueue.main.async { result(reply) }
    }
  }

  // MARK: - Hujjat

  private func open(path: String) throws -> [String: Any] {
    let url = URL(fileURLWithPath: path)
    guard let document = PDFDocument(url: url) else { throw Failure(code: "invalid") }
    // Bo'sh parol bilan ochiladiganlarini PDFKit o'zi ochadi; qolgani — parol kerak.
    if document.isLocked { throw Failure(code: "encrypted") }
    let count = document.pageCount
    guard count > 0 else { throw Failure(code: "invalid") }
    var sizes: [Double] = []
    sizes.reserveCapacity(count * 2)
    for index in 0..<count {
      let size = document.page(at: index).flatMap { Self.displaySize(of: $0) } ?? CGSize(width: 595.28, height: 841.89)
      sizes.append(Double(size.width))
      sizes.append(Double(size.height))
    }
    let handle = nextHandle
    nextHandle += 1
    documents[handle] = document
    let memory = Int(clamping: ProcessInfo.processInfo.physicalMemory)
    return ["handle": handle, "pageCount": count, "sizes": sizes, "memory": memory]
  }

  /// Ko'rinadigan o'lcham (pt): `cropBox`, 90°/270° burilishda eni va bo'yi almashadi.
  private static func displaySize(of page: PDFPage) -> CGSize? {
    guard let cg = page.pageRef else { return nil }
    let box = cg.getBoxRect(.cropBox)
    guard box.width > 0, box.height > 0 else { return nil }
    let rotated = abs(cg.rotationAngle) % 180 == 90
    return rotated ? CGSize(width: box.height, height: box.width) : box.size
  }

  private func render(handle: Int, page index: Int, width: Int) throws -> FlutterStandardTypedData {
    guard let document = documents[handle] else { throw Failure(code: "closed") }
    guard index >= 0, index < document.pageCount, let page = document.page(at: index),
          let cg = page.pageRef, let size = Self.displaySize(of: page)
    else { throw Failure(code: "range") }
    let pixelWidth = CGFloat(max(16, min(width, 8192)))
    let scale = pixelWidth / size.width
    let pixels = CGSize(width: pixelWidth, height: max(1, (size.height * scale).rounded()))
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = true
    format.preferredRange = .standard
    let renderer = UIGraphicsImageRenderer(size: pixels, format: format)
    let png = renderer.pngData { context in
      UIColor.white.setFill()
      context.fill(CGRect(origin: .zero, size: pixels))
      let c = context.cgContext
      c.interpolationQuality = .high
      c.setRenderingIntent(.defaultIntent)
      // PDF koordinatalari pastdan yuqoriga: aylantirib, varaq o'lchamiga keltiriladi.
      c.translateBy(x: 0, y: pixels.height)
      c.scaleBy(x: scale, y: -scale)
      // `cropBox` siljishi va burilishi (kattalashtirmaydi — o'lcham varaqnikiga teng).
      c.concatenate(cg.getDrawingTransform(.cropBox, rect: CGRect(origin: .zero, size: size), rotate: 0, preserveAspectRatio: true))
      c.clip(to: cg.getBoxRect(.cropBox))
      c.drawPDFPage(cg)
    }
    guard !png.isEmpty else { throw Failure(code: "render") }
    return FlutterStandardTypedData(bytes: png)
  }
}
