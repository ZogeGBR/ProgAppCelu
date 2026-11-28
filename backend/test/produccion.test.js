// Modo producción: nada simulado y no arranca si falta configuración.
import assert from 'node:assert/strict';
import { after, before, describe, test } from 'node:test';

import { crearApp } from '../src/app.js';
import { crearCorreo } from '../src/correo.js';
import { modoDe, OBLIGATORIAS, revisarProduccion } from '../src/configuracion.js';

const completa = {
  MODO: 'produccion',
  MP_ACCESS_TOKEN: 'APP_USR-123',
  MP_WEBHOOK_SECRET: 'secreto-webhook',
  URL_PUBLICA: 'https://freshmarket.onrender.com',
  SECRETO_SESION: 'x'.repeat(64),
  DUENO_EMAIL: 'ceferino@freshmarket.test',
  DUENO_CLAVE: 'clave-dueno-1',
  REPARTIDOR_EMAIL: 'tobias@freshmarket.test',
  REPARTIDOR_CLAVE: 'clave-reparto-1',
  SMTP_URL: 'smtps://usuario:clave@smtp.ejemplo.com:465',
  CONTACTO_MAPAS: 'ceferino@freshmarket.test',
};

describe('revisarProduccion', () => {
  test('con todo completo se puede arrancar', () => {
    const { errores } = revisarProduccion(completa);
    assert.deepEqual(errores, []);
  });

  test('sin nada, avisa cada variable obligatoria que falta', () => {
    const { errores } = revisarProduccion({ MODO: 'produccion' });
    assert.equal(errores.length, OBLIGATORIAS.length);
    assert.ok(errores.some((error) => error.includes('MP_ACCESS_TOKEN')));
  });

  test('la URL pública tiene que ser https', () => {
    const { errores } = revisarProduccion({ ...completa, URL_PUBLICA: 'http://192.168.0.10:3000' });
    assert.ok(errores.some((error) => error.includes('https://')));
  });

  test('rechaza secretos y contraseñas cortos', () => {
    const { errores } = revisarProduccion({
      ...completa,
      SECRETO_SESION: 'corto',
      DUENO_CLAVE: '123',
    });
    assert.equal(errores.length, 2);
  });

  test('no acepta simulaciones', () => {
    const { errores } = revisarProduccion({
      ...completa,
      GEOCODIFICACION: 'simulado',
      SIMULAR_REPARTO: 'true',
    });
    assert.equal(errores.length, 2);
  });

  test('los pagos de prueba y lo opcional son avisos, no errores', () => {
    const { errores, avisos } = revisarProduccion({ ...completa, MP_SANDBOX: 'true' });
    assert.deepEqual(errores, []);
    assert.ok(avisos.some((aviso) => aviso.includes('PRUEBA')));
    assert.ok(avisos.some((aviso) => aviso.includes('FIREBASE_CREDENCIALES')));
  });

  test('el modo es demo salvo que diga produccion', () => {
    assert.equal(modoDe({}), 'demo');
    assert.equal(modoDe({ MODO: 'demo' }), 'demo');
    assert.equal(modoDe({ MODO: ' Produccion ' }), 'produccion');
  });
});

describe('servidor en modo producción', () => {
  let servidor;
  let url;
  let tokenDueno;
  const DUENO = { email: completa.DUENO_EMAIL, clave: completa.DUENO_CLAVE };

  before(async () => {
    servidor = crearApp({
      modo: 'produccion',
      usuariosIniciales: [{ ...DUENO, nombre: 'Don Ceferino', rol: 'dueno' }],
      geocodificacion: 'simulado',
      correo: crearCorreo(),
    }).listen(0);
    await new Promise((resolver) => servidor.once('listening', resolver));
    url = `http://localhost:${servidor.address().port}`;
    const respuesta = await fetch(`${url}/sesiones`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(DUENO),
    });
    tokenDueno = (await respuesta.json()).token;
  });

  after(() => servidor.close());

  test('/salud dice que está en producción', async () => {
    const salud = await (await fetch(`${url}/salud`)).json();
    assert.equal(salud.modo, 'produccion');
  });

  test('sin Gemini no inventa una etiqueta de ejemplo', async () => {
    const respuesta = await fetch(`${url}/ia/etiqueta`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        authorization: `Bearer ${tokenDueno}`,
      },
      body: JSON.stringify({ imagenBase64: 'aGVsbG8=', tipo: 'image/jpeg' }),
    });
    assert.equal(respuesta.status, 503);
  });

  test('no existe la página de pago simulado', async () => {
    const respuesta = await fetch(`${url}/pago/simulado/cualquiera`);
    assert.equal(respuesta.status, 404);
  });
});
