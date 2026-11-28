import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:freshmarket_app/data/repositories/catalogo_repository.dart';
import 'package:freshmarket_app/data/repositories/etiquetado_repository.dart';
import 'package:freshmarket_app/data/services/camara_service.dart';
import 'package:freshmarket_app/domain/models/error_de_foto.dart';
import 'package:freshmarket_app/ui/escaner/view_models/escaner_view_model.dart';

import 'fakes.dart';

void main() {
  late CamaraFalsa camara;
  late EtiquetadoServiceFalso etiquetado;
  late CatalogoServiceFalso catalogo;
  late EscanerViewModel viewModel;
  late int avisosDeGuardado;

  setUp(() async {
    camara = CamaraFalsa(foto: Uint8List.fromList([1, 2, 3]));
    etiquetado = EtiquetadoServiceFalso();
    catalogo = CatalogoServiceFalso();
    avisosDeGuardado = 0;
    final repositorio = CatalogoRepository(service: catalogo);
    await repositorio.obtenerProductos();
    // Observer: cuenta cuántas veces el catálogo avisó que cambió.
    repositorio.cambios.listen((_) => avisosDeGuardado++);
    viewModel = EscanerViewModel(
      etiquetado: EtiquetadoRepository(camara: camara, etiquetado: etiquetado),
      catalogo: repositorio,
    );
  });

  tearDown(() => viewModel.dispose());

  test('la foto se convierte en una ficha para revisar, sin guardar', () async {
    await viewModel.sacarFoto();

    expect(viewModel.paso, PasoEscaner.revisando);
    expect(viewModel.ficha?.nombre, 'Aceite de girasol 1.5L');
    expect(catalogo.guardados, isEmpty);
  });

  test('el precio no viene de la foto: lo pone el dueño', () async {
    // Aunque la IA sugiera un precio (la simulada sugiere 3200), la ficha
    // arranca sin precio y no se puede guardar hasta que el dueño lo pone.
    await viewModel.sacarFoto();

    expect(viewModel.ficha?.precio, 0);
    expect(viewModel.puedeGuardar, isFalse);

    viewModel.cambiarPrecio('2.990');
    expect(viewModel.ficha?.precio, 2990);
    expect(viewModel.puedeGuardar, isTrue);
  });

  group('cámara, como dice el apunte', () {
    test('cancelar no es un error: no muestra mensaje', () async {
      camara.foto = null;

      await viewModel.sacarFoto();

      expect(viewModel.paso, PasoEscaner.inicio);
      expect(viewModel.mensajeError, isNull);
    });

    test('un permiso negado muestra el motivo, sin romperse', () async {
      camara.error = const ErrorDeFoto('No tenemos permiso para usar la cámara.');

      await viewModel.sacarFoto();

      expect(viewModel.paso, PasoEscaner.error);
      expect(viewModel.mensajeError, contains('permiso'));

      viewModel.empezarDeNuevo();
      expect(viewModel.mensajeError, isNull);
    });

    test('dos toques rápidos no abren la cámara dos veces', () async {
      await Future.wait([viewModel.sacarFoto(), viewModel.sacarFoto()]);

      expect(camara.vecesAbierta, 1);
    });

    test('si Android cerró la app con la cámara abierta, la foto vuelve',
        () async {
      camara.perdida = Uint8List.fromList([9, 9, 9]);

      await viewModel.recuperarFotoPerdida();

      expect(viewModel.paso, PasoEscaner.revisando);
      expect(viewModel.foto, [9, 9, 9]);
    });

    test('sin foto perdida, al abrir no cambia nada', () async {
      await viewModel.recuperarFotoPerdida();

      expect(viewModel.paso, PasoEscaner.inicio);
    });

    test('cada código de error tiene su mensaje para la persona', () {
      expect(
        CamaraServiceImagePicker.mensajePara(
          'camera_access_denied',
          deGaleria: false,
        ),
        contains('permiso para usar la cámara'),
      );
      expect(
        CamaraServiceImagePicker.mensajePara('otro', deGaleria: true),
        contains('tus fotos'),
      );
    });
  });

  test('si cancela la cámara no pasa nada', () async {
    camara.foto = null;

    await viewModel.sacarFoto();

    expect(viewModel.paso, PasoEscaner.inicio);
  });

  test('el dueño corrige el precio y recién ahí se guarda', () async {
    await viewModel.sacarFoto();
    viewModel
      ..cambiarPrecio('\$ 3.450')
      ..cambiarCategoria('Otros');

    await viewModel.guardar();

    expect(viewModel.paso, PasoEscaner.guardado);
    expect(catalogo.guardados.single['precio'], 3450);
    expect(catalogo.guardados.single['categoria'], 'Otros');
    expect(avisosDeGuardado, 1);
  });

  test('sin nombre o sin precio no se puede guardar', () async {
    await viewModel.sacarFoto();
    viewModel.cambiarPrecio('');

    expect(viewModel.puedeGuardar, isFalse);
    await viewModel.guardar();
    expect(catalogo.guardados, isEmpty);
  });

  test('si la IA falla muestra error y se puede empezar de nuevo', () async {
    etiquetado.falla = true;

    await viewModel.sacarFoto();
    expect(viewModel.paso, PasoEscaner.error);

    viewModel.empezarDeNuevo();
    expect(viewModel.paso, PasoEscaner.inicio);
  });

  group('permiso de la cámara', () {
    test('se pide antes de abrir la cámara', () async {
      await viewModel.sacarFoto();

      expect(camara.pedidosDePermiso, 1);
      expect(camara.vecesAbierta, 1);
    });

    test('si dice que no, no abre la cámara y lo explica', () async {
      camara.permiso = EstadoPermiso.denegado;

      await viewModel.sacarFoto();

      expect(viewModel.paso, PasoEscaner.sinPermiso);
      expect(camara.vecesAbierta, 0);
      expect(viewModel.hayQueIrAAjustes, isFalse);
      expect(viewModel.estaOcupado, isFalse);
    });

    test('si lo negó para siempre, ofrece abrir Ajustes', () async {
      camara.permiso = EstadoPermiso.denegadoParaSiempre;

      await viewModel.sacarFoto();
      expect(viewModel.hayQueIrAAjustes, isTrue);

      await viewModel.abrirAjustes();
      expect(camara.vecesEnAjustes, 1);
    });

    test('al volver con el permiso dado, la foto sale bien', () async {
      camara.permiso = EstadoPermiso.denegado;
      await viewModel.sacarFoto();

      camara.permiso = EstadoPermiso.concedido;
      await viewModel.sacarFoto();

      expect(viewModel.paso, PasoEscaner.revisando);
    });

    test('la galería no pide el permiso de la cámara', () async {
      camara.permiso = EstadoPermiso.denegado;

      await viewModel.sacarFoto(deGaleria: true);

      expect(camara.pedidosDePermiso, 0);
      expect(viewModel.paso, PasoEscaner.revisando);
    });
  });

  group('ciclo de vida del guardado', () {
    test('si falla, la ficha no se pierde y se puede reintentar', () async {
      await viewModel.sacarFoto();
      viewModel.cambiarPrecio('3200');
      catalogo.fallaAlGuardar = true;

      await viewModel.guardar();

      expect(viewModel.paso, PasoEscaner.revisando);
      expect(viewModel.errorAlGuardar, isNotNull);
      expect(viewModel.ficha?.precio, 3200);

      catalogo.fallaAlGuardar = false;
      await viewModel.guardar();

      expect(viewModel.paso, PasoEscaner.guardado);
      expect(viewModel.errorAlGuardar, isNull);
    });

    test('dos toques en "Guardar producto" guardan una sola vez', () async {
      await viewModel.sacarFoto();
      viewModel.cambiarPrecio('3200');

      await Future.wait([viewModel.guardar(), viewModel.guardar()]);

      expect(catalogo.guardados, hasLength(1));
    });

    test('si la pantalla se cierra mientras guarda, no avisa', () async {
      await viewModel.sacarFoto();
      viewModel.cambiarPrecio('3200');

      final guardando = viewModel.guardar();
      viewModel.dispose();

      // No tira "used after being disposed".
      await guardando;
      // tearDown vuelve a llamar a dispose: se crea otro para que no falle.
      viewModel = EscanerViewModel(
        etiquetado: EtiquetadoRepository(camara: camara, etiquetado: etiquetado),
        catalogo: CatalogoRepository(service: catalogo),
      );
    });
  });
}
