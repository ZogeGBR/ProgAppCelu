# FreshMarket

App de pedidos para el almacén de barrio de Don Ceferino, en Mendoza.
Trabajo práctico de **Programación de Aplicaciones para Celulares** (ITU).

**Equipo:** Zoe García Badiola · Matías Lopez · Ignacio Morichetti Ramal

| | |
|---|---|
| **App** | Flutter / Dart · MVVM en capas · Android (iOS necesita una Mac) |
| **Servidor** | Node.js 22 + Express + SQLite (`backend/`) |
| **Pagos** | Mercado Pago Checkout Pro (débito, crédito, dinero en cuenta) o efectivo |
| **Datos sin clave** | OpenStreetMap (mapa y calle), OSRM (ruta de la bici), ML Kit (leer el envase en el celular) |
| **Avisos** | Firebase Cloud Messaging + notificaciones locales |
| **Pruebas** | 220 de la app (`flutter test`) · 62 del servidor (`npm test`) |

## Qué hace

- **Cliente:** compra con el precio del día, sin crear cuenta; marca su casa
  tocando el mapa (la app trae la calle real); paga con Mercado Pago o en
  efectivo; sigue al repartidor en bicicleta por las calles, con avisos aunque
  cierre la app.
- **Dueño:** cambia precios y stock, y carga productos con una foto: la app
  lee el envase y él pone el precio.
- **Repartidor:** elige un pedido y la app manda su GPS hasta que lo entrega.
- **Para personas mayores:** letra grande, botones de 56 dp, tres botones
  abajo y mensajes sin palabras técnicas.

## Cómo arrancar

```bash
flutter pub get
flutter run                                              # Demo, sin servidor
flutter run --dart-define-from-file=config/local.json    # Real, servidor en tu PC
```

| Modo | Qué es real | Guía |
|---|---|---|
| **Demo** | Mapa, calle, ruta de la bici, cámara y lectura de la foto. Pago y pedidos simulados | Abajo |
| **Real en la PC** | Todo: catálogo, pagos (Mercado Pago de prueba), pedidos, GPS del repartidor, sesiones, mails | [`docs/MODO_REAL.md`](docs/MODO_REAL.md) |
| **Real publicado** | Todo, con el servidor en Render (https) | [`docs/MODO_REAL.md`](docs/MODO_REAL.md) |

En VS Code: **Ejecutar y depurar** (F5) ofrece los tres modos
(`.vscode/launch.json`). La configuración de cada uno está en
[`config/`](config/README.md).

**Permisos:** la app pide en el momento de usarlos la **cámara** (cargar un
producto), la **ubicación** (repartir o "Usar mi ubicación") y las
**notificaciones**. Si se niegan, explica para qué sirven; si se niegan
para siempre, ofrece abrir **Ajustes**.

### Demo

Sin servidor propio: el catálogo y el pago son de ejemplo (el pago se aprueba
solo), pero lo que se puede hacer gratis y sin claves usa **datos reales**:

| Qué | Cómo | Sin internet |
| --- | --- | --- |
| La calle del punto que se toca en el mapa | Nominatim (OpenStreetMap), desde el celular | Se escribe a mano |
| La bici del repartidor | Sale del almacén (**Gutiérrez 746, Ciudad de Mendoza**) y va **por las calles** (ruta de OSRM), animada | Va en línea recta |
| Cargar un producto con una foto | ML Kit **en el celular**: lee el texto del envase y reconoce lo que se ve. El precio lo pone el dueño | Funciona igual (no usa internet) |
| Cámara y GPS | Los del celular, con su permiso | — |

Para entrar como dueño o repartidor: ícono del almacén arriba a la derecha en
"Comprar", email `dueno@freshmarket.com` o `repartidor@freshmarket.com`,
contraseña `freshmarket`. En "¿Olvidaste tu contraseña?" el código de la demo
es `123456`.

### Real

```bash
cd backend
npm install
cp .env.example .env      # completar (ver la tabla y docs/MODO_REAL.md)
npm run dev
```

En otra terminal, desde la raíz:

```bash
cp config/local.example.json config/local.json   # poner la IP de la PC
flutter run --dart-define-from-file=config/local.json
```

Con `MODO=produccion` el servidor **no arranca** si falta algo necesario para
clientes reales (`backend/src/configuracion.js`) y no simula nada.

| Variable (`backend/.env`) | Para qué | Sin ella (solo en demo) |
|---|---|---|
| `MODO` | `produccion`: nada simulado y se exige lo obligatorio | Demo: lo que falta se simula |
| `MP_ACCESS_TOKEN` | Crear pagos en Mercado Pago (credenciales **de prueba** para desarrollar) | Pago simulado |
| `MP_SANDBOX` | `true` con credenciales de prueba | — |
| `MP_WEBHOOK_SECRET` | Validar la firma de los avisos de Mercado Pago | No se valida la firma |
| `URL_PUBLICA` | URL **https** del backend, para que Mercado Pago avise y vuelva a la app | La app igual consulta el estado cada 3 s |
| `DUENO_EMAIL`, `DUENO_CLAVE` | Cuenta del dueño, creada la **primera vez** que arranca (8 caracteres o más) | Nadie entra como dueño |
| `REPARTIDOR_EMAIL`, `REPARTIDOR_CLAVE` | Igual, para el repartidor | Nadie entra como repartidor |
| `SMTP_URL` | Mandar el código para recuperar la contraseña | El código aparece en la consola |
| `CONTACTO_MAPAS` | Email que Nominatim pide para identificar la app | Nombre genérico |
| `SECRETO_SESION` | Firmar las sesiones (32 caracteres o más) | Se genera al arrancar |
| `GEMINI_API_KEY` | Leer la foto en el servidor (opcional: la app usa ML Kit) | Etiqueta de ejemplo (demo) o 503 (producción) |
| `FIREBASE_CREDENCIALES` | Push con la app cerrada (ver `docs/NOTIFICACIONES.md`). **Secreto** | Avisos en la consola |
| `GOOGLE_MAPS_API_KEY` | Buscar la calle con Google | Nominatim, gratis |
| `GEOCODIFICACION` | `simulado` para trabajar sin internet (no en producción) | `nominatim` |
| `SIMULAR_REPARTO` | `true` o `false` (no en producción) | Se simula si Mercado Pago también |
| `RUTA_BD` | Archivo de la base SQLite | `freshmarket.db` |
| `MAX_PEDIDOS_POR_DIA`, `MAX_PEDIDOS_POR_MINUTO` | Tope de pedidos | 100 y 100 |

Hace falta **Node 22.13 o más nuevo**, que ya trae SQLite. El esquema de la
base está en [`backend/sql/schema.sql`](backend/sql/schema.sql) y los datos
iniciales en [`backend/sql/seed.sql`](backend/sql/seed.sql).

> **Seguridad:** ninguna clave va en la app Flutter: solo conoce
> `URL_BACKEND`. El backend recalcula el total con sus propios precios, así
> que nadie puede pagar menos modificando la app.

## Documentación

Índice completo: [`docs/README.md`](docs/README.md). Lo más usado:

| Documento | Qué tiene |
|---|---|
| [`docs/ARQUITECTURA.md`](docs/ARQUITECTURA.md) | Capas, clases, las dos bases, cámara y recorrido, con diagramas |
| [`docs/MODO_REAL.md`](docs/MODO_REAL.md) | Real en la PC y publicado en Render, paso a paso |
| [`docs/GUIA_APK_DESDE_CERO.md`](docs/GUIA_APK_DESDE_CERO.md) | Instalar todo en Windows y llevar el APK al celular |
| [`docs/AUDITORIA_FINAL.md`](docs/AUDITORIA_FINAL.md) | Los 18 criterios y lo pedido, con evidencia |
| [`docs/DEMO_Y_DEFENSA.md`](docs/DEMO_Y_DEFENSA.md) | Recorrido de la app y preguntas probables |
| [`CLAUDE.md`](CLAUDE.md) | Reglas del equipo para trabajar en el repo (también las lee Claude) |

## Pruebas y calidad

```bash
dart format lib test
flutter analyze
flutter test           # app: 220 pruebas (ViewModels con fakes, Observer, avisos, permisos, pantallas, SQLite)
cd backend && npm test # backend: 62 pruebas (incluye el modo producción)
node scripts/carga.mjs 100   # (desde backend/) prueba de carga: 100 clientes a la vez
```

> `dart format .` falla después de compilar porque entra a `build/`: por eso se
> indican las carpetas.

> **Ojo con la ruta en Windows:** si la carpeta tiene tildes o símbolos
> (por ej. `5° Semestre\Programación...`), el Android Gradle Plugin corta
> el build. Por eso `android/gradle.properties` tiene
> `android.overridePathCheck=true`. Si el analizador se cuelga, copiar el
> proyecto a una ruta sin tildes (por ej. `C:\dev\freshmarket`).

## Estructura (arquitectura en capas)

```
lib/
├── main.dart                    ← crea los ViewModels una vez y arma la app
├── config/
│   └── dependencias.dart        ← ÚNICO lugar donde se elige real o simulado
├── domain/
│   ├── models/   (20)           ← datos puros: Producto, Pedido, ItemCarrito, Recorrido,
│   │                               Almacen (Gutiérrez 746), ErrorDeFoto, LimiteDePedidos...
│   └── politicas/               ← Politicas: qué puede hacer este dispositivo
├── data/
│   ├── services/ (24)           ← hablan con afuera, sin estado
│   │   ├── api_client.dart          (HTTP con tiempo límite)
│   │   ├── catalogo_service.dart    (backend / local)
│   │   ├── pago_service.dart        (Mercado Pago vía backend / simulado)
│   │   ├── seguimiento_service.dart (backend cada 3 s / simulado con ruta real)
│   │   ├── ruta_service.dart        (camino por las calles: OSRM / línea recta)
│   │   ├── etiquetado_service.dart  (IA vía backend / simulada)
│   │   ├── etiquetado_dispositivo_service.dart + lector_de_etiqueta.dart
│   │   │                             (ML Kit en el celular: lee el envase)
│   │   ├── sesion_service.dart      (ingreso y recuperación de contraseña)
│   │   ├── geocodificacion_service.dart (punto del mapa → calle: backend / Nominatim)
│   │   ├── base_local.dart          (UNA base SQLite, versión 3, migraciones)
│   │   ├── historial_dao.dart       (tabla pedidos)
│   │   ├── carrito_local_service.dart   (CarritoDao: tabla carrito; en web, preferencias)
│   │   ├── preferencias.dart        (SharedPreferencesAsync inyectado)
│   │   ├── pedido_local_service.dart    (pedido en curso, en preferencias)
│   │   ├── reparto_service.dart     (pedidos y posición del repartidor)
│   │   ├── ubicacion_service.dart   (GPS con geolocator)
│   │   ├── camara_service.dart      (image_picker; errores → ErrorDeFoto)
│   │   ├── push_service.dart        (Firebase Cloud Messaging / simulado)
│   │   ├── notificacion_local_service.dart (mostrar el aviso en la barra)
│   │   ├── recordatorio_service.dart (aviso programado del carrito)
│   │   ├── conectividad_service.dart / funciones_service.dart
│   │   └── avisos_service.dart      (qué avisos pide este celular al backend)
│   └── repositories/ (13)       ← JSON o filas → modelo, caché, reintentos, esperas;
│                                   publican sus cambios en un Stream (Observer)
└── ui/
    ├── core/                    ← tema accesible, formato de precios, VistaMensaje, CampoClave
    ├── inicio/                  ← barra de abajo (NavegacionViewModel)
    ├── catalogo/                ← "Comprar"
    ├── carrito/                 ← "Mi carrito" (CarritoViewModel)
    ├── pago/                    ← pago con Mercado Pago y mapa para marcar la casa
    ├── seguimiento/             ← "Mi pedido" con el mapa del repartidor
    ├── escaner/                 ← producto nuevo con una foto
    ├── sesion/                  ← ingreso y "¿Olvidaste tu contraseña?"
    ├── almacen/                 ← "Mi almacén": precios, sin stock, borrar
    ├── reparto/                 ← "Repartir": pedidos y envío del GPS
    └── avisos/                  ← AvisosViewModel (notificaciones)
backend/                         ← Node + Express + SQLite (pagos, IA, reparto, cuentas, mapa, push)
├── sql/                         ← schema.sql y seed.sql
docs/                            ← ARQUITECTURA, TEORIA_CAMARA_Y_PERSISTENCIA, AUDITORIA_FINAL,
                                   GUIA_APK_DESDE_CERO, NOTIFICACIONES, GUIA_PATRONES y diagramas
test/          (24 archivos)     ← 220 pruebas con fakes (sin internet; SQLite en memoria)
```

```
Vista (Screen)  ──llama comandos──▶  ViewModel (ChangeNotifier)
      ▲  escucha (ListenableBuilder)     │  ▲
      └──────────────────────────────────┘  │ escucha (Stream: Observer)
                                         ▼  │
                                     Repositorio  (caché, reintento, conversión;
                                            │       publica sus cambios)
                                            ▼
                                       Servicio    (red, cámara, SQLite; sin estado)
                                            ▼
          Backend propio ──▶ Mercado Pago / Gemini / repartidor
          (demo: Nominatim, OSRM y ML Kit, sin claves; SQLite y preferencias en el celular)
```

## Convenciones

- **Idioma:** español para el dominio (`Producto`, `Pedido`,
  `agregarProducto()`) e inglés solo para lo que viene de Flutter (`build`,
  `Widget`, `notifyListeners`). Sin tildes ni ñ en los nombres.
- **Nombres:** clases en `UpperCamelCase`, archivos en
  `lowercase_with_underscores`, constantes en `lowerCamelCase`. Booleanos en
  positivo (`estaVacio`, `puedePagar`).
- **Piezas por sección:** `<Seccion>Screen` y widgets en
  `ui/<seccion>/widgets/`, `<Seccion>ViewModel` en
  `ui/<seccion>/view_models/`. Partes de una sola pantalla como clases
  privadas en el mismo archivo (`_ResumenTotal`).
- **Capas:** las vistas no hablan con la red; los ViewModels importan solo
  `foundation.dart`; los servicios no guardan estado; los repositorios no
  dependen entre sí. Las dependencias se reciben por el constructor.
- **Comunicación:** ningún ViewModel llama a otro. Si a uno le interesa lo
  que cambió otro, observa al **repositorio** (se suscribe en el constructor
  y cancela en `dispose()`).
- **Verbos:** `cargar`, `agregar`, `quitar`, `eliminar`, `vaciar`, `armar`,
  `pagar`, `seguir`. Consultas con sustantivo (`total`, `cantidadDe`).
- **Async:** toda espera muestra carga, maneja el error con "Reintentar" y
  tiene tiempo límite. Después de un `await`, chequear `mounted`.
- **Textos de pantalla:** cortos, sin palabras técnicas, botones de al menos
  56 dp con ícono y texto.
- **Antes de cada commit:** `dart format lib test`, `flutter analyze` y
  `flutter test`.

## De la entrevista al código

| Pedido de Don Ceferino | Dónde se resuelve |
|---|---|
| Ver el catálogo con precio del día | `ui/catalogo` + `CatalogoRepository` (backend o local); el dueño lo cambia en `ui/almacen` |
| Pagar "con tarjeta o Mercado Pago" | `ui/pago` + `PagoRepository` + `backend/src/pagos.js` (Checkout Pro) |
| Ver el reparto "como el GPS de un taxi" | `ui/seguimiento/widgets/mapa_repartidor.dart` (la bici sigue un `Recorrido` por las calles desde `Almacen`, con `RutaServiceOsrm`) + `backend/src/seguimiento.js` |
| "Saber en todo momento en qué estado está el pedido" (también con la app cerrada) | Notificaciones push: `NotificacionesRepository` + `backend/src/avisos.js` (`docs/NOTIFICACIONES.md`) |
| Cargar productos sin saber de tecnología | `ui/escaner`: la foto se lee en el celular con ML Kit (`etiquetado_dispositivo_service.dart`) o en el servidor con Gemini (`backend/src/ia.js`); la app propone nombre y categoría y **el precio lo pone el dueño** |
| Que sea fácil para clientes mayores | `ui/inicio` (barra de 3 botones) + `ui/core/tema.dart` |
| 5.000 pedidos simultáneos en Nochebuena, sin pagar servidores | **Incompatibles.** Un almacén de barrio recibe hasta unos **100 pedidos por día** (el límite real son los repartidores en bici). El servidor se dimensiona para eso: **100 por día y 100 por minuto** (`backend/src/cupo.js`), probado sin errores, y alcanza un servidor chico y barato. Pasado el tope, la app avisa con un mensaje claro y no cobra nada. Ver `docs/informes/INFORME_MEJORAS.md`, "Prueba de carga" |
