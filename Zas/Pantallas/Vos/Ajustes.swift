import SwiftUI

/// Límite para transferir por día.
struct LimiteTransferenciaPantalla: View {
    @Environment(Estado.self) private var estado
    private let opciones: [Centavos] = [10_000_000, 50_000_000, 100_000_000, 300_000_000]

    var body: some View {
        VStack(spacing: 0) {
            CabeceraAtras(titulo: "Límite para transferir")
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Lo máximo que podés mandar en un día. Si te roban el celular, es lo más que se puede llevar alguien.")
                        .parrafo().padding(.bottom, 8)
                    ForEach(opciones, id: \.self) { o in
                        OpcionMedio(titulo: Formato.plata(o) + " por día", detalle: detalle(o), elegida: estado.panel.limiteTransferencia == o) {
                            Task {
                                if o > estado.panel.limiteTransferencia {
                                    guard await estado.pedirFaceID("Para subir tu límite") else { return }
                                }
                                await estado.guardarAjustes(limite: o)
                                estado.avisar("Listo, hasta " + Formato.plata(o, centavos: false) + " por día")
                            }
                        } derecha: { EmptyView() }
                    }
                    Text("Para subirlo te pedimos tu cara. Bajarlo es al instante.").font(.jakarta(12.5)).foregroundStyle(Color.sec).padding(.top, 6)
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
    }

    private func detalle(_ o: Centavos) -> String {
        switch o {
        case 10_000_000: return "El más cuidadoso"
        case 50_000_000: return "El que viene de fábrica"
        case 100_000_000: return "Para pagar el alquiler"
        default: return "Para movimientos grandes"
        }
    }
}

struct DispositivosPantalla: View {
    @Environment(Estado.self) private var estado
    var body: some View {
        VStack(spacing: 0) {
            CabeceraAtras(titulo: "Tus dispositivos")
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(spacing: 0) {
                        ForEach(estado.panel.dispositivos) { d in
                            FilaAjuste(icono: "dispositivo", titulo: d.nombre, detalle: d.detalle) {
                                if d.esEste { Etiqueta(texto: "Este", tono: .ok) }
                            }
                        }
                    }
                    .caja()
                    Text("Si ves uno que no es tuyo, escribinos y lo sacamos al toque.").parrafo(13.5).padding(.top, 12)
                    Button { estado.abrir(.chat) } label: {
                        Label { Text("Hablar con una persona") } icon: { Icono("ayuda", tamano: 16, peso: .semibold) }
                    }
                    .buttonStyle(.secundario)
                    .padding(.top, 14)
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
    }
}

struct DatosCuentaPantalla: View {
    @Environment(Estado.self) private var estado
    var body: some View {
        let u = estado.usuario
        VStack(spacing: 0) {
            CabeceraAtras(titulo: "Datos de la cuenta")
            ScrollView {
                VStack(spacing: 0) {
                    dato("Nombre", u.nombreCompleto)
                    Separador()
                    dato("DNI", u.dni)
                    Separador()
                    dato("CUIL", u.cuil)
                    Separador()
                    dato("Alias", u.alias, copiable: true)
                    Separador()
                    dato("CVU", u.cvu, copiable: true)
                    Separador()
                    dato("Celular", "+54 " + u.telefono)
                    Separador()
                    dato("Correo", u.email)
                    Separador()
                    dato("Cuenta provista por", "PSP Socio S.A.")
                }
                .caja()
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
    }

    private func dato(_ k: String, _ v: String, copiable: Bool = false) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text(k).font(.jakarta(12, .semi)).foregroundStyle(Color.sec)
                Text(v).font(.jakarta(14.5, .bold)).monospacedDigit().foregroundStyle(Color.texto).lineLimit(1).minimumScaleFactor(0.8)
            }
            Spacer()
            if copiable {
                Button { copiar(v, aviso: "Copiaste tu " + k.lowercased(), estado: estado) } label: {
                    Icono("copiar", tamano: 17).foregroundStyle(Color.texto).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Copiar " + k)
            }
        }
        .padding(.horizontal, 16).padding(.vertical, copiable ? 2 : 10)
        .accessibilityElement(children: .combine)
    }
}

struct AparienciaPantalla: View {
    @AppStorage("apariencia") private var apariencia = Apariencia.sistema.rawValue
    var body: some View {
        VStack(spacing: 0) {
            CabeceraAtras(titulo: "Apariencia")
            VStack(spacing: 8) {
                ForEach(Apariencia.allCases) { a in
                    OpcionMedio(titulo: a.titulo, detalle: a == .sistema ? "Como esté tu celular" : a == .claro ? "Blanco, como la marca" : "Azul noche, para la noche",
                                elegida: apariencia == a.rawValue) {
                        withAnimation(.easeInOut(duration: 0.3)) { apariencia = a.rawValue }
                    } derecha: { Icono(a.icono, tamano: 18).foregroundStyle(Color.texto) }
                }
            }
            .padding(.horizontal, 20)
            Spacer()
        }
        .background(Color.fondo.ignoresSafeArea())
    }
}

struct LegalesPantalla: View {
    var body: some View {
        VStack(spacing: 0) {
            CabeceraAtras(titulo: "Legales y privacidad")
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    bloque("Quién te da la cuenta", "zas es una marca de Grupo Vimo. Tu cuenta de pago la provee PSP Socio S.A., proveedor de servicios de pago inscripto en el Banco Central (Com. A 8432).")
                    bloque("Tu plata", "Los fondos depositados en cuentas de pago no constituyen depósitos en una entidad financiera ni cuentan con ninguna de las garantías que tales depósitos puedan gozar de acuerdo con la legislación y reglamentación aplicables en materia de depósitos en entidades financieras.")
                    bloque("Tus datos", "Los usamos para abrir y cuidar tu cuenta. Los guardamos en la Argentina y no los vendemos. Podés pedir verlos, corregirlos o borrarlos escribiendo a privacidad@zas.com.ar. La AAIP es el organismo de control de la Ley 25.326.")
                    bloque("Reclamos", "Si algo no salió bien, escribinos desde «Hablá con una persona». Si no te resolvemos, podés ir a Defensa del Consumidor o al Banco Central (usuariosfinancieros.gob.ar).")
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
    }

    private func bloque(_ t: String, _ d: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(t).font(.jakarta(15, .bold)).foregroundStyle(Color.texto)
            Text(d).parrafo(14)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .caja()
    }
}

/// Para probar la maqueta: cuenta nueva, sin conexión, volver a la de muestra.
struct ProbarEstadosPantalla: View {
    @Environment(Estado.self) private var estado
    @AppStorage("fase") private var fase = Fase.lista.rawValue
    @AppStorage("tourVisto") private var tourVisto = true

    var body: some View {
        VStack(spacing: 0) {
            CabeceraAtras(titulo: "Probar estados")
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Esto es una maqueta: no hay plata de verdad. Desde acá ves cómo se comporta la app en cada caso.").parrafo().padding(.bottom, 14)
                    VStack(spacing: 0) {
                        FilaAjuste(icono: "nube", titulo: "Sin conexión", detalle: "Todo lo que va al servidor falla") {
                            Interruptor(activo: Binding(get: { !estado.conectado }, set: { v in Task { await estado.simularSinConexion(v) } }),
                                        etiqueta: "Sin conexión")
                        }
                        Separador()
                        boton("usuario", "Cuenta recién abierta", "Saldo en cero y la guía para empezar") {
                            Task { await estado.reiniciar(cuentaNueva: true); estado.avisar("Ahora sos Matías, con la cuenta nueva") }
                        }
                        Separador()
                        boton("inicio", "Cuenta de muestra", "Valeria, de Villa Urquiza") {
                            Task { await estado.reiniciar(cuentaNueva: false); estado.avisar("Volviste a la cuenta de Valeria") }
                        }
                        Separador()
                        boton("tag", "Ver el recorrido", "Las tres pantallas de la primera vez") { estado.abrir(.tour) }
                        Separador()
                        boton("salir", "Empezar de cero", "Bienvenida, alta con DNI y selfie") {
                            tourVisto = false
                            withAnimation { fase = Fase.bienvenida.rawValue }
                        }
                    }
                    .caja()
                    Text("Pistas: el alias «no.existe» no se encuentra; una clave 000000 no entra; transferir más de lo que tenés da el error de saldo.")
                        .font(.jakarta(12.5)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true).padding(.top, 12)
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
    }

    private func boton(_ i: String, _ t: String, _ d: String, _ f: @escaping () -> Void) -> some View {
        Button { Haptico.tocar(); f() } label: { FilaAjuste(icono: i, titulo: t, detalle: d) { Chevron() } }
            .buttonStyle(.plain)
    }
}

/// «Hablá con una persona»: el chat con alguien del equipo (simulado).
struct ChatPantalla: View {
    @Environment(Estado.self) private var estado
    struct Mensaje: Identifiable, Equatable { let id = UUID(); let mio: Bool; let texto: String; let hora: Date }
    @State private var mensajes: [Mensaje] = []
    @State private var texto = ""
    @State private var escribiendo = false
    @FocusState private var foco: Bool
    private let sugerencias = ["No me llegó una transferencia", "Perdí mi tarjeta", "Quiero subir mi límite"]

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Hablá con una persona", icono: "x", etiqueta: "Cerrar") { estado.cerrarModales() }
            HStack(spacing: 10) {
                Avatar(texto: "LR", redondo: true, tamano: 36, estilo: .oscuro)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Lucía, del equipo de zas").font(.jakarta(14, .bold)).foregroundStyle(Color.texto)
                    HStack(spacing: 5) {
                        Circle().fill(Color.verde).frame(width: 7, height: 7)
                        Text("Contesta en unos minutos").font(.jakarta(12.5)).foregroundStyle(Color.sec)
                    }
                }
                Spacer()
            }
            .padding(.horizontal, 20).padding(.bottom, 10)
            Separador()
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 8) {
                        ForEach(mensajes) { m in burbuja(m).id(m.id) }
                        if escribiendo {
                            HStack {
                                Text("Lucía está escribiendo…").font(.jakarta(13)).foregroundStyle(Color.sec)
                                Spacer()
                            }
                            .id("escribiendo")
                        }
                        if mensajes.count <= 1 {
                            VStack(alignment: .leading, spacing: 8) {
                                ForEach(sugerencias, id: \.self) { s in
                                    Button { mandar(s) } label: {
                                        Text(s).font(.jakarta(14, .semi)).foregroundStyle(Color.texto)
                                            .padding(.horizontal, 14).frame(height: 38)
                                            .background(Capsule().fill(Color.sup))
                                            .overlay(Capsule().strokeBorder(Color.linea, lineWidth: 1))
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .padding(.top, 8)
                        }
                    }
                    .padding(20)
                }
                .onChange(of: mensajes) { _, m in withAnimation { proxy.scrollTo(m.last?.id, anchor: .bottom) } }
            }
            HStack(spacing: 10) {
                TextField("", text: $texto, prompt: Text("Escribí tu mensaje").foregroundStyle(Color.sec), axis: .vertical)
                    .font(.jakarta(15)).foregroundStyle(Color.texto)
                    .lineLimit(1...4)
                    .focused($foco)
                    .padding(.horizontal, 14).padding(.vertical, 12)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.sup))
                    .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(foco ? Color.tinta : Color.linea, lineWidth: foco ? 2 : 1))
                Button { mandar(texto) } label: {
                    Icono("enviar", tamano: 17, peso: .semibold).foregroundStyle(Color.sobreTinta)
                        .frame(width: 48, height: 48)
                        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.tinta))
                }
                .disabled(texto.trimmingCharacters(in: .whitespaces).isEmpty)
                .accessibilityLabel("Mandar")
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
        }
        .background(Color.fondo.ignoresSafeArea())
        .onAppear {
            if mensajes.isEmpty {
                mensajes = [Mensaje(mio: false, texto: "Hola, " + estado.usuario.nombre + ". Soy Lucía, del equipo de zas. Contame qué pasó y lo vemos juntos.", hora: .now)]
            }
        }
    }

    private func burbuja(_ m: Mensaje) -> some View {
        HStack {
            if m.mio { Spacer(minLength: 50) }
            Text(m.texto).font(.jakarta(15)).foregroundStyle(m.mio ? Color.sobreTinta : Color.texto)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(m.mio ? Color.tinta : Color.sup))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(m.mio ? .clear : Color.linea, lineWidth: 1))
                .fixedSize(horizontal: false, vertical: true)
            if !m.mio { Spacer(minLength: 50) }
        }
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    private func mandar(_ t: String) {
        let limpio = t.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !limpio.isEmpty else { return }
        Haptico.tocar()
        withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { mensajes.append(Mensaje(mio: true, texto: limpio, hora: .now)) }
        texto = ""
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(700))
            withAnimation { escribiendo = true }
            try? await Task.sleep(for: .milliseconds(1600))
            withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) {
                escribiendo = false
                mensajes.append(Mensaje(mio: false, texto: respuesta(limpio), hora: .now))
            }
            Haptico.seleccion()
        }
    }

    private func respuesta(_ t: String) -> String {
        let q = t.paraBuscar
        if q.contains("tarjeta") { return "Ya la dejé congelada para que nadie la use. Si querés, te mando otra sin costo: confirmame la dirección." }
        if q.contains("limite") { return "Lo podés subir vos desde Vos › Límite para transferir. Te pide tu cara y queda al instante." }
        if q.contains("transfer") || q.contains("llego") { return "Las transferencias llegan al instante. Pasame el número de operación del comprobante y lo busco." }
        return "Gracias por escribir. Lo estoy mirando y te respondo por acá en unos minutos."
    }
}
