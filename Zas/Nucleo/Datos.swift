import Foundation

/// Lo que la app le pide al servidor. Hoy lo cumple `DatosDeMuestra` (en memoria); para conectar el backend del
/// PSP socio alcanza con otra implementación (`DatosApi`) y pasarla al crear `Estado(datos:)`.
/// Regla: nada de `async let` (cierra la app en Release); las llamadas van una detrás de otra.
protocol Datos: AnyObject, Sendable {
    /// Todo lo que se dibuja: usuario, saldo, movimientos, contactos, tarjetas, facturas, descuentos.
    func panel() async throws -> Panel

    /// Busca a quién transferir por CVU, CBU (22 dígitos) o alias (6 a 20 caracteres con puntos).
    func buscarDestino(_ texto: String) async throws -> Contacto
    func transferir(a destino: Contacto, centavos: Centavos, motivo: String) async throws -> Movimiento

    /// El comercio detrás de un QR (o del código de 6 números que va debajo).
    func comercio(codigo: String) async throws -> Comercio
    /// `compra` es lo que cobra el comercio; `ahorro`, lo que se descuenta. Sale `compra - ahorro`.
    func pagar(_ comercio: Comercio, compra: Centavos, ahorro: Centavos, promo: String?, medio: Medio) async throws -> Movimiento

    func pagarFactura(id: String, medio: Medio) async throws -> Movimiento
    func agregarFactura(empresa: String, rubro: Factura.Rubro, cliente: String) async throws -> Factura
    func cargarSube(_ centavos: Centavos) async throws -> Movimiento
    func recargarCelular(numero: String, compania: String, centavos: Centavos) async throws -> Movimiento

    func crearLink(concepto: String, centavos: Centavos?) async throws -> LinkDeCobro

    func guardarTarjeta(_ tarjeta: Tarjeta) async throws
    func pedirFisica(direccion: String) async throws -> Tarjeta

    func guardarAjustes(avisos: Bool, limiteTransferencia: Centavos, rinde: Bool) async throws
    func marcarPaso(_ paso: PasoInicial) async throws
}
