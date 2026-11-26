import Foundation

/// La persona dueña de la cuenta.
struct Usuario: Codable, Hashable {
    var nombre: String
    var apellido: String
    var dni: String
    var cuil: String
    var alias: String
    var cvu: String
    var email: String
    var telefono: String
    var barrio: String
    var desde: Date
    var validado: Bool

    var nombreCompleto: String { nombre + " " + apellido }
    var iniciales: String { Formato.iniciales(nombreCompleto) }
    /// «valeria-gomez», para el link de cobro.
    var slug: String { nombreCompleto.paraBuscar.replacingOccurrences(of: " ", with: "-") }
}

/// Alguien a quien le mandás plata (o que te manda).
struct Contacto: Identifiable, Codable, Hashable {
    var id: String
    var nombre: String
    /// Cómo lo tenés agendado («Mamá»). Si no, el primer nombre.
    var apodo: String?
    var alias: String
    /// CVU (cuentas virtuales) o CBU (bancos), 22 dígitos.
    var cuenta: String
    var banco: String
    var cuil: String
    var reciente: Bool

    var esZas: Bool { banco == "zas" }
    var esCBU: Bool { !cuenta.hasPrefix("000000") }
    var iniciales: String { Formato.iniciales(apodo ?? nombre) }
    var corto: String { apodo ?? String(nombre.split(separator: " ").first ?? "") }
    /// «hernan.quiroga.zas · zas» o «CBU ••• 4402 · Banco Nación».
    var detalle: String {
        if esCBU { return "CBU ••• " + cuenta.suffix(4) + " · " + banco }
        return alias + " · " + (esZas ? "zas" : "CVU")
    }
}

/// Un comercio que muestra un QR (con monto o sin monto).
struct Comercio: Identifiable, Codable, Hashable {
    var id: String
    var nombre: String
    var direccion: String
    var cuit: String
    /// nil: QR sin monto (lo cargás vos).
    var monto: Centavos?
    /// Código de 6 dígitos impreso debajo del QR, para cargarlo a mano.
    var codigo: String
    var iniciales: String { Formato.iniciales(nombre) }
}

/// Un descuento de barrio (pantalla 14).
struct Descuento: Identifiable, Codable, Hashable {
    enum Rubro: String, Codable, CaseIterable, Hashable {
        case verdulerias, almacenes, panaderias, farmacias
        var nombre: String {
            switch self {
            case .verdulerias: return "Verdulerías"
            case .almacenes: return "Almacenes"
            case .panaderias: return "Panaderías"
            case .farmacias: return "Farmacias"
            }
        }
    }
    var id: String
    var comercioID: String
    var nombre: String
    var rubro: Rubro
    var porcentaje: Int
    var metros: Int
    /// «todos los jueves», «lunes a viernes».
    var cuando: String
    var tope: Centavos
    var conTarjeta: Bool
    var iniciales: String { Formato.iniciales(nombre) }
}

enum TipoMovimiento: String, Codable, Hashable {
    case pagoQR, transferenciaEnviada, transferenciaRecibida, compraTarjeta, servicio, recarga, sube, rendimiento, ingreso, cobroQR

    var esEntrada: Bool { [.transferenciaRecibida, .rendimiento, .ingreso, .cobroQR].contains(self) }
    var esTarjeta: Bool { self == .compraTarjeta }
}

/// Con qué se pagó.
enum Medio: String, Codable, Hashable {
    case plata, tarjetaVirtual, tarjetaFisica
    var nombre: String {
        switch self {
        case .plata: return "Tu plata en zas"
        case .tarjetaVirtual: return "Tarjeta virtual"
        case .tarjetaFisica: return "Tarjeta física"
        }
    }
}

struct Movimiento: Identifiable, Codable, Hashable {
    /// N.º de operación («184 572 993»).
    var id: String
    var titulo: String
    /// «Pago con QR», «Te transfirió», «Tarjeta virtual».
    var detalle: String
    /// Con signo: positivo entra, negativo sale.
    var centavos: Centavos
    var fecha: Date
    var tipo: TipoMovimiento
    var medio: Medio = .plata
    var contraparteCuenta: String? = nil
    var contraparteCuil: String? = nil
    var contraparteBanco: String? = nil
    var motivo: String? = nil
    /// Lo que te ahorraste con un descuento.
    var ahorro: Centavos = 0
    var promo: String? = nil
    /// SF Symbol o ícono del sistema cuando no van iniciales.
    var icono: String? = nil
    /// Persona (avatar redondo) o comercio (cuadrado).
    var persona = false
    /// Código de transferencia («J7M2-QX4P-8KD1»).
    var codigo: String = ""

    var iniciales: String { Formato.iniciales(titulo) }
    var subtitulo: String { detalle + " · " + Fecha.hora(fecha) }
}

struct Tarjeta: Identifiable, Codable, Hashable {
    enum Tipo: String, Codable, Hashable { case virtual, fisica }
    enum EstadoFisica: Codable, Hashable { case sinPedir, enCamino(Date), activa }

    var id: String
    var tipo: Tipo
    var numero: String
    var vence: String
    var cvv: String
    var titular: String
    var congelada: Bool
    var comprasExterior: Bool
    var limitePorCompra: Centavos
    var estadoFisica: EstadoFisica

    var ultimos4: String { String(numero.suffix(4)) }
    var numeroEnBloques: String {
        stride(from: 0, to: numero.count, by: 4).map { i -> String in
            let a = numero.index(numero.startIndex, offsetBy: i)
            let b = numero.index(a, offsetBy: min(4, numero.count - i))
            return String(numero[a..<b])
        }.joined(separator: " ")
    }
}

/// Una boleta para pagar (luz, gas, agua, internet, impuestos).
struct Factura: Identifiable, Codable, Hashable {
    enum Rubro: String, Codable, CaseIterable, Hashable {
        case luz, gas, agua, internet, impuestos
        var nombre: String {
            switch self {
            case .luz: return "Luz"
            case .gas: return "Gas"
            case .agua: return "Agua"
            case .internet: return "Internet"
            case .impuestos: return "Impuestos"
            }
        }
        var icono: String {
            switch self {
            case .luz: return "luz"
            case .gas: return "gas"
            case .agua: return "agua"
            case .internet: return "wifi"
            case .impuestos: return "edificio"
            }
        }
    }
    var id: String
    var empresa: String
    var rubro: Rubro
    var cliente: String
    var centavos: Centavos
    var vence: Date
    var pagada: Bool
    var titulo: String { empresa + " · " + rubro.nombre }
}

struct Sube: Codable, Hashable {
    var numero: String
    var ultimaCarga: Date?
    var ultimos4: String { String(numero.suffix(4)) }
}

struct Rendimiento: Codable, Hashable {
    var activo: Bool
    var ganadoHoy: Centavos
    var ganadoMes: Centavos
    /// Lo de los últimos 14 días, para el gráfico.
    var historial: [Centavos]
}

struct LinkDeCobro: Identifiable, Codable, Hashable {
    enum Estado: String, Codable, Hashable { case pendiente, pagado }
    var id: String
    var concepto: String
    var centavos: Centavos?
    var creado: Date
    var estado: Estado
    var url: String { "zas.com.ar/c/" + id.lowercased() }
}

struct Notificacion: Identifiable, Codable, Hashable {
    var id: String
    var titulo: String
    var texto: String
    var fecha: Date
    var leida: Bool
    var icono: String
}

struct Dispositivo: Identifiable, Codable, Hashable {
    var id: String
    var nombre: String
    var detalle: String
    var esEste: Bool
}

/// Todo lo que la app necesita para dibujarse. Lo devuelve `Datos.panel()`.
struct Panel: Codable, Hashable {
    var usuario: Usuario
    var saldo: Centavos
    var movimientos: [Movimiento]
    var contactos: [Contacto]
    var comercios: [Comercio]
    var descuentos: [Descuento]
    var tarjetas: [Tarjeta]
    var facturas: [Factura]
    var sube: Sube?
    var rendimiento: Rendimiento
    var links: [LinkDeCobro]
    var notificaciones: [Notificacion]
    var dispositivos: [Dispositivo]
    var avisoDeMovimientos: Bool
    /// Tope por día para transferir.
    var limiteTransferencia: Centavos
    var pasosHechos: Set<PasoInicial>
}

/// La guía «Para empezar» de la cuenta nueva.
enum PasoInicial: String, Codable, CaseIterable, Hashable {
    case identidad, compartirAlias, pedirFisica
}

enum ErrorZas: Error, Equatable, LocalizedError {
    case sinConexion
    case sinSaldo
    case destinoNoEncontrado
    case codigoInvalido
    case limite(Centavos)
    case tarjetaCongelada
    case rechazada(String)

    var errorDescription: String? {
        switch self {
        case .sinConexion: return "Se cortó la conexión"
        case .sinSaldo: return "No te alcanza la plata"
        case .destinoNoEncontrado: return "No encontramos ese CVU, CBU o alias. Revisalo y probá de nuevo."
        case .codigoInvalido: return "Ese código no es de ningún comercio. Está debajo del QR, son 6 números."
        case .limite(let l): return "Supera tu límite de " + Formato.plata(l) + " por día"
        case .tarjetaCongelada: return "Tu tarjeta está congelada"
        case .rechazada(let m): return m
        }
    }

    /// Qué podés hacer vos (pantalla 16).
    var queHacer: String {
        switch self {
        case .sinConexion: return "Probá de nuevo en un minuto, o pagá con tu tarjeta virtual."
        case .sinSaldo: return "Ingresá plata desde otra cuenta o pagá con tu tarjeta virtual."
        case .limite: return "Podés subir el límite en Vos › Límite para transferir."
        case .tarjetaCongelada: return "Descongelala en Tarjeta y probá de nuevo."
        default: return "Probá de nuevo. Si sigue sin salir, escribinos."
        }
    }
}
