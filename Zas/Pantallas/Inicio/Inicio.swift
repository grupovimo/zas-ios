import SwiftUI

/// Inicio (pantalla 04; vacío en la 16): el saldo con el PSP, las acciones, «Para hacer» y lo último que pasó.
struct InicioPantalla: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        VStack(spacing: 0) {
            BarraInicio()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(estado.cuentaNueva ? "Hola, " + estado.usuario.nombre + ". Tu cuenta ya está lista." : "Hola, " + estado.usuario.nombre)
                        .font(.jakarta(15, .semi)).foregroundStyle(Color.sec)
                        .padding(.top, 6).padding(.bottom, 8)
                    if !estado.conectado {
                        FranjaSinConexion(ultima: estado.ultimaCarga) { Task { await estado.simularSinConexion(false); await estado.cargar() } }
                            .padding(.bottom, 10)
                    }
                    TarjetaSaldo()
                    if estado.cuentaNueva {
                        ParaEmpezar()
                    } else {
                        Acciones().padding(.top, 14)
                        ParaHacer()
                    }
                    UltimosMovimientos()
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .refreshable { await estado.cargar() }
        }
        .background(Color.fondo.ignoresSafeArea())
    }
}

/// Logo a la izquierda; ayuda y avisos a la derecha (.top).
private struct BarraInicio: View {
    @Environment(Estado.self) private var estado
    var body: some View {
        HStack {
            Image("logo").resizable().scaledToFit().frame(height: 24).accessibilityLabel("zas")
            Spacer()
            HStack(spacing: 4) {
                BotonIcono("ayuda", "Hablar con una persona", borde: false) { estado.abrir(.chat) }
                BotonIcono("campana", estado.sinLeer > 0 ? "Avisos, \(estado.sinLeer) sin leer" : "Avisos", borde: false,
                           punto: estado.sinLeer > 0) { estado.ir(.notificaciones) }
            }
        }
        .padding(.leading, 20).padding(.trailing, 14).padding(.top, 4).padding(.bottom, 6)
    }
}

/// «Tu plata» (.saldo): el monto grande, el PSP abajo y «rinde todos los días».
private struct TarjetaSaldo: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        @Bindable var e = estado
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Tu plata").font(.jakarta(14, .semi)).foregroundStyle(Color.sec)
                Spacer()
                if !estado.cuentaNueva {
                    Button {
                        Haptico.seleccion()
                        withAnimation(.easeInOut(duration: 0.2)) { e.saldoVisible.toggle() }
                    } label: {
                        Icono(estado.saldoVisible ? "ojo" : "ojo-no", tamano: 19).foregroundStyle(Color.texto)
                            .frame(width: 44, height: 32, alignment: .trailing)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(estado.saldoVisible ? "Ocultar saldo" : "Mostrar saldo")
                }
            }
            MontoGrande(centavos: estado.saldo, oculto: !estado.saldoVisible)
                .padding(.top, 2).padding(.bottom, 4)
                .animation(.spring(response: 0.5, dampingFraction: 0.85), value: estado.saldo)
            LeyendaPSP()
            if estado.cuentaNueva {
                Button { estado.abrir(.ingresar) } label: {
                    Label { Text("Ingresar plata") } icon: { Icono("ingresar", tamano: 17, peso: .semibold) }
                }
                .buttonStyle(.zas(.principal, alto: 46))
                .padding(.top, 14)
            } else {
                Separador().padding(.top, 12)
                Button { estado.ir(.rinde) } label: {
                    HStack(spacing: 8) {
                        Icono("rinde", tamano: 15, peso: .semibold).foregroundStyle(Color.verde)
                        Text(estado.panel.rendimiento.activo ? "Tu plata rinde todos los días" : "Hacé que tu plata rinda")
                            .font(.jakarta(13.5, .semi)).foregroundStyle(Color.texto)
                        Spacer()
                        Text("Ver").font(.jakarta(13.5, .bold)).underline().foregroundStyle(Color.texto)
                    }
                    .padding(.top, 12)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 18).padding(.top, 18).padding(.bottom, 14)
        .caja()
    }
}

/// Las cuatro acciones rápidas (.acc).
private struct Acciones: View {
    @Environment(Estado.self) private var estado
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            accion("ingresar", "Ingresar") { estado.abrir(.ingresar) }
            accion("transfer", "Transferir") { estado.abrir(.transferir(nil)) }
            accion("cobrar", "Cobrar") { estado.abrir(.cobrar(.qr)) }
            accion("celular", "Recargas") { estado.ir(.servicios) }
        }
    }

    private func accion(_ i: String, _ t: String, _ f: @escaping () -> Void) -> some View {
        Button(action: f) {
            VStack(spacing: 7) {
                Icono(i, tamano: 20, peso: .medium)
                    .foregroundStyle(Color.texto)
                    .frame(width: 52, height: 52)
                    .caja(radio: 16)
                Text(t).font(.jakarta(12.5, .semi)).foregroundStyle(Color.texto).lineLimit(1).minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(Presionable(escala: 0.94))
    }
}

/// «Para hacer»: lo que vence y el descuento de hoy. Nunca queda vacío.
private struct ParaHacer: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        EncabezadoSeccion(titulo: "Para hacer")
        VStack(spacing: 0) {
            if let f = estado.facturasPendientes.first {
                fila(icono: f.rubro.icono, amarillo: true, titulo: Self.vence(f), detalle: f.empresa + " · " + Formato.plata(f.centavos),
                     boton: "Pagar", principal: true) { estado.abrir(.pagarFactura(f.id)) }
                Separador()
            }
            if let d = estado.panel.descuentos.first {
                fila(icono: "tag", amarillo: false, titulo: String(d.porcentaje) + Formato.nbsp + "% en " + d.rubro.nombre.lowercased(),
                     detalle: "Hoy, cerca tuyo", boton: "Ver", principal: false) { estado.ir(.descuentos) }
            }
            if estado.facturasPendientes.isEmpty {
                Separador()
                fila(icono: "copiar", amarillo: false, titulo: "Compartí tu alias", detalle: estado.usuario.alias, boton: "Copiar",
                     principal: false) { copiar(estado.usuario.alias, aviso: "Copiaste tu alias", estado: estado) }
            }
        }
        .caja()
    }

    /// «Vence la luz el viernes», «Vence el gas el 3/12».
    static func vence(_ f: Factura) -> String {
        let articulo: String
        switch f.rubro {
        case .luz, .agua: articulo = "la"
        case .gas, .internet: articulo = "el"
        case .impuestos: articulo = "lo de"
        }
        let cuando = Fecha.vence(f.vence).replacingOccurrences(of: "Vence ", with: "").replacingOccurrences(of: "Venció ", with: "")
        return "Vence " + articulo + " " + f.rubro.nombre.lowercased() + " " + cuando
    }

    private func fila(icono: String, amarillo: Bool, titulo: String, detalle: String, boton: String, principal: Bool,
                      accion: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            Avatar(icono: icono, estilo: amarillo ? .amarillo : .hueso)
            VStack(alignment: .leading, spacing: 1) {
                Text(titulo).font(.jakarta(15, .bold)).foregroundStyle(Color.texto).lineLimit(1).minimumScaleFactor(0.85)
                Text(detalle).font(.jakarta(13)).foregroundStyle(Color.sec).lineLimit(1)
            }
            Spacer(minLength: 8)
            MiniBoton(titulo: boton, secundario: !principal, accion: accion)
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
    }
}

/// La guía de la cuenta nueva (pantalla 16, vacío): 1 de 3 listo.
private struct ParaEmpezar: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        let hechos = estado.panel.pasosHechos
        EncabezadoSeccion(titulo: "Para empezar")
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(hechos.count == 3 ? "Ya está todo" : "Te falta poco").font(.jakarta(16, .bold)).foregroundStyle(Color.texto)
                Spacer()
                Text("\(hechos.count) de 3 listo").font(.jakarta(12)).foregroundStyle(Color.sec)
            }
            BarraProgreso(valor: Double(hechos.count) / 3).padding(.top, 10).padding(.bottom, 6)
            paso(.identidad, "Validar tu identidad", nil, icono: nil) {}
            Separador()
            paso(.compartirAlias, "Compartí tu alias", estado.usuario.alias, icono: "copiar") {
                copiar(estado.usuario.alias, aviso: "Copiaste tu alias", estado: estado)
                Task { await estado.marcarPaso(.compartirAlias) }
            }
            Separador()
            paso(.pedirFisica, "Pedí tu tarjeta física", "Sin costo de envío", icono: "der") { estado.abrir(.pedirFisica) }
        }
        .padding(16)
        .caja()
    }

    private func paso(_ p: PasoInicial, _ t: String, _ d: String?, icono: String?, accion: @escaping () -> Void) -> some View {
        let ok = estado.panel.pasosHechos.contains(p)
        return Button(action: { if !ok { accion() } }) {
            HStack(spacing: 12) {
                ZStack {
                    if ok {
                        Circle().fill(Color.verde)
                        Icono("check", tamano: 12, peso: .heavy).foregroundStyle(.white)
                    } else {
                        Circle().strokeBorder(Color.radioApagado, lineWidth: 2)
                    }
                }
                .frame(width: 26, height: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text(t).font(.jakarta(14.5, .bold)).foregroundStyle(ok ? Color.sec : Color.texto).strikethrough(ok)
                    if let d, !ok { Text(d).font(.jakarta(12.5)).foregroundStyle(Color.sec) }
                }
                Spacer()
                if let i = icono, !ok { Icono(i, tamano: 16, peso: .semibold).foregroundStyle(i == "der" ? Color.ter : Color.texto) }
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(ok ? "Listo" : "Falta")
    }
}

/// «Últimos movimientos» y «Ver todos».
private struct UltimosMovimientos: View {
    @Environment(Estado.self) private var estado
    var body: some View {
        if estado.panel.movimientos.isEmpty {
            Vacio(titulo: "Todavía no hay movimientos", texto: "Cuando pagues o te manden plata, aparece acá.")
                .padding(.top, 6)
        } else {
            EncabezadoSeccion(titulo: "Últimos movimientos", accion: "Ver todos") { estado.pestana = .actividad }
            VStack(spacing: 0) {
                let lista = Array(estado.panel.movimientos.prefix(3))
                ForEach(lista) { m in
                    Button { estado.abrir(.comprobante(m.id)) } label: { FilaMovimiento(m: m, conCentavos: false) }
                        .buttonStyle(.plain)
                    if m.id != lista.last?.id { Separador() }
                }
            }
        }
    }
}
