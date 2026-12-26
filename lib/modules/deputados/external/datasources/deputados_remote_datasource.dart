import 'package:flutter_modular/flutter_modular.dart';

import '../../../../services/cache/cache_manager_service.dart';
import '../../infra/datasources/interface_deputados_datasource.dart';
import '../../infra/models/deputado_details_model.dart';
import '../../infra/models/deputado_model.dart';

class DeputadosRemoteDataSource implements IDeputadosDataSource {
  static const String _baseUrl = 'https://dadosabertos.camara.leg.br/api/v2';

  DeputadosRemoteDataSource();

  @override
  Future<List<DeputadoModel>> listar({bool forceRefresh = false}) async {
    final CacheManagerService cacheManagerService =
        Modular.get<CacheManagerService>();
    final responseData = await cacheManagerService.getJson(
      '$_baseUrl/deputados',
      forceRefresh: forceRefresh,
    );
    final Map<String, dynamic> dataMap = responseData is Map<String, dynamic>
        ? responseData
        : Map<String, dynamic>.from(responseData as Map);

    final dados = dataMap['dados'] as List;

    return dados
        .map<DeputadoModel>(
          (item) => DeputadoModel.fromMap(item as Map<String, dynamic>),
        )
        .toList();
  }

  @override
  Future<DeputadoDetailsModel> obterPorId(int id, {bool forceRefresh = false}) async {
    final CacheManagerService cacheManagerService =
        Modular.get<CacheManagerService>();
    final responseData = await cacheManagerService.getJson(
      '$_baseUrl/deputados/$id',
      forceRefresh: forceRefresh,
    );
    final Map<String, dynamic> dataMap = responseData is Map<String, dynamic>
        ? responseData
        : Map<String, dynamic>.from(responseData as Map);

    return DeputadoDetailsModel.fromMap(
      dataMap['dados'] as Map<String, dynamic>,
    );
  }
}
