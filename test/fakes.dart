// Servicios falsos para las pruebas.
//
// Funcionan gracias a la inyección de dependencias: los repositorios
// reciben sus servicios por el constructor, así que acá se les pasa
// una versión que responde al instante y sin internet.
import 'dart:async';
import 'dart:typed_data';

import 'package:freshmarket_app/data/services/avisos_service.dart';
import 'package:freshmarket_app/data/services/camara_service.dart';
import 'package:freshmarket_app/data/services/catalogo_service.dart';
import 'package:freshmarket_app/data/services/etiquetado_service.dart';
import 'package:freshmarket_app/data/services/geocodificacion_service.dart';
import 'package:freshmarket_app/data/services/notificacion_local_service.dart';
import 'package:freshmarket_app/data/services/push_service.dart';
import 'package:freshmarket_app/data/services/api_client.dart';
import 'package:freshmarket_app/data/services/pago_service.dart';
import 'package:freshmarket_app/data/services/reparto_service.dart';
import 'package:freshmarket_app/data/services/seguimiento_service.dart';
import 'package:freshmarket_app/data/services/sesion_service.dart';
import 'package:freshmarket_app/data/services/ubicacion_service.dart';
import 'package:freshmarket_app/domain/models/error_de_foto.dart';
import 'package:freshmarket_app/domain/models/aviso.dart';
import 'package:freshmarket_app/domain/models/posicion.dart';
import 'package:freshmarket_app/domain/models/producto.dart';

const yerba = Producto(
  id: 'p2',
  nombre: 'Yerba mate 1kg',
  precio: 3800,
  categoria: 'Almacén',
);
const leche = Producto(
  id: 'p3',
  nombre: 'Leche entera 1L',
  precio: 1500,
  categoria: 'Lácteos',
);
const queso = Producto(
  id: 'p6',
  nombre: 'Queso cremoso (kg)',
  precio: 6500,
  categoria: 'Lácteos',
);

class CatalogoServiceFalso implements CatalogoService {
  CatalogoServiceFalso({this.fallasAntesDeResponder = 0});

  int fallasAntesDeResponder;
  int llamadas = 0;
  final guardados = <Map<String, dynamic>>[];
  final productos = [yerba.toJson(), leche.toJson(), queso.toJson()];

  @override
  Future<List<Map<String, dynamic>>> obtenerProductos() async {
    llamadas++;
    if (fallasAntesDeResponder > 0) {
      fallasAntesDeResponder--;
      throw Exception('sin conexión');
    }
    return productos;
  }

  @override
  Future<Map<String, dynamic>> guardarProducto(
    Map<String, dynamic> datos,
  ) async {
    if (fallaAlGuardar) throw Exception('sin conexión');
    final nuevo = {...datos, 'id': 'nuevo-${guardados.length + 1}'};
    guardados.add(nuevo);
    return nuevo;
  }

  bool fallaAlGuardar = false;

  @override
  Future<Map<String, dynamic>> actualizarProducto(
    String id,
    Map<String, dynamic> cambios,
  ) async {
    if (fallaAlGuardar) throw Exception('sin conexión');
    final indice = productos.indexWhere((producto) => producto['id'] == id);
    productos[indice] = {...productos[indice], ...cambios};
    return productos[indice];
  }

  @override
  Future<void> eliminarProducto(String id) async {
    if (fallaAlGuardar) throw Exception('sin conexión');
    productos.removeWhere((producto) => producto['id'] == id);
  }
}

/// Dos cuentas: ceferino@x.com / clave-dueno y tobias@x.com / clave-reparto.
/// El código de recuperación correcto es 123456.
class SesionServiceFalso implements SesionService {
  bool sinConexion = false;
  final codigosPedidos = <String>[];
  final claves = <String, String>{
    'ceferino@x.com': 'clave-dueno',
    'tobias@x.com': 'clave-reparto',
  };

  @override
  Future<Map<String, dynamic>> ingresar(String email, String clave) async {
    if (sinConexion) throw Exception('sin conexión');
    if (claves[email] != clave) {
      throw const ApiException(401, 'Email o contraseña incorrectos.');
    }
    return email == 'ceferino@x.com'
        ? {'rol': 'dueno', 'token': 'token-dueno', 'nombre': 'Don Ceferino'}
        : {'rol': 'repartidor', 'token': 'token-reparto', 'nombre': 'Tobías'};
  }

  @override
  Future<void> solicitarCodigo(String email) async {
    if (sinConexion) throw Exception('sin conexión');
    codigosPedidos.add(email);
  }

  @override
  Future<void> confirmarCodigo({
    required String email,
    required String codigo,
    required String claveNueva,
  }) async {
    if (sinConexion) throw Exception('sin conexión');
    if (codigo != '123456' || !claves.containsKey(email)) {
      throw const ApiException(400, 'El código no es correcto.');
    }
    claves[email] = claveNueva;
  }
}

class RepartoServiceFalso implements RepartoService {
  bool falla = false;

  /// Cuántas veces se pidió la lista de pedidos.
  int consultas = 0;
  final posiciones = <Map<String, dynamic>>[];
  final entregados = <String>[];
  final pedidos = <Map<String, dynamic>>[
    {
      'id': 'r-1',
      'numero': 1005,
      'direccion': 'Belgrano 55',
      'destino': {'lat': -32.88, 'lng': -68.83},
      'total': 5300,
      'metodoPago': 'efectivo',
      'productos': ['1 × Yerba mate 1kg'],
    },
  ];

  @override
  Future<List<Map<String, dynamic>>> obtenerPedidos() async {
    consultas++;
    if (falla) throw Exception('sin conexión');
    return List.of(pedidos);
  }

  @override
  Future<void> enviarPosicion(Map<String, dynamic> posicion) async {
    if (falla) throw Exception('sin señal');
    posiciones.add(posicion);
  }

  @override
  Future<void> marcarEntregado(String pedidoId) async {
    if (falla) throw Exception('sin señal');
    entregados.add(pedidoId);
    pedidos.removeWhere((pedido) => pedido['id'] == pedidoId);
  }
}

/// Las pruebas deciden el permiso y cuándo se mueve el repartidor.
class UbicacionFalsa implements UbicacionService {
  UbicacionFalsa({this.permiso = PermisoUbicacion.concedido});

  PermisoUbicacion permiso;
  Posicion? actual = const Posicion(latitud: -32.89, longitud: -68.84);
  final _controlador = StreamController<Posicion>.broadcast();

  void mover(Posicion posicion) => _controlador.add(posicion);

  bool get hayQuienEscuche => _controlador.hasListener;

  @override
  Future<PermisoUbicacion> pedirPermiso() async => permiso;

  @override
  Future<Posicion?> posicionActual() async =>
      permiso == PermisoUbicacion.concedido ? actual : null;

  @override
  Stream<Posicion> seguir() => _controlador.stream;

  /// Qué Ajustes se abrieron: 'app' o 'ubicacion'.
  final ajustesAbiertos = <String>[];

  @override
  Future<bool> abrirAjustes() async {
    ajustesAbiertos.add('app');
    return true;
  }

  @override
  Future<bool> abrirAjustesDeUbicacion() async {
    ajustesAbiertos.add('ubicacion');
    return true;
  }
}

/// Responde "Calle <lat>" y cuenta cuántas veces le preguntaron. Con
/// [demoras] se puede hacer que una respuesta llegue más tarde que otra.
class GeocodificacionFalsa implements GeocodificacionService {
  int consultas = 0;
  bool falla = false;
  String? direccionFija;
  final demoras = <double, Duration>{};

  @override
  Future<Map<String, dynamic>> direccionDe(
    double latitud,
    double longitud,
  ) async {
    consultas++;
    final demora = demoras[latitud];
    if (demora != null) await Future<void>.delayed(demora);
    if (falla) throw Exception('sin conexión');
    return {'direccion': direccionFija ?? 'Calle $latitud'};
  }
}

/// Las pruebas deciden cuándo llega cada novedad del reparto.
class SeguimientoServiceFalso implements SeguimientoService {
  final _controlador = StreamController<Map<String, dynamic>>.broadcast();

  void emitir(Map<String, dynamic> novedad) => _controlador.add(novedad);

  void fallar() => _controlador.addError(Exception('sin señal'));

  @override
  Stream<Map<String, dynamic>> seguirPedido(
    String pedidoId, {
    Map<String, dynamic>? destino,
    DateTime? desde,
  }) {
    ultimoDestino = destino;
    ultimoDesde = desde;
    return _controlador.stream;
  }

  Map<String, dynamic>? ultimoDestino;
  DateTime? ultimoDesde;
}

class CamaraFalsa implements CamaraService {
  CamaraFalsa({this.foto, this.perdida});

  Uint8List? foto;

  /// La foto que "quedó" si Android cerró la app con la cámara abierta.
  Uint8List? perdida;

  /// Si no es null, tomarFoto falla con este error.
  ErrorDeFoto? error;

  int vecesAbierta = 0;

  @override
  Future<Uint8List?> tomarFoto({bool deGaleria = false}) async {
    vecesAbierta++;
    final error = this.error;
    if (error != null) throw error;
    return foto;
  }

  @override
  Future<Uint8List?> recuperarPerdida() async {
    final foto = perdida;
    perdida = null; // image_picker la entrega una sola vez.
    return foto;
  }

  /// Qué contesta el celular al pedir la cámara.
  EstadoPermiso permiso = EstadoPermiso.concedido;
  int pedidosDePermiso = 0;
  int vecesEnAjustes = 0;

  @override
  Future<EstadoPermiso> pedirPermisoCamara() async {
    pedidosDePermiso++;
    return permiso;
  }

  @override
  Future<bool> abrirAjustes() async {
    vecesEnAjustes++;
    return true;
  }
}

class EtiquetadoServiceFalso implements EtiquetadoService {
  bool falla = false;

  @override
  Future<Map<String, dynamic>> analizarFoto(Uint8List foto) async {
    if (falla) throw Exception('la IA no respondió');
    return {
      'nombre': 'Aceite de girasol 1.5L',
      'categoria': 'Almacén',
      'precioSugerido': 3200,
      'emoji': '🫒',
    };
  }
}

/// Devuelve los estados de [respuestas] en orden (el último se repite).
class PagoServiceFalso implements PagoService {
  PagoServiceFalso({this.respuestas = const ['aprobado'], this.numero});

  /// El número que asignaría el servidor.
  final int? numero;

  final List<String> respuestas;
  bool fallaAlCrear = false;

  /// Respuesta de error del servidor al crear el pago (por ejemplo, 429
  /// cuando el almacén llegó a su tope de pedidos).
  ApiException? rechazoAlCrear;
  final pedidosEnviados = <Map<String, dynamic>>[];
  int _consultas = 0;

  @override
  Future<Map<String, dynamic>> crearPreferencia(
    Map<String, dynamic> pedido,
  ) async {
    if (fallaAlCrear) throw Exception('backend caído');
    final rechazo = rechazoAlCrear;
    if (rechazo != null) throw rechazo;
    pedidosEnviados.add(pedido);
    return {
      'preferenciaId': 'pref-1',
      'urlCheckout':
          pedido['metodoPago'] == 'efectivo' ? null : 'https://mp.test/pagar',
      'numero': numero,
    };
  }

  @override
  Future<Map<String, dynamic>> consultarEstado(String pedidoId) async {
    final indice =
        _consultas < respuestas.length ? _consultas : respuestas.length - 1;
    _consultas++;
    return {'estado': respuestas[indice]};
  }
}

class CheckoutFalso implements CheckoutLauncher {
  CheckoutFalso({this.seAbre = true});

  final bool seAbre;
  final abiertos = <Uri>[];

  @override
  Future<bool> abrir(Uri url) async {
    abiertos.add(url);
    return seAbre;
  }
}

// --- Notificaciones ---

/// Hace de Firebase: [enviar] simula un push que llega con la app abierta
/// y [tocar] simula que la persona tocó una notificación.
class PushFalso implements PushService {
  PushFalso({this.token = 'token-de-prueba-1'});

  String? token;
  int pedidosDeToken = 0;
  final _recibidos = StreamController<Aviso>.broadcast(sync: true);
  final _tocados = StreamController<Aviso>.broadcast(sync: true);

  void enviar(Aviso aviso) => _recibidos.add(aviso);
  void tocar(Aviso aviso) => _tocados.add(aviso);

  @override
  Future<String?> obtenerToken() async {
    pedidosDeToken++;
    return token;
  }

  @override
  Stream<Aviso> get recibidos => _recibidos.stream;

  @override
  Stream<Aviso> get tocados => _tocados.stream;
}

/// Guarda lo que se habría mostrado en la barra del celular.
class NotificacionLocalFalsa implements NotificacionLocalService {
  NotificacionLocalFalsa({this.concedePermiso = true});

  bool concedePermiso;
  bool iniciada = false;
  int pedidosDePermiso = 0;
  final mostradas = <Aviso>[];
  final _tocadas = StreamController<Aviso>.broadcast(sync: true);

  void tocar(Aviso aviso) => _tocadas.add(aviso);

  @override
  Future<void> iniciar() async => iniciada = true;

  @override
  Future<bool> pedirPermiso() async {
    pedidosDePermiso++;
    return concedePermiso;
  }

  @override
  Future<void> mostrar(Aviso aviso) async => mostradas.add(aviso);

  @override
  Stream<Aviso> get tocadas => _tocadas.stream;

  int vecesEnAjustes = 0;

  @override
  Future<bool> estanPermitidas() async => concedePermiso;

  @override
  Future<bool> abrirAjustes() async {
    vecesEnAjustes++;
    return true;
  }
}

/// Anota lo que la app le pidió al backend. Con [falla], tira error como
/// si no hubiera conexión.
class AvisosServiceFalso implements AvisosService {
  bool falla = false;
  final pedidos = <String>[];
  final cuentas = <String>[];
  final olvidadas = <String>[];

  @override
  Future<void> anotarParaPedido(String pedidoId, String token) async {
    if (falla) throw const ApiException(0, 'sin conexión');
    pedidos.add(pedidoId);
  }

  @override
  Future<void> anotarCuenta(String token) async {
    if (falla) throw const ApiException(0, 'sin conexión');
    cuentas.add(token);
  }

  @override
  Future<void> olvidarCuenta(String token) async {
    if (falla) throw const ApiException(0, 'sin conexión');
    olvidadas.add(token);
  }
}
