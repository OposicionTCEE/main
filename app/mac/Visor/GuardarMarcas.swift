// Guardar las marcas de la Mesa en el PDF: por qué camino (0.57, F6; main/VISOR.md §10b). Núcleo (VISOR.md §3): sin AppKit.
//
// La herramienta en C, tcee-guardar (app/mac/MuPDF, con el MuPDF que trae PyMuPDF), hace lo mismo que scripts/mesa_guardar.py:
// el mismo encargo, la misma respuesta y el mismo PDF. La app la usa solo si scripts/instalar_mupdf.sh la aprobó al instalar
// (los dos caminos salieron iguales) y dejó en ~/.tcee/mupdf/aprobado la suma de esa herramienta: si la de ahora es otra, no
// vale. Si no hay herramienta aprobada, o si contesta «usar-python» (lo que no sabe hacer igual, como las marcas de otros
// programas: lo dice sin haber escrito nada), guarda mesa_guardar.py, como hasta la 0.56. Lo lanza TCEE.swift
// (MesaMac.ejecutarGuardado); esto solo decide, para que se pueda probar sin la app (Pruebas/PruebasGuardarMarcas.swift).

import Foundation
import CryptoKit

enum GuardarMarcas {
    /// La herramienta, en la carpeta de MuPDF de la app (`casa`: la carpeta del usuario)
    static func herramienta(casa: URL) -> URL { casa.appendingPathComponent(".tcee/mupdf/tcee-guardar") }

    /// La aprobación del instalador, al lado: «clave=valor» por línea (herramienta, mupdf, pymupdf y fecha)
    static func aprobacion(casa: URL) -> URL { casa.appendingPathComponent(".tcee/mupdf/aprobado") }

    /// La suma SHA-256 de un fichero, en hexadecimal (64 letras); nil si no se puede leer
    static func suma(_ url: URL) -> String? {
        guard let datos = try? Data(contentsOf: url) else { return nil }
        return SHA256.hash(data: datos).map { String(format: "%02x", $0) }.joined()
    }

    /// Lo que dice la aprobación: «clave=valor» por línea, sin espacios a los lados; las líneas sin «=» no cuentan.
    /// 0.57.1: los renglones se cortan con `isNewline`, porque en Swift «\r\n» es una sola letra (Character), que no es
    /// ni «\n» ni «\r» (VISOR.md §11, trampas)
    static func leerAprobacion(_ texto: String) -> [String: String] {
        var res: [String: String] = [:]
        for linea in texto.split(whereSeparator: { $0.isNewline }) {
            guard let i = linea.firstIndex(of: "=") else { continue }
            let clave = String(linea[..<i]).trimmingCharacters(in: .whitespaces)
            res[clave] = String(linea[linea.index(after: i)...]).trimmingCharacters(in: .whitespaces)
        }
        return res
    }

    /// La herramienta en C si está, se puede ejecutar y es la que aprobó el instalador (su suma); si no, nil: guarda Python
    static func enC(casa: URL, gestor: FileManager = .default) -> URL? {
        let h = herramienta(casa: casa)
        guard gestor.isExecutableFile(atPath: h.path),
              let texto = try? String(contentsOf: aprobacion(casa: casa), encoding: .utf8),
              let aprobada = leerAprobacion(texto)["herramienta"], !aprobada.isEmpty,
              let s = suma(h), s == aprobada.lowercased() else { return nil }
        return h
    }

    /// Si la respuesta de la herramienta pide que lo guarde Python. Solo «usar-python»: un fallo de verdad («guardar»,
    /// «protegido»…) se contesta tal cual, como lo contestaría mesa_guardar.py
    static func pidePython(_ r: [String: Any]) -> Bool {
        (r["ok"] as? Bool) != true && (r["codigo"] as? String) == "usar-python"
    }
}
