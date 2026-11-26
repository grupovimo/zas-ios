import SwiftUI

/// Pagar con QR (pantallas 05, 06, 07 y 16): escaneo simulado → ticket con «Hoy pagás» → Face ID → «Zas, pagado.».
struct PagarFlujo: View {
    @Environment(Estado.self) private var estado
    let comercioID: String?

    enum Paso: Equatable { case escanear, codigo, monto, ticket, procesando, listo, error }

    @State private var paso: Paso = .escanear
    @State private var comercio: Comercio?
    @State private var compra: Centavos = 0
    @State private var entrada = EntradaMonto()
    @State private var medio: Medio = .plata
    @State private var hecho: Movimiento?
    @State private var falla: ErrorZas = .sinConexion

    var body: some View {
        ZStack {
            switch paso {
            case .escanear:
                Escaner(alDetectar: { elegir($0) }, alCodigo: { ir(.codigo) }, alMiQR: { estado.abrir(.cobrar(.qr)) },
                        cerrar: { estado.cerrarModales() })
                    .transition(.opacity)
            case .codigo:
                IngresarCodigo(volver: { ir(.escanear) }) { elegir($0) }
                    .transition(.move(edge: .trailing))
            case .monto:
                if let c = comercio {
                    MontoComercio(comercio: c, entrada: $entrada, volver: { ir(comercioID == nil ? .escanear : .escanear) }) {
                        compra = entrada.centavos
                        ir(.ticket)
                    }
                    .transition(.move(edge: .trailing))
                }
            case .ticket:
                if let c = comercio {
                    TicketPago(comercio: c, compra: compra, medio: $medio, volver: {
                        if comercioID != nil && c.monto != nil { estado.cerrarModales() } else { ir(c.monto == nil ? .monto : .escanear) }
                    }) { Task { await confirmar() } }
                    .transition(.move(edge: .trailing))
                }
            case .procesando:
                Procesando(texto: "Pagando…").transition(.opacity)
            case .listo:
                if let m = hecho, let c = comercio {
                    ResultadoOK(titulo: "Zas, pagado.", centavos: -m.centavos, linea: "a " + c.nombre + " · " + Fecha.cuando(m.fecha),
                                filas: filasListo(m), listo: { estado.cerrarModales() },
                                comprobante: { estado.abrir(.comprobante(m.id)) })
                        .transition(.opacity)
                }
            case .error:
                if let c = comercio {
                    let a = estado.ahorro(en: c, compra: compra, medio: medio)?.centavos ?? 0
                    ResultadoError(filas: [("Comercio", c.nombre), ("Monto", Formato.plata(compra - a))], error: falla,
                                   reintentar: { ir(.ticket) }, ayuda: { estado.abrir(.chat) })
                        .transition(.opacity)
                }
            }
        }
        .animation(.easeInOut(duration: 0.28), value: paso)
        .task { arrancar() }
    }

    private func ir(_ p: Paso) { withAnimation(.easeInOut(duration: 0.28)) { paso = p } }

    private func arrancar() {
        guard let id = comercioID, let c = estado.comercio(id) else { return }
        elegir(c, animar: false)
        switch Arranque.pantalla {
        case "pagar-listo": Task { await confirmar() }
        case "pagar-error": Task { await estado.simularSinConexion(true); await confirmar() }
        default: break
        }
    }

    private func elegir(_ c: Comercio, animar: Bool = true) {
        comercio = c
        if let m = c.monto {
            compra = m
            if animar { ir(.ticket) } else { paso = .ticket }
        } else {
            entrada = EntradaMonto()
            if animar { ir(.monto) } else { paso = .monto }
        }
    }

    private func filasListo(_ m: Movimiento) -> [(String, String, Bool)] {
        var f: [(String, String, Bool)] = []
        if m.ahorro > 0 { f.append(("Ahorraste", Formato.plata(m.ahorro), true)) }
        f.append(("Pagaste con", m.medio.nombre, false))
        f.append(("Te quedan", Formato.plata(estado.saldo), false))
        return f
    }

    private func confirmar() async {
        guard let c = comercio else { return }
        let a = estado.ahorro(en: c, compra: compra, medio: medio)
        guard await estado.pedirFaceID("Para pagar " + Formato.plata(compra - (a?.centavos ?? 0))) else { return }
        ir(.procesando)
        do {
            hecho = try await estado.pagar(c, compra: compra, ahorro: a?.centavos ?? 0, promo: a?.promo, medio: medio)
            ir(.listo)
        } catch {
            falla = (error as? ErrorZas) ?? .rechazada(estado.mensaje(error))
            ir(.error)
        }
    }
}

// MARK: - 05 · Escanear

/// El visor sobre la foto borrosa del mostrador, con el calco del comercio adentro. Lo «lee» solo en un segundo y medio.
private struct Escaner: View {
    @Environment(Estado.self) private var estado
    let alDetectar: (Comercio) -> Void
    let alCodigo: () -> Void
    let alMiQR: () -> Void
    let cerrar: () -> Void
    @State private var flash = false
    @State private var leido = false
    @State private var latido = false

    private var comercio: Comercio { estado.comercio("verduleria") ?? DatosDeMuestra.comercios[0] }

    var body: some View {
        ZStack {
            Color(UIColor(hex: 0x0F1118)).ignoresSafeArea()
            GeometryReader { g in
                Image("verduleria").resizable().scaledToFill()
                    .frame(width: g.size.width * 2.6, height: g.size.height)
                    .offset(x: -g.size.width * 0.9, y: g.size.height * 0.1)
                    .blur(radius: 7)
                    .brightness(flash ? -0.25 : -0.45)
                    .frame(width: g.size.width, height: g.size.height)
                    .clipped()
            }
            .ignoresSafeArea()
            LinearGradient(stops: [.init(color: Color.noche.opacity(0.75), location: 0), .init(color: Color.noche.opacity(0.2), location: 0.3),
                                   .init(color: Color.noche.opacity(0.2), location: 0.62), .init(color: Color.noche.opacity(0.9), location: 0.82)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    BotonIcono("x", "Cerrar", sobreFoto: true, accion: cerrar)
                    Spacer()
                    Text("Escaneá el QR").font(.jakarta(18, .bold)).foregroundStyle(Color.blancoCalido)
                    Spacer()
                    BotonIcono(flash ? "flash" : "flash", flash ? "Apagar la linterna" : "Prender la linterna", sobreFoto: true) {
                        withAnimation(.easeInOut(duration: 0.2)) { flash.toggle() }
                    }
                }
                .padding(.horizontal, 14).padding(.top, 6)
                visor.padding(.top, 38)
                VStack(spacing: 4) {
                    Text(leido ? comercio.nombre : "Apuntá al código del comercio").font(.jakarta(17, .bold))
                    Text(leido ? "Lo leímos" : "Sirve cualquier QR, de cualquier billetera").font(.jakarta(14)).foregroundStyle(Color.grisSobreNoche)
                }
                .foregroundStyle(Color.blancoCalido)
                .multilineTextAlignment(.center)
                .padding(.top, 30)
                .contentTransition(.opacity)
                Spacer()
                HStack(spacing: 10) {
                    boton("teclado", "Ingresar código", alCodigo)
                    boton("qr", "Mi QR", alMiQR)
                }
                .padding(.horizontal, 20).padding(.bottom, 12)
            }
        }
        .environment(\.colorScheme, .dark)
        .task {
            withAnimation(.easeInOut(duration: 0.9).repeatForever()) { latido = true }
            try? await Task.sleep(for: .milliseconds(1600))
            guard !Task.isCancelled else { return }
            Haptico.exito()
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { leido = true }
            try? await Task.sleep(for: .milliseconds(550))
            guard !Task.isCancelled else { return }
            alDetectar(comercio)
        }
    }

    private var visor: some View {
        ZStack {
            Calco(comercio: comercio)
                .frame(width: 194, height: 218)
                .rotation3DEffect(.degrees(-8), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
                .rotation3DEffect(.degrees(4), axis: (x: 1, y: 0, z: 0), perspective: 0.5)
            Esquinas()
                .stroke(leido ? Color.verde : Color.amarillo, style: StrokeStyle(lineWidth: 5, lineCap: .butt))
                .scaleEffect(leido ? 0.92 : (latido ? 1.0 : 0.975))
        }
        .frame(width: 270, height: 270)
        .accessibilityElement()
        .accessibilityLabel("Visor de la cámara")
    }

    private func boton(_ i: String, _ t: String, _ f: @escaping () -> Void) -> some View {
        Button(action: { Haptico.tocar(); f() }) {
            HStack(spacing: 8) {
                Icono(i, tamano: 17, peso: .semibold)
                Text(t).font(.jakarta(15, .bold))
            }
            .foregroundStyle(Color.blancoCalido)
            .frame(maxWidth: .infinity).frame(height: 54)
            .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.white.opacity(0.12)))
        }
        .buttonStyle(Presionable())
    }
}

/// El calco «Aceptamos zas» del mostrador (manual, 08): marca arriba, QR al medio, nombre abajo y la esquina.
private struct Calco: View {
    let comercio: Comercio
    var body: some View {
        VStack(spacing: 0) {
            Image("logo-claro").resizable().scaledToFit().frame(height: 20)
            QRZas(contenido: "zas://pagar/" + comercio.id + "?monto=" + String(comercio.monto ?? 0), tamano: 132, animado: false)
                .padding(.top, 12)
            Text(comercio.nombre).font(.jakartaFijo(10, .semi)).foregroundStyle(Color(UIColor(hex: 0x5D616D))).padding(.top, 8)
                .lineLimit(1)
        }
        .padding(.horizontal, 22).padding(.top, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.white)
        .esquinaAmarilla(ancho: 46, alto: 34)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

/// Las cuatro esquinas del visor (56 pt, radio 18).
private struct Esquinas: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let l: CGFloat = 56, rad: CGFloat = 18, i: CGFloat = 2.5
        let a = r.insetBy(dx: i, dy: i)
        p.move(to: CGPoint(x: a.minX, y: a.minY + l)); p.addLine(to: CGPoint(x: a.minX, y: a.minY + rad))
        p.addQuadCurve(to: CGPoint(x: a.minX + rad, y: a.minY), control: CGPoint(x: a.minX, y: a.minY))
        p.addLine(to: CGPoint(x: a.minX + l, y: a.minY))
        p.move(to: CGPoint(x: a.maxX - l, y: a.minY)); p.addLine(to: CGPoint(x: a.maxX - rad, y: a.minY))
        p.addQuadCurve(to: CGPoint(x: a.maxX, y: a.minY + rad), control: CGPoint(x: a.maxX, y: a.minY))
        p.addLine(to: CGPoint(x: a.maxX, y: a.minY + l))
        p.move(to: CGPoint(x: a.maxX, y: a.maxY - l)); p.addLine(to: CGPoint(x: a.maxX, y: a.maxY - rad))
        p.addQuadCurve(to: CGPoint(x: a.maxX - rad, y: a.maxY), control: CGPoint(x: a.maxX, y: a.maxY))
        p.addLine(to: CGPoint(x: a.maxX - l, y: a.maxY))
        p.move(to: CGPoint(x: a.minX + l, y: a.maxY)); p.addLine(to: CGPoint(x: a.minX + rad, y: a.maxY))
        p.addQuadCurve(to: CGPoint(x: a.minX, y: a.maxY - rad), control: CGPoint(x: a.minX, y: a.maxY))
        p.addLine(to: CGPoint(x: a.minX, y: a.maxY - l))
        return p
    }
}

// MARK: - Código a mano

private struct IngresarCodigo: View {
    @Environment(Estado.self) private var estado
    let volver: () -> Void
    let alEncontrar: (Comercio) -> Void
    @State private var codigo = ""
    @State private var buscando = false
    @State private var error: String?
    @FocusState private var foco: Bool

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Ingresá el código", accion: volver)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Son los 6 números que están debajo del QR del comercio.").parrafo().padding(.bottom, 14)
                    Campo(placeholder: "000 000", texto: $codigo, icono: "teclado", teclado: .numberPad, foco: $foco)
                    if let e = error {
                        Text(e).font(.jakarta(13, .semi)).foregroundStyle(Color.rojo).padding(.top, 8)
                    }
                    EncabezadoSeccion(titulo: "Cerca tuyo")
                    VStack(spacing: 0) {
                        ForEach(estado.panel.comercios) { c in
                            Button { codigo = c.codigo; Task { await buscar() } } label: {
                                HStack(spacing: 12) {
                                    Avatar(texto: c.iniciales)
                                    VStack(alignment: .leading, spacing: 1) {
                                        Text(c.nombre).font(.jakarta(15, .bold)).foregroundStyle(Color.texto)
                                        Text("Código " + c.codigo).font(.jakarta(13)).monospacedDigit().foregroundStyle(Color.sec)
                                    }
                                    Spacer()
                                    Chevron()
                                }
                                .padding(.horizontal, 16).padding(.vertical, 11)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            if c.id != estado.panel.comercios.last?.id { Separador() }
                        }
                    }
                    .caja()
                }
                .padding(.horizontal, 20).padding(.bottom, 20)
            }
            PieBotones {
                Button(buscando ? "Buscando…" : "Seguir") { Task { await buscar() } }
                    .buttonStyle(.principal)
                    .disabled(Formato.digitos(codigo).count != 6 || buscando)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
        .onAppear { foco = true }
    }

    private func buscar() async {
        buscando = true
        error = nil
        defer { buscando = false }
        do {
            let c = try await estado.comercio(codigo: codigo)
            foco = false
            alEncontrar(c)
        } catch {
            Haptico.error()
            self.error = estado.mensaje(error)
        }
    }
}

// MARK: - Monto (QR sin monto)

private struct MontoComercio: View {
    @Environment(Estado.self) private var estado
    let comercio: Comercio
    @Binding var entrada: EntradaMonto
    let volver: () -> Void
    let seguir: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "¿Cuánto pagás?", accion: volver)
            Destinatario(nombre: comercio.nombre, detalle: comercio.direccion, iniciales: comercio.iniciales, redondo: false, oscuro: true)
                .padding(.horizontal, 20)
            Spacer(minLength: 10)
            MontoTipeado(entrada: entrada)
                .padding(.horizontal, 20)
            Text("Tenés " + Formato.plata(estado.saldo)).font(.jakarta(14, .semi)).foregroundStyle(entrada.centavos > estado.saldo ? Color.rojo : Color.sec)
                .padding(.top, 8)
            if let d = estado.descuento(de: comercio) {
                Etiqueta(texto: String(d.porcentaje) + Formato.nbsp + "% " + d.cuando, tono: .ok).padding(.top, 10)
            }
            Spacer(minLength: 10)
            TecladoNumerico(entrada: $entrada).padding(.horizontal, 20)
            PieBotones {
                Button("Seguir", action: seguir).buttonStyle(.principal).disabled(entrada.vacio)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
    }
}

// MARK: - 06 · Revisá el pago

private struct TicketPago: View {
    @Environment(Estado.self) private var estado
    let comercio: Comercio
    let compra: Centavos
    @Binding var medio: Medio
    let volver: () -> Void
    let pagar: () -> Void

    var body: some View {
        let a = estado.ahorro(en: comercio, compra: compra, medio: medio)
        let total = compra - (a?.centavos ?? 0)
        VStack(spacing: 0) {
            Cabecera(titulo: "Revisá el pago", accion: volver)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Destinatario(nombre: comercio.nombre, detalle: comercio.direccion, iniciales: comercio.iniciales, redondo: false, oscuro: true)
                        .padding(.top, 2).padding(.bottom, 16)
                    Text("Pagás con").rotulo().padding(.horizontal, 2).padding(.bottom, 10)
                    ElegirMedio(medio: $medio)
                    Ticket(titulo: "Hoy pagás", total: total) {
                        LineaTicket(k: "Compra", v: Formato.plata(compra))
                        if let a {
                            LineaTicket(k: a.promo, v: "−" + Formato.nbsp + Formato.plata(a.centavos), verde: true)
                                .transition(.opacity)
                        }
                    } pie: {
                        HStack {
                            Text(medio == .plata ? "Sale de tu plata en zas" : "Sale de tu tarjeta virtual").font(.jakarta(12)).foregroundStyle(Color.sec)
                            Spacer()
                            if let a { Etiqueta(texto: "Ahorrás " + Formato.plata(a.centavos, centavos: false), tono: .ok) }
                        }
                    }
                    .padding(.top, 10)
                    if medio == .plata && total > estado.saldo {
                        Text("No te alcanza: tenés " + Formato.plata(estado.saldo) + ".")
                            .font(.jakarta(13, .semi)).foregroundStyle(Color.rojo).padding(.top, 10)
                    }
                    Text("El comercio ve tu pago en el momento. Si algo falla, no te descontamos nada.")
                        .font(.jakarta(12)).foregroundStyle(Color.sec).multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity).padding(.top, 12)
                }
                .padding(.horizontal, 20)
                .animation(.easeInOut(duration: 0.2), value: medio)
            }
            .scrollBounceBehavior(.basedOnSize)
            PieBotones {
                Button("Pagar " + Formato.plata(total), action: pagar).buttonStyle(.amarillo)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
    }
}
