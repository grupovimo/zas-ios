import SwiftUI

/// Los avisos (la campana del inicio).
struct NotificacionesPantalla: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        VStack(spacing: 0) {
            CabeceraAtras(titulo: "Avisos")
            ScrollView {
                if estado.panel.notificaciones.isEmpty {
                    Vacio(titulo: "No hay avisos", texto: "Cuando te entre plata o venza algo, te avisamos acá.", icono: "campana")
                        .padding(.top, 60)
                } else {
                    VStack(spacing: 0) {
                        ForEach(estado.panel.notificaciones) { n in
                            HStack(alignment: .top, spacing: 12) {
                                Avatar(icono: n.icono, estilo: n.leida ? .hueso : .amarillo)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(n.titulo).font(.jakarta(15, .bold)).foregroundStyle(Color.texto)
                                    Text(n.texto).font(.jakarta(13.5)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
                                    Text(Fecha.cuando(n.fecha).capitalizandoPrimera).font(.jakarta(12, .semi)).foregroundStyle(Color.ter).padding(.top, 2)
                                }
                                Spacer(minLength: 0)
                            }
                            .padding(.horizontal, 16).padding(.vertical, 14)
                            .accessibilityElement(children: .combine)
                            if n.id != estado.panel.notificaciones.last?.id { Separador() }
                        }
                    }
                    .caja()
                    .padding(.horizontal, 20).padding(.bottom, 24)
                }
            }
        }
        .background(Color.fondo.ignoresSafeArea())
        .onDisappear { estado.leerNotificaciones() }
    }
}

/// Plata que rinde: cuánto rindió, sin mostrar una tasa.
struct RindePantalla: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        let r = estado.panel.rendimiento
        VStack(spacing: 0) {
            CabeceraAtras(titulo: "Tu plata rinde")
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Ayer rindió").font(.jakarta(14, .semi)).foregroundStyle(Color.sec)
                        MontoGrande(centavos: r.ganadoHoy, tamano: 36).padding(.top, 2)
                        Text("En " + Fecha.mes(.now) + ", " + Formato.plata(r.ganadoMes)).font(.jakarta(14, .semi)).foregroundStyle(Color.verde)
                            .padding(.top, 2)
                        GraficoRinde(valores: r.historial).frame(height: 92).padding(.top, 18)
                        HStack {
                            Text("Hace 14 días"); Spacer(); Text("Ayer")
                        }
                        .font(.jakarta(11.5, .semi)).foregroundStyle(Color.ter).padding(.top, 6)
                    }
                    .padding(18)
                    .caja()
                    VStack(spacing: 0) {
                        FilaAjuste(icono: "rinde", titulo: "Que mi plata rinda", detalle: r.activo ? "Prendido · la usás cuando quieras" : "Apagado") {
                            Interruptor(activo: Binding(get: { estado.panel.rendimiento.activo }, set: { v in
                                Task { await estado.guardarAjustes(rinde: v) }
                            }), etiqueta: "Que mi plata rinda")
                        }
                    }
                    .caja()
                    .padding(.top, 12)
                    EncabezadoSeccion(titulo: "Cómo funciona")
                    VStack(alignment: .leading, spacing: 0) {
                        punto("Rinde sola, todos los días", "No tenés que mover nada ni armar un plazo fijo.")
                        Separador()
                        punto("La usás cuando quieras", "Pagás, transferís o sacás plata como siempre, sin esperar.")
                        Separador()
                        punto("Cambia día a día", "Por eso no te mostramos una tasa: acá ves cuánto rindió de verdad.")
                    }
                    .caja()
                    Text("Lo invierte PSP Socio S.A. en un fondo común de inversión de liquidez inmediata. Lo que rindió antes no asegura lo que rinda después.")
                        .font(.jakarta(11.5)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 14).padding(.horizontal, 2)
                }
                .padding(.horizontal, 20).padding(.bottom, 24)
            }
        }
        .background(Color.fondo.ignoresSafeArea())
    }

    private func punto(_ t: String, _ d: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(t).font(.jakarta(15, .bold)).foregroundStyle(Color.texto)
            Text(d).font(.jakarta(13.5)).foregroundStyle(Color.sec).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.vertical, 13)
        .accessibilityElement(children: .combine)
    }
}

/// Barras de los últimos 14 días; la de ayer, en amarillo.
private struct GraficoRinde: View {
    let valores: [Centavos]
    @State private var ver = false

    var body: some View {
        let maximo = max(1, valores.max() ?? 1)
        let minimo = valores.min() ?? 0
        HStack(alignment: .bottom, spacing: 5) {
            ForEach(valores.indices, id: \.self) { i in
                let base = Double(valores[i] - minimo) / Double(max(1, maximo - minimo))
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(i == valores.count - 1 ? Color.amarillo : Color.hueso)
                    .frame(maxWidth: .infinity)
                    .frame(height: ver ? CGFloat(18 + base * 70) : 6)
            }
        }
        .frame(maxHeight: .infinity, alignment: .bottom)
        .onAppear { withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) { ver = true } }
        .accessibilityElement()
        .accessibilityLabel("Lo que rindió cada uno de los últimos 14 días")
    }
}

/// Ingresar plata (hoja): tus datos para transferirte desde cualquier banco o billetera.
struct IngresarPantalla: View {
    @Environment(Estado.self) private var estado

    var body: some View {
        let u = estado.usuario
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Ingresar plata").font(.jakarta(22, .extra)).tracking(-0.4).foregroundStyle(Color.texto).padding(.top, 26)
                Text("Transferite desde cualquier banco o billetera a estos datos. Llega al instante.").parrafo().padding(.top, 6)
                VStack(spacing: 0) {
                    dato("Alias", u.alias) { copiar(u.alias, aviso: "Copiaste tu alias", estado: estado) }
                    Separador()
                    dato("CVU", u.cvu) { copiar(u.cvu, aviso: "Copiaste tu CVU", estado: estado) }
                    Separador()
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Titular").font(.jakarta(12, .semi)).foregroundStyle(Color.sec)
                            Text(u.nombreCompleto + " · CUIL " + u.cuil).font(.jakarta(14.5, .bold)).foregroundStyle(Color.texto)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16).padding(.vertical, 10)
                }
                .caja()
                .padding(.top, 18)
                ShareLink(item: "Mis datos de zas\nAlias: " + u.alias + "\nCVU: " + u.cvu + "\nTitular: " + u.nombreCompleto) {
                    Label { Text("Compartir mis datos") } icon: { Icono("compartir", tamano: 16, peso: .semibold) }
                }
                .buttonStyle(.principal)
                .padding(.top, 14)
                HStack(spacing: 12) {
                    Avatar(icono: "tienda")
                    VStack(alignment: .leading, spacing: 1) {
                        Text("En efectivo").font(.jakarta(15, .bold)).foregroundStyle(Color.texto)
                        Text("En Rapipago o Pago Fácil, con tu DNI. Se acredita en el momento.").font(.jakarta(13)).foregroundStyle(Color.sec)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.top, 18)
                LeyendaPSP().padding(.top, 18)
            }
            .padding(.horizontal, 20).padding(.bottom, 24)
        }
    }

    private func dato(_ k: String, _ v: String, copiarlo: @escaping () -> Void) -> some View {
        Button(action: copiarlo) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(k).font(.jakarta(12, .semi)).foregroundStyle(Color.sec)
                    Text(v).font(.jakarta(14.5, .bold)).monospacedDigit().foregroundStyle(Color.texto).lineLimit(1).minimumScaleFactor(0.8)
                }
                Spacer()
                Icono("copiar", tamano: 17).foregroundStyle(Color.texto)
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(k + " " + v)
        .accessibilityHint("Copia al portapapeles")
    }
}
