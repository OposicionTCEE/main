// La app TCEE del iPad (desde la 0.58, F6: main/VISOR.md §13). De momento, solo para el simulador: abre los PDF de sus
// Documentos en pestañas, con desplazamiento continuo y zoom, y las páginas nítidas a la escala de la pantalla, dibujadas por
// el motor del núcleo del visor (PDFium), el mismo que el de la Mesa del Mac: app/mac/Visor, tal cual (app/ipad/nucleo.txt).
// La fabrica y la abre en el simulador scripts/instalar_ipad.sh (tarea «Probar la app en el simulador de iPad»), con swiftc,
// sin proyecto de Xcode.
//
// Con el ciclo de vida de escenas de UIKit (UIScene), que iOS 27 exige a las apps fabricadas con su SDK (TN3187 de Apple): la
// escena la declaran Info.plist (UIApplicationSceneManifest, «EscenaTCEE») y, por si acaso, también la app aquí.

import UIKit

@main
final class AppTCEE: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        FallosTactil.vigilar()
        let info = Bundle.main.infoDictionary ?? [:]
        let version = info["CFBundleShortVersionString"] as? String ?? "?"
        let pdfium = info["TCEEPDFium"] as? String ?? "?"
        var linea = "app abre: TCEE \(version) para iPad"
        #if targetEnvironment(simulator)
        linea += " (simulador)"
        #endif
        linea += ", iPadOS \(UIDevice.current.systemVersion); PDFium \(pdfium)"
        if !MotorPDFium.disponible { linea += " (la app se fabricó sin él: no puede abrir PDF)" }
        // 0.60: MuPDF, para guardar las marcas en el PDF
        linea += "; MuPDF " + (GuardadoTactil.version ?? "no (la app se fabricó sin él: no guarda las marcas)")
        RegistroTactil.anotar(linea)
        return true
    }

    func application(_ application: UIApplication, configurationForConnecting sesion: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let c = UISceneConfiguration(name: "Default Configuration", sessionRole: sesion.role)
        c.delegateClass = EscenaTCEE.self
        return c
    }
}

/// La escena de la app: su ventana, con la pantalla principal
@objc(EscenaTCEE)
final class EscenaTCEE: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let escena = scene as? UIWindowScene else { return }
        let w = UIWindow(windowScene: escena)
        w.rootViewController = PantallaPrincipal()
        window = w
        w.makeKeyAndVisible()
        let pantalla = escena.screen
        RegistroTactil.anotar("app: pantalla de \(Int(pantalla.bounds.width)) × \(Int(pantalla.bounds.height)) pt, "
                              + "×\(RegistroTactil.dos(pantalla.scale)) píxeles por punto")
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        RegistroTactil.anotar("app: al fondo")
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        RegistroTactil.anotar("app: vuelve al frente")
    }
}
