import SwiftUI
import UIKit

/// Plus Jakarta Sans, una sola familia. 500 para leer, 700 para títulos chicos y botones,
/// 800 sólo para el saldo y los títulos grandes. Los montos, siempre con cifras tabulares.
enum Peso {
    case medio, semi, bold, extra
    var nombre: String {
        switch self {
        case .medio: return "PlusJakartaSans-Medium"
        case .semi: return "PlusJakartaSans-SemiBold"
        case .bold: return "PlusJakartaSans-Bold"
        case .extra: return "PlusJakartaSans-ExtraBold"
        }
    }
    var sistema: UIFont.Weight {
        switch self {
        case .medio: return .medium
        case .semi: return .semibold
        case .bold: return .bold
        case .extra: return .heavy
        }
    }
}

extension Font {
    /// Jakarta que acompaña al Dynamic Type del teléfono (con tope en la raíz).
    static func jakarta(_ tamano: CGFloat, _ peso: Peso = .medio, relativo: Font.TextStyle = .body) -> Font {
        .custom(peso.nombre, size: tamano, relativeTo: relativo)
    }
    /// Jakarta de tamaño fijo: los montos grandes y los títulos no rompen la grilla.
    static func jakartaFijo(_ tamano: CGFloat, _ peso: Peso = .extra) -> Font {
        .custom(peso.nombre, fixedSize: tamano)
    }
}

extension UIFont {
    static func jakarta(_ tamano: CGFloat, _ peso: Peso = .extra) -> UIFont {
        UIFont(name: peso.nombre, size: tamano) ?? .systemFont(ofSize: tamano, weight: peso.sistema)
    }
}

extension View {
    /// Texto corrido (15, gris, interlineado 1,4).
    func parrafo(_ tamano: CGFloat = 15, color: Color = .sec) -> some View {
        self.font(.jakarta(tamano)).foregroundStyle(color).lineSpacing(tamano * 0.1).fixedSize(horizontal: false, vertical: true)
    }
    /// Rótulo de sección (.eti: 13, 700, gris).
    func rotulo(_ color: Color = .sec) -> some View {
        self.font(.jakarta(13, .bold, relativo: .footnote)).foregroundStyle(color).lineLimit(1)
    }
}

/// Título en Jakarta 800 con renglones balanceados (sin viudas): si ocupa dos o más renglones,
/// busca el ancho más angosto que mantiene la misma cantidad. Interlineado 1,12 y tracking −0,03 em (.t1).
struct Titulo: View {
    let texto: String
    var tamano: CGFloat = 30
    var color: Color = .texto
    var centrado = false
    @Environment(\.dynamicTypeSize) private var dts

    init(_ texto: String, tamano: CGFloat = 30, color: Color = .texto, centrado: Bool = false) {
        self.texto = texto; self.tamano = tamano; self.color = color; self.centrado = centrado
    }

    private var escala: CGFloat {
        switch dts {
        case .xSmall, .small, .medium: return 0.95
        case .large: return 1
        case .xLarge: return 1.05
        default: return 1.1
        }
    }

    var body: some View {
        let t = tamano * escala
        EtiquetaTitulo(texto: texto, fuente: .jakarta(t, .extra), color: UIColor(color),
                       interlineado: tamano >= 34 ? 1.02 : 1.12, tracking: t * (tamano >= 24 ? -0.03 : -0.02), centrado: centrado)
            .frame(maxWidth: .infinity, alignment: centrado ? .center : .leading)
            .accessibilityElement()
            .accessibilityLabel(texto.replacingOccurrences(of: "\u{00A0}", with: " "))
            .accessibilityAddTraits(.isHeader)
    }
}

/// UILabel con interlineado fijo y renglones balanceados.
struct EtiquetaTitulo: UIViewRepresentable {
    let texto: String
    let fuente: UIFont
    let color: UIColor
    var interlineado: CGFloat = 1.12
    var tracking: CGFloat = 0
    var centrado = false

    func makeUIView(context: Context) -> UILabel {
        let l = UILabel()
        l.numberOfLines = 0
        l.lineBreakMode = .byWordWrapping
        l.lineBreakStrategy = .pushOut
        l.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        l.setContentHuggingPriority(.defaultLow, for: .horizontal)
        l.isAccessibilityElement = false
        return l
    }

    func updateUIView(_ l: UILabel, context: Context) {
        l.attributedText = atribuido
    }

    var atribuido: NSAttributedString {
        let alto = fuente.pointSize * interlineado
        let p = NSMutableParagraphStyle()
        p.minimumLineHeight = alto
        p.maximumLineHeight = alto
        p.alignment = centrado ? .center : .natural
        p.lineBreakStrategy = .pushOut
        let natural = fuente.ascender - fuente.descender
        let desplazar = (alto - natural) / 2
        return NSAttributedString(string: texto, attributes: [
            .font: fuente, .foregroundColor: color, .paragraphStyle: p, .kern: tracking,
            .baselineOffset: desplazar / 2,
        ])
    }

    func sizeThatFits(_ propuesta: ProposedViewSize, uiView: UILabel, context: Context) -> CGSize? {
        let ancho = propuesta.width ?? 10_000
        let a = atribuido
        func medir(_ w: CGFloat) -> CGSize {
            a.boundingRect(with: CGSize(width: w, height: .greatestFiniteMagnitude),
                           options: [.usesLineFragmentOrigin], context: nil).integral.size
        }
        let completo = medir(ancho)
        let alto = fuente.pointSize * interlineado
        let renglones = Int((completo.height / alto).rounded())
        guard renglones >= 2, propuesta.width != nil else {
            return CGSize(width: propuesta.width ?? completo.width, height: completo.height)
        }
        var bajo: CGFloat = ancho / CGFloat(renglones), alto2 = ancho
        for _ in 0..<12 {
            let medio = (bajo + alto2) / 2
            if Int((medir(medio).height / alto).rounded()) > renglones { bajo = medio } else { alto2 = medio }
        }
        let w = min(ancho, ceil(alto2) + 1)
        uiView.preferredMaxLayoutWidth = w
        let final = medir(w)
        return CGSize(width: w, height: final.height)
    }
}
