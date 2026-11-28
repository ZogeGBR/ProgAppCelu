# FreshMarket en modo real

La app tiene tres formas de arrancar. Las tres usan el mismo código: lo único
que cambia es `URL_BACKEND`, que elige qué servicios arma
`lib/config/dependencias.dart`.

| Modo | Servidor | Pago | Pedidos y repartidor | Para qué |
|---|---|---|---|---|
| **Demo** | Ninguno | Simulado | Simulados (la bici va por las calles reales) | Clase, sin internet ni cuentas |
| **Real en la PC** | `backend/` en tu computadora | Mercado Pago **de prueba** | Reales: el repartidor manda su GPS | Probar todo de verdad hoy |
| **Real publicado** | `backend/` en Render, con https | Mercado Pago (prueba o real) | Reales | Clientes de verdad |

En los dos modos reales **no hay nada simulado en la app**: el catálogo, los
precios, los pagos, los pedidos, la posición del repartidor, la sesión del
dueño y la recuperación de contraseña vienen del servidor; la calle del mapa
la busca el servidor en OpenStreetMap; la foto la lee ML Kit en el celular.

---

## Antes de empezar (una sola vez)

1. **Cuenta de Mercado Pago Developers**: <https://www.mercadopago.com.ar/developers>
   → *Tus integraciones* → *Crear aplicación* (Checkout Pro).
   - En **Credenciales de prueba** copiá el *Access Token* (empieza con
     `TEST-` o `APP_USR-`).
   - En **Cuentas de prueba** creá un *vendedor* y un *comprador*. Con el
     comprador se paga usando las
     [tarjetas de prueba](https://www.mercadopago.com.ar/developers/es/docs/checkout-pro/additional-content/your-integrations/test/cards).
2. **Correo para los códigos de recuperación** (`SMTP_URL`). Con Gmail: activá
   la verificación en dos pasos, creá una *contraseña de aplicación* y usá
   `smtps://tu.correo@gmail.com:CONTRASEÑA_DE_APP@smtp.gmail.com:465`.
3. *(Opcional)* **Firebase** para los push con la app cerrada: seguí
   [`NOTIFICACIONES.md`](NOTIFICACIONES.md). Sin Firebase todo funciona y
   "Mi pedido" muestra el estado igual; solo faltan los avisos con la app
   cerrada.

---

## 1. Real en la PC (mismo Wi-Fi)

### El servidor

```bash
cd backend
npm install
cp .env.example .env
```

Completá en `backend/.env`:

```ini
MODO=
MP_ACCESS_TOKEN=TEST-xxxxxxxx          # credencial DE PRUEBA
MP_SANDBOX=true
DUENO_EMAIL=ceferino@tucorreo.com
DUENO_CLAVE=una-clave-larga
REPARTIDOR_EMAIL=repartidor@tucorreo.com
REPARTIDOR_CLAVE=otra-clave-larga
SMTP_URL=smtps://...
CONTACTO_MAPAS=tu.correo@gmail.com
SIMULAR_REPARTO=false
```

`MODO` queda vacío porque en la PC no hay https: Mercado Pago no puede
avisar por webhook, pero no hace falta, porque la app pregunta el estado del
pago cada pocos segundos (`GET /pagos/:id/estado`) y el servidor se lo
consulta a Mercado Pago.

```bash
npm run dev
```

Tiene que decir `escuchando en el puerto 3000`. Probá en el navegador de la
PC: <http://localhost:3000/salud> → `"mercadoPago": "real"`.

### La app

1. Averiguá la IP de la PC: en Windows `ipconfig` → *Dirección IPv4*
   (por ejemplo `192.168.0.10`).
2. `copy config\local.example.json config\local.json` y poné esa IP.
3. El celular tiene que estar en **el mismo Wi-Fi** que la PC. Si Windows
   pregunta por el firewall al arrancar Node, elegí **Permitir** en redes
   privadas.
4. Conectá el celular por USB y:

```bash
flutter run --dart-define-from-file=config/local.json
```

o en VS Code: **Ejecutar y depurar** → *Real: servidor en mi PC*.

Para dejarlo instalado como APK:

```bash
flutter build apk --release --dart-define-from-file=config/local.json
flutter install --release
```

Como la URL empieza con `http://`, ese APK permite conexiones sin cifrar
(solo ese). El APK que apunta al servidor publicado no las permite.

### Qué probar

| Quién | Qué hacer | Qué tiene que pasar |
|---|---|---|
| Cliente | Agregar productos, tocar el mapa, pagar con tarjeta de prueba | Se abre Mercado Pago de prueba; al volver, "Pago aprobado" |
| Dueño | Ingresar con `DUENO_EMAIL`, cambiar un precio | El cliente ve el precio nuevo |
| Dueño | "Cargar producto con una foto" | Pide permiso de cámara, lee el envase, el dueño pone el precio |
| Repartidor | Ingresar con `REPARTIDOR_EMAIL` en **otro** celular, elegir el pedido | Pide permiso de ubicación; el cliente ve la bici moverse |
| Cualquiera | "¿Olvidaste tu contraseña?" | Llega el código por mail |

---

## 2. Real publicado (Render, gratis)

### Publicar el servidor

1. Creá una cuenta en <https://render.com> con GitHub.
2. **New → Blueprint** → elegí el repositorio `ProgAppCelu`. Render lee
   [`render.yaml`](../render.yaml) y arma el servicio
   `freshmarket-backend` con `MODO=produccion`.
3. Completá las variables que pide (son secretas, no van en el repo):
   `MP_ACCESS_TOKEN`, `MP_WEBHOOK_SECRET`, `MP_SANDBOX`, `DUENO_*`,
   `REPARTIDOR_*`, `SMTP_URL`, `CONTACTO_MAPAS` y, si querés, `GEMINI_API_KEY`.
   `SECRETO_SESION` lo genera Render solo.
4. Cuando termine, Render te da la dirección, por ejemplo
   `https://freshmarket-backend.onrender.com`. Cargala en `URL_PUBLICA` y
   guardá (se vuelve a publicar solo).
5. En Mercado Pago → *Tu integración* → **Webhooks**: URL
   `https://…onrender.com/webhooks/mercadopago`, evento **Pagos**. Copiá la
   *clave secreta* a `MP_WEBHOOK_SECRET`.
6. Abrí `https://…onrender.com/salud`: tiene que decir `"modo": "produccion"`
   y `"mercadoPago": "real"`.

Con `MODO=produccion` **el servidor no arranca si falta algo** y en el log
de Render dice qué falta (`src/configuracion.js`). Así nunca queda
publicado un servidor que parece andar pero cobra de mentira.

### Compilar la app para ese servidor

```bash
copy config\produccion.example.json config\produccion.json
# poner la dirección de Render
flutter build apk --release --dart-define-from-file=config/produccion.json
```

`config/produccion.json` sí se sube al repo (la dirección es pública), así
todo el equipo compila contra el mismo servidor.

### Límites del plan gratis (hay que saberlos)

- **Se duerme** después de 15 minutos sin uso: el primer pedido del día
  tarda unos 50 segundos en contestar. La app espera 10 segundos por
  llamada y muestra "Reintentar".
- **La base SQLite se borra** cada vez que Render vuelve a publicar o
  reinicia el servicio (el disco del plan gratis no es permanente). Para
  datos que duren hace falta un disco persistente (plan pago, `RUTA_BD` en
  ese disco) o una base administrada.
- Para cobrar de verdad: credenciales de **producción** de Mercado Pago y
  `MP_SANDBOX=false`.

---

## Qué sigue siendo opcional

| Falta | Qué pasa |
|---|---|
| Firebase (`google-services.json` y `FIREBASE_CREDENCIALES`) | No hay push con la app cerrada. "Mi pedido" sigue mostrando el estado. |
| `GEMINI_API_KEY` | La foto se lee en el celular con ML Kit (por defecto). Para usar Gemini: `"IA_EN_SERVIDOR": true` en el JSON de config. |
| iOS | Hace falta una Mac (ver `PUBLICACION.md`). |
