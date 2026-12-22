// Memoria del proceso para las pruebas al instalar (main/VISOR.md §8 y §9, «Memoria»). Desde la 0.55 (F5).
//
// Hasta la 0.54 vivía en Visor/Medidas.swift, dentro de la app, para las líneas `memoria` y `memoria desglose` del registro
// de la Mesa, que eran de prueba y se quitaron en F5. Las pruebas la siguen usando para comprobar que la memoria de las
// imágenes de página (`MemoriaPagina`, que sí se queda) no pasa por malloc y vuelve al sistema al soltarlas
// (PruebasLectura.swift) y para comprobarse a sí misma (PruebasMedidas.swift). No entra en la app: el instalador compila la
// app con TCEE.swift y Visor/, y este fichero solo con las pruebas.

import Foundation

extension Medidas {
    /// Memoria del proceso en MB: phys_footprint, la que enseña el Monitor de Actividad. nil si el sistema no la da.
    static func memoriaMB() -> Double? {
        guard let info = infoVM() else { return nil }
        return Double(info.phys_footprint) / 1_048_576
    }

    fileprivate static func infoVM() -> task_vm_info_data_t? {
        var info = task_vm_info_data_t()
        var cuenta = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let r = withUnsafeMutablePointer(to: &info) { puntero -> kern_return_t in
            puntero.withMemoryRebound(to: integer_t.self, capacity: Int(cuenta)) { enteros in
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), enteros, &cuenta)
            }
        }
        guard r == KERN_SUCCESS else { return nil }
        return info
    }

    /// Cómo se reparte la huella, en MB. La huella es sobre todo memoria anónima (`internal` más `compressed`: la que el
    /// proceso pide sin fichero detrás), y de ella, la de malloc (en uso, o soltada y aún no devuelta al sistema); lo demás
    /// de la huella, sobre todo memoria de gráficos y cachés purgables.
    struct Desglose {
        var huella: Double
        var anonima: Double
        var mallocEnUso: Double
        var mallocReservada: Double
        /// Lo que malloc tiene soltado y aún no ha devuelto al sistema
        var mallocRetenida: Double { max(0, mallocReservada - mallocEnUso) }
        /// Memoria anónima que no lleva malloc (desde la 0.24, las imágenes de página, entre otras)
        var anonimaFueraDeMalloc: Double { max(0, anonima - mallocReservada) }
        /// Lo demás de la huella: gráficos (IOSurface) y cachés purgables, sobre todo
        var resto: Double { max(0, huella - anonima) }
    }

    static func desglose() -> Desglose? {
        guard let info = infoVM() else { return nil }
        var estadistica = malloc_statistics_t()
        malloc_zone_statistics(nil, &estadistica)      // nil: todas las zonas de malloc
        let mb = 1_048_576.0
        return Desglose(huella: Double(info.phys_footprint) / mb,
                        anonima: Double(info.internal + info.compressed) / mb,
                        mallocEnUso: Double(estadistica.size_in_use) / mb,
                        mallocReservada: Double(estadistica.size_allocated) / mb)
    }
}
