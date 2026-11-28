// Punto de entrada: lee la configuración del entorno y levanta el servidor.
//
//   cp .env.example .env   (completar las claves)
//   npm run dev            (= node --env-file=.env src/server.js)
//
// En el hosting las variables se cargan en su panel y se arranca con
// `npm start`. Con MODO=produccion el servidor revisa que no falte nada y,
// si falta, NO arranca (ver configuracion.js).
import { crearApp } from './app.js';
import { modoDe, revisarProduccion } from './configuracion.js';
import { crearPush } from './push.js';

const puerto = Number(process.env.PORT ?? 3000);
const modo = modoDe(process.env);

if (modo === 'produccion') {
  const { errores, avisos } = revisarProduccion(process.env);
  for (const aviso of avisos) console.warn(`Aviso: ${aviso}`);
  if (errores.length > 0) {
    console.error('No se puede arrancar en producción:');
    for (const error of errores) console.error(`  - ${error}`);
    console.error('Completá esas variables (ver backend/.env.example).');
    process.exit(1);
  }
} else {
  console.log('Modo demo: lo que falta se simula. Para clientes reales, MODO=produccion.');
}

// Notificaciones push: con FIREBASE_CREDENCIALES se mandan por Firebase;
// sin eso, se muestran en la consola.
const push = await crearPush({ credenciales: process.env.FIREBASE_CREDENCIALES });

const app = crearApp({
  modo,
  push,
  // Por ejemplo FUNCIONES_APAGADAS=pagoEnEfectivo,cargaConFoto
  funcionesApagadas: (process.env.FUNCIONES_APAGADAS ?? '')
    .split(',')
    .map((nombre) => nombre.trim())
    .filter(Boolean),
  // Cupo de pedidos (ver src/cupo.js): por defecto 100 por día y 100 por minuto.
  maxPedidosPorDia: Number(process.env.MAX_PEDIDOS_POR_DIA ?? 100),
  maxPedidosPorMinuto: Number(process.env.MAX_PEDIDOS_POR_MINUTO ?? 100),
  mpAccessToken: process.env.MP_ACCESS_TOKEN,
  mpSandbox: process.env.MP_SANDBOX === 'true',
  mpWebhookSecret: process.env.MP_WEBHOOK_SECRET,
  geminiApiKey: process.env.GEMINI_API_KEY,
  geminiModelo: process.env.GEMINI_MODELO,
  urlPublica: process.env.URL_PUBLICA,
  // Las cuentas se crean la primera vez; después la contraseña se cambia
  // desde la app ("¿Olvidaste tu contraseña?") y el .env ya no manda.
  usuariosIniciales: [
    {
      email: process.env.DUENO_EMAIL,
      clave: process.env.DUENO_CLAVE,
      nombre: 'Don Ceferino',
      rol: 'dueno',
    },
    {
      email: process.env.REPARTIDOR_EMAIL,
      clave: process.env.REPARTIDOR_CLAVE,
      nombre: 'Repartidor',
      rol: 'repartidor',
    },
  ],
  smtpUrl: process.env.SMTP_URL,
  remitenteCorreo: process.env.CORREO_REMITENTE,
  googleMapsApiKey: process.env.GOOGLE_MAPS_API_KEY,
  contactoMapas: process.env.CONTACTO_MAPAS,
  geocodificacion: process.env.GEOCODIFICACION ?? 'nominatim',
  rutaBd: process.env.RUTA_BD ?? 'freshmarket.db',
  secretoSesion: process.env.SECRETO_SESION || undefined,
  // Sin definir, se simula solo si Mercado Pago también está simulado.
  simularReparto: process.env.SIMULAR_REPARTO
    ? process.env.SIMULAR_REPARTO === 'true'
    : undefined,
});

// 0.0.0.0: acepta conexiones de otros equipos (el celular en el mismo Wi-Fi,
// o el hosting), no solo de esta PC.
app.listen(puerto, '0.0.0.0', () => {
  console.log(`FreshMarket backend (${modo}) escuchando en el puerto ${puerto}`);
});
