import 'package:flutter/material.dart';

/// Pantalla para cuando falta un permiso (cámara, ubicación...).
///
/// Explica en palabras simples para qué hace falta y ofrece la única
/// salida que sirve en cada caso:
/// - si todavía se puede preguntar: "Dar permiso" (vuelve a preguntar);
/// - si lo negó para siempre: "Abrir Ajustes", porque el sistema ya no
///   muestra la pregunta.
class VistaPermiso extends StatelessWidget {
  const VistaPermiso({
    super.key,
    required this.icono,
    required this.titulo,
    required this.paraQue,
    required this.hayQueIrAAjustes,
    required this.onPedir,
    required this.onAbrirAjustes,
    this.textoAjustes =
        'Tocá "Abrir Ajustes", entrá a Permisos y activalo. Después volvé '
            'a la app.',
    this.onAhoraNo,
  });

  final IconData icono;
  final String titulo;

  /// Para qué se usa, en una frase ("para sacarle una foto al producto").
  final String paraQue;
  final bool hayQueIrAAjustes;
  final VoidCallback onPedir;
  final VoidCallback onAbrirAjustes;

  /// Qué hacer en Ajustes. Cambia, por ejemplo, si lo que falta es prender
  /// la ubicación del celular.
  final String textoAjustes;
  final VoidCallback? onAhoraNo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final onAhoraNo = this.onAhoraNo;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(icono, size: 80, color: tema.colorScheme.primary),
            const SizedBox(height: 16),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: tema.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              hayQueIrAAjustes ? '$paraQue $textoAjustes' : paraQue,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            if (hayQueIrAAjustes)
              FilledButton.icon(
                onPressed: onAbrirAjustes,
                icon: const Icon(Icons.settings),
                label: const Text('Abrir Ajustes'),
              )
            else
              FilledButton.icon(
                onPressed: onPedir,
                icon: const Icon(Icons.lock_open),
                label: const Text('Dar permiso'),
              ),
            if (onAhoraNo != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onAhoraNo,
                child: const Text('Ahora no'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
