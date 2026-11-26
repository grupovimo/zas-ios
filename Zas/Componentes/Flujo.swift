import SwiftUI

/// Botones al pie de un flujo (.pie-btn): 12 arriba, 20 a los lados, sobre el fondo de la pantalla.
struct PieBotones<C: View>: View {
    var fondo: Color = .fondo
    @ViewBuilder var contenido: () -> C
    var body: some View {
        VStack(spacing: 10) { contenido() }
            .padding(.horizontal, 20).padding(.top, 12).padding(.bottom, 10)
            .background(fondo.ignoresSafeArea(edges: .bottom))
    }
}

/// Una línea del ticket: «Compra  $ 8.450,00».
struct LineaTicket: View {
    let k: String
    let v: String
    var verde = false
    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(k).font(.jakarta(14.5)).foregroundStyle(Color.texto)
            Spacer(minLength: 12)
            Text(v).font(.jakarta(14.5, .semi)).monospacedDigit().foregroundStyle(verde ? Color.verde : Color.texto)
                .multilineTextAlignment(.trailing)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }
}

/// El ticket del carrito: líneas, corte punteado y «Hoy pagás» en grande (pantalla 06).
struct Ticket<Lineas: View, Pie: View>: View {
    let titulo: String
    let total: Centavos
    @ViewBuilder var lineas: () -> Lineas
    @ViewBuilder var pie: () -> Pie

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            lineas()
            Corte().padding(.horizontal, -18).padding(.top, 12).padding(.bottom, 14)
            HStack(alignment: .firstTextBaseline) {
                Text(titulo).font(.jakarta(15, .bold)).foregroundStyle(Color.texto)
                Spacer(minLength: 8)
                Text(Formato.plata(total))
                    .font(.jakartaFijo(30, .extra)).tracking(-0.9).monospacedDigit()
                    .foregroundStyle(Color.texto)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .contentTransition(.numericText(value: Double(total)))
            }
            .accessibilityElement(children: .combine)
            pie().padding(.top, 6)
        }
        .padding(.horizontal, 18).padding(.top, 16).padding(.bottom, 18)
        .caja()
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: total)
    }
}

/// Opción de medio de pago (.medio): radio, título, detalle y algo a la derecha.
struct OpcionMedio<Der: View>: View {
    let titulo: String
    let detalle: String
    let elegida: Bool
    var habilitada = true
    let accion: () -> Void
    @ViewBuilder var derecha: () -> Der

    var body: some View {
        Button {
            guard habilitada else { Haptico.aviso(); return }
            Haptico.seleccion()
            accion()
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    Circle().strokeBorder(elegida ? Color.tinta : Color.radioApagado, lineWidth: elegida ? 7 : 2)
                }
                .frame(width: 22, height: 22)
                VStack(alignment: .leading, spacing: 1) {
                    Text(titulo).font(.jakarta(15, .bold)).foregroundStyle(Color.texto)
                    Text(detalle).font(.jakarta(13)).foregroundStyle(Color.sec).monospacedDigit()
                }
                Spacer(minLength: 8)
                derecha()
            }
            .padding(14)
            .caja(radio: 16, seleccionada: elegida)
            .opacity(habilitada ? 1 : 0.5)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(elegida ? .isSelected : [])
        .animation(.easeOut(duration: 0.15), value: elegida)
    }
}

/// Mini tarjeta (.mini-tj) para la opción «Tarjeta virtual».
struct MiniTarjeta: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Color.marfil)
            .overlay(alignment: .bottomTrailing) { Triangulo().fill(Color.amarillo).frame(width: 14, height: 9) }
            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(Color.linea, lineWidth: 1))
            .frame(width: 40, height: 26)
            .accessibilityHidden(true)
    }
}

/// Los dos medios para pagar (tu plata o la tarjeta virtual) con el saldo y el estado de la tarjeta.
struct ElegirMedio: View {
    @Environment(Estado.self) private var estado
    @Binding var medio: Medio

    var body: some View {
        VStack(spacing: 8) {
            OpcionMedio(titulo: Medio.plata.nombre, detalle: "Tenés " + Formato.plata(estado.saldo), elegida: medio == .plata) {
                medio = .plata
            } derecha: { EmptyView() }
            if let t = estado.tarjetaVirtual {
                OpcionMedio(titulo: "Tarjeta virtual", detalle: t.congelada ? "Congelada · la descongelás en Tarjeta" : "Débito •••• " + t.ultimos4,
                            elegida: medio == .tarjetaVirtual, habilitada: !t.congelada) {
                    medio = .tarjetaVirtual
                } derecha: { MiniTarjeta() }
            }
        }
    }
}

// MARK: - Resultados

/// «Zas, pagado.» (pantalla 07): el único momento en que el amarillo crece.
struct ResultadoOK: View {
    let titulo: String
    let centavos: Centavos?
    let linea: String
    var filas: [(String, String, Bool)] = []
    var listo: () -> Void
    var comprobante: (() -> Void)? = nil
    @State private var ver = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    ZStack {
                        Circle().fill(Color.amarillo)
                        CheckDibujado(progreso: ver ? 1 : 0)
                            .stroke(Color.noche, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                            .frame(width: 46, height: 46)
                    }
                    .frame(width: 104, height: 104)
                    .scaleEffect(ver ? 1 : 0.5)
                    .opacity(ver ? 1 : 0)
                    .padding(.bottom, 28)
                    .accessibilityHidden(true)
                    Titulo(titulo, tamano: 40, centrado: true)
                    if let c = centavos {
                        Text(Formato.plata(c))
                            .font(.jakartaFijo(30, .extra)).tracking(-0.9).monospacedDigit()
                            .foregroundStyle(Color.texto)
                            .padding(.top, 22)
                    }
                    Text(linea).font(.jakarta(16)).foregroundStyle(Color.sec).multilineTextAlignment(.center)
                        .padding(.top, centavos == nil ? 14 : 4)
                    if !filas.isEmpty {
                        VStack(spacing: 0) {
                            ForEach(filas.indices, id: \.self) { i in
                                HStack {
                                    Text(filas[i].0).font(.jakarta(14)).foregroundStyle(Color.sec)
                                    Spacer(minLength: 10)
                                    Text(filas[i].1).font(.jakarta(14.5, .bold)).monospacedDigit()
                                        .foregroundStyle(filas[i].2 ? Color.verde : Color.texto)
                                }
                                .padding(.horizontal, 16).padding(.vertical, 13)
                                .accessibilityElement(children: .combine)
                                if i < filas.count - 1 { Separador() }
                            }
                        }
                        .caja()
                        .padding(.top, 34)
                        .opacity(ver ? 1 : 0)
                        .offset(y: ver ? 0 : 12)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 72)
            }
            .scrollBounceBehavior(.basedOnSize)
            PieBotones(fondo: .blanca) {
                Button("Listo", action: listo).buttonStyle(.principal)
                if let c = comprobante {
                    Button(action: c) { Label { Text("Ver comprobante") } icon: { Icono("doc", tamano: 16, peso: .semibold) } }
                        .buttonStyle(.secundario)
                }
            }
        }
        .background(Color.blanca.ignoresSafeArea())
        .onAppear {
            Haptico.exito()
            withAnimation(.spring(response: 0.5, dampingFraction: 0.72).delay(0.05)) { ver = true }
        }
    }
}

/// Tilde que se dibuja.
struct CheckDibujado: Shape {
    var progreso: CGFloat
    var animatableData: CGFloat {
        get { progreso }
        set { progreso = newValue }
    }
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + r.width * 0.1, y: r.minY + r.height * 0.54))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.39, y: r.minY + r.height * 0.82))
        p.addLine(to: CGPoint(x: r.minX + r.width * 0.92, y: r.minY + r.height * 0.22))
        return p.trimmedPath(from: 0, to: progreso)
    }
}

/// «No se pudo hacer el pago.» (pantalla 16): primero qué pasó con la plata, después qué hacer.
struct ResultadoError: View {
    var titulo = "No se pudo hacer el pago."
    let filas: [(String, String)]
    let error: ErrorZas
    var reintentar: () -> Void
    var ayuda: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 0) {
                    Icono("alerta", tamano: 40, peso: .semibold)
                        .foregroundStyle(Color.rojo)
                        .frame(width: 96, height: 96)
                        .background(Circle().fill(Color.rojoSuave))
                        .padding(.bottom, 26)
                    Titulo(titulo, tamano: 30, centrado: true)
                    HStack(spacing: 6) {
                        Icono("check", tamano: 14, peso: .bold)
                        Text("No te descontamos nada").font(.jakarta(14.5, .bold))
                    }
                    .foregroundStyle(Color.verde)
                    .padding(.horizontal, 14).frame(height: 36)
                    .background(Capsule().fill(Color.verdeSuave))
                    .padding(.top, 14)
                    VStack(spacing: 0) {
                        ForEach(filas.indices, id: \.self) { i in
                            HStack(alignment: .firstTextBaseline) {
                                Text(filas[i].0).font(.jakarta(14)).foregroundStyle(Color.sec)
                                Spacer(minLength: 10)
                                Text(filas[i].1).font(.jakarta(14.5, .bold)).monospacedDigit().foregroundStyle(Color.texto)
                                    .multilineTextAlignment(.trailing)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 13)
                            .accessibilityElement(children: .combine)
                            Separador()
                        }
                        HStack(alignment: .firstTextBaseline) {
                            Text("Qué pasó").font(.jakarta(14)).foregroundStyle(Color.sec)
                            Spacer(minLength: 10)
                            Text(error.errorDescription ?? "").font(.jakarta(14.5, .bold)).foregroundStyle(Color.texto)
                                .multilineTextAlignment(.trailing)
                        }
                        .padding(.horizontal, 16).padding(.vertical, 13)
                    }
                    .caja()
                    .padding(.top, 30)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Qué podés hacer").font(.jakarta(13, .bold)).foregroundStyle(Color.sec)
                        Text(error.queHacer).font(.jakarta(14.5)).foregroundStyle(Color.texto).fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 16)
                }
                .padding(.horizontal, 24)
                .padding(.top, 60)
            }
            .scrollBounceBehavior(.basedOnSize)
            PieBotones(fondo: .blanca) {
                Button("Probar de nuevo", action: reintentar).buttonStyle(.principal)
                Button(action: ayuda) { Label { Text("Hablar con una persona") } icon: { Icono("ayuda", tamano: 16, peso: .semibold) } }
                    .buttonStyle(.secundario)
            }
        }
        .background(Color.blanca.ignoresSafeArea())
        .onAppear { Haptico.error() }
    }
}

/// Fila «Para» de un flujo: avatar, nombre y detalle.
struct Destinatario: View {
    let nombre: String
    let detalle: String
    var iniciales: String
    var redondo = true
    var oscuro = false

    var body: some View {
        HStack(spacing: 12) {
            Avatar(texto: iniciales, redondo: redondo, tamano: 48, estilo: oscuro ? .oscuro : .hueso)
            VStack(alignment: .leading, spacing: 1) {
                Text(nombre).font(.jakarta(17, .bold)).foregroundStyle(Color.texto).lineLimit(2)
                Text(detalle).font(.jakarta(13)).foregroundStyle(Color.sec).lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

/// Pantalla «cargando» de un flujo mientras va al servidor.
struct Procesando: View {
    let texto: String
    var body: some View {
        VStack(spacing: 16) {
            ProgressView().controlSize(.large).tint(Color.texto)
            Text(texto).font(.jakarta(15, .semi)).foregroundStyle(Color.sec)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.blanca.ignoresSafeArea())
    }
}
