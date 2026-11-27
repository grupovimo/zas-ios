import SwiftUI
import UIKit

/// Las cuatro pestañas; «Pagar» va al centro y abre el escáner.
enum Pestana: String, CaseIterable, Hashable {
    case inicio, tarjeta, actividad, vos
    var nombre: String {
        switch self {
        case .inicio: return "Inicio"
        case .tarjeta: return "Tarjeta"
        case .actividad: return "Actividad"
        case .vos: return "Vos"
        }
    }
    var icono: String {
        switch self {
        case .inicio: return "house"
        case .tarjeta: return "creditcard"
        case .actividad: return "list.bullet"
        case .vos: return "person"
        }
    }
}

/// Pantallas que se apilan dentro de una pestaña.
enum Ruta: Hashable {
    case notificaciones
    case rinde
    case servicios
    case descuentos
    case limiteTransferencia
    case dispositivos
    case datosCuenta
    case apariencia
    case probarEstados
    case legales
}

enum ModoCobro: String, Hashable { case qr, link }

/// Flujos que tapan la app (o suben como hoja).
enum Modal: Identifiable, Hashable {
    /// Con el id de un comercio, salta el escaneo (desde un descuento).
    case pagar(String?)
    case transferir(Contacto?)
    case cobrar(ModoCobro)
    case comprobante(String)
    case pagarFactura(String)
    case cargarSube(Centavos)
    case recargaCelular
    case agregarFactura(Factura.Rubro)
    case pedirFisica
    case chat
    case ingresar
    case limiteCompra
    case descuento(String)
    case tour

    var id: String {
        switch self {
        case .pagar(let c): return "pagar-\(c ?? "")"
        case .transferir(let c): return "transferir-\(c?.id ?? "")"
        case .cobrar(let m): return "cobrar-\(m)"
        case .comprobante(let id): return "comprobante-\(id)"
        case .pagarFactura(let id): return "factura-\(id)"
        case .cargarSube(let c): return "sube-\(c)"
        case .recargaCelular: return "celular"
        case .agregarFactura(let r): return "agregar-\(r.rawValue)"
        case .pedirFisica: return "pedirFisica"
        case .chat: return "chat"
        case .ingresar: return "ingresar"
        case .limiteCompra: return "limiteCompra"
        case .descuento(let id): return "descuento-\(id)"
        case .tour: return "tour"
        }
    }

    /// Las chicas suben como hoja; los flujos con pasos tapan todo.
    var esHoja: Bool {
        switch self {
        case .ingresar, .limiteCompra, .descuento: return true
        default: return false
        }
    }
}

/// Qué vista corresponde a cada ruta.
struct DestinoRuta: View {
    let ruta: Ruta
    var body: some View {
        Group {
            switch ruta {
            case .notificaciones: NotificacionesPantalla()
            case .rinde: RindePantalla()
            case .servicios: ServiciosPantalla()
            case .descuentos: DescuentosPantalla()
            case .limiteTransferencia: LimiteTransferenciaPantalla()
            case .dispositivos: DispositivosPantalla()
            case .datosCuenta: DatosCuentaPantalla()
            case .apariencia: AparienciaPantalla()
            case .probarEstados: ProbarEstadosPantalla()
            case .legales: LegalesPantalla()
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

/// Qué vista corresponde a cada flujo.
struct DestinoModal: View {
    let modal: Modal
    var body: some View {
        Group {
            switch modal {
            case .pagar(let c): PagarFlujo(comercioID: c)
            case .transferir(let c): TransferirFlujo(destino: c)
            case .cobrar(let m): CobrarPantalla(modo: m)
            case .comprobante(let id): ComprobanteVista(movimientoID: id)
            case .pagarFactura(let id): PagarFacturaFlujo(facturaID: id)
            case .cargarSube(let c): CargarSubeFlujo(monto: c)
            case .recargaCelular: RecargaCelularFlujo()
            case .agregarFactura(let r): AgregarFacturaFlujo(rubro: r)
            case .pedirFisica: PedirFisicaFlujo()
            case .chat: ChatPantalla()
            case .ingresar: IngresarPantalla()
            case .limiteCompra: LimiteCompraPantalla()
            case .descuento(let id): DetalleDescuento(id: id)
            case .tour: TourPantalla()
            }
        }
        .capas()
    }
}

/// Pila de una pestaña con su propia navegación.
struct PilaPestana<Raiz: View>: View {
    let pestana: Pestana
    @ViewBuilder let raiz: () -> Raiz
    @Environment(Estado.self) private var estado

    var body: some View {
        @Bindable var e = estado
        NavigationStack(path: Binding(get: { e.rutas[pestana] ?? [] }, set: { e.rutas[pestana] = $0 })) {
            raiz()
                .medirSafeAreaInferior(pestana.rawValue)
                .safeAreaInset(edge: .bottom, spacing: 0) { Color.clear.frame(height: BarraPestanas.alto) }
                .defaultScrollAnchor(Arranque.alFinal ? .bottom : nil)
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Ruta.self) { DestinoRuta(ruta: $0) }
        }
    }
}

/// La barra de pestañas del diseño (.tabs): Inicio, Tarjeta, Pagar (amarillo, al centro y más alto), Actividad y Vos.
struct BarraPestanas: View {
    @Environment(Estado.self) private var estado
    /// Lo que la barra tapa arriba del safe area: 56 de barra y 16 del botón Pagar, que sobresale.
    static let alto: CGFloat = 72

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            boton(.inicio)
            boton(.tarjeta)
            pagar
            boton(.actividad)
            boton(.vos)
        }
        .padding(.horizontal, 6)
        .padding(.top, 8)
        .frame(height: 56, alignment: .top)
        .background(alignment: .top) {
            Rectangle().fill(Color.barra)
                .overlay(alignment: .top) { Rectangle().fill(Color.linea).frame(height: 1) }
                .ignoresSafeArea(edges: .bottom)
        }
    }

    private func boton(_ p: Pestana) -> some View {
        let on = estado.pestana == p
        return Button {
            if on { withAnimation { estado.volverAlInicio(p) } } else { Haptico.seleccion() }
            estado.pestana = p
        } label: {
            VStack(spacing: 4) {
                Image(systemName: p.icono)
                    .font(.system(size: 20, weight: on ? .semibold : .regular))
                    .foregroundStyle(on ? Color.texto : Color.pestanaApagada)
                    .frame(height: 26)
                Text(p.nombre)
                    .font(.jakartaFijo(11, .semi))
                    .foregroundStyle(on ? Color.texto : Color.pestanaApagada)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(p.nombre)
        .accessibilityAddTraits(on ? .isSelected : [])
    }

    private var pagar: some View {
        Button { estado.abrir(.pagar(nil)) } label: {
            VStack(spacing: 4) {
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 25, weight: .semibold))
                    .foregroundStyle(Color.noche)
                    .frame(width: 58, height: 58)
                    .background(Circle().fill(Color.amarillo))
                    .background(Circle().fill(Color.barra).padding(-5))
                Text("Pagar")
                    .font(.jakartaFijo(11, .semi))
                    .foregroundStyle(Color.texto)
            }
            .offset(y: -24)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(Presionable(escala: 0.92))
        .accessibilityLabel("Pagar con QR")
    }
}

/// Con la barra de navegación oculta, el gesto de volver deslizando desde el borde sigue andando.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }

    public func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool {
        viewControllers.count > 1
    }
}

/// Cuánto safe area inferior recibe la raíz de cada pestaña (lo leen los tests de humo).
@MainActor
enum RegistroSafeArea {
    static var inferior: [String: CGFloat] = [:]
}

extension View {
    func medirSafeAreaInferior(_ clave: String) -> some View {
        onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.bottom } action: { RegistroSafeArea.inferior[clave] = $0 }
    }
}
