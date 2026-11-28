# Configuración de la app por entorno

La app lee una sola variable al compilar: `URL_BACKEND`, la dirección del
servidor. Se pasa con `--dart-define-from-file`, así nadie la escribe a mano.

| Archivo | Para qué | ¿Se sube al repo? |
|---|---|---|
| *(ninguno)* | **Demo**: sin servidor. Pago y pedidos simulados; mapa, ruta y foto reales | — |
| `local.json` | **Real en la PC**: el backend corre en tu computadora y el celular está en el mismo Wi-Fi | No (tiene tu IP) |
| `produccion.json` | **Real publicado**: el backend en Render, con https | Sí, cuando exista |

## Cómo se arma

```bash
# 1. Copiar el ejemplo y poner la IP de tu PC (ipconfig en Windows).
cp config/local.example.json config/local.json

# 2. Correr la app apuntando a ese servidor.
flutter run --dart-define-from-file=config/local.json

# 3. O compilar el APK.
flutter build apk --release --dart-define-from-file=config/local.json
```

En VS Code no hace falta escribir nada: **Ejecutar y depurar** (F5) ofrece
"Demo", "Real: servidor en mi PC" y "Real: servidor publicado"
(`.vscode/launch.json`).

## Seguridad

- Acá **no va ninguna clave**: lo que se compila dentro del APK se puede
  leer. Las claves de Mercado Pago, Gemini y Firebase viven solo en el
  servidor (`backend/.env` o el panel de Render).
- http sin cifrar solo se permite si `URL_BACKEND` empieza con `http://`
  (el servidor de tu PC). Con `https://` el APK no acepta conexiones sin
  cifrar (`android/app/build.gradle.kts`).

Guía completa, paso a paso: [`docs/MODO_REAL.md`](../docs/MODO_REAL.md).
