import Foundation

/// Datos de muestra en memoria (los de las pantallas del diseño). Simula la demora de la red, los errores
/// (sin saldo, alias que no existe, límite del día) y el modo sin conexión.
actor DatosDeMuestra: Datos {
    private var p: Panel
    private var secuencia = 0
    /// Lo prende el modo de prueba de Vos: todo lo que va al servidor falla.
    var sinConexion = false
    /// Demora simulada de la red (los tests la ponen en 0).
    let demora: Double

    init(cuentaNueva: Bool = false, demora: Double = 0.7) {
        p = cuentaNueva ? Self.panelNuevo() : Self.panelCompleto()
        self.demora = demora
    }

    func ponerSinConexion(_ v: Bool) { sinConexion = v }

    // MARK: - Datos

    func panel() async throws -> Panel {
        try await red(0.4)
        return p
    }

    func buscarDestino(_ texto: String) async throws -> Contacto {
        try await red(0.6)
        let t = texto.trimmingCharacters(in: .whitespaces).lowercased().replacingOccurrences(of: " ", with: "")
        if let c = (p.contactos + Self.otros).first(where: { $0.alias == t || $0.cuenta == t }) { return c }
        if t.count == 22, t.allSatisfy(\.isNumber) {
            let zas = t.hasPrefix("0000003")
            let virtual = t.hasPrefix("000000")
            return Contacto(id: "c-" + t.suffix(6), nombre: "Juan Pérez", alias: zas ? "juan.perez.zas" : "juan.perez.sol", cuenta: t,
                            banco: zas ? "zas" : virtual ? "Otra billetera" : "Banco Nación", cuil: "20-28765432-1", reciente: false)
        }
        let valido = t.count >= 6 && t.count <= 20 && t.allSatisfy { $0.isLetter || $0.isNumber || $0 == "." || $0 == "-" }
        guard valido, t.contains("."), !t.contains("noexiste"), !t.contains("no.existe") else { throw ErrorZas.destinoNoEncontrado }
        let partes = t.split(separator: ".").prefix(2).map { String($0).capitalizandoPrimera }
        let nombre = partes.count == 2 ? partes.joined(separator: " ") : (partes.first ?? "Cuenta")
        let zas = t.hasSuffix(".zas")
        return Contacto(id: "c-" + t, nombre: nombre, alias: t, cuenta: zas ? "0000003100055512340987" : "0000079600000055512340",
                        banco: zas ? "zas" : "Otra billetera", cuil: "27-31234567-0", reciente: false)
    }

    func transferir(a destino: Contacto, centavos: Centavos, motivo: String) async throws -> Movimiento {
        try await red(destino.esZas ? 0.8 : 1.2)
        try alcanza(centavos)
        let hoy = enviadoHoy()
        if hoy + centavos > p.limiteTransferencia { throw ErrorZas.limite(p.limiteTransferencia) }
        p.saldo -= centavos
        let m = Movimiento(id: nuevoID(), titulo: destino.nombre, detalle: "Le transferiste", centavos: -centavos, fecha: .now,
                           tipo: .transferenciaEnviada, contraparteCuenta: destino.cuenta, contraparteCuil: destino.cuil,
                           contraparteBanco: destino.banco, motivo: motivo, persona: true, codigo: nuevoCodigo())
        p.movimientos.insert(m, at: 0)
        if let i = p.contactos.firstIndex(where: { $0.id == destino.id }) {
            p.contactos[i].reciente = true
        } else {
            var c = destino
            c.reciente = true
            p.contactos.append(c)
        }
        return m
    }

    func comercio(codigo: String) async throws -> Comercio {
        try await red(0.5)
        let c = Formato.digitos(codigo)
        guard let x = p.comercios.first(where: { Formato.digitos($0.codigo) == c }) else { throw ErrorZas.codigoInvalido }
        return x
    }

    func pagar(_ comercio: Comercio, compra: Centavos, ahorro: Centavos, promo: String?, medio: Medio) async throws -> Movimiento {
        try await red(0.9)
        let total = compra - ahorro
        if medio != .plata, let t = p.tarjetas.first(where: { $0.tipo == (medio == .tarjetaVirtual ? .virtual : .fisica) }), t.congelada {
            throw ErrorZas.tarjetaCongelada
        }
        try alcanza(total)
        p.saldo -= total
        let m = Movimiento(id: nuevoID(), titulo: comercio.nombre, detalle: medio == .plata ? "Pago con QR" : "QR con " + medio.nombre.lowercased(),
                           centavos: -total, fecha: .now, tipo: .pagoQR, medio: medio, contraparteCuil: comercio.cuit,
                           ahorro: ahorro, promo: promo, codigo: nuevoCodigo())
        p.movimientos.insert(m, at: 0)
        return m
    }

    func pagarFactura(id: String, medio: Medio) async throws -> Movimiento {
        try await red(0.9)
        guard let i = p.facturas.firstIndex(where: { $0.id == id }) else { throw ErrorZas.rechazada("Esa boleta ya no está.") }
        let f = p.facturas[i]
        try alcanza(f.centavos)
        p.saldo -= f.centavos
        p.facturas[i].pagada = true
        let m = Movimiento(id: nuevoID(), titulo: f.empresa, detalle: f.rubro.nombre, centavos: -f.centavos, fecha: .now,
                           tipo: .servicio, medio: medio, contraparteCuenta: f.cliente, icono: f.rubro.icono, codigo: nuevoCodigo())
        p.movimientos.insert(m, at: 0)
        return m
    }

    func agregarFactura(empresa: String, rubro: Factura.Rubro, cliente: String) async throws -> Factura {
        try await red(0.7)
        guard Formato.digitos(cliente).count >= 6 else {
            throw ErrorZas.rechazada("Ese número de cliente no aparece. Está arriba a la derecha de tu boleta.")
        }
        let montos: [Factura.Rubro: Centavos] = [.luz: 2_164_000, .gas: 987_000, .agua: 1_245_000, .internet: 2_899_900, .impuestos: 1_570_000]
        let f = Factura(id: "f-" + nuevoID(), empresa: empresa, rubro: rubro, cliente: cliente, centavos: montos[rubro] ?? 1_000_000,
                        vence: Fecha.calendario.date(byAdding: .day, value: 9, to: .now) ?? .now, pagada: false)
        p.facturas.append(f)
        return f
    }

    func cargarSube(_ centavos: Centavos) async throws -> Movimiento {
        try await red(0.8)
        try alcanza(centavos)
        p.saldo -= centavos
        p.sube?.ultimaCarga = .now
        let m = Movimiento(id: nuevoID(), titulo: "Carga SUBE", detalle: "Tarjeta •••• " + (p.sube?.ultimos4 ?? ""), centavos: -centavos,
                           fecha: .now, tipo: .sube, contraparteCuenta: p.sube?.numero, icono: "bus", codigo: nuevoCodigo())
        p.movimientos.insert(m, at: 0)
        return m
    }

    func recargarCelular(numero: String, compania: String, centavos: Centavos) async throws -> Movimiento {
        try await red(0.8)
        guard Formato.digitos(numero).count >= 10 else { throw ErrorZas.rechazada("Ese número no está completo. Va con característica, sin el 0 ni el 15.") }
        try alcanza(centavos)
        p.saldo -= centavos
        let m = Movimiento(id: nuevoID(), titulo: "Recarga " + compania, detalle: numero, centavos: -centavos, fecha: .now,
                           tipo: .recarga, contraparteCuenta: numero, icono: "celular", codigo: nuevoCodigo())
        p.movimientos.insert(m, at: 0)
        return m
    }

    func crearLink(concepto: String, centavos: Centavos?) async throws -> LinkDeCobro {
        try await red(0.5)
        let base = concepto.paraBuscar.filter { $0.isLetter || $0 == " " }.split(separator: " ").prefix(3).joined(separator: "-")
        let l = LinkDeCobro(id: (base.isEmpty ? "cobro" : base) + "-" + String(nuevoID().suffix(3)), concepto: concepto, centavos: centavos,
                            creado: .now, estado: .pendiente)
        p.links.insert(l, at: 0)
        return l
    }

    func guardarTarjeta(_ t: Tarjeta) async throws {
        try await red(0.4)
        if let i = p.tarjetas.firstIndex(where: { $0.id == t.id }) { p.tarjetas[i] = t }
    }

    func pedirFisica(direccion: String) async throws -> Tarjeta {
        try await red(0.9)
        guard let i = p.tarjetas.firstIndex(where: { $0.tipo == .fisica }) else { throw ErrorZas.rechazada("No pudimos pedirla.") }
        p.tarjetas[i].estadoFisica = .enCamino(Fecha.calendario.date(byAdding: .day, value: 7, to: .now) ?? .now)
        p.pasosHechos.insert(.pedirFisica)
        return p.tarjetas[i]
    }

    func guardarAjustes(avisos: Bool, limiteTransferencia: Centavos, rinde: Bool) async throws {
        try await red(0.3)
        p.avisoDeMovimientos = avisos
        p.limiteTransferencia = limiteTransferencia
        p.rendimiento.activo = rinde
    }

    func marcarPaso(_ paso: PasoInicial) async throws {
        try await red(0.2)
        p.pasosHechos.insert(paso)
    }

    // MARK: - Ayudas

    private func red(_ s: Double) async throws {
        if demora > 0 { try? await Task.sleep(for: .seconds(s * demora / 0.7)) }
        if sinConexion { throw ErrorZas.sinConexion }
    }

    private func alcanza(_ c: Centavos) throws {
        if c > p.saldo { throw ErrorZas.sinSaldo }
    }

    private func enviadoHoy() -> Centavos {
        p.movimientos.filter { $0.tipo == .transferenciaEnviada && Fecha.calendario.isDateInToday($0.fecha) }.reduce(0) { $0 - $1.centavos }
    }

    /// «184 572 993»: nueve cifras en tres bloques.
    private func nuevoID() -> String {
        secuencia += 1
        let n = 184_572_993 + secuencia * 7_919 + Int(Date.now.timeIntervalSince1970) % 10_000
        let s = String(n)
        let a = Array(s)
        return String(a[0..<3]) + " " + String(a[3..<6]) + " " + String(a[6..<9])
    }

    /// «J7M2-QX4P-8KD1».
    private func nuevoCodigo() -> String {
        let abc = Array("ABCDEFGHJKMNPQRSTUVWXYZ23456789")
        var s = UInt64(Date.now.timeIntervalSince1970 * 1000) &+ UInt64(secuencia * 104_729)
        var out = ""
        for i in 0..<12 {
            if i > 0 && i % 4 == 0 { out.append("-") }
            out.append(abc[Int(s % UInt64(abc.count))]); s /= UInt64(abc.count)
            s = s &* 31 &+ 7
        }
        return out
    }
}

// MARK: - El panel de muestra (Valeria, Villa Urquiza)

extension DatosDeMuestra {
    static func usuario(hoy: Date = .now) -> Usuario {
        Usuario(nombre: "Valeria", apellido: "Gómez", dni: "33.418.902", cuil: "27-33418902-5", alias: "valeria.mate.sur",
                cvu: "0000003100047218835012", email: "valeria.gomez@correo.com.ar", telefono: "11 5873-2214", barrio: "Villa Urquiza",
                desde: Fecha.calendario.date(byAdding: .day, value: -20, to: hoy) ?? hoy, validado: true)
    }

    static let contactos: [Contacto] = [
        Contacto(id: "c-sofia", nombre: "Sofía Benítez", alias: "sofi.benitez.zas", cuenta: "0000003100018822450917", banco: "zas",
                 cuil: "27-38912345-6", reciente: true),
        Contacto(id: "c-hernan", nombre: "Hernán Quiroga", alias: "hernan.quiroga.zas", cuenta: "0000003100092214567308", banco: "zas",
                 cuil: "20-31452876-4", reciente: true),
        Contacto(id: "c-mama", nombre: "Graciela Gómez", apodo: "Mamá", alias: "graciela.gomez.prov", cuenta: "0140999801200012344402",
                 banco: "Banco Provincia", cuil: "27-14567890-1", reciente: true),
        Contacto(id: "c-carla", nombre: "Carla Medina", alias: "carla.medina.nacion", cuenta: "0110599520000012344402", banco: "Banco Nación",
                 cuil: "27-35123456-7", reciente: true),
        Contacto(id: "c-fenix", nombre: "Club Fénix · Cuota", alias: "club.fenix.urquiza", cuenta: "0000079600000012345678",
                 banco: "Otra billetera", cuil: "30-70987654-3", reciente: false),
    ]

    /// Cuentas que existen pero no están agendadas (el alias que «copiaste recién»).
    static let otros: [Contacto] = [
        Contacto(id: "c-toto", nombre: "Tomás Verano", alias: "toto.verano.mate", cuenta: "0000156300000098712345", banco: "Otra billetera",
                 cuil: "20-40123456-2", reciente: false),
    ]
    static let aliasCopiado = "toto.verano.mate"

    static let comercios: [Comercio] = [
        Comercio(id: "verduleria", nombre: "Verdulería Los Hermanos", direccion: "Av. Triunvirato 4520, CABA", cuit: "20-22345678-3",
                 monto: 845_000, codigo: "482 913"),
        Comercio(id: "espiga", nombre: "Panadería La Espiga", direccion: "Monroe 5110, CABA", cuit: "30-71234567-8", monto: nil, codigo: "115 207"),
        Comercio(id: "roque", nombre: "Almacén Don Roque", direccion: "Bauness 2290, CABA", cuit: "20-17456321-9", monto: nil, codigo: "309 466"),
        Comercio(id: "farmacia", nombre: "Farmacia del Parque", direccion: "Av. Olazábal 4890, CABA", cuit: "30-70111222-5", monto: nil,
                 codigo: "771 208"),
        Comercio(id: "faro", nombre: "Kiosco El Faro", direccion: "Mendoza 5005, CABA", cuit: "20-30111444-7", monto: nil, codigo: "640 118"),
    ]

    static func descuentos(hoy: Date = .now) -> [Descuento] {
        [
            Descuento(id: "d-verduleria", comercioID: "verduleria", nombre: "Verdulería Los Hermanos", rubro: .verdulerias, porcentaje: 10,
                      metros: 300, cuando: "todos los " + Fecha.dia(hoy), tope: 200_000, conTarjeta: false),
            Descuento(id: "d-espiga", comercioID: "espiga", nombre: "Panadería La Espiga", rubro: .panaderias, porcentaje: 15, metros: 450,
                      cuando: "lunes a viernes", tope: 150_000, conTarjeta: false),
            Descuento(id: "d-roque", comercioID: "roque", nombre: "Almacén Don Roque", rubro: .almacenes, porcentaje: 8, metros: 600,
                      cuando: "fines de semana", tope: 100_000, conTarjeta: false),
            Descuento(id: "d-farmacia", comercioID: "farmacia", nombre: "Farmacia del Parque", rubro: .farmacias, porcentaje: 12, metros: 900,
                      cuando: "con tarjeta zas", tope: 300_000, conTarjeta: true),
        ]
    }

    /// Entró en el mes $ 412.300 y salió $ 280.335 (con la verdulería, $ 287.940): lo de la pantalla 10.
    static func movimientos(hoy: Date = .now) -> [Movimiento] {
        let h = { (hh: Int, mm: Int, d: Int) in Fecha.hoy(hh, mm, dias: d, hoy: hoy) }
        return [
            Movimiento(id: "184 572 120", titulo: "Sofía Benítez", detalle: "Te transfirió", centavos: 1_250_000, fecha: h(9, 2, 0),
                       tipo: .transferenciaRecibida, contraparteCuenta: "0000003100018822450917", contraparteCuil: "27-38912345-6",
                       contraparteBanco: "zas", motivo: "Varios", persona: true, codigo: "S2B8-KQ7M-4ZD1"),
            Movimiento(id: "184 571 884", titulo: "Carga SUBE", detalle: "Tarjeta •••• 6402", centavos: -500_000, fecha: h(19, 40, -1),
                       tipo: .sube, contraparteCuenta: "6061 2690 1234 6402", icono: "bus", codigo: "SU8E-6402-K19Q"),
            Movimiento(id: "184 572 993", titulo: "Hernán Quiroga", detalle: "Le transferiste", centavos: -2_500_000, fecha: h(13, 15, -1),
                       tipo: .transferenciaEnviada, contraparteCuenta: "0000003100092214567308", contraparteCuil: "20-31452876-4",
                       contraparteBanco: "zas", motivo: "Varios", persona: true, codigo: "J7M2-QX4P-8KD1"),
            Movimiento(id: "184 570 413", titulo: "Farmacia del Parque", detalle: "Tarjeta virtual", centavos: -1_423_000, fecha: h(11, 8, -1),
                       tipo: .compraTarjeta, medio: .tarjetaVirtual, contraparteCuil: "30-70111222-5", icono: "tarjeta", codigo: "F4RM-PQ21-7XC3"),
            Movimiento(id: "184 566 271", titulo: "Rendimiento", detalle: "Tu plata rindió", centavos: 15_240, fecha: h(0, 5, -3),
                       tipo: .rendimiento, icono: "rinde", codigo: "REND-2311-0001"),
            Movimiento(id: "184 562 090", titulo: "Expensas Monroe 4850", detalle: "Expensas", centavos: -11_976_500, fecha: h(18, 30, -4),
                       tipo: .servicio, contraparteCuenta: "UF 7 · 3.º B", icono: "edificio", codigo: "EXP4-850B-77QA"),
            Movimiento(id: "184 559 732", titulo: "Club Fénix · Cuota", detalle: "Le transferiste", centavos: -1_800_000, fecha: h(10, 12, -5),
                       tipo: .transferenciaEnviada, contraparteCuenta: "0000079600000012345678", contraparteCuil: "30-70987654-3",
                       contraparteBanco: "Otra billetera", motivo: "Cuota", persona: true, codigo: "FNX5-CU07-AQ2M"),
            Movimiento(id: "184 553 318", titulo: "Supermercado Coto", detalle: "Tarjeta virtual", centavos: -6_234_000, fecha: h(17, 45, -6),
                       tipo: .compraTarjeta, medio: .tarjetaVirtual, contraparteCuil: "30-54808315-6", icono: "tarjeta", codigo: "C0T0-6234-ZK1P"),
            Movimiento(id: "184 548 660", titulo: "Graciela Gómez", detalle: "Le transferiste", centavos: -3_000_000, fecha: h(20, 10, -8),
                       tipo: .transferenciaEnviada, contraparteCuenta: "0140999801200012344402", contraparteCuil: "27-14567890-1",
                       contraparteBanco: "Banco Provincia", motivo: "Varios", persona: true, codigo: "GR4C-3000-MAM4"),
            Movimiento(id: "184 541 207", titulo: "Carla Medina", detalle: "Te transfirió", centavos: 1_964_760, fecha: h(21, 3, -9),
                       tipo: .transferenciaRecibida, contraparteCuenta: "0110599520000012344402", contraparteCuil: "27-35123456-7",
                       contraparteBanco: "Banco Nación", motivo: "Regalo de Lucía", persona: true, codigo: "CM19-6476-REG4"),
            Movimiento(id: "184 538 844", titulo: "Ingreso desde Banco Provincia", detalle: "A tu CVU", centavos: 38_000_000,
                       fecha: h(9, 0, -10), tipo: .ingreso, contraparteCuenta: "0140999801200099887766", contraparteCuil: "27-33418902-5",
                       contraparteBanco: "Banco Provincia", icono: "ingresar", codigo: "IN38-0000-BP10"),
            Movimiento(id: "184 531 019", titulo: "Recarga Personal", detalle: "11 5873-2214", centavos: -600_000, fecha: h(8, 20, -12),
                       tipo: .recarga, contraparteCuenta: "11 5873-2214", icono: "celular", codigo: "PRS6-0000-R12C"),
        ]
    }

    static func tarjetas(titular: String = "VALERIA GÓMEZ") -> [Tarjeta] {
        [
            Tarjeta(id: "t-virtual", tipo: .virtual, numero: "4517660012349010", vence: "11/31", cvv: "123", titular: titular,
                    congelada: false, comprasExterior: false, limitePorCompra: 30_000_000, estadoFisica: .activa),
            Tarjeta(id: "t-fisica", tipo: .fisica, numero: "4517660088412207", vence: "11/31", cvv: "508", titular: titular,
                    congelada: false, comprasExterior: false, limitePorCompra: 30_000_000, estadoFisica: .sinPedir),
        ]
    }

    static func facturas(hoy: Date = .now) -> [Factura] {
        [
            Factura(id: "f-edenor", empresa: "Edenor", rubro: .luz, cliente: "0123 4567 89", centavos: 1_842_000,
                    vence: Fecha.proximo(diaDeSemana: 6, hoy: hoy), pagada: false),
            Factura(id: "f-metrogas", empresa: "Metrogas", rubro: .gas, cliente: "4401 2290", centavos: 987_000,
                    vence: Fecha.calendario.date(byAdding: .day, value: 7, to: hoy) ?? hoy, pagada: false),
        ]
    }

    static func panelCompleto(hoy: Date = .now) -> Panel {
        let h = { (hh: Int, mm: Int, d: Int) in Fecha.hoy(hh, mm, dias: d, hoy: hoy) }
        return Panel(
            usuario: usuario(hoy: hoy),
            saldo: 18_425_000,
            movimientos: movimientos(hoy: hoy),
            contactos: contactos,
            comercios: comercios,
            descuentos: descuentos(hoy: hoy),
            tarjetas: tarjetas(),
            facturas: facturas(hoy: hoy),
            sube: Sube(numero: "6061 2690 1234 6402", ultimaCarga: h(19, 40, -1)),
            rendimiento: Rendimiento(activo: true, ganadoHoy: 15_240, ganadoMes: 318_760,
                                     historial: [13_820, 14_050, 14_110, 13_960, 14_300, 14_420, 14_380, 14_610, 14_700, 14_650,
                                                 14_920, 15_010, 15_130, 15_240]),
            links: [
                LinkDeCobro(id: "cumple-de-lucia", concepto: "Cumple de Lucía", centavos: 800_000, creado: h(18, 0, -2), estado: .pendiente),
                LinkDeCobro(id: "regalo-de-lucia", concepto: "Regalo de Lucía", centavos: 1_964_760, creado: h(12, 0, -9), estado: .pagado),
            ],
            notificaciones: [
                Notificacion(id: "n1", titulo: "Te llegaron $ 12.500 de Sofía", texto: "Ya los podés usar.", fecha: h(9, 2, 0),
                             leida: false, icono: "cobrar"),
                Notificacion(id: "n2", titulo: "La luz vence " + Fecha.vence(Fecha.proximo(diaDeSemana: 6, hoy: hoy), hoy: hoy)
                                .replacingOccurrences(of: "Vence ", with: ""),
                             texto: "Edenor · $ 18.420,00. La pagás desde Recargas y servicios.", fecha: h(8, 0, 0), leida: false, icono: "luz"),
                Notificacion(id: "n3", titulo: "Hoy hay 10 % en verdulerías", texto: "En Verdulería Los Hermanos, a 300 m, pagando con QR.",
                             fecha: h(7, 30, 0), leida: true, icono: "tag"),
                Notificacion(id: "n4", titulo: "Tu plata rindió $ 152,40", texto: "Ya está en tu saldo, y sigue rindiendo.", fecha: h(0, 5, -3),
                             leida: true, icono: "rinde"),
            ],
            dispositivos: [Dispositivo(id: "d1", nombre: "iPhone", detalle: "Este · Buenos Aires", esEste: true)],
            avisoDeMovimientos: true,
            limiteTransferencia: 50_000_000,
            pasosHechos: Set(PasoInicial.allCases)
        )
    }

    /// La cuenta recién abierta (Matías, saldo $ 0): pantalla 16, vacío.
    static func panelNuevo(hoy: Date = .now) -> Panel {
        var u = usuario(hoy: hoy)
        u.nombre = "Matías"; u.apellido = "Río"; u.alias = "matias.rio.lapiz"; u.cvu = "0000003100067812340012"
        u.cuil = "20-36123456-5"; u.dni = "36.123.456"; u.email = "matias.rio@correo.com.ar"; u.telefono = "11 4402-8817"; u.desde = hoy
        return Panel(usuario: u, saldo: 0, movimientos: [], contactos: [], comercios: comercios, descuentos: descuentos(hoy: hoy),
                     tarjetas: tarjetas(titular: "MATÍAS RÍO"), facturas: [], sube: nil,
                     rendimiento: Rendimiento(activo: true, ganadoHoy: 0, ganadoMes: 0, historial: Array(repeating: 0, count: 14)),
                     links: [], notificaciones: [
                        Notificacion(id: "n0", titulo: "Tu cuenta ya está lista", texto: "Validamos tu identidad con RENAPER.",
                                     fecha: hoy, leida: false, icono: "escudo"),
                     ],
                     dispositivos: [Dispositivo(id: "d1", nombre: "iPhone", detalle: "Este · Buenos Aires", esEste: true)],
                     avisoDeMovimientos: true, limiteTransferencia: 50_000_000, pasosHechos: [.identidad])
    }
}
