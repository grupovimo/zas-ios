import SwiftUI

/// Tu tarjeta (pantalla 12): virtual o física, congelar con un toque, límite por compra y compras afuera.
struct TarjetaPantalla: View {
    @Environment(Estado.self) private var estado
    @State private var tipo: Tarjeta.Tipo = Arranque.pantalla == "tarjeta-fisica" ? .fisica : .virtual

    var body: some View {
        VStack(spacing: 0) {
            TituloPestana(titulo: "Tu tarjeta") {
                BotonIcono("ayuda", "Hablar con una persona") { estado.abrir(.chat) }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Segmentado(opciones: [(Tarjeta.Tipo.virtual, "Virtual"), (Tarjeta.Tipo.fisica, "Física")], seleccion: $tipo)
                    if tipo == .virtual {
                        if let t = estado.tarjetaVirtual { TarjetaVirtual(t: t) }
                    } else if let t = estado.tarjetaFisica {
                        TarjetaFisica(t: t)
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
    }
}

/// La tarjeta con el hielo encima cuando está congelada, y que se da vuelta para mostrar los datos.
private struct TarjetaGirable: View {
    let t: Tarjeta
    @Binding var dorso: Bool

    var body: some View {
        GeometryReader { g in
            ZStack {
                VistaTarjeta(tarjeta: t, ancho: g.size.width)
                    .opacity(dorso ? 0 : 1)
                VistaTarjeta(tarjeta: t, dorso: true, ancho: g.size.width)
                    .rotation3DEffect(.degrees(180), axis: (x: 0, y: 1, z: 0))
                    .opacity(dorso ? 1 : 0)
            }
            .rotation3DEffect(.degrees(dorso ? 180 : 0), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
            .overlay {
                if t.congelada {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.hielo)
                        HStack(spacing: 8) {
                            Icono("copo", tamano: 16, peso: .semibold)
                            Text("Congelada").font(.jakarta(14.5, .bold))
                        }
                        .foregroundStyle(Color.sobreTinta)
                        .padding(.horizontal, 16).frame(height: 40)
                        .background(Capsule().fill(Color.tinta))
                    }
                    .transition(.opacity)
                }
            }
        }
        .aspectRatio(856 / 540, contentMode: .fit)
        .shadow(color: Color.noche.opacity(0.08), radius: 1, y: 1)
        .shadow(color: Color.noche.opacity(0.35), radius: 20, y: 16)
        .animation(.spring(response: 0.55, dampingFraction: 0.82), value: dorso)
        .animation(.easeInOut(duration: 0.3), value: t.congelada)
    }
}

private struct TarjetaVirtual: View {
    @Environment(Estado.self) private var estado
    let t: Tarjeta
    @State private var dorso = false

    var body: some View {
        TarjetaGirable(t: t, dorso: $dorso)
            .padding(.top, 16)
            .onTapGesture { if dorso { dorso = false } else { Task { await verDatos() } } }
        HStack {
            VStack(alignment: .leading, spacing: 1) {
                Text("Débito •••• " + t.ultimos4).font(.jakarta(16, .bold)).monospacedDigit().foregroundStyle(Color.texto)
                Text("Para comprar online y en apps").font(.jakarta(13)).foregroundStyle(Color.sec)
            }
            Spacer()
            Button {
                if dorso { dorso = false } else { Task { await verDatos() } }
            } label: {
                HStack(spacing: 6) {
                    Icono(dorso ? "ojo-no" : "ojo", tamano: 16, peso: .semibold)
                    Text(dorso ? "Ocultar" : "Ver datos").font(.jakarta(14, .bold))
                }
                .foregroundStyle(Color.texto)
                .padding(.horizontal, 14).frame(height: 38)
                .caja(radio: 10)
            }
            .buttonStyle(Presionable())
            .disabled(t.congelada)
        }
        .padding(.horizontal, 2).padding(.top, 14)
        if dorso {
            Button { copiar(t.numero, aviso: "Copiaste el número de tu tarjeta", estado: estado) } label: {
                Label { Text("Copiar el número") } icon: { Icono("copiar", tamano: 15, peso: .semibold) }
            }
            .buttonStyle(.subrayado)
        }
        ControlesTarjeta(t: t)
        if let f = estado.tarjetaFisica, f.estadoFisica == .sinPedir {
            Button { estado.abrir(.pedirFisica) } label: {
                FilaAjuste(icono: "tarjeta", titulo: "Pedí la física", detalle: "Llega a tu casa en 5 a 7 días hábiles", oscuro: true) { Chevron() }
                    .caja()
            }
            .buttonStyle(.plain)
            .padding(.top, 12)
        }
    }

    private func verDatos() async {
        guard !t.congelada else { Haptico.aviso(); return }
        if await estado.pedirFaceID("Para ver los datos de tu tarjeta") { dorso = true }
    }
}

/// Congelar, límite por compra y compras en el exterior (estas dos se esconden si está congelada).
private struct ControlesTarjeta: View {
    @Environment(Estado.self) private var estado
    let t: Tarjeta

    var body: some View {
        if t.congelada {
            Text("No se puede usar hasta que la descongeles. Tus débitos automáticos siguen andando.")
                .font(.jakarta(13.5, .semi)).foregroundStyle(Color.hieloTexto)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14).padding(.vertical, 12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.hieloAviso))
                .padding(.top, 12)
                .transition(.opacity)
        }
        VStack(spacing: 0) {
            FilaAjuste(icono: "copo", titulo: t.congelada ? "Tarjeta congelada" : "Congelar tarjeta",
                       detalle: t.congelada ? "La descongelás con un toque" : "La pausás con un toque") {
                Interruptor(activo: binding(\.congelada) { v in v ? "Congelaste tu tarjeta" : "Ya la podés usar" }, etiqueta: "Congelar tarjeta")
            }
            if !t.congelada {
                Separador()
                Button { estado.abrir(.limiteCompra) } label: {
                    FilaAjuste(icono: "limite", titulo: "Límite por compra", detalle: Formato.plata(t.limitePorCompra)) { Chevron() }
                }
                .buttonStyle(.plain)
                Separador()
                FilaAjuste(icono: "mundo", titulo: "Compras en el exterior", detalle: t.comprasExterior ? "Activadas" : "Desactivadas") {
                    Interruptor(activo: binding(\.comprasExterior) { v in v ? "Activaste las compras afuera" : "Desactivaste las compras afuera" },
                                etiqueta: "Compras en el exterior")
                }
            }
        }
        .caja()
        .padding(.top, 14)
        .animation(.easeInOut(duration: 0.25), value: t.congelada)
    }

    private func binding(_ k: WritableKeyPath<Tarjeta, Bool>, aviso: @escaping (Bool) -> String) -> Binding<Bool> {
        Binding(get: { t[keyPath: k] }, set: { v in
            var n = t
            n[keyPath: k] = v
            Task {
                await estado.guardarTarjeta(n)
                if estado.panel.tarjetas.first(where: { $0.id == n.id })?[keyPath: k] == v { estado.avisar(aviso(v)) }
            }
        })
    }
}

private struct TarjetaFisica: View {
    @Environment(Estado.self) private var estado
    let t: Tarjeta
    @State private var dorso = false

    var body: some View {
        TarjetaGirable(t: t, dorso: $dorso)
            .padding(.top, 16)
            .opacity(t.estadoFisica == .activa ? 1 : 0.92)
        switch t.estadoFisica {
        case .sinPedir:
            VStack(alignment: .leading, spacing: 0) {
                Titulo("Pedila sin costo.", tamano: 24)
                Text("Para pagar en cualquier comercio, con chip y sin contacto. Llega a tu casa en 5 a 7 días hábiles.").parrafo().padding(.top, 6)
                Button("Pedir la física") { estado.abrir(.pedirFisica) }.buttonStyle(.principal).padding(.top, 16)
            }
            .padding(.top, 20)
        case .enCamino(let llega):
            EnCamino(llega: llega) {
                var n = t
                n.estadoFisica = .activa
                Task {
                    if await estado.pedirFaceID("Para activar tu tarjeta") {
                        await estado.guardarTarjeta(n)
                        estado.avisar("Tu tarjeta física ya funciona")
                    }
                }
            }
        case .activa:
            HStack {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Débito •••• " + t.ultimos4).font(.jakarta(16, .bold)).monospacedDigit().foregroundStyle(Color.texto)
                    Text("Con chip y sin contacto").font(.jakarta(13)).foregroundStyle(Color.sec)
                }
                Spacer()
            }
            .padding(.horizontal, 2).padding(.top, 14)
            ControlesTarjeta(t: t)
        }
    }
}

/// El seguimiento del envío: pedida, en camino, entregada.
private struct EnCamino: View {
    let llega: Date
    let activar: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Está en camino").font(.jakarta(16, .bold)).foregroundStyle(Color.texto)
                Spacer()
                Etiqueta(texto: "Llega el " + Fecha.corta(llega), tono: .am)
            }
            .padding(.bottom, 10)
            paso("Pedida", "Hoy", hecho: true)
            paso("En camino", "La lleva el correo", hecho: true)
            paso("Entregada", "Te avisamos cuando esté cerca", hecho: false, ultimo: true)
        }
        .padding(16)
        .caja()
        .padding(.top, 16)
        Button("Ya la recibí: activarla", action: activar).buttonStyle(.secundario).padding(.top, 12)
    }

    private func paso(_ t: String, _ d: String, hecho: Bool, ultimo: Bool = false) -> some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(spacing: 0) {
                ZStack {
                    if hecho {
                        Circle().fill(Color.verde)
                        Icono("check", tamano: 10, peso: .heavy).foregroundStyle(.white)
                    } else {
                        Circle().strokeBorder(Color.radioApagado, lineWidth: 2)
                    }
                }
                .frame(width: 22, height: 22)
                if !ultimo { Rectangle().fill(hecho ? Color.verde : Color.linea).frame(width: 2, height: 22) }
            }
            VStack(alignment: .leading, spacing: 1) {
                Text(t).font(.jakarta(14.5, .bold)).foregroundStyle(hecho ? Color.texto : Color.sec)
                Text(d).font(.jakarta(12.5)).foregroundStyle(Color.sec)
            }
            Spacer()
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(hecho ? "Listo" : "Falta")
    }
}

/// Límite por compra (hoja).
struct LimiteCompraPantalla: View {
    @Environment(Estado.self) private var estado
    @State private var elegido: Centavos = 30_000_000
    private let opciones: [Centavos] = [10_000_000, 30_000_000, 50_000_000, 100_000_000]

    var body: some View {
        // Sube como hoja a media altura: el contenido scrollea y «Guardar» queda siempre a la vista abajo.
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Límite por compra").font(.jakarta(22, .extra)).tracking(-0.4).foregroundStyle(Color.texto).padding(.top, 26)
                Text("Lo máximo que se puede gastar en una sola compra con tu tarjeta.").parrafo().padding(.top, 6).padding(.bottom, 16)
                VStack(spacing: 8) {
                    ForEach(opciones, id: \.self) { o in
                        OpcionMedio(titulo: Formato.plata(o), detalle: o == 30_000_000 ? "El que viene de fábrica" : o > 50_000_000 ? "Para compras grandes" : "Por compra",
                                    elegida: elegido == o) { elegido = o } derecha: { EmptyView() }
                    }
                }
            }
            .padding(.horizontal, 20).padding(.bottom, 16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            PieBotones {
                Button("Guardar") {
                    guard var t = estado.tarjetaVirtual else { return }
                    t.limitePorCompra = elegido
                    Task {
                        await estado.guardarTarjeta(t)
                        estado.cerrarModales()
                        estado.avisar("Listo, hasta " + Formato.plata(elegido, centavos: false) + " por compra")
                    }
                }
                .buttonStyle(.principal)
            }
        }
        .onAppear { elegido = estado.tarjetaVirtual?.limitePorCompra ?? 30_000_000 }
    }
}

/// Pedir la física: como carrito, con «Hoy pagás $ 0», dónde llega y cuándo.
struct PedirFisicaFlujo: View {
    @Environment(Estado.self) private var estado
    enum Paso: Equatable { case revisar, procesando, listo, error }
    @State private var paso: Paso = .revisar
    @State private var direccion = "Av. Triunvirato 4380, 3.º\u{00A0}B · Villa Urquiza, CABA"
    @State private var editando = false
    @State private var falla: ErrorZas = .sinConexion
    @FocusState private var foco: Bool

    var body: some View {
        ZStack {
            switch paso {
            case .revisar: revisar
            case .procesando: Procesando(texto: "Pidiendo tu tarjeta…")
            case .listo:
                ResultadoOK(titulo: "Zas, ya la pedimos.", centavos: nil, linea: "Llega a tu casa en 5 a 7 días hábiles",
                            filas: [("A", direccion, false), ("Te cuesta", "Nada", true)],
                            listo: { estado.cerrarModales(); estado.pestana = .tarjeta })
            case .error:
                ResultadoError(titulo: "No pudimos pedirla.", filas: [("Dirección", direccion)], error: falla,
                               reintentar: { withAnimation { paso = .revisar } }, ayuda: { estado.abrir(.chat) })
            }
        }
        .animation(.easeInOut(duration: 0.28), value: paso)
    }

    private var revisar: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Pedí tu tarjeta física", icono: "x", etiqueta: "Cerrar") { estado.cerrarModales() }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    if let t = estado.tarjetaFisica {
                        VistaTarjeta(tarjeta: t, ancho: 300)
                            .shadow(color: Color.noche.opacity(0.35), radius: 20, y: 14)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                    }
                    Text("Dónde te la mandamos").rotulo().padding(.horizontal, 2).padding(.top, 18).padding(.bottom, 10)
                    if editando {
                        Campo(placeholder: "Calle, número, piso y barrio", texto: $direccion, icono: "ubicacion", foco: $foco)
                            .onSubmit { editando = false }
                    } else {
                        FilaAjuste(icono: "ubicacion", titulo: direccion, detalle: "Si no estás, la dejan con quien atienda") {
                            Button("Cambiar") { editando = true; foco = true }.font(.jakarta(13.5, .bold)).underline().foregroundStyle(Color.texto)
                        }
                        .caja()
                    }
                    Ticket(titulo: "Hoy pagás", total: 0) {
                        LineaTicket(k: "Tarjeta física", v: "Sin costo", verde: true)
                        LineaTicket(k: "Envío a tu casa", v: "Sin costo", verde: true)
                        LineaTicket(k: "Llega", v: "En 5 a 7 días hábiles")
                    } pie: {
                        Text("Después: sin costo de mantenimiento ni de renovación.").font(.jakarta(12)).foregroundStyle(Color.sec)
                    }
                    .padding(.top, 14)
                }
                .padding(.horizontal, 20).padding(.bottom, 16)
            }
            PieBotones {
                Button("Pedirla") { Task { await pedir() } }.buttonStyle(.principal).disabled(direccion.count < 8)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
    }

    private func pedir() async {
        foco = false
        withAnimation { paso = .procesando }
        do {
            _ = try await estado.pedirFisica(direccion: direccion)
            withAnimation { paso = .listo }
        } catch {
            falla = (error as? ErrorZas) ?? .rechazada(estado.mensaje(error))
            withAnimation { paso = .error }
        }
    }
}
