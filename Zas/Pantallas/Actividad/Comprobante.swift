import SwiftUI

/// Comprobante (pantalla 11): la hoja con la marca, el monto, de quién a quién y los números; se comparte o se guarda en PDF.
struct ComprobanteVista: View {
    @Environment(Estado.self) private var estado
    let movimientoID: String

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Comprobante", icono: "x", etiqueta: "Cerrar") { estado.cerrarModales() }
            if let m = estado.movimiento(movimientoID) {
                ScrollView {
                    HojaComprobante(m: m, usuario: estado.usuario)
                        .padding(.horizontal, 20).padding(.top, 4).padding(.bottom, 16)
                }
                PieBotones {
                    HStack(spacing: 10) {
                        if let i = imagen(de: HojaComprobante(m: m, usuario: estado.usuario).padding(16).background(Color.marfil), ancho: 390) {
                            ShareLink(item: ImagenCompartible(imagen: i, nombre: "Comprobante zas " + m.id),
                                      preview: SharePreview("Comprobante", image: Image(uiImage: i))) {
                                Label { Text("Compartir") } icon: { Icono("compartir", tamano: 16, peso: .semibold) }
                            }
                            .buttonStyle(.principal)
                        }
                        let u = estado.usuario
                        ShareLink(item: PDFCompartible(nombre: "Comprobante zas " + m.id) {
                            pdf(de: HojaComprobante(m: m, usuario: u).padding(16).background(Color.white), nombre: "Comprobante zas " + m.id)
                        }, preview: SharePreview("Comprobante en PDF")) {
                            Label { Text("Guardar PDF") } icon: { Icono("bajar", tamano: 16, peso: .semibold) }
                        }
                        .buttonStyle(.secundario)
                    }
                }
            } else {
                Vacio(titulo: "No encontramos ese comprobante", texto: "Puede que todavía se esté procesando. Probá en un rato.", icono: "doc",
                      accion: "Volver") { estado.cerrarModales() }
                    .frame(maxHeight: .infinity)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
    }
}

/// La hoja del comprobante (también se dibuja para compartir y para el PDF).
struct HojaComprobante: View {
    let m: Movimiento
    let usuario: Usuario

    private var etiqueta: (String, Etiqueta.Tono) {
        switch m.tipo {
        case .transferenciaEnviada: return ("Enviada", .ok)
        case .transferenciaRecibida, .ingreso, .cobroQR: return ("Recibida", .ok)
        case .rendimiento: return ("Acreditado", .ok)
        default: return ("Pagado", .ok)
        }
    }

    private var que: String {
        switch m.tipo {
        case .transferenciaEnviada: return "Le transferiste a " + m.titulo
        case .transferenciaRecibida: return "Te transfirió " + m.titulo
        case .ingreso: return "Ingresaste plata desde " + (m.contraparteBanco ?? "otra cuenta")
        case .pagoQR: return "Le pagaste a " + m.titulo
        case .compraTarjeta: return "Compraste en " + m.titulo
        case .servicio: return "Pagaste " + m.titulo
        case .recarga: return "Recargaste " + (m.contraparteCuenta ?? "tu celular")
        case .sube: return "Cargaste tu SUBE"
        case .rendimiento: return "Tu plata rindió"
        case .cobroQR: return "Te pagó " + m.titulo
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Image("logo").resizable().scaledToFit().frame(height: 22).accessibilityLabel("zas")
                Spacer()
                Etiqueta(texto: etiqueta.0, tono: etiqueta.1)
            }
            Text(que).font(.jakarta(14, .semi)).foregroundStyle(Color.sec).padding(.top, 18)
            Text(Formato.plata(abs(m.centavos)))
                .font(.jakartaFijo(34, .extra)).tracking(-1.2).monospacedDigit().foregroundStyle(Color.texto)
                .lineLimit(1).minimumScaleFactor(0.6)
            Text(Fecha.comprobante(m.fecha)).font(.jakarta(13.5)).foregroundStyle(Color.sec)
            partes
            bloque {
                if let mo = m.motivo { par("Motivo", mo) }
                if m.ahorro > 0 {
                    par("Compra", Formato.plata(abs(m.centavos) + m.ahorro))
                    par(m.promo ?? "Descuento", "−" + Formato.nbsp + Formato.plata(m.ahorro), verde: true)
                }
                if m.medio != .plata { par("Medio", m.medio.nombre + " •••• 9010") }
                par("N.º de operación", m.id)
                if !m.codigo.isEmpty { par(m.tipo == .transferenciaEnviada || m.tipo == .transferenciaRecibida ? "Código de transferencia" : "Código", m.codigo) }
            }
            LeyendaPSP().padding(.top, 10).padding(.bottom, 12)
        }
        .padding(.horizontal, 18).padding(.top, 20).padding(.bottom, 6)
        .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.sup))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Color.linea, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    @ViewBuilder private var partes: some View {
        let yo = (usuario.nombreCompleto, "CVU " + usuario.cvu)
        switch m.tipo {
        case .transferenciaEnviada:
            bloque { persona("DE", yo.0, [yo.1]) }
            persona("PARA", m.titulo, ["CUIL " + (m.contraparteCuil ?? "") + " · " + (m.contraparteBanco ?? ""),
                                       ((m.contraparteCuenta ?? "").hasPrefix("000000") ? "CVU " : "CBU ") + (m.contraparteCuenta ?? "")])
                .padding(.top, 12)
        case .transferenciaRecibida, .ingreso:
            bloque { persona("DE", m.titulo, ["CUIL " + (m.contraparteCuil ?? "") + " · " + (m.contraparteBanco ?? "")]) }
            persona("PARA", yo.0, [yo.1]).padding(.top, 12)
        case .pagoQR, .compraTarjeta:
            bloque { persona("PARA", m.titulo, ["CUIT " + (m.contraparteCuil ?? "")]) }
        case .servicio, .recarga, .sube:
            bloque { persona("PARA", m.titulo, [m.contraparteCuenta.map { (m.tipo == .servicio ? "Cliente " : "") + $0 } ?? ""]) }
        case .rendimiento, .cobroQR:
            bloque { persona("PARA", yo.0, [yo.1]) }
        }
    }

    private func bloque<C: View>(@ViewBuilder _ c: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Corte().padding(.horizontal, -18).padding(.bottom, 12)
            c()
        }
        .padding(.top, 16)
    }

    private func persona(_ k: String, _ nombre: String, _ lineas: [String]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(k).font(.jakarta(12, .bold)).tracking(0.24).foregroundStyle(Color.sec)
            Text(nombre).font(.jakarta(15, .bold)).foregroundStyle(Color.texto).padding(.top, 2)
            ForEach(lineas, id: \.self) { l in
                Text(l).font(.jakarta(13)).monospacedDigit().foregroundStyle(Color.sec)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func par(_ k: String, _ v: String, verde: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(k).foregroundStyle(Color.sec)
            Spacer(minLength: 10)
            Text(v).font(.jakarta(13.5, .semi)).monospacedDigit().foregroundStyle(verde ? Color.verde : Color.texto).multilineTextAlignment(.trailing)
        }
        .font(.jakarta(13.5))
        .padding(.vertical, 7)
        .accessibilityElement(children: .combine)
    }
}
