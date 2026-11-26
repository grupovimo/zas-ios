import SwiftUI

/// El recorrido corto de la primera vez: tres cosas y a usarla.
struct TourPantalla: View {
    @Environment(Estado.self) private var estado
    @State private var pagina = 0

    private let paginas: [(icono: String, titulo: String, texto: String)] = [
        ("scan", "Pagá con el botón amarillo.", "Abre la cámara y sirve con cualquier QR, de cualquier billetera."),
        ("transfer", "Mandá plata con un alias.", "Sin costo y llega al instante, a cualquier banco o billetera."),
        ("tag", "Mirá «Para hacer» en el inicio.", "Ahí te avisamos lo que vence y los descuentos de tu barrio."),
    ]

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button("Saltar") { estado.cerrarModales() }
                    .font(.jakarta(15, .bold)).foregroundStyle(Color.texto)
                    .padding(.horizontal, 20).padding(.top, 14)
            }
            TabView(selection: $pagina) {
                ForEach(paginas.indices, id: \.self) { i in
                    VStack(spacing: 0) {
                        Spacer()
                        ZStack {
                            Circle().fill(i == 0 ? Color.amarillo : Color.hueso)
                            Icono(paginas[i].icono, tamano: 44, peso: .semibold).foregroundStyle(i == 0 ? Color.noche : Color.texto)
                        }
                        .frame(width: 120, height: 120)
                        .padding(.bottom, 36)
                        Titulo(paginas[i].titulo, tamano: 30, centrado: true)
                        Text(paginas[i].texto).parrafo(16).multilineTextAlignment(.center).padding(.top, 12)
                        Spacer()
                        Spacer()
                    }
                    .padding(.horizontal, 32)
                    .tag(i)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            Puntos(total: paginas.count, actual: pagina).padding(.bottom, 20)
            PieBotones(fondo: .blanca) {
                Button(pagina == paginas.count - 1 ? "Empezar" : "Seguir") {
                    if pagina == paginas.count - 1 { estado.cerrarModales() } else {
                        Haptico.tocar()
                        withAnimation { pagina += 1 }
                    }
                }
                .buttonStyle(.principal)
            }
        }
        .background(Color.blanca.ignoresSafeArea())
    }
}
