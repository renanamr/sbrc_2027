import 'package:flutter_modular/flutter_modular.dart';
import 'package:sbrc_2027/modules/deputados/domain/entities/deputado.dart';
import 'package:sbrc_2027/modules/deputados/domain/usecases/get_deputado_by_id.dart';
import 'package:sbrc_2027/modules/deputados/infra/models/benchmark_result.dart';
import 'package:sbrc_2027/services/cache/cache_client_interface.dart';
import 'package:sbrc_2027/services/cache/cache_manager_service.dart';
import 'package:sbrc_2027/utils/deputado_details_state.dart';
import 'package:rxdart/rxdart.dart';

class DeputadoDetailsBloc {
  final IGetDeputadoById obterDeputadoPorId;
  final CacheManagerService cacheManagerService = Modular.get<CacheManagerService>();

  DeputadoDetailsBloc({
    required this.obterDeputadoPorId,
  });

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

  final _stateSubject = BehaviorSubject.seeded(
    DeputadoDetailsState.initial(),
  );

  Stream<DeputadoDetailsState> get state => _stateSubject.stream;

  void carregar(Deputado deputado, {bool forceRefresh = false}) {
    _stateSubject.add(
      _stateSubject.value.copyWith(
        status: DeputadoDetailsStatus.loading,
      ),
    );

    obterDeputadoPorId(deputado.id, forceRefresh: forceRefresh).then(
      (res) {
        deputado.deputadoDetails = res.details;
        _stateSubject.add(
          DeputadoDetailsState(
            status: DeputadoDetailsStatus.success,
            deputado: deputado,
          ),
        );
      },
    ).catchError(
      (error) {
        _stateSubject.add(
          DeputadoDetailsState(
            status: DeputadoDetailsStatus.error,
            error: error,
          ),
        );
      },
    );
  }

  Future<BenchmarkResult> executarBenchmark({
    required Deputado deputado,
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
      final fetchResult = await obterDeputadoPorId(deputado.id, forceRefresh: isApiTest);
      stopwatch.stop();

      final us = stopwatch.elapsedMicroseconds;

      items.add(
        BenchmarkItemResult(
          index: i,
          timeInUs: us,
          payloadSizeBytes: fetchResult.payloadSizeBytes,
        ),
      );

      deputado.deputadoDetails = fetchResult.details;
      _stateSubject.add(
        DeputadoDetailsState(
          status: DeputadoDetailsStatus.success,
          deputado: deputado,
        ),
      );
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
    _stateSubject.close();
    _benchmarkProgressSubject.close();
    _benchmarkResultSubject.close();
  }
}
