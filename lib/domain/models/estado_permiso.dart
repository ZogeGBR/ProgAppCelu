/// Qué respondió el celular al pedir un permiso (cámara, notificaciones).
///
/// Está en el dominio (y no en el servicio) porque lo usan los ViewModels
/// para decidir qué mostrar, y un ViewModel no debe conocer la capa de
/// servicios. La ubicación tiene su propio enum, [PermisoUbicacion],
/// porque además puede tener el GPS apagado.
enum EstadoPermiso {
  /// Dio permiso: se puede seguir.
  concedido,

  /// Dijo que no, pero se le puede volver a preguntar.
  denegado,

  /// Dijo que no y marcó "No volver a preguntar" (o lo negó dos veces en
  /// Android): el sistema ya no muestra la pregunta. La única salida es
  /// que lo active en Ajustes, así que la app ofrece abrirlos.
  denegadoParaSiempre,

  /// El dispositivo no lo permite (control parental, perfil de trabajo).
  restringido;

  bool get estaConcedido => this == EstadoPermiso.concedido;

  /// Solo se puede resolver desde Ajustes del celular.
  bool get hayQueIrAAjustes =>
      this == EstadoPermiso.denegadoParaSiempre ||
      this == EstadoPermiso.restringido;
}
