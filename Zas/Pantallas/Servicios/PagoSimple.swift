import SwiftUI

/// Un pago de una sola pantalla (boleta, SUBE, celular): opciones arriba, el ticket con «Hoy pagás»,
/// el botón amarillo con el monto, Face ID y «Zas, pagado.» (o qué pasó si no salió).
struct PagoSimple<Opciones: View>: View {
    @Environment(Estado.self) private var estado
    let titulo: String
    let nombre: String
    let detalle: String
    let iniciales: String
    var icono: String? = nil
    let lineas: [(String, String)]
    let total: Centavos
    var puedePagar = true
    var pie: String? = nil
    @ViewBuilder var opciones: () -> Opciones
    let pagar: (Medio) async throws -> Movimiento

    enum Paso: Equatable { case revisar, procesando, listo, error }
    @State private var paso: Paso = .revisar
    @State private var medio: Medio = .plata
    @State private var hecho: Movimiento?
    @State private var falla: ErrorZas = .sinConexion

    var body: some View {
        ZStack {
            switch paso {
            case .revisar: revisar.transition(.opacity)
            case .procesando: Procesando(texto: "Pagando…").transition(.opacity)
            case .listo:
                if let m = hecho {
                    ResultadoOK(titulo: "Zas, pagado.", centavos: -m.centavos, linea: "a " + nombre + " · " + Fecha.cuando(m.fecha),
                                filas: [("Pagaste con", m.medio.nombre, false), ("Te quedan", Formato.plata(estado.saldo), false)],
                                listo: { estado.cerrarModales() }, comprobante: { estado.abrir(.comprobante(m.id)) })
                        .transition(.opacity)
                }
            case .error:
                ResultadoError(filas: [(titulo == "Cargá tu SUBE" ? "Tarjeta" : "Para", nombre), ("Monto", Formato.plata(total))], error: falla,
                               reintentar: { withAnimation { paso = .revisar } }, ayuda: { estado.abrir(.chat) })
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.28), value: paso)
    }

    private var revisar: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: titulo, icono: "x", etiqueta: "Cerrar") { estado.cerrarModales() }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 12) {
                        Avatar(texto: iniciales, icono: icono, tamano: 48, estilo: .oscuro)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(nombre).font(.jakarta(17, .bold)).foregroundStyle(Color.texto)
                            Text(detalle).font(.jakarta(13)).foregroundStyle(Color.sec).monospacedDigit()
                        }
                        Spacer(minLength: 0)
                    }
                    .accessibilityElement(children: .combine)
                    .padding(.bottom, 6)
                    opciones()
                    Text("Pagás con").rotulo().padding(.horizontal, 2).padding(.top, 14).padding(.bottom, 10)
                    ElegirMedio(medio: $medio)
                    Ticket(titulo: "Hoy pagás", total: total) {
                        ForEach(lineas.indices, id: \.self) { i in LineaTicket(k: lineas[i].0, v: lineas[i].1) }
                    } pie: {
                        Text(pie ?? (medio == .plata ? "Sale de tu plata en zas" : "Sale de tu tarjeta virtual"))
                            .font(.jakarta(12)).foregroundStyle(Color.sec)
                    }
                    .padding(.top, 10)
                    if medio == .plata && total > estado.saldo {
                        Text("No te alcanza: tenés " + Formato.plata(estado.saldo) + ".")
                            .font(.jakarta(13, .semi)).foregroundStyle(Color.rojo).padding(.top, 10)
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
            PieBotones {
                Button("Pagar " + Formato.plata(total)) { Task { await confirmar() } }
                    .buttonStyle(.amarillo)
                    .disabled(!puedePagar || total <= 0)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
    }

    private func confirmar() async {
        guard await estado.pedirFaceID("Para pagar " + Formato.plata(total)) else { return }
        withAnimation { paso = .procesando }
        do {
            hecho = try await pagar(medio)
            withAnimation { paso = .listo }
        } catch {
            falla = (error as? ErrorZas) ?? .rechazada(estado.mensaje(error))
            withAnimation { paso = .error }
        }
    }
}

/// Chips de montos fijos (.montos): «$ 2.000 · $ 5.000 · $ 10.000 · Otro».
struct ChipsMonto: View {
    let montos: [Centavos]
    @Binding var elegido: Centavos
    var conOtro = true
    @Binding var otro: Bool

    var body: some View {
        HStack(spacing: 8) {
            ForEach(montos, id: \.self) { m in
                chip(Formato.plata(m, centavos: false), on: !otro && elegido == m) { otro = false; elegido = m }
            }
            if conOtro { chip("Otro", on: otro) { otro = true } }
        }
    }

    private func chip(_ t: String, on: Bool, _ f: @escaping () -> Void) -> some View {
        Button { Haptico.seleccion(); withAnimation(.easeOut(duration: 0.15)) { f() } } label: {
            Text(t).font(.jakarta(14, .bold)).monospacedDigit().foregroundStyle(Color.texto)
                .lineLimit(1).minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity).frame(height: 40)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.sup))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(on ? Color.tinta : Color.linea, lineWidth: on ? 2 : 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Pagar una boleta (luz, gas…).
struct PagarFacturaFlujo: View {
    @Environment(Estado.self) private var estado
    let facturaID: String

    var body: some View {
        if let f = estado.factura(facturaID) {
            PagoSimple(titulo: "Pagar " + f.rubro.nombre.lowercased(), nombre: f.empresa, detalle: "Cliente " + f.cliente, iniciales: "",
                       icono: f.rubro.icono,
                       lineas: [("Boleta de " + f.rubro.nombre.lowercased(), Formato.plata(f.centavos)), (Fecha.vence(f.vence), "")],
                       total: f.centavos) {
                EmptyView()
            } pagar: { medio in
                try await estado.pagarFactura(f.id, medio: medio)
            }
        } else {
            Vacio(titulo: "Esa boleta ya no está", texto: "Puede que ya la hayas pagado.", accion: "Cerrar") { estado.cerrarModales() }
                .frame(maxHeight: .infinity)
                .background(Color.fondo.ignoresSafeArea())
        }
    }
}

/// Cargar la SUBE.
struct CargarSubeFlujo: View {
    @Environment(Estado.self) private var estado
    @State private var monto: Centavos
    @State private var otro = false
    @State private var entrada = EntradaMonto()

    init(monto: Centavos) {
        _monto = State(initialValue: monto == 0 ? 500_000 : monto)
        _otro = State(initialValue: monto == 0)
    }

    private var total: Centavos { otro ? entrada.centavos : monto }

    var body: some View {
        let s = estado.panel.sube
        PagoSimple(titulo: "Cargá tu SUBE", nombre: "SUBE •••• " + (s?.ultimos4 ?? "6402"), detalle: s?.numero ?? "", iniciales: "", icono: "bus",
                   lineas: [("Carga", Formato.plata(total))], total: total, pie: "Se acredita al apoyar la tarjeta en una terminal") {
            VStack(alignment: .leading, spacing: 0) {
                Text("¿Cuánto cargás?").rotulo().padding(.horizontal, 2).padding(.top, 14).padding(.bottom, 10)
                ChipsMonto(montos: [200_000, 500_000, 1_000_000], elegido: $monto, otro: $otro)
                if otro {
                    MontoTipeado(entrada: entrada, tamano: 40).frame(maxWidth: .infinity).padding(.top, 14)
                    TecladoNumerico(entrada: $entrada, alto: 46).padding(.top, 6)
                }
            }
        } pagar: { _ in
            try await estado.cargarSube(total)
        }
    }
}

/// Recargar el celular.
struct RecargaCelularFlujo: View {
    @Environment(Estado.self) private var estado
    @State private var numero = ""
    @State private var compania = "Personal"
    @State private var monto: Centavos = 200_000
    @State private var otro = false
    @FocusState private var foco: Bool
    private let companias = ["Personal", "Claro", "Movistar", "Tuenti"]

    var body: some View {
        PagoSimple(titulo: "Recargá el celular", nombre: "Recarga " + compania, detalle: numero.isEmpty ? "Elegí el número" : numero,
                   iniciales: "", icono: "celular", lineas: [("Recarga", Formato.plata(monto))], total: monto,
                   puedePagar: Formato.digitos(numero).count >= 10) {
            VStack(alignment: .leading, spacing: 0) {
                Text("Número").rotulo().padding(.horizontal, 2).padding(.top, 14).padding(.bottom, 10)
                Campo(placeholder: "11 5873 2214", texto: $numero, icono: "celular", teclado: .phonePad, foco: $foco)
                Text("Compañía").rotulo().padding(.horizontal, 2).padding(.top, 14).padding(.bottom, 10)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(companias, id: \.self) { c in Chip(titulo: c, activo: compania == c) { compania = c } }
                    }
                }
                Text("Monto").rotulo().padding(.horizontal, 2).padding(.top, 14).padding(.bottom, 10)
                ChipsMonto(montos: [100_000, 200_000, 500_000, 1_000_000], elegido: $monto, conOtro: false, otro: $otro)
            }
        } pagar: { _ in
            try await estado.recargarCelular(numero: numero, compania: compania, centavos: monto)
        }
        .onAppear { if numero.isEmpty { numero = estado.usuario.telefono } }
    }
}

/// Sumar una boleta nueva (agua, internet, impuestos): empresa y número de cliente.
struct AgregarFacturaFlujo: View {
    @Environment(Estado.self) private var estado
    let rubro: Factura.Rubro
    @State private var empresa = ""
    @State private var cliente = ""
    @State private var buscando = false
    @State private var error: String?
    @FocusState private var foco: Bool

    static func empresas(_ r: Factura.Rubro) -> [String] {
        switch r {
        case .luz: return ["Edenor", "Edesur"]
        case .gas: return ["Metrogas", "Naturgy"]
        case .agua: return ["AySA"]
        case .internet: return ["Telecentro", "Personal Flow", "Claro Hogar", "Movistar Fibra"]
        case .impuestos: return ["ABL CABA", "ARBA", "Patentes CABA"]
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: rubro.nombre, icono: "x", etiqueta: "Cerrar") { estado.cerrarModales() }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Titulo("Sumá tu boleta de " + rubro.nombre.lowercased() + ".", tamano: 26)
                    Text("La traemos sola cada mes y te avisamos antes de que venza.").parrafo().padding(.top, 6)
                    Text("Empresa").rotulo().padding(.horizontal, 2).padding(.top, 20).padding(.bottom, 10)
                    VStack(spacing: 0) {
                        ForEach(Self.empresas(rubro), id: \.self) { e in
                            Button { Haptico.seleccion(); empresa = e } label: {
                                HStack(spacing: 12) {
                                    Avatar(icono: rubro.icono)
                                    Text(e).font(.jakarta(15, .bold)).foregroundStyle(Color.texto)
                                    Spacer()
                                    Circle().strokeBorder(empresa == e ? Color.tinta : Color.radioApagado, lineWidth: empresa == e ? 7 : 2)
                                        .frame(width: 22, height: 22)
                                }
                                .padding(.horizontal, 16).padding(.vertical, 11)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(empresa == e ? .isSelected : [])
                            if e != Self.empresas(rubro).last { Separador() }
                        }
                    }
                    .caja()
                    Text("Número de cliente").rotulo().padding(.horizontal, 2).padding(.top, 20).padding(.bottom, 10)
                    Campo(placeholder: "Está arriba a la derecha de tu boleta", texto: $cliente, icono: "doc", teclado: .numberPad, foco: $foco)
                    if let e = error { Text(e).font(.jakarta(13, .semi)).foregroundStyle(Color.rojo).padding(.top, 8) }
                }
                .padding(.horizontal, 20).padding(.bottom, 20)
            }
            PieBotones {
                Button(buscando ? "Buscando…" : "Buscar la boleta") { Task { await buscar() } }
                    .buttonStyle(.principal)
                    .disabled(empresa.isEmpty || cliente.isEmpty || buscando)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
        .onAppear { if empresa.isEmpty { empresa = Self.empresas(rubro).first ?? "" } }
    }

    private func buscar() async {
        buscando = true
        error = nil
        defer { buscando = false }
        do {
            let f = try await estado.agregarFactura(empresa: empresa, rubro: rubro, cliente: cliente)
            Haptico.exito()
            estado.abrir(.pagarFactura(f.id))
        } catch {
            Haptico.error()
            self.error = estado.mensaje(error)
        }
    }
}
