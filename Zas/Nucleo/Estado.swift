import SwiftUI
import Observation

/// Lo único que leen las pantallas. Le pide todo a `datos` (una llamada detrás de otra, nada de `async let`),
/// guarda el último panel y avisa si algo no salió.
@Observable @MainActor
final class Estado {
    private(set) var datos: Datos
    var panel: Panel

    // Carga y conexión
    var cargando = false
    var conectado = true
    var ultimaCarga: Date?

    // Navegación
    var pestana: Pestana = .inicio
    var rutas: [Pestana: [Ruta]] = [:]
    var cubierta: Modal?
    var hoja: Modal?

    // Capas
    var aviso: Aviso?
    var faceID: FaceIDPaso?

    /// Saldo a la vista u oculto (el ojo del inicio). Se recuerda.
    var saldoVisible: Bool {
        didSet { UserDefaults.standard.set(saldoVisible, forKey: "saldoVisible") }
    }
    /// Entrar y confirmar pagos con la cara.
    var faceIDActivo: Bool {
        didSet { UserDefaults.standard.set(faceIDActivo, forKey: "faceIDActivo") }
    }

    init(datos: Datos? = nil, panel: Panel? = nil) {
        let cuentaNueva = UserDefaults.standard.bool(forKey: "cuentaNueva")
        self.datos = datos ?? DatosDeMuestra(cuentaNueva: cuentaNueva)
        self.panel = panel ?? (cuentaNueva ? DatosDeMuestra.panelNuevo() : DatosDeMuestra.panelCompleto())
        let d = UserDefaults.standard
        saldoVisible = d.object(forKey: "saldoVisible") as? Bool ?? true
        faceIDActivo = d.object(forKey: "faceIDActivo") as? Bool ?? true
    }

    // MARK: - Lecturas

    var usuario: Usuario { panel.usuario }
    var saldo: Centavos { panel.saldo }
    var cuentaNueva: Bool { panel.movimientos.isEmpty && panel.saldo == 0 }
    var sinLeer: Int { panel.notificaciones.filter { !$0.leida }.count }
    var tarjetaVirtual: Tarjeta? { panel.tarjetas.first { $0.tipo == .virtual } }
    var tarjetaFisica: Tarjeta? { panel.tarjetas.first { $0.tipo == .fisica } }
    var recientes: [Contacto] { panel.contactos.filter(\.reciente) }
    var facturasPendientes: [Factura] { panel.facturas.filter { !$0.pagada }.sorted { $0.vence < $1.vence } }

    func movimiento(_ id: String) -> Movimiento? { panel.movimientos.first { $0.id == id } }
    func factura(_ id: String) -> Factura? { panel.facturas.first { $0.id == id } }
    func comercio(_ id: String) -> Comercio? { panel.comercios.first { $0.id == id } }
    func descuento(de comercio: Comercio) -> Descuento? { panel.descuentos.first { $0.comercioID == comercio.id } }

    /// Lo que entró y salió en el mes (pantalla 10).
    var entroEnElMes: Centavos {
        panel.movimientos.filter { $0.centavos > 0 && Fecha.mismoMes($0.fecha, .now) }.reduce(0) { $0 + $1.centavos }
    }
    var salioEnElMes: Centavos {
        panel.movimientos.filter { $0.centavos < 0 && Fecha.mismoMes($0.fecha, .now) }.reduce(0) { $0 - $1.centavos }
    }
    /// Lo que te entró hoy (transferencias y cobros).
    var entroHoy: (veces: Int, total: Centavos) {
        let m = panel.movimientos.filter { [.transferenciaRecibida, .cobroQR].contains($0.tipo) && Fecha.calendario.isDateInToday($0.fecha) }
        return (m.count, m.reduce(0) { $0 + $1.centavos })
    }

    /// Los movimientos agrupados por día, del más nuevo al más viejo.
    func porDia(_ lista: [Movimiento]) -> [(dia: Date, movimientos: [Movimiento])] {
        let g = Dictionary(grouping: lista) { Fecha.calendario.startOfDay(for: $0.fecha) }
        return g.keys.sorted(by: >).map { ($0, g[$0, default: []].sorted { $0.fecha > $1.fecha }) }
    }

    /// El nombre de la promo del día: «Jueves de barrio».
    var promoDelDia: String { Fecha.dia(.now).capitalizandoPrimera + " de barrio" }

    /// Cuánto se descuenta en este comercio, con este medio y hoy (con el tope de la promo).
    func ahorro(en comercio: Comercio, compra: Centavos, medio: Medio, hoy: Date = .now) -> (centavos: Centavos, promo: String)? {
        guard let d = descuento(de: comercio), compra > 0 else { return nil }
        if d.conTarjeta && medio == .plata { return nil }
        let w = Fecha.calendario.component(.weekday, from: hoy)
        let finde = w == 1 || w == 7
        switch d.rubro {
        case .panaderias where finde: return nil
        case .almacenes where !finde: return nil
        default: break
        }
        let c = min(d.tope, compra * d.porcentaje / 100)
        let nombre = d.rubro == .verdulerias ? promoDelDia : d.nombre
        return (c, nombre + " · " + String(d.porcentaje) + Formato.nbsp + "%")
    }

    // MARK: - Carga

    func cargar() async {
        cargando = true
        defer { cargando = false }
        do {
            panel = try await datos.panel()
            conectado = true
            ultimaCarga = .now
        } catch {
            conectado = false
        }
    }

    // MARK: - Navegación

    func ir(_ r: Ruta) {
        rutas[pestana, default: []].append(r)
    }

    func ir(_ r: Ruta, en p: Pestana) {
        cubierta = nil
        hoja = nil
        pestana = p
        rutas[p] = [r]
    }

    func volverAlInicio(_ p: Pestana) {
        rutas[p] = []
    }

    /// Abre un flujo. Si ya hay uno arriba, lo cierra primero.
    func abrir(_ m: Modal) {
        Haptico.tocar()
        if cubierta != nil || hoja != nil {
            cubierta = nil
            hoja = nil
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(450))
                self.mostrar(m)
            }
        } else {
            mostrar(m)
        }
    }

    private func mostrar(_ m: Modal) {
        if m.esHoja { hoja = m } else { cubierta = m }
    }

    func cerrarModales() {
        cubierta = nil
        hoja = nil
    }

    func avisar(_ texto: String, tipo: Aviso.Tipo = .ok) {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { aviso = Aviso(texto: texto, tipo: tipo) }
        if tipo == .error { Haptico.error() } else { Haptico.exito() }
        let id = aviso?.id
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.6))
            if self.aviso?.id == id { withAnimation(.easeOut(duration: 0.25)) { self.aviso = nil } }
        }
    }

    // MARK: - Face ID simulado

    /// Muestra el escaneo de Face ID y devuelve si pasó. Si está apagado en Vos, pasa directo.
    func pedirFaceID(_ motivo: String) async -> Bool {
        guard faceIDActivo else { return true }
        withAnimation(.easeOut(duration: 0.2)) { faceID = FaceIDPaso(motivo: motivo, fase: .escaneando) }
        try? await Task.sleep(for: .milliseconds(1000))
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { faceID?.fase = .listo }
        Haptico.exito()
        try? await Task.sleep(for: .milliseconds(500))
        withAnimation(.easeIn(duration: 0.2)) { faceID = nil }
        return true
    }

    // MARK: - Acciones (todas pasan por acá)

    private func recargar() async {
        if let p = try? await datos.panel() { panel = p }
    }

    func buscarDestino(_ texto: String) async throws -> Contacto {
        try await conRed { try await self.datos.buscarDestino(texto) }
    }

    func transferir(a c: Contacto, centavos: Centavos, motivo: String) async throws -> Movimiento {
        let m = try await conRed { try await self.datos.transferir(a: c, centavos: centavos, motivo: motivo) }
        await recargar()
        return m
    }

    func comercio(codigo: String) async throws -> Comercio {
        try await conRed { try await self.datos.comercio(codigo: codigo) }
    }

    func pagar(_ c: Comercio, compra: Centavos, ahorro: Centavos, promo: String?, medio: Medio) async throws -> Movimiento {
        let m = try await conRed { try await self.datos.pagar(c, compra: compra, ahorro: ahorro, promo: promo, medio: medio) }
        await recargar()
        return m
    }

    func pagarFactura(_ id: String, medio: Medio) async throws -> Movimiento {
        let m = try await conRed { try await self.datos.pagarFactura(id: id, medio: medio) }
        await recargar()
        return m
    }

    func agregarFactura(empresa: String, rubro: Factura.Rubro, cliente: String) async throws -> Factura {
        let f = try await conRed { try await self.datos.agregarFactura(empresa: empresa, rubro: rubro, cliente: cliente) }
        await recargar()
        return f
    }

    func cargarSube(_ c: Centavos) async throws -> Movimiento {
        let m = try await conRed { try await self.datos.cargarSube(c) }
        await recargar()
        return m
    }

    func recargarCelular(numero: String, compania: String, centavos: Centavos) async throws -> Movimiento {
        let m = try await conRed { try await self.datos.recargarCelular(numero: numero, compania: compania, centavos: centavos) }
        await recargar()
        return m
    }

    func crearLink(concepto: String, centavos: Centavos?) async throws -> LinkDeCobro {
        let l = try await conRed { try await self.datos.crearLink(concepto: concepto, centavos: centavos) }
        await recargar()
        return l
    }

    /// Cambia la tarjeta al toque (congelar, límite, exterior) y la guarda; si falla, vuelve atrás.
    func guardarTarjeta(_ t: Tarjeta) async {
        guard let i = panel.tarjetas.firstIndex(where: { $0.id == t.id }) else { return }
        let antes = panel.tarjetas[i]
        panel.tarjetas[i] = t
        do { try await conRed { try await self.datos.guardarTarjeta(t) } } catch {
            panel.tarjetas[i] = antes
            avisar(mensaje(error), tipo: .error)
        }
    }

    func pedirFisica(direccion: String) async throws -> Tarjeta {
        let t = try await conRed { try await self.datos.pedirFisica(direccion: direccion) }
        await recargar()
        return t
    }

    /// Avisos, límite para transferir y «que rinda»: se cambian al toque y vuelven atrás si el servidor dice que no.
    func guardarAjustes(avisos: Bool? = nil, limite: Centavos? = nil, rinde: Bool? = nil) async {
        let antes = panel
        if let a = avisos { panel.avisoDeMovimientos = a }
        if let l = limite { panel.limiteTransferencia = l }
        if let r = rinde { panel.rendimiento.activo = r }
        let p = panel
        do {
            try await conRed {
                try await self.datos.guardarAjustes(avisos: p.avisoDeMovimientos, limiteTransferencia: p.limiteTransferencia,
                                                    rinde: p.rendimiento.activo)
            }
        } catch {
            panel = antes
            avisar(mensaje(error), tipo: .error)
        }
    }

    func marcarPaso(_ p: PasoInicial) async {
        panel.pasosHechos.insert(p)
        try? await datos.marcarPaso(p)
    }

    func leerNotificaciones() {
        for i in panel.notificaciones.indices { panel.notificaciones[i].leida = true }
    }

    // MARK: - Modo de prueba (Vos › Probar estados)

    /// Vuelve a la cuenta de muestra completa o a la recién abierta (sólo con DatosDeMuestra).
    func reiniciar(cuentaNueva: Bool) async {
        guard datos is DatosDeMuestra else { return }
        UserDefaults.standard.set(cuentaNueva, forKey: "cuentaNueva")
        datos = DatosDeMuestra(cuentaNueva: cuentaNueva)
        panel = cuentaNueva ? DatosDeMuestra.panelNuevo() : DatosDeMuestra.panelCompleto()
        rutas = [:]
        pestana = .inicio
        await cargar()
    }

    func simularSinConexion(_ v: Bool) async {
        if let d = datos as? DatosDeMuestra { await d.ponerSinConexion(v) }
        conectado = !v
    }

    func mensaje(_ e: Error) -> String {
        (e as? ErrorZas)?.errorDescription ?? "Algo no salió. Tu plata está a salvo; probá de nuevo."
    }

    private func conRed<T>(_ f: @escaping () async throws -> T) async throws -> T {
        do {
            let r = try await f()
            conectado = true
            return r
        } catch ErrorZas.sinConexion {
            conectado = false
            throw ErrorZas.sinConexion
        }
    }
}

struct Aviso: Identifiable, Equatable {
    enum Tipo { case ok, info, error }
    let id = UUID()
    var texto: String
    var tipo: Tipo
}

struct FaceIDPaso: Equatable {
    enum Fase { case escaneando, listo }
    var motivo: String
    var fase: Fase
}

enum Haptico {
    static func tocar() { UIImpactFeedbackGenerator(style: .soft).impactOccurred(intensity: 0.7) }
    static func firme() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    static func exito() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    static func error() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
    static func aviso() { UINotificationFeedbackGenerator().notificationOccurred(.warning) }
    static func seleccion() { UISelectionFeedbackGenerator().selectionChanged() }
}
