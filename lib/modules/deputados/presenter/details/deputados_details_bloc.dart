import 'package:flutter_modular/flutter_modular.dart';
import 'package:sbrc_2027/modules/deputados/domain/entities/deputado.dart';
import 'package:sbrc_2027/modules/deputados/domain/usecases/get_deputado_by_id.dart';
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

  final _stateSubject = BehaviorSubject.seeded(
    DeputadoDetailsState.initial(),
  );

  Stream<DeputadoDetailsState> get state => _stateSubject.stream;

  void carregar(Deputado deputado) {
    _stateSubject.add(
      _stateSubject.value.copyWith(
        status: DeputadoDetailsStatus.loading,
      ),
    );

    obterDeputadoPorId(deputado.id).then(
      (deputadoDetails) {
        deputado.deputadoDetails = deputadoDetails;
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

  void dispose() {
    _stateSubject.close();
  }
}
