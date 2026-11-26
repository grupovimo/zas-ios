# zas · iOS

Maqueta navegable de alta fidelidad de zas, la billetera masiva y sobria de Grupo Vimo (SwiftUI, iOS 17+, sólo iPhone y vertical, claro primero y oscuro). No tiene backend: todo corre en memoria con los datos de las pantallas (`propuestas/billetera-clasica/pantallas`) y la marca (`propuestas/billetera-clasica/marca`). La historia es una sola: Valeria, de Villa Urquiza, tiene $ 184.250, paga $ 8.450 en la Verdulería Los Hermanos con el 10 % del día y le quedan $ 176.645. Va a TestFlight sólo al grupo interno «Equipo».

## Generar y compilar

```sh
brew install xcodegen          # una vez
xcodegen generate              # crea Zas.xcodeproj (no se versiona)
xcodebuild -project Zas.xcodeproj -scheme Zas -derivedDataPath build/dd \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build-for-testing
```

Tests de humo (abren cada pantalla en claro y en oscuro, y cierran la cuenta de la historia): `test` con un simulador como destino. En Release: sumá `-configuration Release ENABLE_TESTABILITY=YES`. Para cuidar el Xcode 26.3 de GitHub, compilá con `OTHER_SWIFT_FLAGS='-Xfrontend -warn-long-expression-type-checking=1000'` y partí todo lo que pase de un segundo.

Capturas: `./capturar.sh` (o `./capturar.sh inicio tarjeta.oscuro`). Lee `pantallas.txt` y deja todo en `capturas/`. En esta Mac, antes de usar el simulador: `until mkdir ~/Trabajo/vimo/.sim-lock 2>/dev/null; do sleep 10; done` y al final `rmdir ~/Trabajo/vimo/.sim-lock`. Sólo el simulador «Prueba Corredor».

Para abrir una pantalla directo: argumento de arranque `-pantalla <nombre>` (ver `Arranque` en `App/ZasApp.swift`), `-paso N` para la bienvenida y el alta, `-cuentaNueva YES`, `-sinConexion YES` y `-oscuro YES`.

## Estructura

- `Zas/App`: entrada, raíz (bienvenida → alta → bloqueo con Face ID → app), pestañas con «Pagar» amarillo al centro, rutas y flujos (`Navegacion.swift`).
- `Zas/Tema`: colores del manual (blanco y marfil, tinta azul noche, amarillo con medida; oscuro #0F1118/#181B24/#F2F0EA) y Plus Jakarta Sans (500 a 800, títulos con renglones balanceados).
- `Zas/Componentes`: botones, cajas, filas, ticket con «Hoy pagás», resultados («Zas, pagado.» y «No se pudo hacer el pago.»), teclado, QR real con el rayo, tarjetas, Face ID simulado y avisos.
- `Zas/Nucleo`: modelos, el protocolo `Datos`, `DatosDeMuestra` (actor en memoria que simula red, errores, límite del día y sin conexión) y `Estado` (`@Observable`), lo único que leen las pantallas.
- `Zas/Pantallas`: Entrada, Inicio, Pagar, Transferir, Cobrar, Actividad (y comprobante), Tarjeta, Servicios (boletas, SUBE, celular), Descuentos y Vos.

## Conectar datos reales

1. Escribí otra implementación de `Datos` (`Nucleo/Datos.swift`), por ejemplo `DatosApi` contra el PSP socio. Devuelve un `Panel` y hace cada operación (transferir, pagar con QR, boletas, SUBE, recargas, links, tarjetas, ajustes).
2. Pasala al crear el estado: en `ZasApp`, `Estado(datos: DatosApi())`.

Las pantallas no cambian. La plata va siempre en centavos (`Int`). Regla: nunca uses `async let`, porque cierra la app en Release; las llamadas van una detrás de otra.

## TestFlight

`.github/workflows/testflight.yml` (a mano: `gh workflow run testflight -R grupovimo/zas-ios`) compila, corre los tests, firma con el perfil `ar.com.zas.app App Store` (equipo M6935MSNQB, certificado 6G78MCHSKK) y sube con número de build AAMMDDhhmm. Necesita los secretos `ASC_KEY_P8`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `DIST_P12`, `DIST_P12_CLAVE` y `PERFIL_APP`. Sólo grupo interno «Equipo»: nunca Socios ni externos.
