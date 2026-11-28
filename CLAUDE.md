# CLAUDE.md — reglas del equipo FreshMarket

Este archivo lo leen las personas del equipo y Claude (Claude Code lo carga
solo al abrir el repo). Si una regla cambia, se cambia acá primero.

**Equipo:** Zoe García Badiola · Matías Lopez · Ignacio Morichetti Ramal
**Materia:** Programación de Aplicaciones para Celulares (ITU)
**Cliente:** Don Ceferino, almacén de barrio en Gutiérrez 746, Mendoza.

## Qué es

App Flutter de pedidos con servidor propio. Tres usuarios: cliente (sin
cuenta), dueño y repartidor. Ver [`README.md`](README.md) y
[`docs/ARQUITECTURA.md`](docs/ARQUITECTURA.md).

```text
lib/
├─ main.dart           arranque, ViewModels (una vez), rutas, ciclo de vida
├─ config/             dependencias.dart: ÚNICO lugar que arma implementaciones
├─ ui/<seccion>/       widgets/ (Vista) + view_models/ (ViewModel)
├─ ui/core/            tema, rutas, formato, widgets compartidos
├─ data/repositories/  fuente de verdad de cada dato; publican cambios con Streams
├─ data/services/      hablan con afuera (HTTP, GPS, cámara, SQLite); sin estado
└─ domain/             models/ (inmutables) y politicas/ (capacidades)
backend/               Node 22 + Express + SQLite; src/, sql/, test/
config/                URL_BACKEND por entorno (local.json no se sube)
docs/                  arquitectura, guías, evaluación; informes/ = historia
```

## Comandos

```bash
flutter pub get
flutter run                                             # demo
flutter run --dart-define-from-file=config/local.json   # real, servidor en la PC
dart format lib test
flutter analyze                                         # tiene que dar "No issues found!"
flutter test                                            # todo en verde
cd backend && npm install && npm run dev                # servidor (lee backend/.env)
cd backend && npm test
flutter build apk --release --dart-define-from-file=config/produccion.json
```

**Antes de cada commit:** `dart format lib test`, `flutter analyze` y
`flutter test`; si se tocó `backend/`, también `npm test`.

## Arquitectura: reglas que no se rompen

1. **Vista → ViewModel → Repositorio → Servicio.** Cada capa importa solo a
   la de abajo y a `domain/`.
   - Una vista no importa `data/`.
   - Un ViewModel importa `foundation.dart`, repositorios y `domain/`;
     **nunca** `material.dart` ni un servicio.
   - Un repositorio no depende de otro repositorio.
2. **Ningún ViewModel llama a otro.** Si le interesa lo que cambió otro,
   observa al repositorio (Stream broadcast): se suscribe en el constructor
   y cancela en `dispose()`.
3. **Todo se recibe por el constructor.** Las implementaciones se eligen solo
   en `lib/config/dependencias.dart` (demo, real, web). Nada de `static
   instancia` ni de crear servicios dentro de una clase.
4. **Estado privado.** Campos `_privados`, getters públicos y listas con
   `List.unmodifiable`. Los modelos del dominio son inmutables (`final` +
   `copiarCon`).
5. **Lo que el ViewModel necesita entender vive en `domain/`** (por ejemplo,
   `ErrorDeFoto`, `EstadoPermiso`, `PermisoUbicacion`), no en el servicio.
6. **Plataforma por capacidad, no por `if`.** Nada de `Platform.isAndroid`
   repartido: se agrega un getter con nombre de negocio a
   `domain/politicas/politicas.dart`. Usar `defaultTargetPlatform` y `kIsWeb`,
   nunca `dart:io` en la app.
7. **Persistencia según la forma del dato.** Listas de objetos → tabla SQLite
   con su DAO (`BaseLocal`, una sola base; subir `version` y agregar el paso
   en `migrar`). Un valor suelto → `Preferencias` (`SharedPreferencesAsync`),
   con la clave como constante.

## Ciclo de vida de cada Future (obligatorio)

Toda operación que espera (red, disco, cámara, GPS, permisos):

1. **Estados explícitos:** inicial → cargando → listo **o** error. Un enum o
   `EstadoCarga`, nunca solo un `bool`.
2. **Doble toque:** si ya está en curso, `return` (`if (estaOcupado)`).
3. **`try` / `on Exception` / `finally`:** el error no sale del ViewModel; en
   `finally` se apaga el "cargando" y se avisa a la vista.
4. **Nada después de `dispose()`:** `_descartado = true` en `dispose()` y
   avisar con `_avisar()` (`if (!_descartado) notifyListeners()`).
5. **`mounted` después de cada `await`** en un `State` antes de usar
   `context` (lo pide también el linter).
6. **Tiempo límite** en todo lo que va por red (`ApiClient`: 10 s; GPS 15 s;
   OSRM y Nominatim 8 s) y **reintento** donde tenga sentido (catálogo).
7. **Si falla, no se pierde lo cargado:** el error se muestra donde está la
   persona, con "Reintentar".

Cada regla tiene su prueba (ver `test/escaner_view_model_test.dart`, grupo
"ciclo de vida del guardado").

## Permisos

- Se piden **al usarlos**, no al abrir la app (salvo notificaciones).
- Cada servicio pide el suyo y devuelve un enum del dominio:
  `CamaraService.pedirPermisoCamara()` → `EstadoPermiso`,
  `UbicacionService.pedirPermiso()` → `PermisoUbicacion`.
- Negado → se explica para qué sirve y se ofrece "Dar permiso". Negado para
  siempre o GPS apagado → "Abrir Ajustes" (`VistaPermiso`,
  `ui/core/widgets/vista_permiso.dart`).
- Permiso nuevo = declararlo en `AndroidManifest.xml` (con comentario de para
  qué) y su texto en `ios/Runner/Info.plist`.

## Estilo

- **Español** para el dominio y los nombres propios (`Producto`,
  `agregarProducto`); inglés solo lo que viene de Flutter. Sin tildes ni ñ en
  identificadores (`dueno`, `anio`).
- Clases `UpperCamelCase`, archivos `snake_case`, booleanos en positivo
  (`estaVacio`, `puedePagar`). Verbos: `cargar`, `agregar`, `quitar`,
  `guardar`, `seguir`, `pedir`.
- Pantalla `<Seccion>Screen` en `ui/<seccion>/widgets/`, ViewModel
  `<Seccion>ViewModel` en `ui/<seccion>/view_models/`. Partes de una sola
  pantalla: clases privadas en el mismo archivo.
- **Textos para personas mayores:** frases cortas, sin palabras técnicas,
  botones de 56 dp con ícono y texto, decir siempre qué hacer después.
- Comentarios `///` que explican **por qué**, no qué.

## Pruebas

- Todo comportamiento nuevo trae su prueba. Las de ViewModel usan los fakes
  de `test/fakes.dart` (sin internet ni plugins); si se agrega un método a
  una interfaz de servicio, se agrega también al fake.
- SQLite con `sqflite_common_ffi` en memoria; preferencias con
  `InMemorySharedPreferencesAsync`.
- El backend se prueba con `node --test` levantando la app en un puerto libre.

## Seguridad

- **Ninguna clave en la app ni en el repo.** Las de Mercado Pago, Gemini,
  Firebase y SMTP van en `backend/.env` (no se sube) o en el panel de Render.
  `config/*.json` solo tiene `URL_BACKEND`.
- El servidor recalcula precios y totales; la app nunca decide cuánto se
  cobra.
- `MODO=produccion` en el backend: nada simulado y no arranca si falta algo
  (`backend/src/configuracion.js`).
- http sin cifrar solo para un `URL_BACKEND` que empieza con `http://`
  (`android/app/build.gradle.kts`).

## Git

- Ramas por tema (`version-real`, `teoria-persistencia-camara`…) y merge a
  `main` cuando `analyze` y las pruebas están en verde.
- Mensajes en español, en presente y diciendo qué cambia para quien usa la
  app ("Cámara: pide permiso antes de abrirse").
- **Cada commit va a nombre de quien lo hace en el equipo.** Claude no figura
  como autor ni co-autor: sin líneas `Co-Authored-By` ni menciones a Claude
  en commits o PRs.
- Nunca subir `backend/.env`, `android/key.properties`, `*.jks`,
  `config/local.json` ni el JSON de la cuenta de servicio de Firebase.

## Documentación

Si un cambio modifica cómo funciona algo, se actualiza en el mismo commit:
`docs/ARQUITECTURA.md` (y el PNG de `docs/diagramas/` si cambia un diagrama),
el `README.md` y, si aplica, `docs/MODO_REAL.md` o `docs/DEMO_Y_DEFENSA.md`.
Los informes de `docs/informes/` son históricos: no se reescriben.

## Para Claude

- Responder y comentar en español rioplatense, claro y sin jerga.
- Seguir estas reglas aunque el pedido no las nombre; si un pedido las
  contradice, decirlo antes de hacerlo.
- No inventar resultados: si no se pudo correr `flutter analyze` o
  `flutter test`, decirlo y dejar el comando para que lo corra el equipo.
