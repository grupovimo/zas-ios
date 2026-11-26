import SwiftUI

/// Cobrar (pantalla 09): tu QR (con o sin monto) para compartir o imprimir, o un link de pago.
struct CobrarPantalla: View {
    @Environment(Estado.self) private var estado
    @State var modo: ModoCobro
    @State private var monto: Centavos?
    @State private var pidiendoMonto = false

    init(modo: ModoCobro) { _modo = State(initialValue: modo) }

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Cobrar") { estado.cerrarModales() }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Segmentado(opciones: [(ModoCobro.qr, "Con QR"), (ModoCobro.link, "Con link")], seleccion: $modo)
                    if modo == .qr { conQR } else { CobrarConLink(monto: $monto, pedirMonto: { pidiendoMonto = true }) }
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
                .animation(.easeInOut(duration: 0.2), value: modo)
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .background(Color.fondo.ignoresSafeArea())
        .sheet(isPresented: $pidiendoMonto) {
            PonerMonto(inicial: monto) { monto = $0; pidiendoMonto = false }
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
                .presentationBackground(Color.fondo)
        }
    }

    private var contenidoQR: String {
        "zas://cobrar/" + estado.usuario.alias + (monto.map { "?monto=" + String($0) } ?? "")
    }

    @ViewBuilder private var conQR: some View {
        TarjetaQR(nombre: estado.usuario.nombreCompleto, contenido: contenidoQR, monto: monto) { pidiendoMonto = true } quitar: {
            withAnimation { monto = nil }
        }
        .padding(.top, 14)
        HStack(spacing: 10) {
            if let i = imagen(de: TarjetaQR(nombre: estado.usuario.nombreCompleto, contenido: contenidoQR, monto: monto, compartible: true) {} quitar: {}
                .padding(20).background(Color.marfil), ancho: 360) {
                ShareLink(item: ImagenCompartible(imagen: i, nombre: "Mi QR de zas"),
                          preview: SharePreview("Mi QR de zas", image: Image(uiImage: i))) {
                    Label { Text("Compartir") } icon: { Icono("compartir", tamano: 16, peso: .semibold) }
                }
                .buttonStyle(.zas(.principal, alto: 50))
            }
            if let c = imagen(de: CalcoImprimible(nombre: estado.usuario.nombreCompleto, contenido: contenidoQR), ancho: 500) {
                ShareLink(item: ImagenCompartible(imagen: c, nombre: "Calco zas"), preview: SharePreview("Calco «Aceptamos zas»", image: Image(uiImage: c))) {
                    Label { Text("Imprimir calco") } icon: { Icono("impresora", tamano: 16, peso: .semibold) }
                }
                .buttonStyle(.zas(.secundario, alto: 50))
            }
        }
        .padding(.top, 12)
        Button {
            copiar("https://zas.com.ar/c/" + estado.usuario.slug, aviso: "Copiaste tu link de pago", estado: estado)
        } label: {
            HStack(spacing: 12) {
                Avatar(icono: "link")
                VStack(alignment: .leading, spacing: 1) {
                    Text("O mandá un link de pago").font(.jakarta(14.5, .bold)).foregroundStyle(Color.texto)
                    Text("zas.com.ar/c/" + estado.usuario.slug).font(.jakarta(13)).foregroundStyle(Color.sec).lineLimit(1)
                }
                Spacer()
                Icono("copiar", tamano: 17).foregroundStyle(Color.texto)
            }
            .padding(.horizontal, 14).padding(.vertical, 12)
            .caja()
        }
        .buttonStyle(.plain)
        .padding(.top, 12)
        let hoy = estado.entroHoy
        HStack {
            Text(hoy.veces == 0 ? "Hoy todavía no cobraste" : "Hoy cobraste \(hoy.veces) " + (hoy.veces == 1 ? "vez" : "veces"))
                .font(.jakarta(13.5, .semi))
            Spacer()
            Text(Formato.plata(hoy.total)).font(.jakarta(16, .bold)).monospacedDigit()
        }
        .foregroundStyle(Color.verdeTinta)
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.verdeSuave))
        .padding(.top, 12)
        .accessibilityElement(children: .combine)
    }
}

/// La tarjeta del QR (.qrc): nombre, «Cobrás en tu cuenta zas», el QR, el monto y la esquina amarilla.
private struct TarjetaQR: View {
    let nombre: String
    let contenido: String
    let monto: Centavos?
    var compartible = false
    let ponerMonto: () -> Void
    let quitar: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Text(nombre).font(.jakarta(17, .extra)).tracking(-0.2).foregroundStyle(Color.noche)
            Text("Cobrás en tu cuenta zas").font(.jakarta(13)).foregroundStyle(Color(UIColor(hex: 0x5D616D)))
            QRZas(contenido: contenido, tamano: 196, animado: !compartible).padding(.top, 14).padding(.bottom, 12)
            if compartible {
                if let m = monto { Text(Formato.plata(m)).font(.jakarta(20, .extra)).monospacedDigit().foregroundStyle(Color.noche) }
            } else if let m = monto {
                HStack(spacing: 8) {
                    Text(Formato.plata(m)).font(.jakarta(20, .extra)).monospacedDigit().foregroundStyle(Color.noche)
                    Button("Quitar", action: quitar).font(.jakarta(13, .bold)).underline().foregroundStyle(Color.noche)
                }
            } else {
                Button(action: ponerMonto) {
                    HStack(spacing: 6) {
                        Icono("mas", tamano: 14, peso: .bold)
                        Text("Poner un monto").font(.jakarta(14, .bold))
                    }
                    .foregroundStyle(Color.noche)
                    .padding(.horizontal, 14).frame(height: 38)
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color(UIColor(hex: 0xE9E5DA)), lineWidth: 1))
                }
                .buttonStyle(Presionable())
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20).padding(.top, 20).padding(.bottom, 18)
        .background(Color.white)
        .esquinaAmarilla()
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.linea, lineWidth: 1))
    }
}

/// El calco «Aceptamos zas» para imprimir (10 × 14 cm).
private struct CalcoImprimible: View {
    let nombre: String
    let contenido: String
    var body: some View {
        VStack(spacing: 0) {
            Image("logo-claro").resizable().scaledToFit().frame(height: 44).padding(.top, 40)
            Text("Pagá acá con cualquier billetera").font(.jakarta(18, .bold)).foregroundStyle(Color.noche).padding(.top, 18)
            QRZas(contenido: contenido, tamano: 300, animado: false).padding(.top, 24)
            Text(nombre).font(.jakarta(16, .semi)).foregroundStyle(Color(UIColor(hex: 0x5D616D))).padding(.top, 18)
            Spacer()
        }
        .frame(width: 500, height: 700)
        .background(Color.white)
        .esquinaAmarilla(ancho: 128, alto: 86)
    }
}

/// Poner un monto (hoja con teclado).
struct PonerMonto: View {
    let inicial: Centavos?
    let listo: (Centavos?) -> Void
    @State private var entrada: EntradaMonto

    init(inicial: Centavos?, listo: @escaping (Centavos?) -> Void) {
        self.inicial = inicial
        self.listo = listo
        _entrada = State(initialValue: EntradaMonto(centavos: inicial ?? 0))
    }

    var body: some View {
        VStack(spacing: 0) {
            Text("¿Cuánto cobrás?").font(.jakarta(18, .bold)).foregroundStyle(Color.texto).padding(.top, 26)
            Spacer(minLength: 10)
            MontoTipeado(entrada: entrada).padding(.horizontal, 20)
            Spacer(minLength: 10)
            TecladoNumerico(entrada: $entrada).padding(.horizontal, 20)
            PieBotones {
                Button("Listo") { listo(entrada.vacio ? nil : entrada.centavos) }.buttonStyle(.principal)
            }
        }
    }
}

/// Cobrar con link: concepto, monto opcional, crear y compartir; abajo, los links que ya mandaste.
private struct CobrarConLink: View {
    @Environment(Estado.self) private var estado
    @Binding var monto: Centavos?
    let pedirMonto: () -> Void
    @State private var concepto = ""
    @State private var creando = false
    @State private var creado: LinkDeCobro?
    @FocusState private var foco: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let l = creado {
                listo(l).padding(.top, 14)
            } else {
                Text("¿Por qué cobrás?").rotulo().padding(.horizontal, 2).padding(.top, 18).padding(.bottom, 10)
                Campo(placeholder: "Por ejemplo: cumple de Lucía", texto: $concepto, icono: "doc", foco: $foco)
                Button(action: pedirMonto) {
                    HStack(spacing: 12) {
                        Avatar(icono: "mas")
                        VStack(alignment: .leading, spacing: 1) {
                            Text(monto.map { Formato.plata($0) } ?? "Poner un monto").font(.jakarta(15, .bold)).monospacedDigit()
                                .foregroundStyle(Color.texto)
                            Text(monto == nil ? "Si no, lo elige quien te paga" : "Tocá para cambiarlo").font(.jakarta(13)).foregroundStyle(Color.sec)
                        }
                        Spacer()
                        Chevron()
                    }
                    .padding(.horizontal, 14).padding(.vertical, 12)
                    .caja()
                }
                .buttonStyle(.plain)
                .padding(.top, 10)
                Button(creando ? "Creando…" : "Crear el link") { Task { await crear() } }
                    .buttonStyle(.principal)
                    .disabled(concepto.trimmingCharacters(in: .whitespaces).isEmpty || creando)
                    .padding(.top, 14)
            }
            if !estado.panel.links.isEmpty {
                EncabezadoSeccion(titulo: "Tus links")
                VStack(spacing: 0) {
                    ForEach(estado.panel.links) { l in
                        HStack(spacing: 12) {
                            Avatar(icono: "link")
                            VStack(alignment: .leading, spacing: 1) {
                                Text(l.concepto).font(.jakarta(15, .bold)).foregroundStyle(Color.texto).lineLimit(1)
                                Text(l.centavos.map { Formato.plata($0) } ?? "Monto libre").font(.jakarta(13)).monospacedDigit().foregroundStyle(Color.sec)
                            }
                            Spacer()
                            Etiqueta(texto: l.estado == .pagado ? "Pagado" : "Esperando", tono: l.estado == .pagado ? .ok : .am)
                        }
                        .padding(.horizontal, 16).padding(.vertical, 12)
                        .accessibilityElement(children: .combine)
                        if l.id != estado.panel.links.last?.id { Separador() }
                    }
                }
                .caja()
            }
        }
    }

    private func listo(_ l: LinkDeCobro) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Etiqueta(texto: "Link listo", tono: .ok)
                Spacer()
                Button("Crear otro") { withAnimation { creado = nil; concepto = ""; monto = nil } }
                    .font(.jakarta(13, .bold)).underline().foregroundStyle(Color.texto)
            }
            Text(l.concepto).font(.jakarta(20, .extra)).tracking(-0.3).foregroundStyle(Color.texto).padding(.top, 12)
            Text(l.centavos.map { Formato.plata($0) } ?? "Monto libre").font(.jakarta(15, .semi)).monospacedDigit().foregroundStyle(Color.sec)
            Text(l.url).font(.jakarta(14, .bold)).foregroundStyle(Color.texto).padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.hueso))
                .padding(.top, 12)
            HStack(spacing: 10) {
                ShareLink(item: URL(string: "https://" + l.url) ?? URL(string: "https://zas.com.ar")!,
                          message: Text(l.concepto + (l.centavos.map { " · " + Formato.plata($0) } ?? ""))) {
                    Label { Text("Compartir") } icon: { Icono("compartir", tamano: 16, peso: .semibold) }
                }
                .buttonStyle(.zas(.principal, alto: 50))
                Button { copiar("https://" + l.url, aviso: "Copiaste el link", estado: estado) } label: {
                    Label { Text("Copiar") } icon: { Icono("copiar", tamano: 16, peso: .semibold) }
                }
                .buttonStyle(.zas(.secundario, alto: 50))
            }
            .padding(.top, 12)
        }
        .padding(16)
        .caja()
    }

    private func crear() async {
        creando = true
        foco = false
        defer { creando = false }
        do {
            let l = try await estado.crearLink(concepto: concepto.trimmingCharacters(in: .whitespaces), centavos: monto)
            Haptico.exito()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { creado = l }
        } catch {
            estado.avisar(estado.mensaje(error) == "Se cortó la conexión" ? "Sin conexión. Probá de nuevo en un rato." : estado.mensaje(error), tipo: .error)
        }
    }
}
