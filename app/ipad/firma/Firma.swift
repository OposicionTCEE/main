// Solo para la firma de la app del iPad de verdad (desde la 0.61; main/VISOR.md §13). scripts/instalar_ipad_dispositivo.sh
// copia esta carpeta a una temporal y la fabrica con xcodebuild -allowProvisioningUpdates para que Xcode haga, con la cuenta
// del usuario, el certificado de desarrollo y el perfil del iPad. Esta app no se instala nunca: de ella solo se sacan el
// perfil (embedded.mobileprovision) y sus derechos, con los que se firma la app de verdad, la que fabrica swiftc.
// No es parte de la app (instalar_ipad.sh y sintaxis_swift.py solo miran app/ipad/*.swift, sin las subcarpetas).
import UIKit
@main final class FirmaTCEE: UIResponder, UIApplicationDelegate {}
