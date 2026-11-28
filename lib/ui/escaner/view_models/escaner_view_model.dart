import 'package:flutter/foundation.dart';

import '../../../data/repositories/catalogo_repository.dart';
import '../../../data/repositories/etiquetado_repository.dart';
import '../../../domain/models/error_de_foto.dart';
import '../../../domain/models/estado_permiso.dart';
import '../../../domain/models/ficha_producto.dart';

/// Pasos de "Cargar producto con foto".
///
/// [sinPermiso]: la persona no dio permiso para la cámara. La pantalla
/// explica para qué hace falta y ofrece volver a pedirlo o abrir Ajustes.
enum PasoEscaner {
  inicio,
  sinPermiso,
  analizando,
  revisando,
  guardando,
  guardado,
  error,
}

/// Estado de la pantalla del dueño para cargar productos con una foto.
///
/// La IA solo propone: nada se guarda hasta que el dueño toca
/// "Guardar producto".
///
/// No avisa a nadie al guardar: el [CatalogoRepository] publica el
/// catálogo nuevo y "Comprar" y "Mi almacén" lo observan (patrón Observer).
class EscanerViewModel extends ChangeNotifier {
  EscanerViewModel({
    required EtiquetadoRepository etiquetado,
    required CatalogoRepository catalogo,
  })  : _etiquetado = etiquetado,
        _catalogo = catalogo;

  final EtiquetadoRepository _etiquetado;
  final CatalogoRepository _catalogo;

  PasoEscaner _paso = PasoEscaner.inicio;
  Uint8List? _foto;
  FichaProducto? _ficha;
  String? _ultimoGuardado;
  String? _mensajeError;
  String? _errorAlGuardar;
  EstadoPermiso _permisoCamara = EstadoPermiso.concedido;
  bool _eligiendoFoto = false;
  bool _descartado = false;

  PasoEscaner get paso => _paso;
  Uint8List? get foto => _foto;
  FichaProducto? get ficha => _ficha;
  String? get ultimoGuardado => _ultimoGuardado;
  bool get puedeGuardar => _ficha?.estaCompleta ?? false;

  /// Qué falló, en palabras para la persona (por ejemplo, "No tenemos
  /// permiso para usar la cámara"). Null si no hay un motivo conocido.
  String? get mensajeError => _mensajeError;

  /// Si falló el guardado, por qué. La ficha NO se pierde: el dueño sigue
  /// en la revisión y puede volver a tocar "Guardar producto".
  String? get errorAlGuardar => _errorAlGuardar;

  /// Negó la cámara para siempre: la pregunta del sistema ya no aparece y
  /// hay que activarla en Ajustes.
  bool get hayQueIrAAjustes => _permisoCamara.hayQueIrAAjustes;

  /// Mientras la cámara está abierta, o se analiza o guarda la foto, no se
  /// puede abrir otra vez (dos toques rápidos no abren dos cámaras).
  bool get estaOcupado =>
      _eligiendoFoto ||
      _paso == PasoEscaner.analizando ||
      _paso == PasoEscaner.guardando;

  /// Tres resultados posibles: una foto (se analiza), null (canceló: no
  /// pasa nada) o [ErrorDeFoto] (se muestra el motivo).
  ///
  /// Antes de abrir la cámara pide el permiso: si dice que no, pasa a
  /// [PasoEscaner.sinPermiso] en vez de abrir una cámara que no va a andar.
  Future<void> sacarFoto({bool deGaleria = false}) async {
    if (estaOcupado) return; // Doble toque: ya hay una cámara abierta.
    _eligiendoFoto = true;
    final Uint8List? foto;
    try {
      if (!deGaleria) {
        _permisoCamara = await _etiquetado.pedirPermisoCamara();
        if (!_permisoCamara.estaConcedido) {
          _cambiarPaso(PasoEscaner.sinPermiso);
          return;
        }
      }
      foto = await _etiquetado.tomarFoto(deGaleria: deGaleria);
    } on ErrorDeFoto catch (error) {
      _mostrarError(error.mensaje);
      return;
    } on Exception {
      _mostrarError(null);
      return;
    } finally {
      _eligiendoFoto = false;
    }
    if (foto == null) return; // Canceló la cámara: no pasa nada.
    await _analizar(foto);
  }

  /// Abre Ajustes > Apps > FreshMarket. Al volver, el dueño toca "Sacar
  /// foto" y se vuelve a consultar el permiso.
  Future<void> abrirAjustes() async {
    try {
      await _etiquetado.abrirAjustes();
    } on Exception {
      // Si el sistema no los abre, el texto de la pantalla dice dónde están.
    }
  }

  /// Se llama al abrir la app: si Android la cerró con la cámara abierta,
  /// la foto no se pierde y el dueño sigue donde estaba.
  Future<void> recuperarFotoPerdida() async {
    if (estaOcupado) return;
    final Uint8List? foto;
    try {
      foto = await _etiquetado.recuperarFotoPerdida();
    } on Exception {
      return; // No había nada que recuperar: la app sigue normal.
    }
    if (foto != null) await _analizar(foto);
  }

  Future<void> _analizar(Uint8List foto) async {
    _foto = foto;
    _ficha = null;
    _mensajeError = null;
    _cambiarPaso(PasoEscaner.analizando);
    try {
      _ficha = await _etiquetado.armarFicha(foto);
      _cambiarPaso(PasoEscaner.revisando);
    } on Exception {
      _mostrarError(null);
    }
  }

  void _mostrarError(String? mensaje) {
    _mensajeError = mensaje;
    _cambiarPaso(PasoEscaner.error);
  }

  void cambiarNombre(String nombre) => _editar(nombre: nombre);

  void cambiarCategoria(String categoria) => _editar(categoria: categoria);

  /// Recibe el texto que escribió el dueño ("3.200", "3200", "$3200").
  void cambiarPrecio(String texto) {
    final soloDigitos = texto.replaceAll(RegExp('[^0-9]'), '');
    _editar(precio: double.tryParse(soloDigitos) ?? 0);
  }

  /// Inicial (revisando) → guardando → guardado, o de vuelta a revisando
  /// con [errorAlGuardar] si falló: así no se pierde lo que cargó el dueño.
  Future<void> guardar() async {
    final ficha = _ficha;
    if (ficha == null || !ficha.estaCompleta) return;
    if (estaOcupado) return; // Doble toque en "Guardar producto".

    _errorAlGuardar = null;
    _cambiarPaso(PasoEscaner.guardando);
    try {
      final producto = await _catalogo.agregarProducto(ficha);
      _ultimoGuardado = producto.nombre;
      _cambiarPaso(PasoEscaner.guardado);
    } on Exception {
      _errorAlGuardar = 'No pudimos guardar el producto. '
          'Revisá la conexión y tocá "Guardar producto" otra vez.';
      _cambiarPaso(PasoEscaner.revisando);
    }
  }

  void empezarDeNuevo() {
    _foto = null;
    _ficha = null;
    _mensajeError = null;
    _errorAlGuardar = null;
    _cambiarPaso(PasoEscaner.inicio);
  }

  void _editar({String? nombre, String? categoria, double? precio}) {
    final ficha = _ficha;
    if (ficha == null) return;
    _ficha = ficha.copiarCon(
      nombre: nombre,
      categoria: categoria,
      precio: precio,
    );
    if (!_descartado) notifyListeners();
  }

  void _cambiarPaso(PasoEscaner paso) {
    _paso = paso;
    if (!_descartado) notifyListeners();
  }

  @override
  void dispose() {
    _descartado = true;
    super.dispose();
  }
}
