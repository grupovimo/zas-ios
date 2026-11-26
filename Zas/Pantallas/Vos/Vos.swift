import SwiftUI

/// Vos (pantalla 15): tus datos para que te transfieran, la seguridad y hablar con una persona.
struct VosPantalla: View {
    @Environment(Estado.self) private var estado
    @AppStorage("fase") private var fase = Fase.lista.rawValue
    @State private var preguntarSalir = false

    var body: some View {
        @Bindable var e = estado
        VStack(spacing: 0) {
            TituloPestana(titulo: "Vos") {
                BotonIcono("salir", "Cerrar sesión") { preguntarSalir = true }
            }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    yo
                    datos
                    EncabezadoSeccion(titulo: "Seguridad")
                    VStack(spacing: 0) {
                        FilaAjuste(icono: "cara", titulo: "Entrar con tu cara", detalle: estado.faceIDActivo ? "Face ID activado" : "Te pedimos la clave") {
                            Interruptor(activo: $e.faceIDActivo, etiqueta: "Entrar con tu cara")
                        }
                        Separador()
                        FilaAjuste(icono: "campana", titulo: "Aviso de cada movimiento",
                                   detalle: estado.panel.avisoDeMovimientos ? "Al instante, en el celular" : "Apagado") {
                            Interruptor(activo: Binding(get: { estado.panel.avisoDeMovimientos },
                                                        set: { v in Task { await estado.guardarAjustes(avisos: v) } }),
                                        etiqueta: "Aviso de cada movimiento")
                        }
                        Separador()
                        Button { estado.ir(.limiteTransferencia) } label: {
                            FilaAjuste(icono: "limite", titulo: "Límite para transferir",
                                       detalle: Formato.plata(estado.panel.limiteTransferencia) + " por día") { Chevron() }
                        }
                        .buttonStyle(.plain)
                        Separador()
                        Button { estado.ir(.dispositivos) } label: {
                            FilaAjuste(icono: "dispositivo", titulo: "Tus dispositivos",
                                       detalle: estado.panel.dispositivos.count == 1 ? "Este iPhone, nada más" : "\(estado.panel.dispositivos.count) dispositivos") {
                                Chevron()
                            }
                        }
                        .buttonStyle(.plain)
                    }
                    .caja()
                    ayuda
                    EncabezadoSeccion(titulo: "Más")
                    VStack(spacing: 0) {
                        fila("doc", "Datos de la cuenta", .datosCuenta)
                        Separador()
                        fila("auto", "Apariencia", .apariencia)
                        Separador()
                        fila("legal", "Legales y privacidad", .legales)
                        Separador()
                        fila("probar", "Probar estados", .probarEstados)
                    }
                    .caja()
                    Text("zas · versión " + (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0") + " · maqueta con datos de muestra")
                        .font(.jakarta(12)).foregroundStyle(Color.ter)
                        .frame(maxWidth: .infinity).padding(.top, 16)
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
        .confirmationDialog("¿Cerrar sesión?", isPresented: $preguntarSalir, titleVisibility: .visible) {
            Button("Cerrar sesión", role: .destructive) {
                withAnimation(.easeInOut(duration: 0.4)) { fase = Fase.bienvenida.rawValue }
            }
        } message: {
            Text("Para volver a entrar te vamos a pedir tu cara o tu clave.")
        }
    }

    private var yo: some View {
        HStack(spacing: 14) {
            Avatar(texto: estado.usuario.iniciales, redondo: true, tamano: 56, estilo: .oscuro)
            VStack(alignment: .leading, spacing: 1) {
                Text(estado.usuario.nombreCompleto).font(.jakarta(19, .bold)).tracking(-0.2).foregroundStyle(Color.texto)
                Text((estado.usuario.validado ? "Cuenta verificada" : "Falta validar tu identidad") + " · desde " + Fecha.mesAnio(estado.usuario.desde))
                    .font(.jakarta(13.5)).foregroundStyle(Color.sec)
            }
        }
        .padding(.top, 6).padding(.bottom, 12)
        .accessibilityElement(children: .combine)
    }

    private var datos: some View {
        VStack(spacing: 0) {
            par("Alias", estado.usuario.alias)
            par("CVU", estado.usuario.cvu)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .caja()
    }

    private func par(_ k: String, _ v: String) -> some View {
        Button { copiar(v, aviso: "Copiaste tu " + (k == "Alias" ? "alias" : "CVU"), estado: estado) } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(k).font(.jakarta(12, .semi)).foregroundStyle(Color.sec)
                    Text(v).font(.jakarta(14.5, .bold)).monospacedDigit().foregroundStyle(Color.texto).lineLimit(1).minimumScaleFactor(0.8)
                }
                Spacer()
                Icono("copiar", tamano: 18).foregroundStyle(Color.texto)
            }
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(k + " " + v)
        .accessibilityHint("Copia al portapapeles")
    }

    /// «Hablá con una persona» (.ayuda): la promesa que más nos importa cumplir.
    private var ayuda: some View {
        Button { estado.abrir(.chat) } label: {
            HStack(spacing: 12) {
                Icono("ayuda", tamano: 18).foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(UIColor(hex: 0x2A2E3A))))
                VStack(alignment: .leading, spacing: 1) {
                    Text("Hablá con una persona").font(.jakarta(15, .bold)).foregroundStyle(.white)
                    Text("Te contesta alguien del equipo").font(.jakarta(13)).foregroundStyle(Color.grisSobreNoche)
                }
                Spacer()
                Icono("der", tamano: 14, peso: .semibold).foregroundStyle(.white)
            }
            .padding(.horizontal, 16).padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.noche))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.linea.opacity(0.5), lineWidth: 1))
        }
        .buttonStyle(Presionable())
        .padding(.top, 12)
    }

    private func fila(_ i: String, _ t: String, _ r: Ruta) -> some View {
        Button { estado.ir(r) } label: {
            FilaAjuste(icono: i, titulo: t) { Chevron() }
        }
        .buttonStyle(.plain)
    }
}
