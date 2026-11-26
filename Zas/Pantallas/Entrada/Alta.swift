import SwiftUI

/// El alta en cuatro pasos (pantallas 02 y 03): qué tener a mano, DNI de frente y dorso, selfie y celular.
/// Después valida con RENAPER (simulado) y la cuenta queda lista.
struct Alta: View {
    @State var paso: Int
    let alVolver: () -> Void
    let alTerminar: () -> Void

    init(paso: Int = 0, alVolver: @escaping () -> Void, alTerminar: @escaping () -> Void) {
        _paso = State(initialValue: min(5, max(0, paso)))
        self.alVolver = alVolver
        self.alTerminar = alTerminar
    }

    var body: some View {
        VStack(spacing: 0) {
            if paso <= 3 {
                Cabecera(titulo: "", accion: atras) {
                    Etiqueta(texto: "Paso \(paso + 1) de 4")
                }
                if paso > 0 {
                    BarraProgreso(valor: Double(paso + 1) / 4, alto: 4, color: .tinta)
                        .padding(.horizontal, 20).padding(.bottom, 18)
                }
            }
            Group {
                switch paso {
                case 0: AltaIntro { avanzar() }
                case 1: AltaDNI { avanzar() }
                case 2: AltaSelfie { avanzar() }
                case 3: AltaCelular { avanzar() }
                case 4: AltaValidando { avanzar() }
                default: AltaLista(alTerminar: alTerminar)
                }
            }
            .id(paso)
            .transition(.asymmetric(insertion: .move(edge: .trailing).combined(with: .opacity), removal: .opacity))
        }
        .background(Color.blanca.ignoresSafeArea())
    }

    private func avanzar() {
        Haptico.tocar()
        withAnimation(.easeInOut(duration: 0.3)) { paso += 1 }
    }

    private func atras() {
        if paso == 0 { alVolver() } else { withAnimation(.easeInOut(duration: 0.3)) { paso -= 1 } }
    }
}

// MARK: - 1 · Qué tener a mano

private struct AltaIntro: View {
    let seguir: () -> Void
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    IlustracionAlta().padding(.top, 4).padding(.bottom, 26)
                    Titulo("Tu cuenta, en 3 minutos.")
                    Text("Tené a mano estas tres cosas.").parrafo(16).padding(.top, 8).padding(.bottom, 10)
                    item("dni", "Tu DNI", "El físico, de frente y de dorso")
                    Separador()
                    item("selfie", "Una selfie", "Con buena luz y sin anteojos")
                    Separador()
                    item("celular", "Tu número de celular", "Te mandamos un código por SMS")
                    LeyendaFondos().padding(.top, 14)
                }
                .padding(.horizontal, 24)
            }
            .scrollBounceBehavior(.basedOnSize)
            PieBotones(fondo: .blanca) { Button("Empezar", action: seguir).buttonStyle(.principal) }
        }
    }

    private func item(_ i: String, _ t: String, _ d: String) -> some View {
        HStack(spacing: 14) {
            Avatar(icono: i, tamano: 44)
            VStack(alignment: .leading, spacing: 1) {
                Text(t).font(.jakarta(16, .bold)).foregroundStyle(Color.texto)
                Text(d).font(.jakarta(14)).foregroundStyle(Color.sec)
            }
        }
        .padding(.vertical, 14)
        .accessibilityElement(children: .combine)
    }
}

/// El DNI torcido y el teléfono con el óvalo amarillo (pantalla 02).
private struct IlustracionAlta: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.hueso)
            DNIDibujo()
                .frame(width: 200, height: 128)
                .rotationEffect(.degrees(-6))
                .shadow(color: Color.noche.opacity(0.25), radius: 15, y: 12)
                .offset(x: -50, y: -6)
            RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.noche)
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(UIColor(hex: 0x2A2E3A)))
                        .overlay(Ellipse().strokeBorder(Color.amarillo, lineWidth: 2.5).frame(width: 58, height: 74))
                        .padding(7)
                )
                .frame(width: 118, height: 196)
                .rotationEffect(.degrees(5))
                .shadow(color: Color.noche.opacity(0.35), radius: 15, y: 12)
                .offset(x: 82, y: 2)
        }
        .frame(height: 250)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityHidden(true)
    }
}

/// Un DNI dibujado (foto, renglones y «DOCUMENTO»).
struct DNIDibujo: View {
    var dorso = false
    var body: some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white)
                .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color(UIColor(hex: 0xE9E5DA)), lineWidth: 1))
            if dorso {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(0..<3, id: \.self) { _ in
                        Capsule().fill(Color(UIColor(hex: 0xE2DED3))).frame(height: 7)
                    }
                    Text("IDARG<<33418902<<<<<<<<<<").font(.system(size: 9, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Color(UIColor(hex: 0x8A8E99))).lineLimit(1).padding(.top, 6)
                }
                .padding(16)
                .frame(maxHeight: .infinity, alignment: .top)
            } else {
                HStack(alignment: .top, spacing: 12) {
                    RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color(UIColor(hex: 0xE2DED3)))
                        .overlay(alignment: .bottom) {
                            UnevenRoundedRectangle(topLeadingRadius: 17, topTrailingRadius: 17).fill(Color(UIColor(hex: 0xC9C4B8)))
                                .frame(width: 34, height: 40)
                        }
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .frame(width: 52, height: 64)
                    VStack(alignment: .leading, spacing: 8) {
                        Capsule().fill(Color(UIColor(hex: 0xE2DED3))).frame(height: 7)
                        Capsule().fill(Color(UIColor(hex: 0xE2DED3))).frame(width: 70, height: 7)
                        Capsule().fill(Color(UIColor(hex: 0xE2DED3))).frame(width: 85, height: 7)
                    }
                    .padding(.top, 4)
                }
                .padding(16)
                .frame(maxHeight: .infinity, alignment: .top)
                Text("DOCUMENTO").font(.jakartaFijo(11, .bold)).tracking(1.3).foregroundStyle(Color(UIColor(hex: 0x5D616D)))
                    .padding(.leading, 16).padding(.bottom, 12)
            }
        }
    }
}

// MARK: - 2 · DNI

private struct AltaDNI: View {
    let seguir: () -> Void
    @State private var frente = false
    @State private var dorso = false
    @State private var flash = false
    @State private var sacando = false

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Titulo(frente ? "Ahora, el dorso." : "Una foto de tu DNI.")
                Text(frente ? "Dalo vuelta y encuadralo igual." : "De frente, sobre una mesa y con buena luz.")
                    .parrafo().padding(.top, 6)
                HStack(spacing: 10) {
                    HechoDNI(titulo: "DNI de frente", listo: frente, dorso: false)
                    HechoDNI(titulo: "DNI de dorso", listo: dorso, dorso: true)
                }
                .padding(.vertical, 16)
                ZStack {
                    CamaraSimulada()
                    DNIDibujo(dorso: frente)
                        .frame(width: 230, height: 146)
                        .opacity(0.9)
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .strokeBorder(Color.blancoCalido.opacity(0.85), style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
                        .frame(width: 262, height: 176)
                    Color.white.opacity(flash ? 0.9 : 0).allowsHitTesting(false)
                    VStack {
                        Spacer()
                        Text(frente ? "Encuadrá el dorso" : "Encuadrá el frente").font(.jakarta(16, .bold)).foregroundStyle(Color.blancoCalido)
                            .padding(.bottom, 22)
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .frame(maxHeight: .infinity)
            }
            .padding(.horizontal, 20)
            PieBotones(fondo: .blanca) {
                Button(dorso ? "Seguir" : frente ? "Sacar la foto del dorso" : "Sacar la foto del frente") {
                    if dorso { seguir() } else { sacar() }
                }
                .buttonStyle(.principal)
                .disabled(sacando)
            }
        }
    }

    private func sacar() {
        sacando = true
        Haptico.firme()
        withAnimation(.easeOut(duration: 0.08)) { flash = true }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(140))
            withAnimation(.easeIn(duration: 0.3)) { flash = false }
            try? await Task.sleep(for: .milliseconds(400))
            Haptico.exito()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                if frente { dorso = true } else { frente = true }
            }
            sacando = false
        }
    }
}

/// «DNI de frente · Listo» (pantalla 03).
private struct HechoDNI: View {
    let titulo: String
    let listo: Bool
    let dorso: Bool
    var body: some View {
        HStack(spacing: 10) {
            MiniDNI(dorso: dorso).frame(width: 46, height: 32)
            VStack(alignment: .leading, spacing: 1) {
                Text(titulo).font(.jakarta(13.5, .bold)).foregroundStyle(Color.texto).lineLimit(1).minimumScaleFactor(0.85)
                HStack(spacing: 3) {
                    if listo { Icono("check", tamano: 11, peso: .heavy) }
                    Text(listo ? "Listo" : "Falta").font(.jakarta(12, .bold))
                }
                .foregroundStyle(listo ? Color.verde : Color.sec)
            }
            Spacer(minLength: 0)
        }
        .padding(10)
        .caja(radio: 14)
        .accessibilityElement(children: .combine)
    }
}

private struct MiniDNI: View {
    var dorso = false
    var body: some View {
        RoundedRectangle(cornerRadius: 5, style: .continuous)
            .fill(LinearGradient(colors: [Color(UIColor(hex: 0xDCE3EA)), Color(UIColor(hex: 0xC7D0DA))], startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(alignment: .topLeading) {
                if dorso {
                    Capsule().fill(Color(UIColor(hex: 0xAEB8C4))).frame(width: 36, height: 6).padding(.leading, 5).padding(.top, 18)
                } else {
                    HStack(alignment: .top, spacing: 4) {
                        RoundedRectangle(cornerRadius: 2).fill(Color(UIColor(hex: 0xAEB8C4))).frame(width: 11, height: 15)
                        VStack(alignment: .leading, spacing: 3) {
                            ForEach(0..<3, id: \.self) { _ in Capsule().fill(Color(UIColor(hex: 0xAEB8C4))).frame(width: 20, height: 3) }
                        }
                        .padding(.top, 2)
                    }
                    .padding(.leading, 5).padding(.top, 6)
                }
            }
    }
}

/// El visor de la cámara (sin cámara de verdad: es una maqueta).
struct CamaraSimulada: View {
    var body: some View {
        RadialGradient(colors: [Color(UIColor(hex: 0x3A3F4C)), Color(UIColor(hex: 0x191C25))], center: UnitPoint(x: 0.5, y: 0.35),
                       startRadius: 0, endRadius: 320)
    }
}

// MARK: - 3 · Selfie

private struct AltaSelfie: View {
    let seguir: () -> Void
    @State private var escaneando = false
    @State private var listo = false
    @State private var progreso: CGFloat = 0

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 0) {
                Titulo(listo ? "Listo, sos vos." : "Ahora, una selfie.")
                Text("La comparamos con la foto de tu DNI.").parrafo().padding(.top, 6)
                HStack(spacing: 10) {
                    HechoDNI(titulo: "DNI de frente", listo: true, dorso: false)
                    HechoDNI(titulo: "DNI de dorso", listo: true, dorso: true)
                }
                .padding(.vertical, 16)
                ZStack {
                    CamaraSimulada()
                    Ovalo(escaneando: escaneando, listo: listo, progreso: progreso)
                        .offset(y: -26)
                    VStack(spacing: 4) {
                        Spacer()
                        Text(listo ? "Coincide con tu DNI" : "Sin anteojos ni gorra").font(.jakarta(13)).foregroundStyle(Color.grisSobreNoche)
                        Text(listo ? "Todo bien" : escaneando ? "Quedate quieto un segundo" : "Poné tu cara dentro del óvalo")
                            .font(.jakarta(16, .bold)).foregroundStyle(Color.blancoCalido)
                    }
                    .padding(.bottom, 22)
                }
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .frame(maxHeight: .infinity)
                Text("Validamos tu identidad con RENAPER. Tus datos los cuidan zas y PSP Socio S.A., que provee tu cuenta.")
                    .font(.jakarta(11.5)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 12)
            }
            .padding(.horizontal, 20)
            PieBotones(fondo: .blanca) {
                Button(listo ? "Seguir" : "Sacar la selfie") { if listo { seguir() } else { escanear() } }
                    .buttonStyle(.principal)
                    .disabled(escaneando)
            }
        }
    }

    private func escanear() {
        escaneando = true
        Haptico.tocar()
        withAnimation(.easeInOut(duration: 1.6)) { progreso = 1 }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(1700))
            Haptico.exito()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { listo = true; escaneando = false }
        }
    }
}

/// El óvalo de la selfie: punteado, se completa mientras escanea y queda verde.
private struct Ovalo: View {
    let escaneando: Bool
    let listo: Bool
    let progreso: CGFloat

    var body: some View {
        ZStack {
            Ellipse().fill(Color(UIColor(hex: 0x2E323D)))
            // La silueta: cabeza y hombros.
            VStack(spacing: 0) {
                UnevenRoundedRectangle(topLeadingRadius: 48, bottomLeadingRadius: 44, bottomTrailingRadius: 44, topTrailingRadius: 48)
                    .fill(LinearGradient(colors: [Color(UIColor(hex: 0x5A5F6B)), Color(UIColor(hex: 0x4A4F5B))], startPoint: .top, endPoint: .bottom))
                    .frame(width: 96, height: 118)
                    .padding(.top, 58)
                Ellipse().fill(Color(UIColor(hex: 0x4A4F5B))).frame(width: 200, height: 110).offset(y: 8)
            }
            .frame(width: 206, height: 268, alignment: .top)
            .clipShape(Ellipse())
            Ellipse()
                .strokeBorder(Color.blancoCalido.opacity(0.85), style: StrokeStyle(lineWidth: 3, dash: [9, 7]))
                .opacity(listo ? 0 : 1)
            Ellipse()
                .trim(from: 0, to: progreso)
                .stroke(listo ? Color.verde : Color.amarillo, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .frame(width: 206, height: 268)
        .accessibilityHidden(true)
    }
}

// MARK: - 4 · Celular

private struct AltaCelular: View {
    let seguir: () -> Void
    @State private var numero = ""
    @State private var codigo = ""
    @State private var enviado = false
    @State private var enviando = false
    @FocusState private var foco: Bool

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Titulo(enviado ? "Escribí el código." : "Tu número de celular.")
                    Text(enviado ? "Te lo mandamos por SMS al " + numero + "." : "Con característica, sin el 0 ni el 15.")
                        .parrafo().padding(.top, 6).padding(.bottom, 18)
                    if enviado {
                        CodigoSMS(codigo: codigo)
                        Text("Lo completamos solo cuando llega.").font(.jakarta(13)).foregroundStyle(Color.sec).padding(.top, 10)
                    } else {
                        HStack(spacing: 10) {
                            Text("+54").font(.jakarta(15, .bold)).foregroundStyle(Color.texto)
                                .frame(width: 64, height: 54).caja(radio: 14)
                            Campo(placeholder: "11 5873 2214", texto: $numero, teclado: .phonePad, foco: $foco)
                        }
                    }
                }
                .padding(.horizontal, 20)
            }
            .scrollBounceBehavior(.basedOnSize)
            PieBotones(fondo: .blanca) {
                if enviado {
                    Button("Validar", action: seguir).buttonStyle(.principal).disabled(codigo.count < 6)
                } else {
                    Button(enviando ? "Enviando…" : "Mandarme el código", action: enviar)
                        .buttonStyle(.principal)
                        .disabled(Formato.digitos(numero).count < 10 || enviando)
                }
            }
        }
        .onAppear { foco = true }
    }

    private func enviar() {
        enviando = true
        foco = false
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(700))
            withAnimation { enviado = true; enviando = false }
            // El código llega «por SMS» y se completa solo.
            for d in "482913" {
                try? await Task.sleep(for: .milliseconds(160))
                codigo.append(d)
                Haptico.seleccion()
            }
        }
    }
}

private struct CodigoSMS: View {
    let codigo: String
    var body: some View {
        HStack(spacing: 8) {
            ForEach(0..<6, id: \.self) { i in
                let c = i < codigo.count ? String(Array(codigo)[i]) : ""
                Text(c)
                    .font(.jakartaFijo(24, .extra)).monospacedDigit()
                    .foregroundStyle(Color.texto)
                    .frame(maxWidth: .infinity).frame(height: 58)
                    .caja(radio: 14, seleccionada: i == codigo.count)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Código " + codigo)
    }
}

// MARK: - Validando y lista

private struct AltaValidando: View {
    let seguir: () -> Void
    @State private var hechos = 0
    private let pasos = ["Tu DNI", "Tu selfie", "Tus datos en RENAPER"]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer()
            Titulo("Estamos validando tu identidad.")
            Text("Tarda unos segundos.").parrafo().padding(.top, 8).padding(.bottom, 24)
            VStack(spacing: 0) {
                ForEach(pasos.indices, id: \.self) { i in
                    HStack(spacing: 12) {
                        ZStack {
                            if i < hechos {
                                Circle().fill(Color.verde)
                                Icono("check", tamano: 12, peso: .heavy).foregroundStyle(.white)
                            } else if i == hechos {
                                ProgressView().controlSize(.small).tint(Color.texto)
                            } else {
                                Circle().strokeBorder(Color.radioApagado, lineWidth: 2)
                            }
                        }
                        .frame(width: 26, height: 26)
                        Text(pasos[i]).font(.jakarta(15, .bold)).foregroundStyle(i <= hechos ? Color.texto : Color.sec)
                        Spacer()
                    }
                    .padding(.horizontal, 16).padding(.vertical, 14)
                    if i < pasos.count - 1 { Separador() }
                }
            }
            .caja()
            Spacer()
            Spacer()
        }
        .padding(.horizontal, 24)
        .task {
            for i in 1...3 {
                try? await Task.sleep(for: .milliseconds(750))
                Haptico.seleccion()
                withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { hechos = i }
            }
            try? await Task.sleep(for: .milliseconds(450))
            seguir()
        }
    }
}

private struct AltaLista: View {
    let alTerminar: () -> Void
    var body: some View {
        ResultadoOK(titulo: "Zas, tu cuenta está lista.", centavos: nil, linea: "Tu alias es matias.rio.lapiz",
                    filas: [("Validada con", "RENAPER", false), ("Tu cuenta la provee", "PSP Socio S.A.", false)],
                    listo: alTerminar)
    }
}
