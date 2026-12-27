import 'package:flutter_modular/flutter_modular.dart';
import 'package:sbrc_2027/modules/deputados/domain/entities/deputado.dart';
import 'package:sbrc_2027/modules/deputados/domain/usecases/get_deputados.dart';
import 'package:sbrc_2027/modules/deputados/infra/models/benchmark_result.dart';
import 'package:sbrc_2027/services/cache/cache_client_interface.dart';
import 'package:sbrc_2027/services/cache/cache_manager_service.dart';
import 'package:rxdart/rxdart.dart';

class DeputadosBloc {
  final IGetDeputados listarDeputados;
  final CacheManagerService cacheManagerService = Modular.get<CacheManagerService>();

  DeputadosBloc({
    required this.listarDeputados,
  }) {
    _carregarSubject
        .switchMap(
          (_) => Stream.fromFuture(
            listarDeputados().then((res) => res.deputados),
          ),
        )
        .listen(
          _deputadosSubject.add,
          onError: _deputadosSubject.addError,
        );
  }

  String get activeStrategyName =>
      cacheManagerService.selectedStrategy?.displayName ?? 'Sem Cache';

  // ----------------------------------------------------------
  // BENCHMARK STREAMS & SUBJECTS
  // ----------------------------------------------------------

  final BehaviorSubject<BenchmarkProgress?> _benchmarkProgressSubject =
      BehaviorSubject.seeded(null);

  final BehaviorSubject<BenchmarkResult?> _benchmarkResultSubject =
      BehaviorSubject.seeded(null);

  Stream<BenchmarkProgress?> get benchmarkProgress =>
      _benchmarkProgressSubject.stream;

  Stream<BenchmarkResult?> get benchmarkResult =>
      _benchmarkResultSubject.stream;

  // ----------------------------------------------------------
  // EVENTO DE BUSCA E CARREGAMENTO
  // ----------------------------------------------------------

  final PublishSubject<void> _carregarSubject = PublishSubject<void>();

  final BehaviorSubject<List<Deputado>> _deputadosSubject =
      BehaviorSubject.seeded([]);

  final PublishSubject<String> _buscaSubject = PublishSubject<String>();

  // ----------------------------------------------------------
  // STREAMS PÚBLICAS
  // ----------------------------------------------------------

  Stream<List<Deputado>> get deputados => _deputadosSubject.stream;

  Stream<String> get busca => _buscaSubject.stream;

  // ----------------------------------------------------------
  // MÉTODOS PÚBLICOS
  // ----------------------------------------------------------

  void carregar() {
    _carregarSubject.add(null);
  }

  void buscar(String texto) {
    _buscaSubject.add(texto);
  }

  Future<BenchmarkResult> executarBenchmark({
    required bool isApiTest,
    required int quantidade,
  }) async {
    final List<BenchmarkItemResult> items = [];

    for (int i = 1; i <= quantidade; i++) {
      _benchmarkProgressSubject.add(
        BenchmarkProgress(
          current: i,
          total: quantidade,
          isApiTest: isApiTest,
        ),
      );

      await Future.delayed(const Duration(milliseconds: 16));

      final stopwatch = Stopwatch()..start();
      final fetchResult = await listarDeputados(forceRefresh: isApiTest);
      stopwatch.stop();

      final us = stopwatch.elapsedMicroseconds;

      items.add(
        BenchmarkItemResult(
          index: i,
          timeInUs: us,
          payloadSizeBytes: fetchResult.payloadSizeBytes,
        ),
      );

      if (fetchResult.deputados.isNotEmpty) {
        _deputadosSubject.add(fetchResult.deputados);
      }
    }

    _benchmarkProgressSubject.add(null);

    final result = BenchmarkResult(
      strategyType:
          cacheManagerService.selectedStrategy ?? CacheStrategyType.dioCacheInterceptor,
      isApiTest: isApiTest,
      totalRequests: quantidade,
      items: items,
    );

    _benchmarkResultSubject.add(result);
    return result;
  }

  void dispose() {
    _carregarSubject.close();
    _deputadosSubject.close();
    _buscaSubject.close();
    _benchmarkProgressSubject.close();
    _benchmarkResultSubject.close();
  }
}
