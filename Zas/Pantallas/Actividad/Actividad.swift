import SwiftUI

/// Actividad (pantalla 10): filtros, lo que entró y salió en el mes, la búsqueda y los movimientos por día.
struct ActividadPantalla: View {
    @Environment(Estado.self) private var estado
    enum Filtro: String, CaseIterable { case todo = "Todo", entro = "Entró", salio = "Salió", tarjeta = "Tarjeta" }
    @State private var filtro: Filtro = .todo
    @State private var buscando = false
    @State private var texto = ""
    @FocusState private var foco: Bool

    private var lista: [Movimiento] {
        var l = estado.panel.movimientos
        switch filtro {
        case .todo: break
        case .entro: l = l.filter { $0.centavos > 0 }
        case .salio: l = l.filter { $0.centavos < 0 }
        case .tarjeta: l = l.filter { $0.medio != .plata }
        }
        let q = texto.trimmingCharacters(in: .whitespaces).paraBuscar
        if !q.isEmpty {
            l = l.filter { m in
                m.titulo.paraBuscar.contains(q) || m.detalle.paraBuscar.contains(q) || (m.motivo?.paraBuscar.contains(q) ?? false)
                    || Formato.miles(abs(m.centavos) / 100).contains(q)
            }
        }
        return l
    }

    var body: some View {
        VStack(spacing: 0) {
            TituloPestana(titulo: "Actividad") {
                BotonIcono(buscando ? "x" : "buscar", buscando ? "Cerrar la búsqueda" : "Buscar") {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        buscando.toggle()
                        if !buscando { texto = "" }
                    }
                    foco = buscando
                }
                if !estado.panel.movimientos.isEmpty {
                    ShareLink(item: resumenPDF, preview: SharePreview("Resumen de " + Fecha.mes(.now))) {
                        Icono("bajar", tamano: 18, peso: .semibold).foregroundStyle(Color.texto)
                            .frame(width: 40, height: 40)
                            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.sup)
                                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Color.linea, lineWidth: 1)))
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel("Bajar el resumen del mes")
                }
            }
            if buscando {
                Campo(placeholder: "Buscá por nombre, motivo o monto", texto: $texto, icono: "buscar", foco: $foco)
                    .padding(.horizontal, 20).padding(.bottom, 10)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: []) {
                    if !estado.conectado {
                        FranjaSinConexion(ultima: estado.ultimaCarga) { Task { await estado.simularSinConexion(false); await estado.cargar() } }
                            .padding(.bottom, 10)
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(Filtro.allCases, id: \.self) { f in
                                Chip(titulo: f.rawValue, activo: filtro == f) { withAnimation(.easeInOut(duration: 0.2)) { filtro = f } }
                            }
                        }
                    }
                    if !estado.cuentaNueva { resumenMes }
                    contenido
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.immediately)
            .refreshable { await estado.cargar() }
        }
        .background(Color.fondo.ignoresSafeArea())
    }

    private var resumenMes: some View {
        HStack(spacing: 0) {
            celda("Entró en " + Fecha.mes(.now), Formato.plata(estado.entroEnElMes, centavos: false), verde: true)
            Rectangle().fill(Color.linea).frame(width: 1)
            celda("Salió en " + Fecha.mes(.now), Formato.plata(estado.salioEnElMes, centavos: false), verde: false)
        }
        .fixedSize(horizontal: false, vertical: true)
        .caja()
        .padding(.top, 14).padding(.bottom, 4)
    }

    private func celda(_ k: String, _ v: String, verde: Bool) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(k).font(.jakarta(12.5, .semi)).foregroundStyle(Color.sec).lineLimit(1).minimumScaleFactor(0.85)
            Text(v).font(.jakarta(18, .bold)).tracking(-0.2).monospacedDigit().foregroundStyle(verde ? Color.verde : Color.texto)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14).padding(.vertical, 12)
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder private var contenido: some View {
        if estado.panel.movimientos.isEmpty {
            Vacio(titulo: "Todavía no hay movimientos", texto: "Cuando pagues o te manden plata, aparece acá.", icono: "lista",
                  accion: "Ingresar plata") { estado.abrir(.ingresar) }
                .padding(.top, 40)
        } else if lista.isEmpty {
            Vacio(titulo: texto.isEmpty ? "Nada por acá" : "No encontramos «" + texto + "»",
                  texto: texto.isEmpty ? "No hay movimientos con este filtro." : "Probá con otro nombre o con el monto sin puntos.", icono: "buscar")
                .padding(.top, 30)
        } else {
            ForEach(estado.porDia(lista), id: \.dia) { grupo in
                Text(Fecha.encabezado(grupo.dia)).font(.jakarta(13, .bold)).foregroundStyle(Color.sec)
                    .padding(.horizontal, 2).padding(.top, 16).padding(.bottom, 2)
                    .accessibilityAddTraits(.isHeader)
                ForEach(grupo.movimientos) { m in
                    Button { estado.abrir(.comprobante(m.id)) } label: { FilaMovimiento(m: m) }
                        .buttonStyle(.plain)
                    if m.id != grupo.movimientos.last?.id { Separador() }
                }
            }
        }
    }

    /// El resumen del mes en PDF (el botón de bajar).
    private var resumenPDF: PDFCompartible {
        let e = estado
        return PDFCompartible(nombre: "zas-resumen-" + Fecha.mes(.now)) { pdf(de: ResumenMes(estado: e), nombre: "zas-resumen-" + Fecha.mes(.now)) }
    }
}

/// Resumen del mes para bajar (claro, como papel).
private struct ResumenMes: View {
    let estado: Estado
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image("logo-claro").resizable().scaledToFit().frame(height: 22)
            Text("Resumen de " + Fecha.mesAnio(.now)).font(.jakarta(20, .extra)).padding(.top, 16)
            Text(estado.usuario.nombreCompleto + " · CVU " + estado.usuario.cvu).font(.jakarta(11)).foregroundStyle(Color(UIColor(hex: 0x5D616D)))
            ForEach(estado.panel.movimientos.filter { Fecha.mismoMes($0.fecha, .now) }) { m in
                HStack {
                    Text(Fecha.corta(m.fecha)).frame(width: 44, alignment: .leading)
                    Text(m.titulo + " · " + m.detalle).lineLimit(1)
                    Spacer()
                    Text(Formato.conSigno(m.centavos)).monospacedDigit()
                }
                .font(.jakarta(11))
                .padding(.vertical, 5)
                .overlay(alignment: .bottom) { Rectangle().fill(Color(UIColor(hex: 0xE9E5DA))).frame(height: 0.5) }
            }
            .padding(.top, 12)
            Text("Cuenta provista por PSP Socio S.A.").font(.jakarta(10, .semi)).foregroundStyle(Color(UIColor(hex: 0x5D616D))).padding(.top, 14)
        }
        .foregroundStyle(Color.noche)
        .padding(28)
        .background(Color.white)
    }
}
