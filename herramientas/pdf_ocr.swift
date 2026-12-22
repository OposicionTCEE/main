// OCR de un PDF escaneado (sin capa de texto) con Vision, el motor del propio Mac.
// Uso: swift main/herramientas/pdf_ocr.swift fichero.pdf [primera] [ultima] > salida.txt
// Sin primera/ultima hace el PDF entero. Pensado para artículos que solo existen escaneados
// (pdf_texto.swift devuelve vacío en ellos). Idiomas: inglés y español.
import Foundation
import PDFKit
import AppKit
import Vision

let args = CommandLine.arguments
guard args.count > 1, let doc = PDFDocument(url: URL(fileURLWithPath: args[1])) else {
    FileHandle.standardError.write("No se pudo abrir el PDF\n".data(using: .utf8)!); exit(1)
}
let primera = args.count > 2 ? max(1, Int(args[2]) ?? 1) : 1
let ultima = args.count > 3 ? min(doc.pageCount, Int(args[3]) ?? doc.pageCount) : doc.pageCount
let escala: CGFloat = 3.0

for i in (primera - 1)..<ultima {
    guard let page = doc.page(at: i) else { continue }
    let r = page.bounds(for: .mediaBox)
    let w = Int(r.width * escala), h = Int(r.height * escala)
    guard w > 0, h > 0 else { continue }
    let img = NSImage(size: NSSize(width: w, height: h))
    img.lockFocus()
    NSColor.white.set(); NSRect(x: 0, y: 0, width: w, height: h).fill()
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x: escala, y: escala)
    page.draw(with: .mediaBox, to: ctx)
    img.unlockFocus()
    guard let tiff = img.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff),
          let cg = rep.cgImage else { continue }
    let req = VNRecognizeTextRequest()
    req.recognitionLevel = .accurate
    req.usesLanguageCorrection = true
    req.recognitionLanguages = ["en-US", "es-ES"]
    let handler = VNImageRequestHandler(cgImage: cg, options: [:])
    print("=== Página \(i + 1)")
    do {
        try handler.perform([req])
        for obs in (req.results ?? []) {
            if let c = obs.topCandidates(1).first { print(c.string) }
        }
    } catch {
        FileHandle.standardError.write("Error en la página \(i + 1): \(error)\n".data(using: .utf8)!)
    }
}
