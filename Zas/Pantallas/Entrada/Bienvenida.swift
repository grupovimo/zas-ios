import SwiftUI

/// Bienvenida (pantalla 01): la foto de la verdulería, la hoja blanca con la marca y los dos botones.
/// Son dos páginas: pagar en el barrio y la tarjeta.
struct Bienvenida: View {
    @State var pagina: Int
    let alTerminar: (_ yaTengoCuenta: Bool) -> Void

    init(pagina: Int = 0, alTerminar: @escaping (_ yaTengoCuenta: Bool) -> Void) {
        _pagina = State(initialValue: min(1, max(0, pagina)))
        self.alTerminar = alTerminar
    }

    private let textos: [(String, String)] = [
        ("Pagá, cobrá y mandá plata.", "En cualquier comercio del país, tengas mucho o poco."),
        ("Tu tarjeta, sin costo.", "Para comprar en cualquier lado, también online. La pausás con un toque."),
    ]

    var body: some View {
        GeometryReader { g in
            let altoFoto = g.size.height * 0.56 + g.safeAreaInsets.top
            ZStack(alignment: .top) {
                Color.blanca.ignoresSafeArea()
                TabView(selection: $pagina) {
                    FotoVerduleria().tag(0)
                    FotoTarjeta().tag(1)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .frame(height: altoFoto)
                .ignoresSafeArea(edges: .top)
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    hoja
                        .frame(height: g.size.height - altoFoto + g.safeAreaInsets.top + 34)
                }
                .overlay(alignment: .topTrailing) {
                    Triangulo().fill(Color.amarillo)
                        .frame(width: 104, height: 74)
                        .offset(y: altoFoto - g.safeAreaInsets.top - 74 - 24)
                        .allowsHitTesting(false)
                }
            }
        }
        .onChange(of: pagina) { _, _ in Haptico.seleccion() }
    }

    private var hoja: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image("logo").resizable().scaledToFit().frame(height: 28).accessibilityLabel("zas")
            Titulo(textos[pagina].0, tamano: 30)
                .padding(.top, 20)
                .id("t\(pagina)")
                .transition(.opacity)
            Text(textos[pagina].1)
                .parrafo(16)
                .padding(.top, 10)
                .id("s\(pagina)")
                .transition(.opacity)
            Puntos(total: 2, actual: pagina).padding(.top, 18)
            Spacer(minLength: 16)
            VStack(spacing: 10) {
                Button("Crear mi cuenta") { Haptico.tocar(); alTerminar(false) }.buttonStyle(.principal)
                Button("Ya tengo cuenta") { Haptico.tocar(); alTerminar(true) }.buttonStyle(.secundario)
            }
            .padding(.bottom, 8)
        }
        .animation(.easeOut(duration: 0.25), value: pagina)
        .padding(.horizontal, 24).padding(.top, 28)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 28, topTrailingRadius: 28, style: .continuous)
                .fill(Color.blanca)
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

/// La foto del comercio con el velo arriba para que se lea la hora.
private struct FotoVerduleria: View {
    var body: some View {
        GeometryReader { g in
            Image("verduleria")
                .resizable()
                .scaledToFill()
                .frame(width: g.size.width, height: g.size.height)
                .clipped()
                .overlay(alignment: .top) {
                    LinearGradient(colors: [Color.noche.opacity(0.55), .clear], startPoint: .top, endPoint: .bottom).frame(height: 120)
                }
        }
        .accessibilityLabel("Una vecina paga con el celular en una verdulería")
    }
}

/// La segunda página: la tarjeta física sobre azul noche.
private struct FotoTarjeta: View {
    var body: some View {
        ZStack {
            Color.noche
            VistaTarjeta(tarjeta: DatosDeMuestra.tarjetas()[1], ancho: 270)
                .rotationEffect(.degrees(-8))
                .shadow(color: .black.opacity(0.5), radius: 30, y: 18)
                .offset(y: 10)
        }
        .accessibilityLabel("La tarjeta física de zas")
    }
}
