# Documentación de FreshMarket

## Para entender la app

| Documento | Qué tiene |
|---|---|
| [`ARQUITECTURA.md`](ARQUITECTURA.md) | Capas (MVVM), clases, modelos, las dos bases (servidor y celular), cámara, recorrido de la bici y tope de pedidos, con diagramas en Mermaid |
| [`diagramas/`](diagramas/) | Los mismos diagramas en PNG |
| [`GUIA_PATRONES.md`](GUIA_PATRONES.md) | Cada patrón (Repository, Observer, Strategy, Factory, Adapter, DAO…) explicado con el código |
| [`TEORIA_CAMARA_Y_PERSISTENCIA.md`](TEORIA_CAMARA_Y_PERSISTENCIA.md) | Cámara, preferencias, SQLite y datos en la nube, comparados con los apuntes |
| [`NOTIFICACIONES.md`](NOTIFICACIONES.md) | Push con Firebase: los 4 casos y cómo configurarlo |

## Para correrla

| Documento | Qué tiene |
|---|---|
| [`MODO_REAL.md`](MODO_REAL.md) | Demo, real en la PC y real publicado en Render, paso a paso |
| [`../config/README.md`](../config/README.md) | `URL_BACKEND` por entorno (`--dart-define-from-file`) |
| [`GUIA_APK_DESDE_CERO.md`](GUIA_APK_DESDE_CERO.md) ([PDF](GUIA_APK_DESDE_CERO.pdf)) | Instalar todo en Windows, compilar e instalar el APK |
| [`CELULAR_REAL.md`](CELULAR_REAL.md) | Probar en un celular Android con el backend de la PC |
| [`PUBLICACION.md`](PUBLICACION.md) | Firma, App Bundle, Play Store y iOS |

## Para la evaluación

| Documento | Qué tiene |
|---|---|
| [`RUBRICA.md`](RUBRICA.md) | Los 18 criterios: qué mostrar y dónde está |
| [`AUDITORIA_FINAL.md`](AUDITORIA_FINAL.md) ([PDF](AUDITORIA_FINAL.pdf)) | Revisión de MVC, criterios y requerimientos, con evidencia |
| [`DEMO_Y_DEFENSA.md`](DEMO_Y_DEFENSA.md) | Recorrido de la app, plan B y preguntas probables |
| [`evidencias/`](evidencias/) | Capturas de `pub get`, `analyze` y `test` |

## Historia del proyecto

Informes con fecha: cuentan el estado en ese momento (cada uno avisa qué
cambió después).

| Documento | Qué tiene |
|---|---|
| [`informes/INFORME_MEJORAS.md`](informes/INFORME_MEJORAS.md) | De la versión 2 a la 3: diagnóstico, refactorings y prueba de carga |
| [`informes/INFORME_CAMBIOS_07-11.md`](informes/INFORME_CAMBIOS_07-11.md) | Lo que pidió la profesora el 07/11 y cómo se resolvió |
| [`informes/INFORME_TEORIA_Y_PATRONES.md`](informes/INFORME_TEORIA_Y_PATRONES.md) | Teoría de la materia: qué se usa, dónde y por qué |
| [`informes/EXPLICACION_CODIGO.md`](informes/EXPLICACION_CODIGO.md) | Recorrido archivo por archivo de la versión 2 |
