import SwiftUI

/// Descuentos de barrio (pantalla 14): el de hoy destacado y los comercios a menos de 1 km.
struct DescuentosPantalla: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var dismiss
    @State private var rubro: Descuento.Rubro?

    private var rubros: [Descuento.Rubro] {
        var r: [Descuento.Rubro] = []
        for d in estado.panel.descuentos where !r.contains(d.rubro) { r.append(d.rubro) }
        return r
    }
    private var lista: [Descuento] { estado.panel.descuentos.filter { rubro == nil || $0.rubro == rubro } }

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Descuentos de barrio") { dismiss() }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 6) {
                        Icono("ubicacion", tamano: 15, peso: .semibold)
                        Text("Cerca de " + estado.usuario.barrio + ", CABA").font(.jakarta(14, .semi))
                    }
                    .foregroundStyle(Color.sec)
                    .padding(.horizontal, 2).padding(.bottom, 12)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            Chip(titulo: "Todos", activo: rubro == nil) { rubro = nil }
                            ForEach(rubros, id: \.self) { r in Chip(titulo: r.nombre, activo: rubro == r) { rubro = r } }
                        }
                    }
                    if let d = estado.panel.descuentos.first, rubro == nil || rubro == d.rubro {
                        destacado(d).padding(.top, 14)
                    }
                    EncabezadoSeccion(titulo: "A menos de 1 km")
                    VStack(spacing: 0) {
                        ForEach(lista) { d in
                            Button { estado.abrir(.descuento(d.id)) } label: {
                                HStack(spacing: 12) {
                                    Avatar(texto: d.iniciales, tamano: 48)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(d.nombre).font(.jakarta(15, .bold)).foregroundStyle(Color.texto).lineLimit(1)
                                        Text(Self.distancia(d.metros) + " · " + d.cuando).font(.jakarta(13)).foregroundStyle(Color.sec).lineLimit(1)
                                    }
                                    Spacer(minLength: 8)
                                    Text(String(d.porcentaje) + Formato.nbsp + "%")
                                        .font(.jakarta(14, .extra)).foregroundStyle(Color.ambar)
                                        .padding(.horizontal, 10).frame(minWidth: 56).frame(height: 30)
                                        .background(Capsule().fill(Color.amSuave))
                                }
                                .padding(.horizontal, 14).padding(.vertical, 12)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            if d.id != lista.last?.id { Separador() }
                        }
                    }
                    .caja()
                    Text("Comercios y descuentos de muestra.").font(.jakarta(12)).foregroundStyle(Color.sec)
                        .frame(maxWidth: .infinity).padding(.top, 12)
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
    }

    static func distancia(_ m: Int) -> String { m < 1000 ? "\(m) m" : String(format: "%.1f km", Double(m) / 1000).replacingOccurrences(of: ".", with: ",") }

    /// La promo del día (.dest): azul noche con la esquina amarilla.
    private func destacado(_ d: Descuento) -> some View {
        Button { estado.abrir(.descuento(d.id)) } label: {
            VStack(alignment: .leading, spacing: 0) {
                Text("Hoy, " + Fecha.dia(.now)).font(.jakarta(13, .bold)).foregroundStyle(Color.grisSobreNoche)
                Text(String(d.porcentaje) + Formato.nbsp + "% en " + d.rubro.nombre.lowercased())
                    .font(.jakartaFijo(24, .extra)).tracking(-0.5).foregroundStyle(.white)
                    .padding(.top, 4).padding(.bottom, 2)
                Text("Pagando con QR · tope " + Formato.plata(d.tope, centavos: false) + " por semana").font(.jakarta(13.5)).foregroundStyle(Color.grisSobreNoche)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(Color.noche)
            .esquinaAmarilla(ancho: 70, alto: 50)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        }
        .buttonStyle(Presionable())
        .accessibilityElement(children: .combine)
    }
}

/// El detalle de un descuento (hoja): cómo se usa y el botón para pagar ahí.
struct DetalleDescuento: View {
    @Environment(Estado.self) private var estado
    let id: String

    var body: some View {
        if let d = estado.panel.descuentos.first(where: { $0.id == id }), let c = estado.comercio(d.comercioID) {
            // Hoja a media altura: el detalle scrollea y el botón queda siempre a la vista abajo.
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 12) {
                        Avatar(texto: d.iniciales, tamano: 52, estilo: .oscuro)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(d.nombre).font(.jakarta(18, .extra)).tracking(-0.3).foregroundStyle(Color.texto)
                            Text(c.direccion + " · " + DescuentosPantalla.distancia(d.metros)).font(.jakarta(13)).foregroundStyle(Color.sec)
                        }
                    }
                    .padding(.top, 26)
                    detalle(d)
                    Text("El descuento se ve en el ticket antes de pagar. No hay que hacer nada más.").parrafo(13.5).padding(.top, 12)
                }
                .padding(.horizontal, 20).padding(.bottom, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                PieBotones {
                    Button {
                        estado.abrir(.pagar(c.id))
                    } label: {
                        Label { Text("Pagar ahí con QR") } icon: { Icono("scan", tamano: 17, peso: .semibold) }
                    }
                    .buttonStyle(.principal)
                }
            }
        } else {
            Vacio(titulo: "Ese descuento ya no está", texto: "Mirá los otros de tu barrio.")
        }
    }

    private func detalle(_ d: Descuento) -> some View {
        VStack(spacing: 0) {
            linea("Descuento", String(d.porcentaje) + Formato.nbsp + "%")
            Separador()
            linea("Cuándo", d.cuando.capitalizandoPrimera)
            Separador()
            linea("Tope", Formato.plata(d.tope, centavos: false) + " por semana")
            Separador()
            linea("Cómo", d.conTarjeta ? "Con tu tarjeta zas" : "Pagando con QR de zas")
        }
        .caja()
        .padding(.top, 18)
    }

    private func linea(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k).font(.jakarta(14)).foregroundStyle(Color.sec)
            Spacer()
            Text(v).font(.jakarta(14.5, .bold)).foregroundStyle(Color.texto)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }
}
