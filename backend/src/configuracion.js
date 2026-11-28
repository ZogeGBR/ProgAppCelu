// Revisa la configuración antes de arrancar en producción.
//
// En modo demo (MODO vacío o "demo") el servidor completa lo que falta con
// simulaciones: pagos de prueba, una etiqueta de ejemplo para la foto, el
// repartidor que se mueve solo y los mails en la consola. Sirve para clase y
// para las pruebas.
//
// En MODO=produccion NO hay nada simulado: si falta algo que hace falta para
// atender clientes de verdad, el servidor no arranca y dice qué falta. Así
// nunca queda publicado un servidor que "parece" andar pero cobra de mentira.

/** Lo que tiene que estar sí o sí para atender clientes de verdad. */
export const OBLIGATORIAS = [
  ['MP_ACCESS_TOKEN', 'el token de Mercado Pago (Tu integración > Credenciales)'],
  ['MP_WEBHOOK_SECRET', 'la clave secreta de webhooks de Mercado Pago'],
  ['URL_PUBLICA', 'la dirección https del servidor (la da el hosting)'],
  ['SECRETO_SESION', 'un texto largo y al azar para firmar las sesiones'],
  ['DUENO_EMAIL', 'el email del dueño'],
  ['DUENO_CLAVE', 'la contraseña inicial del dueño'],
  ['REPARTIDOR_EMAIL', 'el email del repartidor'],
  ['REPARTIDOR_CLAVE', 'la contraseña inicial del repartidor'],
  ['SMTP_URL', 'el correo que manda el código para recuperar la contraseña'],
  ['CONTACTO_MAPAS', 'un email de contacto (lo pide OpenStreetMap)'],
];

/** Opcionales: sin ellas el servidor anda, pero sin esa función. */
export const OPCIONALES = [
  [
    'FIREBASE_CREDENCIALES',
    'sin notificaciones push: la app sigue mostrando el estado en "Mi pedido"',
  ],
  [
    'GEMINI_API_KEY',
    'la foto se lee en el celular con ML Kit (la app no necesita el servidor para eso)',
  ],
];

export const LARGO_MINIMO_SECRETO = 32;
export const LARGO_MINIMO_CLAVE = 8;

/** "produccion" o "demo". */
export function modoDe(env) {
  return (env.MODO ?? '').trim().toLowerCase() === 'produccion' ? 'produccion' : 'demo';
}

/**
 * Qué está mal para producción. Lista vacía = se puede arrancar.
 * @returns {{ errores: string[], avisos: string[] }}
 */
export function revisarProduccion(env) {
  const errores = [];
  const avisos = [];
  const valor = (clave) => (env[clave] ?? '').trim();

  for (const [clave, queEs] of OBLIGATORIAS) {
    if (!valor(clave)) errores.push(`Falta ${clave}: ${queEs}.`);
  }

  const url = valor('URL_PUBLICA');
  if (url && !url.startsWith('https://')) {
    errores.push('URL_PUBLICA tiene que empezar con https:// (Mercado Pago no avisa a http).');
  }
  if (valor('MP_SANDBOX') === 'true') {
    avisos.push('MP_SANDBOX=true: los pagos son de PRUEBA (tarjetas de test).');
  }
  const secreto = valor('SECRETO_SESION');
  if (secreto && secreto.length < LARGO_MINIMO_SECRETO) {
    errores.push(`SECRETO_SESION tiene que tener ${LARGO_MINIMO_SECRETO} caracteres o más.`);
  }
  for (const clave of ['DUENO_CLAVE', 'REPARTIDOR_CLAVE']) {
    const contrasena = valor(clave);
    if (contrasena && contrasena.length < LARGO_MINIMO_CLAVE) {
      errores.push(`${clave} tiene que tener ${LARGO_MINIMO_CLAVE} caracteres o más.`);
    }
  }
  if ((env.GEOCODIFICACION ?? '').trim() === 'simulado') {
    errores.push('GEOCODIFICACION=simulado no sirve en producción: dejalo vacío o "nominatim".');
  }
  if (valor('SIMULAR_REPARTO') === 'true') {
    errores.push('SIMULAR_REPARTO=true no sirve en producción: el repartidor manda su GPS.');
  }

  for (const [clave, queFalta] of OPCIONALES) {
    if (!valor(clave)) avisos.push(`Sin ${clave}: ${queFalta}.`);
  }
  return { errores, avisos };
}
