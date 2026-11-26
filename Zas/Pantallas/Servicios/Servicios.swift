import SwiftUI

/// Recargas y servicios (pantalla 13): lo que vence, la SUBE y la grilla para recargar o pagar.
struct ServiciosPantalla: View {
    @Environment(Estado.self) private var estado
    @Environment(\.dismiss) private var dismiss
    @State private var buscar = ""
    @State private var montoSube: Centavos = 500_000
    @State private var otro = false
    @FocusState private var foco: Bool

    private var resultados: [(String, Factura.Rubro?)] {
        var todas: [(String, Factura.Rubro?)] = [("SUBE", nil), ("Celular", nil)]
        for r in Factura.Rubro.allCases { for e in AgregarFacturaFlujo.empresas(r) { todas.append((e + " · " + r.nombre, r)) } }
        let q = buscar.paraBuscar
        return todas.filter { $0.0.paraBuscar.contains(q) }
    }

    var body: some View {
        VStack(spacing: 0) {
            Cabecera(titulo: "Recargas y servicios") { dismiss() }
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Campo(placeholder: "Buscá la empresa o el servicio", texto: $buscar, icono: "buscar", foco: $foco)
                    if buscar.isEmpty {
                        ParaPagar()
                        EncabezadoSeccion(titulo: "Cargá tu SUBE")
                        sube
                        EncabezadoSeccion(titulo: "Recargá o pagá")
                        grilla
                    } else {
                        busqueda.padding(.top, 14)
                    }
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.immediately)
        }
        .background(Color.fondo.ignoresSafeArea())
    }

    private var sube: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Avatar(icono: "bus")
                VStack(alignment: .leading, spacing: 1) {
                    Text("SUBE •••• " + (estado.panel.sube?.ultimos4 ?? "6402")).font(.jakarta(15, .bold)).foregroundStyle(Color.texto)
                    Text(subeDetalle).font(.jakarta(13)).foregroundStyle(Color.sec)
                }
                Spacer()
                MiniBoton(titulo: "Cargar") { estado.abrir(.cargarSube(otro ? 0 : montoSube)) }
            }
            ChipsMonto(montos: [200_000, 500_000, 1_000_000], elegido: $montoSube, otro: $otro).padding(.top, 10)
        }
        .padding(14)
        .caja()
    }

    private var subeDetalle: String {
        guard let u = estado.panel.sube?.ultimaCarga else { return "Todavía no la cargaste" }
        if Fecha.calendario.isDateInToday(u) { return "La cargaste hoy" }
        if Fecha.calendario.isDateInYesterday(u) { return "La que cargaste ayer" }
        return "La cargaste el " + Fecha.corta(u)
    }

    private var grilla: some View {
        HStack(spacing: 8) {
            celda("celular", "Celular") { estado.abrir(.recargaCelular) }
            celda("agua", "Agua") { estado.abrir(.agregarFactura(.agua)) }
            celda("wifi", "Internet") { estado.abrir(.agregarFactura(.internet)) }
            celda("edificio", "Impuestos") { estado.abrir(.agregarFactura(.impuestos)) }
        }
    }

    private func celda(_ i: String, _ t: String, _ f: @escaping () -> Void) -> some View {
        Button(action: f) {
            VStack(spacing: 7) {
                Icono(i, tamano: 20).foregroundStyle(Color.texto)
                Text(t).font(.jakarta(12.5, .semi)).foregroundStyle(Color.texto).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 14).padding(.bottom, 12)
            .caja(radio: 16)
        }
        .buttonStyle(Presionable(escala: 0.95))
    }

    private var busqueda: some View {
        Group {
            if resultados.isEmpty {
                Vacio(titulo: "No encontramos «" + buscar + "»", texto: "Probá con el nombre de la empresa, como Edenor o AySA.", icono: "buscar")
            } else {
                VStack(spacing: 0) {
                    ForEach(resultados, id: \.0) { r in
                        Button {
                            foco = false
                            if let rub = r.1 { estado.abrir(.agregarFactura(rub)) }
                            else if r.0 == "SUBE" { estado.abrir(.cargarSube(montoSube)) }
                            else { estado.abrir(.recargaCelular) }
                        } label: {
                            HStack(spacing: 12) {
                                Avatar(icono: r.1?.icono ?? (r.0 == "SUBE" ? "bus" : "celular"))
                                Text(r.0).font(.jakarta(15, .bold)).foregroundStyle(Color.texto)
                                Spacer()
                                Chevron()
                            }
                            .padding(.horizontal, 16).padding(.vertical, 11)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if r.0 != resultados.last?.0 { Separador() }
                    }
                }
                .caja()
            }
        }
    }
}

/// «Para pagar» (.vence): las boletas pendientes, la más próxima en ámbar.
private struct ParaPagar: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        let lista = estado.facturasPendientes
        EncabezadoSeccion(titulo: "Para pagar")
        if lista.isEmpty {
            Vacio(titulo: "Estás al día", texto: "Sumá tus boletas y te avisamos antes de que venzan.", icono: "check")
                .caja()
        } else {
            VStack(spacing: 0) {
                ForEach(lista) { f in
                    let pronto = Fecha.dias(desde: .now, hasta: f.vence) <= 2
                    Button { estado.abrir(.pagarFactura(f.id)) } label: {
                        HStack(spacing: 12) {
                            Avatar(icono: f.rubro.icono, estilo: pronto ? .amarillo : .hueso)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(f.titulo).font(.jakarta(15, .bold)).foregroundStyle(Color.texto).lineLimit(1)
                                Text("Cliente " + f.cliente).font(.jakarta(13)).foregroundStyle(Color.sec).lineLimit(1)
                            }
                            Spacer(minLength: 8)
                            VStack(alignment: .trailing, spacing: 1) {
                                Text(Formato.plata(f.centavos)).font(.jakarta(15, .bold)).monospacedDigit().foregroundStyle(Color.texto)
                                Text(Fecha.vence(f.vence)).font(.jakarta(12.5, pronto ? .bold : .semi))
                                    .foregroundStyle(pronto ? Color.ambar : Color.sec)
                            }
                        }
                        .padding(.horizontal, 16).padding(.vertical, 13)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    if f.id != lista.last?.id { Separador() }
                }
            }
            .caja()
        }
    }
}
