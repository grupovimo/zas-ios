import SwiftUI

/// Al abrir la app: entrar con la cara o con la clave de 6 números.
struct Bloqueo: View {
    @Environment(Estado.self) private var estado
    let alEntrar: () -> Void
    @State private var conClave = false
    @State private var clave = ""
    @State private var error = false

    var body: some View {
        VStack(spacing: 0) {
            Image("logo").resizable().scaledToFit().frame(height: 26).padding(.top, 24).accessibilityLabel("zas")
            Spacer()
            Avatar(texto: estado.usuario.iniciales, redondo: true, tamano: 64, estilo: .oscuro)
            Text("Hola, " + estado.usuario.nombre).font(.jakarta(22, .extra)).tracking(-0.4).foregroundStyle(Color.texto).padding(.top, 14)
            Text(conClave ? "Escribí tu clave de 6 números." : "Entrá con tu cara.").font(.jakarta(15)).foregroundStyle(Color.sec).padding(.top, 4)
            if conClave {
                HStack(spacing: 14) {
                    ForEach(0..<6, id: \.self) { i in
                        Circle().fill(i < clave.count ? Color.tinta : Color.clear)
                            .overlay(Circle().strokeBorder(error ? Color.rojo : Color.tinta, lineWidth: 1.5))
                            .frame(width: 14, height: 14)
                    }
                }
                .padding(.top, 24)
                .modifier(Sacudir(veces: error ? 1 : 0))
                Spacer()
                TecladoClave { tocar($0) }
                    .padding(.horizontal, 30)
            } else {
                Spacer()
            }
            VStack(spacing: 6) {
                if !conClave {
                    Button {
                        Task { await entrarConCara() }
                    } label: {
                        Label { Text("Entrar con tu cara") } icon: { Icono("cara", tamano: 18, peso: .semibold) }
                    }
                    .buttonStyle(.principal)
                }
                Button(conClave ? "Entrar con tu cara" : "Usar mi clave") {
                    withAnimation(.easeInOut(duration: 0.25)) { conClave.toggle(); clave = "" }
                }
                .buttonStyle(.subrayado)
            }
            .padding(.horizontal, 20).padding(.bottom, 10)
        }
        .frame(maxWidth: .infinity)
        .background(Color.fondo.ignoresSafeArea())
        .task {
            if estado.faceIDActivo {
                try? await Task.sleep(for: .milliseconds(450))
                await entrarConCara()
            } else {
                conClave = true
            }
        }
    }

    private func entrarConCara() async {
        if await estado.pedirFaceID("Para entrar a zas") { alEntrar() }
    }

    private func tocar(_ t: String) {
        error = false
        if t == "borrar" {
            if !clave.isEmpty { clave.removeLast() }
            return
        }
        guard clave.count < 6 else { return }
        clave += t
        Haptico.tocar()
        if clave.count == 6 {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(250))
                // Maqueta: cualquier clave de 6 números entra, salvo 000000 (para ver el error).
                if clave == "000000" {
                    Haptico.error()
                    withAnimation(.default) { error = true }
                    clave = ""
                } else {
                    Haptico.exito()
                    alEntrar()
                }
            }
        }
    }
}

private struct TecladoClave: View {
    let tocar: (String) -> Void
    private let filas = [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["", "0", "borrar"]]
    var body: some View {
        VStack(spacing: 4) {
            ForEach(filas, id: \.self) { f in
                HStack(spacing: 0) {
                    ForEach(f, id: \.self) { t in
                        Button { if !t.isEmpty { tocar(t) } } label: {
                            Group {
                                if t == "borrar" { Image(systemName: "delete.left").font(.system(size: 22)) } else { Text(t) }
                            }
                            .font(.jakartaFijo(26, .semi))
                            .foregroundStyle(Color.texto)
                            .frame(maxWidth: .infinity).frame(height: 58)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(Presionable(escala: 0.9))
                        .disabled(t.isEmpty)
                        .accessibilityLabel(t == "borrar" ? "Borrar" : t)
                    }
                }
            }
        }
    }
}

/// Sacude los puntos cuando la clave no es.
struct Sacudir: GeometryEffect {
    var veces: CGFloat
    var animatableData: CGFloat {
        get { veces }
        set { veces = newValue }
    }
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 8 * sin(veces * .pi * 4), y: 0))
    }
}
