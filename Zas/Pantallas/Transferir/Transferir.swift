import SwiftUI

/// Transferir (pantalla 08): a quién (CVU, CBU, alias o contacto) → cuánto → revisar → Face ID → «Zas, ya le llegó.».
struct TransferirFlujo: View {
    @Environment(Estado.self) private var estado

    enum Paso: Equatable { case buscar, monto, revisar, procesando, listo, error }

    @State private var paso: Paso
    @State private var destino: Contacto?
    @State private var entrada = EntradaMonto()
    @State private var motivo = "Varios"
    @State private var hecho: Movimiento?
    @State private var falla: ErrorZas = .sinConexion

    init(destino: Contacto?) {
        _destino = State(initialValue: destino)
        _paso = State(initialValue: destino == nil ? .buscar : .monto)
    }

    var body: some View {
        ZStack {
            switch paso {
            case .buscar:
                BuscarDestino(cerrar: { estado.cerrarModales() }) { c in
                    destino = c
                    ir(.monto)
                }
                .transition(.opacity)
            case .monto:
                if let d = destino {
                    MontoTransferencia(destino: d, entrada: $entrada, motivo: $motivo, volver: { ir(.buscar) }) { ir(.revisar) }
                        .transition(.move(edge: .trailing))
                }
            case .revisar:
                if let d = destino {
                    RevisarTransferencia(destino: d, centavos: entrada.centavos, motivo: motivo, volver: { ir(.monto) }) {
                        Task { await confirmar() }
                    }
                    .transition(.move(edge: .trailing))
                }
            case .procesando:
                Procesando(texto: "Transfiriendo…").transition(.opacity)
            case .listo:
                if let m = hecho, let d = destino {
                    ResultadoOK(titulo: "Zas, ya le llegó.", centavos: -m.centavos, linea: "a " + d.nombre + " · " + Fecha.cuando(m.fecha),
                                filas: [("Motivo", motivo, false), ("Costo", "Sin costo", true), ("Te quedan", Formato.plata(estado.saldo), false)],
                                listo: { estado.cerrarModales() }, comprobante: { estado.abrir(.comprobante(m.id)) })
                        .transition(.opacity)
                }
            case .error:
                if let d = destino {
                    ResultadoError(titulo: "No se pudo transferir.", filas: [("Para", d.nombre), ("Monto", Formato.plata(entrada.centavos))],
                                   error: falla, reintentar: { ir(.revisar) }, ayuda: { estado.abrir(.chat) })
                        .transition(.opacity)
                }
            }
        }
        .animation(.easeInOut(duration: 0.28), value: paso)
    }

    private func ir(_ p: Paso) { withAnimation(.easeInOut(duration: 0.28)) { paso = p } }

    private func confirmar() async {
        guard let d = destino else { return }
        guard await estado.pedirFaceID("Para transferir " + Formato.plata(entrada.centavos)) else { return }
        ir(.procesando)
        do {
            hecho = try await estado.transferir(a: d, centavos: entrada.centavos, motivo: motivo)
            ir(.listo)
        } catch {
            falla = (error as? ErrorZas) ?? .rechazada(estado.mensaje(error))
            ir(.error)
        }
    }
}

// MARK: - 08 · A quién

private struct BuscarDestino: View {
    @Environment(Estado.self) private var estado
    let cerrar: () -> Void
    let elegir: (Contacto) -> Void
    @State private var texto = ""
    @State private var buscando = false
    @State private var error: String?
    @State private var pegadoUsado = false
    @FocusState private var foco: Bool

    private var filtrados: [Contacto] {
        let q = texto.paraBuscar
        return estado.panel.contactos.filter { $0.nombre.paraBuscar.contains(q) || $0.alias.contains(q) || ($0.apodo?.paraBuscar.contains(q) ?? false) }
    }
    /// Parece un alias o un CVU/CBU (y no un nombre).
    private var pareceCuenta: Bool {
        let t = texto.trimmingCharacters(in: .whitespaces)
        return (t.count == 22 && t.allSatisfy(\.isNumber)) || (t.contains(".") && t.count >= 6 && !t.contains(" "))
    }

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Transferir", accion: cerrar)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("Tenés para transferir").font(.jakarta(14)).foregroundStyle(Color.sec)
                        Spacer()
                        Text(Formato.plata(estado.saldo)).font(.jakarta(14, .bold)).monospacedDigit().foregroundStyle(Color.texto)
                    }
                    .padding(.horizontal, 2).padding(.top, 2).padding(.bottom, 14)
                    Campo(placeholder: "CVU, CBU, alias o nombre", texto: $texto, icono: "buscar", foco: $foco)
                        .onSubmit { if pareceCuenta { Task { await buscar(texto) } } }
                    if let e = error {
                        Text(e).font(.jakarta(13, .semi)).foregroundStyle(Color.rojo).padding(.top, 8).padding(.horizontal, 2)
                    }
                    if texto.isEmpty { inicial } else { resultados }
                }
                .padding(.horizontal, 20).padding(.bottom, 16)
            }
            .scrollDismissesKeyboard(.immediately)
            HStack(spacing: 8) {
                Icono("check", tamano: 15, peso: .bold).foregroundStyle(Color.verde)
                Text("Transferir es sin costo y llega al instante").font(.jakarta(13, .semi)).foregroundStyle(Color.sec)
            }
            .padding(.top, 10).padding(.bottom, 12)
        }
        .background(Color.fondo.ignoresSafeArea())
        .onChange(of: texto) { _, _ in error = nil }
        .task {
            if estado.cuentaNueva { foco = true }
        }
    }

    @ViewBuilder private var inicial: some View {
        if !pegadoUsado && !estado.cuentaNueva { pegado.padding(.top, 12) }
        if !estado.recientes.isEmpty {
            EncabezadoSeccion(titulo: "Recientes")
            HStack(alignment: .top, spacing: 4) {
                circulo(texto: "", icono: "mas", nombre: "Nueva", oscuro: true) { foco = true }
                ForEach(estado.recientes.prefix(4)) { c in
                    circulo(texto: c.iniciales, icono: nil, nombre: c.corto, oscuro: false) { elegir(c) }
                }
            }
        }
        if !estado.panel.contactos.isEmpty {
            EncabezadoSeccion(titulo: "Tus contactos")
            lista(estado.panel.contactos)
        } else {
            Vacio(titulo: "Todavía no le transferiste a nadie", texto: "Escribí el alias o el CVU de la persona. Queda guardada para la próxima.")
                .padding(.top, 20)
        }
    }

    /// «Lo copiaste recién»: el alias que quedó en el portapapeles.
    private var pegado: some View {
        HStack(spacing: 12) {
            Avatar(icono: "copiar", estilo: .borde)
            VStack(alignment: .leading, spacing: 1) {
                Text(DatosDeMuestra.aliasCopiado).font(.jakarta(14.5, .bold)).foregroundStyle(Color.texto).lineLimit(1).minimumScaleFactor(0.7)
                Text("Lo copiaste recién").font(.jakarta(13)).foregroundStyle(Color.sec)
            }
            Spacer()
            MiniBoton(titulo: "Usar") {
                pegadoUsado = true
                texto = DatosDeMuestra.aliasCopiado
                Task { await buscar(DatosDeMuestra.aliasCopiado) }
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.hueso))
    }

    @ViewBuilder private var resultados: some View {
        if pareceCuenta {
            Button { Task { await buscar(texto) } } label: {
                HStack(spacing: 12) {
                    Avatar(icono: buscando ? nil : "buscar", redondo: true, estilo: .oscuro)
                        .overlay { if buscando { ProgressView().tint(Color.sobreTinta) } }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(buscando ? "Buscando…" : "Transferir a " + texto).font(.jakarta(15, .bold)).foregroundStyle(Color.texto).lineLimit(1)
                        Text(texto.allSatisfy(\.isNumber) ? "CVU o CBU" : "Alias").font(.jakarta(13)).foregroundStyle(Color.sec)
                    }
                    Spacer()
                    Chevron()
                }
                .padding(.horizontal, 16).padding(.vertical, 12)
                .caja()
            }
            .buttonStyle(.plain)
            .disabled(buscando)
            .padding(.top, 12)
        }
        if !filtrados.isEmpty {
            EncabezadoSeccion(titulo: "Tus contactos")
            lista(filtrados)
        } else if !pareceCuenta {
            Vacio(titulo: "No está en tus contactos", texto: "Escribí el alias completo (con los puntos) o los 22 números del CVU o CBU.")
                .padding(.top, 16)
        }
    }

    private func lista(_ cs: [Contacto]) -> some View {
        VStack(spacing: 0) {
            ForEach(cs) { c in
                Button { elegir(c) } label: {
                    HStack(spacing: 12) {
                        Avatar(texto: c.iniciales, redondo: true)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(c.apodo.map { $0 + " · " + c.nombre } ?? c.nombre).font(.jakarta(15, .bold)).foregroundStyle(Color.texto).lineLimit(1)
                            Text(c.detalle).font(.jakarta(13)).foregroundStyle(Color.sec).lineLimit(1)
                        }
                        Spacer()
                        Chevron()
                    }
                    .padding(.horizontal, 16).padding(.vertical, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                if c.id != cs.last?.id { Separador() }
            }
        }
        .caja()
    }

    private func circulo(texto: String, icono: String?, nombre: String, oscuro: Bool, _ f: @escaping () -> Void) -> some View {
        Button(action: { Haptico.tocar(); f() }) {
            VStack(spacing: 6) {
                Avatar(texto: texto, icono: icono, redondo: true, tamano: 54, estilo: oscuro ? .oscuro : .borde)
                Text(nombre).font(.jakarta(12.5, .semi)).foregroundStyle(Color.texto).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(Presionable(escala: 0.94))
        .accessibilityLabel(nombre)
    }

    private func buscar(_ t: String) async {
        buscando = true
        error = nil
        defer { buscando = false }
        do {
            let c = try await estado.buscarDestino(t)
            foco = false
            elegir(c)
        } catch {
            Haptico.error()
            self.error = estado.mensaje(error)
        }
    }
}

// MARK: - Cuánto

private struct MontoTransferencia: View {
    @Environment(Estado.self) private var estado
    let destino: Contacto
    @Binding var entrada: EntradaMonto
    @Binding var motivo: String
    let volver: () -> Void
    let seguir: () -> Void
    private let motivos = ["Varios", "Alquiler", "Cuota", "Expensas", "Honorarios", "Regalo"]

    var body: some View {
        let pasa = entrada.centavos > estado.saldo
        VStack(spacing: 0) {
            Cabecera(titulo: "¿Cuánto le mandás?", accion: volver)
            Destinatario(nombre: destino.nombre, detalle: destino.detalle, iniciales: destino.iniciales).padding(.horizontal, 20)
            Spacer(minLength: 8)
            MontoTipeado(entrada: entrada).padding(.horizontal, 20)
            Text(pasa ? "No te alcanza: tenés " + Formato.plata(estado.saldo) : "Tenés " + Formato.plata(estado.saldo))
                .font(.jakarta(14, .semi)).foregroundStyle(pasa ? Color.rojo : Color.sec).padding(.top, 8)
            Spacer(minLength: 8)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(motivos, id: \.self) { m in Chip(titulo: m, activo: motivo == m) { motivo = m } }
                }
                .padding(.horizontal, 20)
            }
            .padding(.bottom, 8)
            TecladoNumerico(entrada: $entrada).padding(.horizontal, 20)
            PieBotones {
                Button("Seguir", action: seguir).buttonStyle(.principal).disabled(entrada.vacio || pasa)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
    }
}

// MARK: - Revisar

private struct RevisarTransferencia: View {
    @Environment(Estado.self) private var estado
    let destino: Contacto
    let centavos: Centavos
    let motivo: String
    let volver: () -> Void
    let transferir: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Revisá la transferencia", accion: volver)
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Destinatario(nombre: destino.nombre, detalle: destino.esZas ? "Cuenta zas · llega al instante" : destino.banco,
                                 iniciales: destino.iniciales)
                        .padding(.bottom, 16)
                    Ticket(titulo: "Le llega", total: centavos) {
                        LineaTicket(k: "CUIL", v: destino.cuil)
                        LineaTicket(k: destino.esCBU ? "CBU" : "CVU", v: Formato.cuenta(destino.cuenta))
                        LineaTicket(k: "Alias", v: destino.alias)
                        LineaTicket(k: "Motivo", v: motivo)
                        LineaTicket(k: "Costo", v: "Sin costo", verde: true)
                    } pie: {
                        Text("Sale de tu plata en zas · te quedan " + Formato.plata(estado.saldo - centavos))
                            .font(.jakarta(12)).foregroundStyle(Color.sec)
                    }
                    Text("Revisá el nombre: una vez que sale, la plata llega al instante y no se puede frenar.")
                        .font(.jakarta(12)).foregroundStyle(Color.sec).multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity).padding(.top, 12)
                }
                .padding(.horizontal, 20)
            }
            .scrollBounceBehavior(.basedOnSize)
            PieBotones {
                Button("Transferir " + Formato.plata(centavos), action: transferir).buttonStyle(.principal)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
    }
}
