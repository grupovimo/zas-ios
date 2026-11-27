import SwiftUI
import XCTest
@testable import Zas

/// Humo: monta cada pantalla con DatosDeMuestra en una ventana de verdad y la dibuja, en claro y en oscuro.
/// Si algo se cae al abrirla (como el `async let` que cerraba Tu Local Web en Release), salta acá.
/// Corre también en Release: `xcodebuild test -configuration Release ENABLE_TESTABILITY=YES …`.
@MainActor
final class PantallasTests: XCTestCase {
    private var ventana: UIWindow?

    override func tearDown() {
        ventana?.isHidden = true
        ventana = nil
    }

    private func estadoDeMuestra(nueva: Bool = false) -> Estado {
        Estado(datos: DatosDeMuestra(cuentaNueva: nueva, demora: 0),
               panel: nueva ? DatosDeMuestra.panelNuevo() : DatosDeMuestra.panelCompleto())
    }

    func montar<V: View>(_ vista: V, nueva: Bool = false, segundos: Double = 0.35, file: StaticString = #filePath, line: UInt = #line) {
        for oscuro in [false, true] {
            let raiz = vista.environment(estadoDeMuestra(nueva: nueva)).preferredColorScheme(oscuro ? .dark : .light)
            let escena = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
            let v = escena.map { UIWindow(windowScene: $0) } ?? UIWindow(frame: CGRect(x: 0, y: 0, width: 375, height: 812))
            let host = UIHostingController(rootView: raiz)
            v.rootViewController = host
            v.makeKeyAndVisible()
            ventana = v
            RunLoop.main.run(until: Date().addingTimeInterval(segundos))
            host.view.layoutIfNeeded()
            XCTAssertGreaterThan(host.view.bounds.width, 0, file: file, line: line)
            XCTAssertNotNil(ImageRenderer(content: raiz.frame(width: 375, height: 812)).uiImage, file: file, line: line)
            v.isHidden = true
        }
    }

    // MARK: - Base

    func testFuentes() {
        for n in ["PlusJakartaSans-Medium", "PlusJakartaSans-SemiBold", "PlusJakartaSans-Bold", "PlusJakartaSans-ExtraBold"] {
            XCTAssertNotNil(UIFont(name: n, size: 15), n)
        }
    }

    func testImagenes() {
        for n in ["logo", "logo-claro", "logo-oscuro", "simbolo", "ficha", "verduleria", "Lanzamiento"] {
            XCTAssertNotNil(UIImage(named: n), n)
        }
    }

    func testFormato() {
        XCTAssertEqual(Formato.plata(17_664_500), "$\u{202F}176.645,00")
        XCTAssertEqual(Formato.plata(760_500, centavos: false), "$\u{202F}7.605")
        XCTAssertEqual(Formato.plata(15_240, centavos: false), "$\u{202F}152,40")
        XCTAssertEqual(Formato.conSigno(-760_500, centavos: false), "−\u{00A0}$\u{202F}7.605")
        XCTAssertEqual(Formato.centavos(deTexto: "8450"), 845_000)
        XCTAssertEqual(Formato.centavos(deTexto: "1500,5"), 150_050)
        XCTAssertEqual(Formato.iniciales("Verdulería Los Hermanos"), "VH")
        XCTAssertEqual(Formato.iniciales("Club Fénix · Cuota"), "CF")
        XCTAssertEqual(Formato.iniciales("Mamá"), "MA")
        XCTAssertEqual(Formato.cuenta("0000003100047218835012"), "0000003 1000 4721 8835 012")
    }

    func testTeclado() {
        var e = EntradaMonto()
        for t: TeclaMonto in [.digito(8), .digito(4), .digito(5), .digito(0)] { e.tocar(t) }
        XCTAssertEqual(e.visible, "8.450")
        XCTAssertEqual(e.centavos, 845_000)
        XCTAssertTrue(e.tocar(.coma))
        XCTAssertFalse(e.tocar(.coma))
    }

    /// La historia del diseño: $ 184.250 → paga $ 7.605 en la verdulería (10 % del día) → le quedan $ 176.645.
    func testLaHistoriaCierra() async throws {
        let hoy = Fecha.hoy(10, 20, hoy: Fecha.calendario.date(from: DateComponents(year: 2026, month: 11, day: 26)) ?? .now)
        let p = DatosDeMuestra.panelCompleto(hoy: hoy)
        XCTAssertEqual(p.saldo, 18_425_000)
        let entro = p.movimientos.filter { $0.centavos > 0 }.reduce(0) { $0 + $1.centavos }
        let salio = p.movimientos.filter { $0.centavos < 0 }.reduce(0) { $0 - $1.centavos }
        XCTAssertEqual(entro, 41_230_000)
        XCTAssertEqual(salio + 760_500, 28_794_000)

        let estado = estadoDeMuestra()
        let verduleria = try XCTUnwrap(estado.comercio("verduleria"))
        let a = try XCTUnwrap(estado.ahorro(en: verduleria, compra: 845_000, medio: .plata))
        XCTAssertEqual(a.centavos, 84_500)
        let m = try await estado.pagar(verduleria, compra: 845_000, ahorro: a.centavos, promo: a.promo, medio: .plata)
        XCTAssertEqual(m.centavos, -760_500)
        XCTAssertEqual(estado.saldo, 17_664_500)
    }

    func testErrores() async throws {
        let d = DatosDeMuestra(demora: 0)
        let hernan = DatosDeMuestra.contactos[1]
        let m = try await d.transferir(a: hernan, centavos: 2_500_000, motivo: "Varios")
        XCTAssertEqual(m.centavos, -2_500_000)
        do {
            _ = try await d.transferir(a: hernan, centavos: 99_000_000_00, motivo: "")
            XCTFail("tenía que faltar saldo")
        } catch let e as ErrorZas { XCTAssertEqual(e, .sinSaldo) }
        do {
            _ = try await d.buscarDestino("no.existe")
            XCTFail("no tenía que encontrarlo")
        } catch let e as ErrorZas { XCTAssertEqual(e, .destinoNoEncontrado) }
        let toto = try await d.buscarDestino(DatosDeMuestra.aliasCopiado)
        XCTAssertEqual(toto.nombre, "Tomás Verano")
        do {
            _ = try await d.comercio(codigo: "999 999")
            XCTFail("ese código no existe")
        } catch let e as ErrorZas { XCTAssertEqual(e, .codigoInvalido) }
        await d.ponerSinConexion(true)
        do {
            _ = try await d.panel()
            XCTFail("sin conexión tenía que fallar")
        } catch let e as ErrorZas { XCTAssertEqual(e, .sinConexion) }
    }

    func testLimiteDelDia() async throws {
        let d = DatosDeMuestra(demora: 0)
        try await d.guardarAjustes(avisos: true, limiteTransferencia: 1_000_000, rinde: true)
        do {
            _ = try await d.transferir(a: DatosDeMuestra.contactos[0], centavos: 1_500_000, motivo: "Varios")
            XCTFail("tenía que pasar el límite")
        } catch let e as ErrorZas { XCTAssertEqual(e, .limite(1_000_000)) }
    }

    // MARK: - Raíz y componentes

    func testRaizConPestanas() { montar(AppPrincipal()) }
    func testRaizCuentaNueva() { montar(AppPrincipal(), nueva: true) }
    /// La barra de pestañas no tapa el final de ninguna pestaña: cada raíz recibe abajo, como mínimo, el alto de la barra.
    /// (Un safeAreaInset puesto afuera de las NavigationStack no les llegaba y el final quedaba detrás de la barra.)
    func testLaBarraNoTapaElFinal() {
        RegistroSafeArea.inferior = [:]
        let e = estadoDeMuestra()
        let escena = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let v = escena.map { UIWindow(windowScene: $0) } ?? UIWindow(frame: CGRect(x: 0, y: 0, width: 375, height: 812))
        let host = UIHostingController(rootView: AppPrincipal().environment(e))
        v.rootViewController = host
        v.makeKeyAndVisible()
        ventana = v
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        let base = v.safeAreaInsets.bottom
        for p in Pestana.allCases {
            let medido = RegistroSafeArea.inferior[p.rawValue]
            XCTAssertNotNil(medido, "no se midió \(p.rawValue)")
            XCTAssertGreaterThanOrEqual(medido ?? 0, base + BarraPestanas.alto - 0.5, "la barra tapa el final de \(p.rawValue)")
        }
    }
    func testBarra() { montar(VStack { Spacer(); BarraPestanas() }) }
    func testComponentes() {
        montar(ScrollView {
            VStack(spacing: 12) {
                MontoGrande(centavos: 17_664_500)
                MontoGrande(centavos: 17_664_500, oculto: true)
                QRZas(contenido: "zas://cobrar/valeria.mate.sur")
                TecladoNumerico(entrada: .constant(EntradaMonto(texto: "8450")))
                MontoTipeado(entrada: EntradaMonto(texto: "8450"))
                Vacio(titulo: "Todavía no hay movimientos", texto: "Cuando pagues o te manden plata, aparece acá.", accion: "Ingresar plata") {}
                Titulo("Pagá, cobrá y mandá plata.")
                Etiqueta(texto: "Ahorrás $ 845", tono: .ok)
                LeyendaPSP()
                LeyendaFondos()
                CapaFaceID(paso: FaceIDPaso(motivo: "Para pagar", fase: .escaneando))
                VistaTarjeta(tarjeta: DatosDeMuestra.tarjetas()[0])
                VistaTarjeta(tarjeta: DatosDeMuestra.tarjetas()[0], dorso: true)
                VistaTarjeta(tarjeta: DatosDeMuestra.tarjetas()[1])
            }
        })
    }

    // MARK: - Entrada

    func testBienvenida() { for i in 0..<2 { montar(Bienvenida(pagina: i) { _ in }, segundos: 0.2) } }
    func testAlta() { for i in 0..<6 { montar(Alta(paso: i, alVolver: {}, alTerminar: {}), segundos: 0.2) } }
    func testBloqueo() { montar(Bloqueo {}) }
    func testTour() { montar(TourPantalla()) }

    // MARK: - Plata

    func testInicio() { montar(InicioPantalla()) }
    func testInicioNueva() { montar(InicioPantalla(), nueva: true) }
    func testActividad() { montar(ActividadPantalla()) }
    func testActividadVacia() { montar(ActividadPantalla(), nueva: true) }
    func testPagar() { montar(PagarFlujo(comercioID: nil)) }
    func testPagarTicket() { montar(PagarFlujo(comercioID: "verduleria")) }
    func testPagarSinMonto() { montar(PagarFlujo(comercioID: "faro")) }
    func testTransferir() { montar(TransferirFlujo(destino: nil)) }
    func testTransferirNueva() { montar(TransferirFlujo(destino: nil), nueva: true) }
    func testTransferirAHernan() { montar(TransferirFlujo(destino: DatosDeMuestra.contactos[1])) }
    func testCobrarQR() { montar(CobrarPantalla(modo: .qr)) }
    func testCobrarLink() { montar(CobrarPantalla(modo: .link)) }
    func testComprobantes() {
        for m in DatosDeMuestra.movimientos() { montar(ComprobanteVista(movimientoID: m.id), segundos: 0.1) }
    }
    func testComprobanteInexistente() { montar(ComprobanteVista(movimientoID: "no-existe")) }
    func testIngresar() { montar(IngresarPantalla()) }
    func testRinde() { montar(RindePantalla()) }
    func testNotificaciones() { montar(NotificacionesPantalla()) }

    // MARK: - Tarjeta, servicios y descuentos

    func testTarjeta() { montar(TarjetaPantalla()) }
    func testLimiteCompra() { montar(LimiteCompraPantalla()) }
    func testPedirFisica() { montar(PedirFisicaFlujo()) }
    func testServicios() { montar(ServiciosPantalla()) }
    func testServiciosNueva() { montar(ServiciosPantalla(), nueva: true) }
    func testPagarFactura() { montar(PagarFacturaFlujo(facturaID: "f-edenor")) }
    func testCargarSube() { montar(CargarSubeFlujo(monto: 500_000)) }
    func testRecargaCelular() { montar(RecargaCelularFlujo()) }
    func testAgregarFactura() { for r in Factura.Rubro.allCases { montar(AgregarFacturaFlujo(rubro: r), segundos: 0.1) } }
    func testDescuentos() { montar(DescuentosPantalla()) }
    func testDetalleDescuento() { montar(DetalleDescuento(id: "d-verduleria")) }

    // MARK: - Vos

    func testVos() { montar(VosPantalla()) }
    func testLimiteTransferencia() { montar(LimiteTransferenciaPantalla()) }
    func testDispositivos() { montar(DispositivosPantalla()) }
    func testDatosCuenta() { montar(DatosCuentaPantalla()) }
    func testApariencia() { montar(AparienciaPantalla()) }
    func testLegales() { montar(LegalesPantalla()) }
    func testProbarEstados() { montar(ProbarEstadosPantalla()) }
    func testChat() { montar(ChatPantalla()) }

    /// Todas las rutas y los flujos se pueden construir (si se suma un caso y no tiene vista, no compila).
    func testDestinos() {
        let rutas: [Ruta] = [.notificaciones, .rinde, .servicios, .descuentos, .limiteTransferencia, .dispositivos, .datosCuenta,
                             .apariencia, .probarEstados, .legales]
        montar(ScrollView { VStack { ForEach(rutas, id: \.self) { DestinoRuta(ruta: $0).frame(height: 300) } } }, segundos: 0.6)
        let modales: [Modal] = [.ingresar, .limiteCompra, .descuento("d-espiga"), .tour, .chat, .cargarSube(0), .recargaCelular]
        montar(ScrollView { VStack { ForEach(modales) { DestinoModal(modal: $0).frame(height: 500) } } }, segundos: 0.6)
    }
}
