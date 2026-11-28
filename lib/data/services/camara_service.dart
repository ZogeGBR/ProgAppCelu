import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../domain/models/error_de_foto.dart';
import '../../domain/models/estado_permiso.dart';

export '../../domain/models/estado_permiso.dart';

/// Saca una foto con la cámara del celular (o la elige de la galería).
abstract interface class CamaraService {
  /// Pide el permiso de la cámara ANTES de abrirla, así la app puede
  /// explicar qué pasa si dice que no (y ofrecer Ajustes si lo negó para
  /// siempre). La galería no necesita permiso: Android 13+ y iOS 14+
  /// usan el selector del sistema, que solo entrega la foto elegida.
  Future<EstadoPermiso> pedirPermisoCamara();

  /// Abre Ajustes > Apps > FreshMarket, donde se activan los permisos.
  /// False si el sistema no pudo abrirlos.
  Future<bool> abrirAjustes();

  /// La foto, o null si la persona canceló.
  /// Si algo falla de verdad, lanza [ErrorDeFoto].
  Future<Uint8List?> tomarFoto({bool deGaleria = false});

  /// Con poca memoria, Android puede cerrar la app mientras la cámara está
  /// abierta: al volver, la app arranca de cero. image_picker guarda esa
  /// foto y la entrega acá. Null si no había nada que recuperar.
  Future<Uint8List?> recuperarPerdida();
}

class CamaraServiceImagePicker implements CamaraService {
  CamaraServiceImagePicker({ImagePicker? selector})
      : _selector = selector ?? ImagePicker();

  final ImagePicker _selector;

  @override
  Future<EstadoPermiso> pedirPermisoCamara() async {
    // En iOS el sistema pregunta solo al abrir la cámara (con el texto de
    // NSCameraUsageDescription) y image_picker avisa si lo negaron
    // (camera_access_denied). En la web no hay permiso que pedir.
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return EstadoPermiso.concedido;
    }
    var estado = await Permission.camera.status;
    // Solo se pregunta si todavía se puede: si lo negó para siempre, el
    // sistema ya no muestra la pregunta y request() volvería enseguida.
    if (estado.isDenied) estado = await Permission.camera.request();
    return traducir(estado);
  }

  @override
  Future<bool> abrirAjustes() => openAppSettings();

  /// De permission_handler al dominio (patrón Adapter).
  static EstadoPermiso traducir(PermissionStatus estado) => switch (estado) {
        PermissionStatus.granted ||
        PermissionStatus.limited ||
        PermissionStatus.provisional =>
          EstadoPermiso.concedido,
        PermissionStatus.permanentlyDenied => EstadoPermiso.denegadoParaSiempre,
        PermissionStatus.restricted => EstadoPermiso.restringido,
        PermissionStatus.denied => EstadoPermiso.denegado,
      };

  // Fotos chicas: alcanzan para reconocer el producto y viajan rápido
  // aunque la conexión sea mala (una foto entera pesa entre 3 y 8 MB).
  static const _anchoMaximo = 1024.0;
  static const _calidad = 80;

  @override
  Future<Uint8List?> tomarFoto({bool deGaleria = false}) async {
    final XFile? archivo;
    try {
      archivo = await _selector.pickImage(
        source: deGaleria ? ImageSource.gallery : ImageSource.camera,
        maxWidth: _anchoMaximo,
        imageQuality: _calidad,
      );
    } on PlatformException catch (error) {
      throw ErrorDeFoto(mensajePara(error.code, deGaleria: deGaleria));
    }
    if (archivo == null) return null; // Canceló: no es un error.
    return archivo.readAsBytes();
  }

  @override
  Future<Uint8List?> recuperarPerdida() async {
    // Solo Android cierra la app así; en las demás plataformas no existe.
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    final respuesta = await _selector.retrieveLostData();
    if (respuesta.isEmpty) return null;
    final archivo = respuesta.file;
    if (archivo == null) return null;
    return archivo.readAsBytes();
  }

  /// Lo que lee la persona según el código de error de la plataforma.
  static String mensajePara(String codigo, {required bool deGaleria}) =>
      switch (codigo) {
        'camera_access_denied' => 'No tenemos permiso para usar la cámara. '
            'Podés darlo en Ajustes > Apps > FreshMarket > Permisos.',
        'photo_access_denied' => 'No tenemos permiso para ver tus fotos. '
            'Podés darlo en Ajustes > Apps > FreshMarket > Permisos.',
        'no_available_camera' => 'Este dispositivo no tiene una cámara '
            'disponible. Probá con una foto guardada.',
        _ => deGaleria
            ? 'No pudimos abrir tus fotos. Probá de nuevo.'
            : 'No pudimos abrir la cámara. Probá de nuevo.',
      };
}
