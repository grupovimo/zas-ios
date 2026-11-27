import SwiftUI

@main
struct ZasApp: App {
    @State private var estado: Estado
    @AppStorage("apariencia") private var apariencia = Apariencia.sistema.rawValue

    init() {
        let d = UserDefaults.standard
        // Con `-pantalla x` (capturas y pruebas) se abre directo esa pantalla, con la cuenta de muestra.
        if let p = Arranque.pantalla {
            d.set(p == "bienvenida" ? "bienvenida" : p == "alta" ? "alta" : "lista", forKey: "fase")
            d.set(Arranque.cuentaNueva, forKey: "cuentaNueva")
            d.set(Arranque.oscuro ? Apariencia.oscuro.rawValue : Apariencia.claro.rawValue, forKey: "apariencia")
            d.set(true, forKey: "saldoVisible")
            d.set(true, forKey: "tourVisto")
        }
        _estado = State(initialValue: Estado())
    }

    var body: some Scene {
        WindowGroup {
            Raiz()
                .environment(estado)
                .preferredColorScheme(Apariencia(rawValue: apariencia)?.esquema)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .tint(Color.texto)
                .task {
                    if Arranque.sinConexion { await estado.simularSinConexion(true) }
                    await estado.cargar()
                }
        }
    }
}

/// Claro (la cara de la marca), oscuro o lo que diga el teléfono.
enum Apariencia: String, CaseIterable, Identifiable {
    case sistema, claro, oscuro
    var id: String { rawValue }
    var titulo: String { self == .sistema ? "Automático" : self == .claro ? "Claro" : "Oscuro" }
    var icono: String { self == .sistema ? "auto" : self == .claro ? "sol" : "luna" }
    var esquema: ColorScheme? { self == .sistema ? nil : self == .claro ? .light : .dark }
}

/// En qué parte de la vida de la cuenta está la persona.
enum Fase: String { case bienvenida, alta, lista }

struct Raiz: View {
    @Environment(Estado.self) private var estado
    @Environment(\.scenePhase) private var escena
    @AppStorage("fase") private var faseGuardada = Fase.bienvenida.rawValue
    @AppStorage("tourVisto") private var tourVisto = false
    @State private var bloqueada: Bool
    @State private var tapar = false

    init() {
        let fase = Fase(rawValue: UserDefaults.standard.string(forKey: "fase") ?? "") ?? .bienvenida
        let p = Arranque.pantalla
        _bloqueada = State(initialValue: fase == .lista && (p == nil || p == "bloqueo"))
    }

    private var fase: Fase { Fase(rawValue: faseGuardada) ?? .bienvenida }

    var body: some View {
        ZStack {
            switch fase {
            case .bienvenida:
                Bienvenida(pagina: Arranque.pantalla == "bienvenida" ? Arranque.paso : 0) { yaTengo in
                    withAnimation(.easeInOut(duration: 0.4)) {
                        if yaTengo { bloqueada = true; faseGuardada = Fase.lista.rawValue } else { faseGuardada = Fase.alta.rawValue }
                    }
                }
                .transition(.opacity)
            case .alta:
                Alta(paso: Arranque.pantalla == "alta" ? Arranque.paso : 0, alVolver: {
                    withAnimation(.easeInOut(duration: 0.4)) { faseGuardada = Fase.bienvenida.rawValue }
                }) {
                    Task {
                        await estado.reiniciar(cuentaNueva: true)
                        tourVisto = false
                        withAnimation(.easeInOut(duration: 0.5)) { faseGuardada = Fase.lista.rawValue }
                    }
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            case .lista:
                AppPrincipal()
                    .transition(.opacity)
            }
            if bloqueada && fase == .lista {
                Bloqueo {
                    withAnimation(.easeInOut(duration: 0.35)) { bloqueada = false }
                }
                .transition(.opacity.combined(with: .scale(scale: 1.03)))
                .zIndex(10)
            }
            // Al pasar a segundo plano se tapa el saldo (multitarea) y al volver se pide Face ID.
            if tapar {
                ZStack {
                    Color.fondo.ignoresSafeArea()
                    Image("logo").resizable().scaledToFit().frame(width: 126)
                }
                .zIndex(20)
            }
        }
        .capas()
        .onChange(of: escena) { _, nueva in
            switch nueva {
            case .background:
                if fase == .lista && estado.faceIDActivo && Arranque.pantalla == nil { bloqueada = true }
            case .inactive:
                if fase == .lista { tapar = true }
            case .active:
                tapar = false
            @unknown default:
                break
            }
        }
        .onChange(of: bloqueada) { _, b in
            // La primera vez que entra a la app, el recorrido corto.
            if !b && fase == .lista && !tourVisto && Arranque.pantalla == nil {
                tourVisto = true
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(500))
                    estado.abrir(.tour)
                }
            }
        }
        .onChange(of: faseGuardada) { _, f in
            if f == Fase.lista.rawValue && !tourVisto && !bloqueada && Arranque.pantalla == nil {
                tourVisto = true
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(700))
                    estado.abrir(.tour)
                }
            }
        }
    }
}

/// La app con sus pestañas, el botón de Pagar y los flujos.
struct AppPrincipal: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        @Bindable var e = estado
        ZStack {
            PilaPestana(pestana: .inicio) { InicioPantalla() }
                .opacity(estado.pestana == .inicio ? 1 : 0)
                .allowsHitTesting(estado.pestana == .inicio)
            PilaPestana(pestana: .tarjeta) { TarjetaPantalla() }
                .opacity(estado.pestana == .tarjeta ? 1 : 0)
                .allowsHitTesting(estado.pestana == .tarjeta)
            PilaPestana(pestana: .actividad) { ActividadPantalla() }
                .opacity(estado.pestana == .actividad ? 1 : 0)
                .allowsHitTesting(estado.pestana == .actividad)
            PilaPestana(pestana: .vos) { VosPantalla() }
                .opacity(estado.pestana == .vos ? 1 : 0)
                .allowsHitTesting(estado.pestana == .vos)
        }
        // La barra flota abajo; el lugar que ocupa lo reserva cada pila adentro de su NavigationStack (PilaPestana),
        // porque un safeAreaInset puesto acá afuera no les llega y el final de cada pantalla quedaba tapado.
        .overlay(alignment: .bottom) {
            if (estado.rutas[estado.pestana] ?? []).isEmpty {
                BarraPestanas().transition(.move(edge: .bottom))
            }
        }
        .animation(.easeInOut(duration: 0.22), value: (estado.rutas[estado.pestana] ?? []).isEmpty)
        .fullScreenCover(item: $e.cubierta) { DestinoModal(modal: $0).environment(estado) }
        .sheet(item: $e.hoja) { m in
            DestinoModal(modal: m)
                .environment(estado)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(24)
                .presentationBackground(Color.fondo)
        }
        .task { Arranque.abrir(en: estado) }
    }
}

/// Qué pantalla abrir al arrancar (`-pantalla cobrar`, `-pantalla alta -paso 2`, `-cuentaNueva YES`,
/// `-sinConexion YES`, `-oscuro YES`). Sólo para capturas y pruebas.
enum Arranque {
    static var pantalla: String? {
        let p = UserDefaults.standard.string(forKey: "pantalla")
        return p?.isEmpty == true ? nil : p
    }
    static var paso: Int { UserDefaults.standard.integer(forKey: "paso") }
    static var oscuro: Bool { argumento("oscuro") ?? false }
    // Se leen sólo de los argumentos: «cuentaNueva» también se guarda en UserDefaults y no tiene que arrastrarse.
    static var cuentaNueva: Bool { argumento("cuentaNueva") ?? false }
    static var sinConexion: Bool { argumento("sinConexion") ?? false }
    /// `-alFinal YES`: las listas arrancan abajo de todo (para capturar el final de cada pantalla).
    static var alFinal: Bool { argumento("alFinal") ?? false }

    private static func argumento(_ n: String) -> Bool? {
        let a = ProcessInfo.processInfo.arguments
        guard let i = a.firstIndex(of: "-" + n), i + 1 < a.count else { return nil }
        return ["YES", "1", "true"].contains(a[i + 1])
    }

    @MainActor
    static func abrir(en e: Estado) {
        guard let p = pantalla else { return }
        let rutasInicio: [String: Ruta] = [
            "notificaciones": .notificaciones, "rinde": .rinde, "servicios": .servicios, "descuentos": .descuentos,
        ]
        let rutasVos: [String: Ruta] = [
            "limite-transferencia": .limiteTransferencia, "dispositivos": .dispositivos, "datos-cuenta": .datosCuenta,
            "apariencia": .apariencia, "probar": .probarEstados, "legales": .legales,
        ]
        let modales: [String: Modal] = [
            "pagar": .pagar(nil), "pagar-ticket": .pagar("verduleria"), "pagar-listo": .pagar("verduleria"),
            "pagar-error": .pagar("verduleria"), "pagar-monto": .pagar("faro"),
            "transferir": .transferir(nil), "transferir-hernan": .transferir(DatosDeMuestra.contactos[1]),
            "cobrar": .cobrar(.qr), "cobrar-link": .cobrar(.link), "comprobante": .comprobante("184 572 993"),
            "factura": .pagarFactura("f-edenor"), "sube": .cargarSube(500_000), "celular": .recargaCelular, "agregar-factura": .agregarFactura(.agua),
            "pedir-fisica": .pedirFisica, "chat": .chat, "ingresar": .ingresar, "limite-compra": .limiteCompra,
            "descuento": .descuento("d-verduleria"), "tour": .tour,
        ]
        if let pe = Pestana(rawValue: p) { e.pestana = pe }
        else if p == "tarjeta-congelada" || p == "tarjeta-fisica" {
            e.pestana = .tarjeta
            if p == "tarjeta-congelada" {
                Task { @MainActor in
                    try? await Task.sleep(for: .milliseconds(900))
                    if var t = e.tarjetaVirtual { t.congelada = true; await e.guardarTarjeta(t) }
                }
            }
        }
        else if let r = rutasInicio[p] { e.pestana = .inicio; e.rutas[.inicio] = [r] }
        else if let r = rutasVos[p] { e.pestana = .vos; e.rutas[.vos] = [r] }
        else if let m = modales[p] { e.abrir(m) }
    }
}
