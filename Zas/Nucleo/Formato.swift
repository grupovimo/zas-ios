import Foundation

/// La plata va siempre en centavos (Int): nada de Double para montos.
typealias Centavos = Int

enum Formato {
    static let nbsp = "\u{00A0}"
    /// El espacio fino entre el signo y el número (manual: «$ 1.250,00»).
    static let fino = "\u{202F}"

    /// «1.055.630» (miles con punto, es-AR).
    static func miles(_ n: Int) -> String {
        let s = String(abs(n))
        var out = ""
        for (i, c) in s.reversed().enumerated() {
            if i > 0 && i % 3 == 0 { out.append(".") }
            out.append(c)
        }
        return (n < 0 ? "-" : "") + String(out.reversed())
    }

    /// Parte entera y centavos por separado: («176.645», «,00»).
    static func partes(_ c: Centavos) -> (entero: String, centavos: String) {
        let a = abs(c)
        return (miles(a / 100), "," + String(format: "%02d", a % 100))
    }

    /// «$ 7.605,00». Con `centavos: false` y monto redondo, «$ 7.605».
    static func plata(_ c: Centavos, centavos: Bool = true) -> String {
        let p = partes(c)
        let mostrar = centavos || abs(c) % 100 != 0
        return "$" + fino + p.entero + (mostrar ? p.centavos : "")
    }

    /// «+ $ 12.500» / «− $ 7.605».
    static func conSigno(_ c: Centavos, centavos: Bool = true) -> String {
        (c >= 0 ? "+" : "−") + nbsp + plata(abs(c), centavos: centavos)
    }

    /// Texto del teclado («25000,5») a centavos.
    static func centavos(deTexto t: String) -> Centavos {
        let partes = t.split(separator: ",", omittingEmptySubsequences: false)
        let entero = Int(partes.first.map(String.init) ?? "") ?? 0
        var dec = partes.count > 1 ? String(partes[1]) : ""
        while dec.count < 2 { dec += "0" }
        let cent: Int = Int(String(dec.prefix(2))) ?? 0
        let base: Int = entero * 100
        return base + cent
    }

    /// «Verdulería Los Hermanos» → «VH», «Club Fénix · Cuota» → «CF», «Mamá» → «MA».
    static func iniciales(_ nombre: String) -> String {
        let base = nombre.components(separatedBy: "·").first ?? nombre
        let p = base.split(separator: " ").filter { $0.first?.isLetter == true }
        guard let primera = p.first else { return "" }
        if p.count == 1 { return String(primera.prefix(2)).uppercased() }
        return (String(primera.prefix(1)) + String(p.last?.prefix(1) ?? "")).uppercased()
    }

    /// Sólo los dígitos («11 5555-0142» → «1155550142»).
    static func digitos(_ s: String) -> String { s.filter(\.isNumber) }

    /// «Cuenta» de 22 dígitos en bloques legibles: «0000003 1000 4721 8835 012».
    static func cuenta(_ s: String) -> String {
        guard s.count == 22 else { return s }
        let a = Array(s)
        let cortes: [Range<Int>] = [0..<7, 7..<11, 11..<15, 15..<19, 19..<22]
        let bloques: [String] = cortes.map { String(a[$0]) }
        return bloques.joined(separator: " ")
    }
}

enum Fecha {
    static let locale = Locale(identifier: "es_AR")
    static var calendario: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = locale
        c.firstWeekday = 2
        c.timeZone = TimeZone(identifier: "America/Argentina/Buenos_Aires") ?? .current
        return c
    }()

    private static func f(_ formato: String) -> DateFormatter {
        let d = DateFormatter()
        d.locale = locale
        d.timeZone = calendario.timeZone
        d.dateFormat = formato
        return d
    }
    private static let fHora = f("H:mm")
    private static let fCorta = f("d/M")
    private static let fLarga = f("EEEE d 'de' MMMM 'de' yyyy")
    private static let fDiaNum = f("EEEE d")
    private static let fDia = f("EEEE")
    private static let fMes = f("MMMM")
    private static let fMesAnio = f("MMMM yyyy")

    static func hora(_ d: Date) -> String { fHora.string(from: d) }
    /// «3/12»
    static func corta(_ d: Date) -> String { fCorta.string(from: d) }
    /// «Miércoles 25 de noviembre de 2026, 13:15»
    static func comprobante(_ d: Date) -> String { fLarga.string(from: d).capitalizandoPrimera + ", " + hora(d) }
    /// «jueves»
    static func dia(_ d: Date) -> String { fDia.string(from: d) }
    /// «noviembre»
    static func mes(_ d: Date) -> String { fMes.string(from: d) }
    /// «noviembre 2026»
    static func mesAnio(_ d: Date) -> String { fMesAnio.string(from: d) }

    /// Encabezado de un día en la lista: «Hoy», «Ayer», «Lunes 24».
    static func encabezado(_ d: Date, hoy: Date = .now) -> String {
        if calendario.isDate(d, inSameDayAs: hoy) { return "Hoy" }
        if let ayer = calendario.date(byAdding: .day, value: -1, to: hoy), calendario.isDate(d, inSameDayAs: ayer) { return "Ayer" }
        return fDiaNum.string(from: d).capitalizandoPrimera
    }

    /// «hoy 10:24», «ayer 19:40», «3/12 9:00».
    static func cuando(_ d: Date, hoy: Date = .now) -> String {
        let e = encabezado(d, hoy: hoy)
        if e == "Hoy" || e == "Ayer" { return e.lowercased() + " " + hora(d) }
        return corta(d) + " " + hora(d)
    }

    /// «Vence hoy», «Vence mañana», «Vence el viernes», «Vence el 3/12».
    static func vence(_ d: Date, hoy: Date = .now) -> String {
        let n = dias(desde: hoy, hasta: d)
        if n < 0 { return "Venció el " + corta(d) }
        if n == 0 { return "Vence hoy" }
        if n == 1 { return "Vence mañana" }
        if n < 7 { return "Vence el " + dia(d) }
        return "Vence el " + corta(d)
    }

    static func dias(desde a: Date, hasta b: Date) -> Int {
        calendario.dateComponents([.day], from: calendario.startOfDay(for: a), to: calendario.startOfDay(for: b)).day ?? 0
    }

    /// Hoy a una hora fija (los datos de muestra caen siempre a la misma hora).
    static func hoy(_ h: Int, _ m: Int, dias: Int = 0, hoy: Date = .now) -> Date {
        let base = calendario.date(byAdding: .day, value: dias, to: hoy) ?? hoy
        return calendario.date(bySettingHour: h, minute: m, second: 0, of: base) ?? base
    }

    /// El próximo día de la semana (1 domingo … 7 sábado), a partir de mañana.
    static func proximo(diaDeSemana w: Int, hoy: Date = .now) -> Date {
        var d = calendario.date(byAdding: .day, value: 1, to: hoy) ?? hoy
        while calendario.component(.weekday, from: d) != w { d = calendario.date(byAdding: .day, value: 1, to: d) ?? d }
        return calendario.date(bySettingHour: 23, minute: 59, second: 0, of: d) ?? d
    }

    static func mismoMes(_ a: Date, _ b: Date) -> Bool {
        calendario.isDate(a, equalTo: b, toGranularity: .month)
    }
}

extension String {
    var capitalizandoPrimera: String { prefix(1).uppercased() + dropFirst() }
    /// Sin tildes ni mayúsculas, para buscar.
    var paraBuscar: String { folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Fecha.locale) }
}
