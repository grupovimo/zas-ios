import SwiftUI
import UIKit

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }

    /// Color que cambia con la apariencia: el primero es el claro (la cara de la marca), el segundo el oscuro.
    static func dinamico(_ claro: UInt32, _ oscuro: UInt32, ac: CGFloat = 1, ao: CGFloat = 1) -> UIColor {
        UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: oscuro, alpha: ao) : UIColor(hex: claro, alpha: ac) }
    }
}

/// Tokens del manual (marca/index.html) y de pantallas/app.css. Blanco y marfil de base, tinta azul noche,
/// amarillo con medida. El oscuro no es el claro invertido: azul noche hondo y texto blanco cálido.
extension Color {
    private static func d(_ c: UInt32, _ o: UInt32, ac: CGFloat = 1, ao: CGFloat = 1) -> Color {
        Color(UIColor.dinamico(c, o, ac: ac, ao: ao))
    }

    // Superficies
    /// Marfil (#FAF8F3): el fondo de las pantallas con tarjetas.
    static let fondo = d(0xFAF8F3, 0x0F1118)
    /// Blanco: el fondo de bienvenida, alta y confirmaciones.
    static let blanca = d(0xFFFFFF, 0x0F1118)
    /// Las tarjetas (.card).
    static let sup = d(0xFFFFFF, 0x181B24)
    /// Hueso: avatares, segmentos, fondos suaves.
    static let hueso = d(0xF1EEE6, 0x1E212C)
    /// Arena: bordes y separadores.
    static let linea = d(0xE9E5DA, 0x2A2E3A)
    static let lineaCorte = d(0xD6D1C5, 0x3A3F4C)

    // Texto
    static let texto = d(0x14161F, 0xF2F0EA)
    static let sec = d(0x5D616D, 0xA4A8B4)
    static let ter = d(0x8A8E99, 0x7C8190)
    static let pestanaApagada = d(0x6B6F7A, 0x8A8E99)

    /// El botón principal: azul noche en claro, blanco cálido en oscuro.
    static let tinta = d(0x14161F, 0xF2F0EA)
    static let sobreTinta = d(0xFFFFFF, 0x14161F)

    // Fijos de marca
    static let amarillo = Color(UIColor(hex: 0xFFC800))
    static let noche = Color(UIColor(hex: 0x14161F))
    static let noche2 = Color(UIColor(hex: 0x1E212C))
    static let marfil = Color(UIColor(hex: 0xFAF8F3))
    static let blancoCalido = Color(UIColor(hex: 0xF2F0EA))
    static let grisSobreNoche = Color(UIColor(hex: 0xC9CCD4))

    static let amSuave = d(0xFFF3BF, 0x3A3216)
    static let ambar = d(0x7A5C00, 0xFFD84D)

    // Estados
    static let verde = d(0x127A47, 0x5BD08F)
    static let verdeSuave = d(0xE3F3EA, 0x16301F)
    static let verdeTinta = d(0x0E5A34, 0x8FE0B2)
    static let rojo = d(0xB3261E, 0xFF8A7A)
    static let rojoSuave = d(0xFBE5E2, 0x3A1C1A)
    static let interruptorApagado = d(0xD8D4CA, 0x3A3F4C)
    static let radioApagado = d(0xB8B4AA, 0x5A5F6B)

    /// La tarjeta congelada (pantalla 12).
    static let hielo = d(0xDEE6EE, 0x1E2A36, ac: 0.78, ao: 0.82)
    static let hieloAviso = d(0xE6ECF2, 0x1C2633)
    static let hieloTexto = d(0x1F3347, 0xC9D8E8)

    /// Barra de pestañas.
    static let barra = d(0xFFFFFF, 0x14161F)
}
