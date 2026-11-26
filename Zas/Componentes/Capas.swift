import SwiftUI
import CoreImage.CIFilterBuiltins
import UIKit

extension View {
    /// Las capas que van arriba de todo: el aviso flotante y el Face ID simulado.
    /// Va en la raíz y en cada flujo modal (las cubiertas tapan la raíz).
    func capas() -> some View { modifier(CapasZas()) }
}

struct CapasZas: ViewModifier {
    @Environment(Estado.self) private var estado
    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let a = estado.aviso {
                    AvisoFlotante(aviso: a)
                        .padding(.top, 6)
                        .padding(.horizontal, 16)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .onTapGesture { withAnimation { estado.aviso = nil } }
                        .zIndex(100)
                }
            }
            .overlay {
                if let f = estado.faceID {
                    CapaFaceID(paso: f)
                        .transition(.opacity)
                        .zIndex(200)
                }
            }
    }
}

struct AvisoFlotante: View {
    let aviso: Aviso
    var body: some View {
        HStack(spacing: 10) {
            Icono(aviso.tipo == .error ? "alerta" : aviso.tipo == .info ? "ayuda" : "check", tamano: 16, peso: .bold)
                .foregroundStyle(aviso.tipo == .error ? Color.rojo : Color.verde)
            Text(aviso.texto).font(.jakarta(14, .semi)).foregroundStyle(Color.texto).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16).padding(.vertical, 13)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.sup))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.linea, lineWidth: 1))
        .shadow(color: .black.opacity(0.12), radius: 18, y: 8)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isStaticText)
    }
}

/// Face ID simulado: el ícono late, gira el escaneo y aparece el tilde.
struct CapaFaceID: View {
    let paso: FaceIDPaso
    @State private var giro = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.3).ignoresSafeArea()
            VStack(spacing: 14) {
                ZStack {
                    if paso.fase == .escaneando {
                        Image(systemName: "faceid")
                            .font(.system(size: 60, weight: .light))
                            .foregroundStyle(Color.texto)
                            .symbolEffect(.pulse, options: .repeating)
                        Circle()
                            .trim(from: 0, to: 0.22)
                            .stroke(Color.tinta, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .frame(width: 92, height: 92)
                            .rotationEffect(.degrees(giro ? 360 : 0))
                            .animation(.linear(duration: 0.9).repeatForever(autoreverses: false), value: giro)
                    } else {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 60, weight: .regular))
                            .foregroundStyle(Color.verde)
                            .transition(.scale(scale: 0.6).combined(with: .opacity))
                    }
                }
                .frame(width: 100, height: 100)
                Text(paso.fase == .escaneando ? "Face ID" : "Listo")
                    .font(.jakarta(17, .bold)).foregroundStyle(Color.texto)
                Text(paso.motivo).font(.jakarta(13)).foregroundStyle(Color.sec).multilineTextAlignment(.center)
            }
            .padding(.horizontal, 24).padding(.vertical, 24)
            .frame(width: 220)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.sup))
            .shadow(color: .black.opacity(0.2), radius: 30, y: 12)
        }
        .onAppear { giro = true }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(paso.fase == .escaneando ? "Verificando con Face ID" : "Face ID aprobado")
    }
}

// MARK: - QR

/// QR de verdad (escaneable) con la ficha del rayo al centro, sobre blanco.
struct QRZas: View {
    let contenido: String
    var tamano: CGFloat = 196
    var animado = true
    @State private var visible = false

    var body: some View {
        ZStack {
            Rectangle().fill(Color.white)
            if let img = QRZas.imagen(contenido) {
                Image(uiImage: img)
                    .interpolation(.none)
                    .resizable()
                    .scaledToFit()
                    .opacity(visible || !animado ? 1 : 0)
                    .scaleEffect(visible || !animado ? 1 : 0.96)
            }
            Image("ficha")
                .resizable().scaledToFit()
                .frame(width: tamano * 0.2)
                .padding(tamano * 0.02)
                .background(RoundedRectangle(cornerRadius: tamano * 0.06, style: .continuous).fill(Color.white))
        }
        .frame(width: tamano, height: tamano)
        .onAppear { withAnimation(.easeOut(duration: 0.45)) { visible = true } }
        .onChange(of: contenido) { _, _ in
            visible = false
            withAnimation(.easeOut(duration: 0.35)) { visible = true }
        }
        .accessibilityElement()
        .accessibilityLabel("Código QR para cobrar")
    }

    nonisolated(unsafe) private static var cache: [String: UIImage] = [:]

    static func imagen(_ s: String) -> UIImage? {
        if let i = cache[s] { return i }
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(s.utf8)
        f.correctionLevel = "H"
        guard let out = f.outputImage else { return nil }
        let color = CIFilter.falseColor()
        color.inputImage = out
        color.color0 = CIColor(red: 20 / 255, green: 22 / 255, blue: 31 / 255)
        color.color1 = CIColor(red: 1, green: 1, blue: 1)
        guard let teñida = color.outputImage?.transformed(by: CGAffineTransform(scaleX: 12, y: 12)),
              let cg = CIContext().createCGImage(teñida, from: teñida.extent) else { return nil }
        let i = UIImage(cgImage: cg)
        cache[s] = i
        return i
    }
}

// MARK: - Compartir

/// Copia al portapapeles con aviso y háptico.
@MainActor
func copiar(_ texto: String, aviso: String, estado: Estado) {
    UIPasteboard.general.string = texto
    estado.avisar(aviso)
}

/// Dibuja una vista como imagen (para compartir el comprobante o el QR).
@MainActor
func imagen<V: View>(de vista: V, ancho: CGFloat = 390, oscuro: Bool = false) -> UIImage? {
    let r = ImageRenderer(content: vista.frame(width: ancho).environment(\.colorScheme, oscuro ? .dark : .light))
    r.scale = 3
    return r.uiImage
}

/// Imagen transferible para ShareLink.
struct ImagenCompartible: Transferable {
    let imagen: UIImage
    let nombre: String
    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { $0.imagen.pngData() ?? Data() }
            .suggestedFileName { $0.nombre + ".png" }
    }
}

/// PDF de una vista (el comprobante «Guardar PDF»).
@MainActor
func pdf<V: View>(de vista: V, nombre: String, ancho: CGFloat = 390) -> URL? {
    let r = ImageRenderer(content: vista.frame(width: ancho).environment(\.colorScheme, .light))
    let url = FileManager.default.temporaryDirectory.appendingPathComponent(nombre + ".pdf")
    var ok = false
    r.render { tamano, dibujar in
        var caja = CGRect(origin: .zero, size: tamano)
        guard let ctx = CGContext(url as CFURL, mediaBox: &caja, nil) else { return }
        ctx.beginPDFPage(nil)
        dibujar(ctx)
        ctx.endPDFPage()
        ctx.closePDF()
        ok = true
    }
    return ok ? url : nil
}

/// PDF que se arma recién cuando la persona elige dónde mandarlo (no en cada dibujo de la pantalla).
struct PDFCompartible: Transferable {
    let nombre: String
    let hacer: @MainActor @Sendable () -> URL?

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .pdf) { item in
            let url = await item.hacer()
            return SentTransferredFile(url ?? FileManager.default.temporaryDirectory.appendingPathComponent("vacio.pdf"))
        }
        .suggestedFileName { $0.nombre + ".pdf" }
    }
}
