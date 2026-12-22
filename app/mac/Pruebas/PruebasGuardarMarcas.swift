// Pruebas de Visor/GuardarMarcas.swift (0.57, F6; main/VISOR.md §8 y §10b), sin PDFium: la herramienta en C solo vale si el
// instalador la aprobó con su suma (sin herramienta, sin aprobación, con la de otra herramienta o sin permiso para ejecutarla,
// guarda Python), lo que dice la aprobación y cuándo una respuesta pide repetirlo con Python. Que guarde igual que Python lo
// prueba al instalar scripts/visor/guardar_dos_caminos.py (con «pruebas-visor --comparar-pdf», CompararPDF.swift).

import Foundation

func probarGuardarMarcas(_ r: inout ResultadoPruebas) {
    let gestor = FileManager.default
    let casa = gestor.temporaryDirectory.appendingPathComponent("tcee-guardar-marcas-\(UUID().uuidString)")
    defer { try? gestor.removeItem(at: casa) }
    let h = GuardarMarcas.herramienta(casa: casa)
    let a = GuardarMarcas.aprobacion(casa: casa)
    try? gestor.createDirectory(at: h.deletingLastPathComponent(), withIntermediateDirectories: true)
    r.comprobar(GuardarMarcas.enC(casa: casa) == nil, "0.57: sin la herramienta en C, guarda Python")

    try? Data("#!/bin/sh\necho prueba\n".utf8).write(to: h)
    try? gestor.setAttributes([.posixPermissions: 0o755], ofItemAtPath: h.path)
    r.comprobar(GuardarMarcas.enC(casa: casa) == nil, "0.57: con la herramienta pero sin aprobar, guarda Python")

    let s = GuardarMarcas.suma(h) ?? ""
    r.comprobar(s.count == 64 && s == s.lowercased(), "0.57: la suma de la herramienta, SHA-256 en hexadecimal: \(s.count) letras")
    try? Data("herramienta=\(s.uppercased())\nmupdf=1.26.10\n".utf8).write(to: a)
    r.comprobar(GuardarMarcas.enC(casa: casa) == h, "0.57: aprobada con su suma (en mayúsculas o en minúsculas), la usa la app")

    try? Data("herramienta=\(String(repeating: "0", count: 64))\n".utf8).write(to: a)
    r.comprobar(GuardarMarcas.enC(casa: casa) == nil, "0.57: aprobada otra herramienta (otra suma), guarda Python")

    try? Data("herramienta=\(s)\n".utf8).write(to: a)
    try? gestor.setAttributes([.posixPermissions: 0o644], ofItemAtPath: h.path)
    r.comprobar(GuardarMarcas.enC(casa: casa) == nil, "0.57: sin permiso para ejecutarla, guarda Python")

    let leido = GuardarMarcas.leerAprobacion(" herramienta = ab12 \r\nmupdf=1.26.10\nbasura\n=x\n")
    r.comprobar(leido["herramienta"] == "ab12" && leido["mupdf"] == "1.26.10" && leido.count == 3,
                "0.57: la aprobación, «clave=valor» por línea, sin espacios a los lados: \(leido)")

    r.comprobar(GuardarMarcas.pidePython(["ok": false, "codigo": "usar-python", "error": "x"])
                && !GuardarMarcas.pidePython(["ok": false, "codigo": "guardar", "error": "x"])
                && !GuardarMarcas.pidePython(["ok": true, "incremental": true, "puestas": 1, "quitadas": 0])
                && !GuardarMarcas.pidePython([:]),
                "0.57: solo «usar-python» pide repetirlo con Python (un fallo de verdad se contesta tal cual)")
}
