import SwiftUI

/// La tarjeta como en el manual (07 · Tarjetas): la virtual en marfil, la física en azul noche,
/// con la esquina amarilla abajo a la derecha. El frente no lleva número completo: los datos van al dorso.
struct VistaTarjeta: View {
    let tarjeta: Tarjeta
    var dorso = false
    var ancho: CGFloat = 350

    private var escala: CGFloat { ancho / 856 }
    private var fisica: Bool { tarjeta.tipo == .fisica }

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 32 * escala, style: .continuous).fill(fisica ? Color.noche : Color.marfil)
            if dorso { atras } else { frente }
        }
        .overlay(alignment: .bottomTrailing) {
            if !dorso {
                Triangulo().fill(Color.amarillo).frame(width: (fisica ? 450 : 225) * escala, height: (fisica ? 300 : 150) * escala)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 32 * escala, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 32 * escala, style: .continuous)
            .strokeBorder(fisica ? Color.clear : Color(UIColor(hex: 0xE9E5DA)), lineWidth: 1.5 * escala * 2))
        .frame(width: ancho, height: ancho * 540 / 856)
        .environment(\.colorScheme, fisica ? .dark : .light)
        .accessibilityElement()
        .accessibilityLabel(etiqueta)
    }

    private var etiqueta: String {
        let t = fisica ? "Tarjeta física de zas" : "Tarjeta virtual de zas"
        return dorso ? t + ", número " + tarjeta.numeroEnBloques + ", vence " + tarjeta.vence + ", código " + tarjeta.cvv
            : t + " terminada en " + tarjeta.ultimos4
    }

    private var tinta: Color { fisica ? .blancoCalido : .noche }
    private var gris: Color { fisica ? Color(UIColor(hex: 0xA4A8B4)) : Color(UIColor(hex: 0x5D616D)) }

    private var frente: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Image(fisica ? "logo-oscuro" : "logo-claro").resizable().scaledToFit().frame(height: 95 * escala)
                Spacer()
                if !fisica {
                    Text("Virtual")
                        .font(.jakartaFijo(30 * escala * 1.25, .bold))
                        .foregroundStyle(Color(UIColor(hex: 0x7A5C00)))
                        .padding(.horizontal, 26 * escala).frame(height: 56 * escala)
                        .background(Capsule().fill(Color(UIColor(hex: 0xFFF3BF))))
                }
            }
            Spacer(minLength: 0)
            if fisica {
                HStack(spacing: 70 * escala) {
                    Chip3()
                        .frame(width: 200 * escala, height: 152 * escala)
                    Image(systemName: "wave.3.right").font(.system(size: 60 * escala, weight: .medium))
                        .foregroundStyle(Color(UIColor(hex: 0xA4A8B4)))
                }
                Spacer(minLength: 0)
                Text("débito · prepaga").font(.jakartaFijo(46 * escala, .semi)).foregroundStyle(Color(UIColor(hex: 0xE6E4DE)))
            } else {
                Text("•••• " + tarjeta.ultimos4).font(.jakartaFijo(64 * escala, .semi)).monospacedDigit().foregroundStyle(tinta)
                Spacer(minLength: 0)
                Text(tarjeta.titular + " · débito").font(.jakartaFijo(36 * escala, .semi)).tracking(1.5 * escala * 2)
                    .foregroundStyle(tinta).lineLimit(1)
            }
        }
        .padding(.horizontal, 128 * escala * 0.75).padding(.top, 110 * escala * 0.75).padding(.bottom, 92 * escala * 0.75)
    }

    private var atras: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                dato("NÚMERO", tarjeta.numeroEnBloques, grande: true)
                Spacer()
                Image("simbolo").resizable().scaledToFit().frame(height: 88 * escala)
            }
            Spacer(minLength: 0)
            HStack(spacing: 200 * escala) {
                dato("VENCE", tarjeta.vence)
                dato("CÓDIGO", tarjeta.cvv)
            }
            Spacer(minLength: 0)
            dato("TITULAR", tarjeta.titular)
        }
        .padding(.horizontal, 128 * escala * 0.75).padding(.vertical, 120 * escala * 0.75)
    }

    private func dato(_ k: String, _ v: String, grande: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 8 * escala) {
            Text(k).font(.jakartaFijo(30 * escala, .semi)).tracking(3 * escala).foregroundStyle(gris)
            Text(v).font(.jakartaFijo((grande ? 72 : 54) * escala, .semi)).monospacedDigit().foregroundStyle(tinta)
                .lineLimit(1).minimumScaleFactor(0.6)
        }
    }
}

/// El chip champaña plano de la física.
private struct Chip3: View {
    var body: some View {
        GeometryReader { g in
            let w = g.size.width, h = g.size.height
            ZStack {
                RoundedRectangle(cornerRadius: w * 0.14, style: .continuous).fill(Color(UIColor(hex: 0xD1C8B8)))
                Path { p in
                    p.move(to: CGPoint(x: w * 0.32, y: 0)); p.addLine(to: CGPoint(x: w * 0.32, y: h))
                    p.move(to: CGPoint(x: w * 0.68, y: 0)); p.addLine(to: CGPoint(x: w * 0.68, y: h))
                    p.move(to: CGPoint(x: 0, y: h * 0.35)); p.addLine(to: CGPoint(x: w * 0.32, y: h * 0.35))
                    p.move(to: CGPoint(x: 0, y: h * 0.65)); p.addLine(to: CGPoint(x: w * 0.32, y: h * 0.65))
                    p.move(to: CGPoint(x: w * 0.68, y: h * 0.35)); p.addLine(to: CGPoint(x: w, y: h * 0.35))
                    p.move(to: CGPoint(x: w * 0.68, y: h * 0.65)); p.addLine(to: CGPoint(x: w, y: h * 0.65))
                    p.move(to: CGPoint(x: w * 0.32, y: h * 0.5)); p.addLine(to: CGPoint(x: w * 0.68, y: h * 0.5))
                }
                .stroke(Color(UIColor(hex: 0xA89E8C)), lineWidth: max(1, w * 0.02))
            }
            .clipShape(RoundedRectangle(cornerRadius: w * 0.14, style: .continuous))
        }
    }
}
