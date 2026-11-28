/// Qué respondió el celular al pedir el GPS.
///
/// Está en el dominio (y no en el servicio) porque lo usan los ViewModels
/// para mostrar mensajes, y un ViewModel no debe conocer la capa de
/// servicios.
enum PermisoUbicacion {
  concedido,

  /// Dijo que no, pero se le puede volver a preguntar.
  denegado,

  /// Dijo que no para siempre: el sistema ya no pregunta. Hay que
  /// activarlo en Ajustes > Apps > FreshMarket > Permisos.
  denegadoParaSiempre,

  /// El permiso está, pero la ubicación del celular está apagada.
  gpsApagado;

  /// Se resuelve desde Ajustes (de la app o de la ubicación del celular).
  bool get hayQueIrAAjustes =>
      this == PermisoUbicacion.denegadoParaSiempre ||
      this == PermisoUbicacion.gpsApagado;
}
