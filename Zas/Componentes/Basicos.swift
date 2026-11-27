import SwiftUI

// MARK: - Íconos

/// Los íconos de trazo del diseño (app.js), con su par de SF Symbols.
struct Icono: View {
    let nombre: String
    var tamano: CGFloat = 20
    var peso: Font.Weight = .medium

    init(_ nombre: String, tamano: CGFloat = 20, peso: Font.Weight = .medium) {
        self.nombre = nombre; self.tamano = tamano; self.peso = peso
    }

    static func simbolo(_ n: String) -> String {
        let mapa: [String: String] = [
            "qr": "qrcode", "scan": "qrcode.viewfinder", "transfer": "arrow.left.arrow.right", "cobrar": "arrow.down.to.line",
            "ingresar": "plus.rectangle", "tarjeta": "creditcard", "celular": "iphone", "luz": "lightbulb", "gas": "flame",
            "agua": "drop", "bus": "bus", "wifi": "wifi", "edificio": "building.2", "tag": "tag", "escudo": "checkmark.shield",
            "ojo": "eye", "ojo-no": "eye.slash", "campana": "bell", "ayuda": "text.bubble", "usuario": "person", "inicio": "house",
            "lista": "list.bullet", "der": "chevron.right", "izq": "chevron.left", "x": "xmark", "buscar": "magnifyingglass",
            "mas": "plus", "compartir": "square.and.arrow.up", "bajar": "arrow.down.to.line", "candado": "lock", "cara": "faceid",
            "copo": "snowflake", "copiar": "doc.on.doc", "link": "link", "check": "checkmark", "alerta": "exclamationmark.triangle",
            "nube": "wifi.slash", "flash": "bolt", "teclado": "keyboard", "tienda": "storefront", "dni": "person.text.rectangle",
            "selfie": "person.crop.circle", "reloj": "clock", "dispositivo": "iphone", "limite": "gauge.with.dots.needle.33percent",
            "doc": "doc.text", "salir": "rectangle.portrait.and.arrow.right", "rinde": "chart.line.uptrend.xyaxis",
            "ubicacion": "mappin", "impresora": "printer", "mundo": "globe", "camion": "shippingbox", "sol": "sun.max",
            "luna": "moon", "auto": "circle.lefthalf.filled", "probar": "wrench.and.screwdriver", "legal": "building.columns",
            "persona": "person.wave.2", "enviar": "paperplane",
        ]
        return mapa[n] ?? n
    }

    var body: some View {
        Image(systemName: Self.simbolo(nombre))
            .font(.system(size: tamano, weight: peso))
            .accessibilityHidden(true)
    }
}

// MARK: - Superficies

extension View {
    /// La tarjeta del sistema (.card): blanca, filo arena, 18 pt.
    func caja(radio: CGFloat = 18, seleccionada: Bool = false) -> some View {
        self.background(
            RoundedRectangle(cornerRadius: radio, style: .continuous)
                .fill(Color.sup)
                .overlay(RoundedRectangle(cornerRadius: radio, style: .continuous)
                    .strokeBorder(seleccionada ? Color.tinta : Color.linea, lineWidth: seleccionada ? 2 : 1))
        )
    }

    /// La esquina amarilla de las piezas de zas (triángulo plano abajo a la derecha).
    func esquinaAmarilla(ancho: CGFloat = 58, alto: CGFloat = 42) -> some View {
        self.overlay(alignment: .bottomTrailing) {
            Triangulo().fill(Color.amarillo).frame(width: ancho, height: alto).accessibilityHidden(true)
        }
    }
}

/// Triángulo de la esquina: abajo a la derecha.
struct Triangulo: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.maxX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Botones

/// Escala un poco al apretar (todo lo tocable).
struct Presionable: ButtonStyle {
    var escala: CGFloat = 0.97
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? escala : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Botón del sistema (.btn): principal azul noche, amarillo (pagar), secundario con filo, texto subrayado.
struct BotonZas: ButtonStyle {
    enum Tipo { case principal, amarillo, secundario, texto, peligro }
    var tipo: Tipo = .principal
    var alto: CGFloat = 54
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.jakarta(alto < 50 ? 15 : 16, .bold, relativo: .headline))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .underline(tipo == .texto)
            .frame(maxWidth: .infinity)
            .frame(height: tipo == .texto ? 46 : alto)
            .foregroundStyle(frente)
            .background(fondo)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(habilitado ? 1 : 0.4)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
            .contentShape(Rectangle())
    }

    private var frente: Color {
        switch tipo {
        case .principal: return .sobreTinta
        case .amarillo: return .noche
        case .secundario, .texto: return .texto
        case .peligro: return .rojo
        }
    }

    @ViewBuilder private var fondo: some View {
        switch tipo {
        case .principal: Color.tinta
        case .amarillo: Color.amarillo
        case .secundario, .peligro:
            RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.sup)
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.linea, lineWidth: 1))
        case .texto: Color.clear
        }
    }
}

extension ButtonStyle where Self == BotonZas {
    static var principal: BotonZas { BotonZas(tipo: .principal) }
    static var amarillo: BotonZas { BotonZas(tipo: .amarillo) }
    static var secundario: BotonZas { BotonZas(tipo: .secundario) }
    static var subrayado: BotonZas { BotonZas(tipo: .texto) }
    static func zas(_ t: BotonZas.Tipo, alto: CGFloat = 54) -> BotonZas { BotonZas(tipo: t, alto: alto) }
}

/// Botón chico de fila (.mini-btn): «Pagar», «Ver», «Usar».
struct MiniBoton: View {
    let titulo: String
    var secundario = false
    let accion: () -> Void

    var body: some View {
        Button(action: { Haptico.tocar(); accion() }) {
            Text(titulo)
                .font(.jakarta(13.5, .bold))
                .foregroundStyle(secundario ? Color.texto : Color.sobreTinta)
                .padding(.horizontal, 14)
                .frame(height: 34)
                .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(secundario ? Color.sup : Color.tinta))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(secundario ? Color.linea : .clear, lineWidth: 1))
        }
        .buttonStyle(Presionable())
    }
}

/// Botón cuadrado de 40 pt (.boton-i): atrás, cerrar, ayuda, buscar.
struct BotonIcono: View {
    let icono: String
    var etiqueta: String
    var borde = true
    var punto = false
    var sobreFoto = false
    var accion: () -> Void

    init(_ icono: String, _ etiqueta: String, borde: Bool = true, punto: Bool = false, sobreFoto: Bool = false,
         accion: @escaping () -> Void) {
        self.icono = icono; self.etiqueta = etiqueta; self.borde = borde; self.punto = punto; self.sobreFoto = sobreFoto; self.accion = accion
    }

    var body: some View {
        Button {
            Haptico.tocar()
            accion()
        } label: {
            Icono(icono, tamano: 18, peso: .semibold)
                .foregroundStyle(sobreFoto ? Color.blancoCalido : Color.texto)
                .frame(width: 40, height: 40)
                .background {
                    if sobreFoto {
                        RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.white.opacity(0.14))
                    } else if borde {
                        RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.sup)
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.linea, lineWidth: 1))
                    }
                }
                .overlay(alignment: .topTrailing) {
                    if punto {
                        Circle().fill(Color.rojo).frame(width: 8, height: 8)
                            .overlay(Circle().stroke(Color.fondo, lineWidth: 2))
                            .offset(x: -9, y: 8)
                    }
                }
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(Presionable(escala: 0.92))
        .accessibilityLabel(etiqueta)
    }
}

// MARK: - Cabeceras

/// Cabecera de 52 pt (.cab): botón a la izquierda, título de 18 y algo a la derecha.
struct Cabecera<Der: View>: View {
    var titulo: String
    var icono: String = "izq"
    var etiqueta: String = "Volver"
    var centrado = false
    var accion: () -> Void
    @ViewBuilder var derecha: () -> Der

    var body: some View {
        HStack(spacing: 10) {
            BotonIcono(icono, etiqueta, accion: accion)
            Text(titulo)
                .font(.jakarta(18, .bold, relativo: .headline))
                .tracking(-0.2)
                .foregroundStyle(Color.texto)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: centrado ? .center : .leading)
                .accessibilityAddTraits(.isHeader)
            derecha()
                .frame(minWidth: centrado ? 44 : 0)
        }
        .padding(.leading, 14).padding(.trailing, 16)
        .padding(.top, 6).padding(.bottom, 10)
        .frame(minHeight: 52)
    }
}

extension Cabecera where Der == EmptyView {
    init(titulo: String, icono: String = "izq", etiqueta: String = "Volver", centrado: Bool = false, accion: @escaping () -> Void) {
        self.init(titulo: titulo, icono: icono, etiqueta: etiqueta, centrado: centrado, accion: accion) { EmptyView() }
    }
}

/// Cabecera que vuelve atrás en la pila de la pestaña.
struct CabeceraAtras: View {
    let titulo: String
    @Environment(\.dismiss) private var dismiss
    var body: some View { Cabecera(titulo: titulo) { dismiss() } }
}

/// Título grande de pestaña (28, 800): «Actividad», «Tu tarjeta», «Vos».
struct TituloPestana<Der: View>: View {
    let titulo: String
    @ViewBuilder var derecha: () -> Der

    var body: some View {
        HStack(spacing: 6) {
            Text(titulo)
                .font(.jakartaFijo(28, .extra))
                .tracking(-0.84)
                .foregroundStyle(Color.texto)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader)
            derecha()
        }
        .padding(.leading, 20).padding(.trailing, 14)
        .padding(.top, 6).padding(.bottom, 10)
        .frame(minHeight: 52)
    }
}

// MARK: - Montos

/// El saldo grande (36, 800) con los centavos chicos (22): «$ 176.645,00».
struct MontoGrande: View {
    let centavos: Centavos
    var tamano: CGFloat = 36
    var oculto = false
    var color: Color = .texto

    var body: some View {
        let p = Formato.partes(centavos)
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            Text("$" + Formato.fino)
                .font(.jakartaFijo(tamano, .extra))
            if oculto {
                Text("••••••").font(.jakartaFijo(tamano * 0.8, .extra)).tracking(2)
            } else {
                Text(p.entero)
                    .font(.jakartaFijo(tamano, .extra))
                    .contentTransition(.numericText(value: Double(centavos)))
                Text(p.centavos)
                    .font(.jakartaFijo(tamano * 0.61, .extra))
            }
        }
        .tracking(-tamano * 0.035)
        .monospacedDigit()
        .foregroundStyle(color)
        .lineLimit(1)
        .minimumScaleFactor(0.5)
        .accessibilityElement()
        .accessibilityLabel(oculto ? "Saldo oculto" : Formato.plata(centavos).replacingOccurrences(of: Formato.fino, with: " "))
    }
}

// MARK: - Avatares y filas

/// Avatar de 40 pt (.av): iniciales o ícono; redondo para personas, oscuro para los del sistema.
struct Avatar: View {
    var texto: String = ""
    var icono: String? = nil
    var redondo = false
    var tamano: CGFloat = 40
    var estilo: Estilo = .hueso

    enum Estilo { case hueso, oscuro, amarillo, borde }

    var body: some View {
        ZStack {
            forma.fill(fondo)
            if estilo == .borde { forma.strokeBorder(Color.linea, lineWidth: 1) }
            if let i = icono {
                Icono(i, tamano: tamano * 0.45, peso: .medium)
            } else {
                Text(texto).font(.jakartaFijo(tamano * 0.33, .extra))
            }
        }
        .foregroundStyle(frente)
        .frame(width: tamano, height: tamano)
        .accessibilityHidden(true)
    }

    private var forma: RoundedRectangle {
        RoundedRectangle(cornerRadius: redondo ? tamano / 2 : tamano * 0.3, style: .continuous)
    }
    private var fondo: Color {
        switch estilo {
        case .hueso: return .hueso
        case .oscuro: return .tinta
        case .amarillo: return .amSuave
        case .borde: return .sup
        }
    }
    private var frente: Color {
        switch estilo {
        case .hueso, .borde: return .texto
        case .oscuro: return .sobreTinta
        case .amarillo: return .ambar
        }
    }
}

/// Fila de un movimiento (.fila): avatar, título, «Pago con QR · 10:24» y el monto.
struct FilaMovimiento: View {
    let m: Movimiento
    var conCentavos = true

    var body: some View {
        HStack(spacing: 12) {
            Avatar(texto: m.iniciales, icono: m.icono, redondo: m.persona, estilo: m.tipo == .rendimiento ? .oscuro : .hueso)
            VStack(alignment: .leading, spacing: 1) {
                Text(m.titulo).font(.jakarta(15, .bold)).foregroundStyle(Color.texto).lineLimit(1)
                Text(m.subtitulo).font(.jakarta(13)).foregroundStyle(Color.sec).lineLimit(1)
            }
            Spacer(minLength: 8)
            Text(Formato.conSigno(m.centavos, centavos: conCentavos))
                .font(.jakarta(15, .bold))
                .monospacedDigit()
                .foregroundStyle(m.centavos > 0 ? Color.verde : Color.texto)
                .lineLimit(1)
                .fixedSize()
        }
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

/// Fila de ajuste dentro de una caja: avatar con ícono, título, detalle y algo a la derecha.
struct FilaAjuste<Der: View>: View {
    let icono: String
    let titulo: String
    var detalle: String? = nil
    var oscuro = false
    @ViewBuilder var derecha: () -> Der

    var body: some View {
        HStack(spacing: 12) {
            Avatar(icono: icono, estilo: oscuro ? .oscuro : .hueso)
            VStack(alignment: .leading, spacing: 1) {
                Text(titulo).font(.jakarta(15, .bold)).foregroundStyle(Color.texto).fixedSize(horizontal: false, vertical: true)
                if let d = detalle {
                    Text(d).font(.jakarta(13)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            derecha()
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

struct Chevron: View {
    var body: some View { Icono("der", tamano: 14, peso: .semibold).foregroundStyle(Color.ter) }
}

struct Separador: View {
    var sangria: CGFloat = 0
    var body: some View { Rectangle().fill(Color.linea).frame(height: 1).padding(.leading, sangria) }
}

/// Línea de corte punteada del ticket y del comprobante.
struct Corte: View {
    var body: some View {
        Line().stroke(Color.lineaCorte, style: StrokeStyle(lineWidth: 1.5, dash: [5, 4])).frame(height: 1.5)
    }
    private struct Line: Shape {
        func path(in r: CGRect) -> Path {
            var p = Path()
            p.move(to: CGPoint(x: r.minX, y: r.midY)); p.addLine(to: CGPoint(x: r.maxX, y: r.midY))
            return p
        }
    }
}

/// Rótulo de sección (.eti) con un link opcional a la derecha («Ver todos»).
struct EncabezadoSeccion: View {
    let titulo: String
    var accion: String? = nil
    var alTocar: () -> Void = {}

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(titulo).rotulo().accessibilityAddTraits(.isHeader)
            Spacer()
            if let a = accion {
                Button(action: { Haptico.tocar(); alTocar() }) {
                    Text(a).font(.jakarta(13, .bold)).underline().foregroundStyle(Color.texto)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 2)
        .padding(.top, 20).padding(.bottom, 8)
    }
}

// MARK: - Controles

/// Chip de filtro (.chip).
struct Chip: View {
    let titulo: String
    let activo: Bool
    let accion: () -> Void

    var body: some View {
        Button(action: { Haptico.seleccion(); accion() }) {
            Text(titulo)
                .font(.jakarta(14, .semi))
                .foregroundStyle(activo ? Color.sobreTinta : Color.texto)
                .padding(.horizontal, 14)
                .frame(height: 36)
                .background(Capsule().fill(activo ? Color.tinta : Color.sup))
                .overlay(Capsule().strokeBorder(activo ? Color.tinta : Color.linea, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(activo ? .isSelected : [])
    }
}

/// Segmentado (.seg): «Con QR | Con link», «Virtual | Física».
struct Segmentado<T: Hashable>: View {
    let opciones: [(T, String)]
    @Binding var seleccion: T
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 0) {
            ForEach(opciones, id: \.0) { op in
                let on = op.0 == seleccion
                Button {
                    Haptico.seleccion()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { seleccion = op.0 }
                } label: {
                    Text(op.1)
                        .font(.jakarta(14, .bold))
                        .foregroundStyle(on ? Color.texto : Color.sec)
                        .frame(maxWidth: .infinity)
                        .frame(height: 40)
                        .background {
                            if on {
                                RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color.sup)
                                    .shadow(color: .black.opacity(0.08), radius: 1, y: 1)
                                    .matchedGeometryEffect(id: "seg", in: ns)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(on ? .isSelected : [])
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.hueso))
    }
}

/// Interruptor del diseño (.sw): 50 × 30, azul noche prendido.
struct Interruptor: View {
    @Binding var activo: Bool
    var etiqueta: String

    var body: some View {
        Button {
            Haptico.seleccion()
            withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) { activo.toggle() }
        } label: {
            ZStack(alignment: activo ? .trailing : .leading) {
                Capsule().fill(activo ? Color.tinta : Color.interruptorApagado)
                Circle().fill(activo ? Color.sobreTinta : .white)
                    .shadow(color: .black.opacity(0.2), radius: 1.5, y: 1)
                    .padding(3)
            }
            .frame(width: 50, height: 30)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(etiqueta)
        .accessibilityValue(activo ? "Prendido" : "Apagado")
        .accessibilityAddTraits(.isButton)
    }
}

/// Etiqueta (.tag): ámbar, verde, roja o gris.
struct Etiqueta: View {
    enum Tono { case am, ok, no, gris }
    let texto: String
    var tono: Tono = .gris

    var body: some View {
        Text(texto)
            .font(.jakarta(12, .bold, relativo: .caption))
            .foregroundStyle(frente)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 9)
            .frame(height: 24)
            .background(Capsule().fill(fondo))
    }
    private var frente: Color {
        switch tono {
        case .am: return .ambar
        case .ok: return .verde
        case .no: return .rojo
        case .gris: return .texto
        }
    }
    private var fondo: Color {
        switch tono {
        case .am: return .amSuave
        case .ok: return .verdeSuave
        case .no: return .rojoSuave
        case .gris: return .hueso
        }
    }
}

/// Campo de texto del diseño (.campo): 54 pt, filo arena; con foco, filo azul noche de 2.
struct Campo: View {
    let placeholder: String
    @Binding var texto: String
    var icono: String? = nil
    var teclado: UIKeyboardType = .default
    var foco: FocusState<Bool>.Binding

    var body: some View {
        HStack(spacing: 10) {
            if let i = icono { Icono(i, tamano: 17).foregroundStyle(Color.sec) }
            TextField("", text: $texto, prompt: Text(placeholder).foregroundStyle(Color.sec))
                .font(.jakarta(15, .medio))
                .foregroundStyle(Color.texto)
                .keyboardType(teclado)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .focused(foco)
                .submitLabel(.search)
            if !texto.isEmpty {
                Button { texto = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(Color.ter)
                }
                .accessibilityLabel("Borrar")
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 54)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.sup))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .strokeBorder(foco.wrappedValue ? Color.tinta : Color.linea, lineWidth: foco.wrappedValue ? 2 : 1))
        .animation(.easeOut(duration: 0.15), value: foco.wrappedValue)
    }
}

/// «Cuenta provista por PSP Socio S.A.» (TO PSP 4.5.3: clara y legible, 12 a 13 pt, sin bajar el contraste).
struct LeyendaPSP: View {
    var body: some View {
        Text("Cuenta provista por PSP Socio S.A.")
            .font(.jakarta(12, .semi, relativo: .caption))
            .foregroundStyle(Color.sec)
    }
}

/// La leyenda de los fondos (va en el alta y en Legales).
struct LeyendaFondos: View {
    var body: some View {
        Text("Los fondos depositados en cuentas de pago no constituyen depósitos en una entidad financiera ni cuentan con ninguna de las garantías que tales depósitos puedan gozar de acuerdo con la legislación y reglamentación aplicables en materia de depósitos en entidades financieras.")
            .font(.jakarta(11.5, .medio, relativo: .caption2))
            .foregroundStyle(Color.sec)
            .lineSpacing(1.5)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct BarraProgreso: View {
    let valor: Double
    var alto: CGFloat = 6
    var color: Color = .verde
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.hueso)
                Capsule().fill(color).frame(width: max(alto, g.size.width * min(1, max(0, valor))))
            }
        }
        .frame(height: alto)
        .animation(.spring(response: 0.5, dampingFraction: 0.85), value: valor)
    }
}

/// Puntos de página (bienvenida).
struct Puntos: View {
    let total: Int
    let actual: Int
    var body: some View {
        HStack(spacing: 6) {
            ForEach(0..<total, id: \.self) { i in
                Capsule().fill(i == actual ? Color.tinta : Color.interruptorApagado)
                    .frame(width: i == actual ? 22 : 6, height: 6)
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: actual)
        .accessibilityElement()
        .accessibilityLabel("Página \(actual + 1) de \(total)")
    }
}

// MARK: - Estados

/// Vacío con una acción clara.
struct Vacio: View {
    let titulo: String
    let texto: String
    var icono: String? = nil
    var accion: String? = nil
    var alTocar: () -> Void = {}

    var body: some View {
        VStack(spacing: 6) {
            if let i = icono {
                Avatar(icono: i, tamano: 52).padding(.bottom, 8)
            }
            Text(titulo).font(.jakarta(15, .bold)).foregroundStyle(Color.texto).multilineTextAlignment(.center)
            Text(texto).font(.jakarta(13.5)).foregroundStyle(Color.sec).multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            if let a = accion {
                Button(a, action: alTocar).buttonStyle(.zas(.secundario, alto: 46)).frame(maxWidth: 240).padding(.top, 12)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20).padding(.vertical, 18)
    }
}

/// Franja de «sin conexión» arriba del inicio y de actividad.
struct FranjaSinConexion: View {
    var ultima: Date?
    var reintentar: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Icono("nube", tamano: 16, peso: .semibold).foregroundStyle(Color.rojo)
            VStack(alignment: .leading, spacing: 0) {
                Text("Sin conexión").font(.jakarta(14, .bold)).foregroundStyle(Color.texto)
                Text(ultima.map { "Te mostramos lo de las " + Fecha.hora($0) + "." } ?? "Te mostramos lo último que cargamos.")
                    .font(.jakarta(12.5)).foregroundStyle(Color.sec)
            }
            Spacer(minLength: 6)
            MiniBoton(titulo: "Reintentar", secundario: true, accion: reintentar)
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.rojoSuave))
        .accessibilityElement(children: .combine)
    }
}

/// Botones lado a lado; si no entran (iPhone chico o letra grande), uno abajo del otro. Así nunca se parten palabras.
struct FilaOPila<C: View>: View {
    var espacio: CGFloat = 10
    @ViewBuilder var contenido: () -> C
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: espacio) { contenido() }
            VStack(spacing: espacio) { contenido() }
        }
    }
}
