import 'dart:convert';
import 'package:flutter_modular/flutter_modular.dart';

import '../../../../services/cache/cache_manager_service.dart';
import '../../infra/datasources/interface_deputados_datasource.dart';
import '../../infra/models/deputado_details_model.dart';
import '../../infra/models/deputado_model.dart';

class DeputadosRemoteDataSource implements IDeputadosDataSource {
  static const String _baseUrl = 'https://dadosabertos.camara.leg.br/api/v2';

  DeputadosRemoteDataSource();

  @override
  Future<DeputadosDataResponse> listar({bool forceRefresh = false}) async {
    final CacheManagerService cacheManagerService =
        Modular.get<CacheManagerService>();
    final responseData = await cacheManagerService.getJson(
      '$_baseUrl/deputados',
      forceRefresh: forceRefresh,
    );

    final jsonStr = jsonEncode(responseData);
    final sizeBytes = utf8.encode(jsonStr).length;

    final Map<String, dynamic> dataMap = responseData is Map<String, dynamic>
        ? responseData
        : Map<String, dynamic>.from(responseData as Map);

    final dados = dataMap['dados'] as List;

    final deputados = dados
        .map<DeputadoModel>(
          (item) => DeputadoModel.fromMap(item as Map<String, dynamic>),
        )
        .toList();

    return DeputadosDataResponse(
      deputados: deputados,
      payloadSizeBytes: sizeBytes,
    );
  }

  @override
  Future<DeputadoDetailsDataResponse> obterPorId(int id, {bool forceRefresh = false}) async {
    final CacheManagerService cacheManagerService =
        Modular.get<CacheManagerService>();
    final responseData = await cacheManagerService.getJson(
      '$_baseUrl/deputados/$id',
      forceRefresh: forceRefresh,
    );

    final jsonStr = jsonEncode(responseData);
    final sizeBytes = utf8.encode(jsonStr).length;

    final Map<String, dynamic> dataMap = responseData is Map<String, dynamic>
        ? responseData
        : Map<String, dynamic>.from(responseData as Map);

    final details = DeputadoDetailsModel.fromMap(
      dataMap['dados'] as Map<String, dynamic>,
    );

    return DeputadoDetailsDataResponse(
      details: details,
      payloadSizeBytes: sizeBytes,
    );
  }
}
