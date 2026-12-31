import '../models/deputado_details_model.dart';
import '../models/deputado_model.dart';

class DeputadosDataResponse {
  final List<DeputadoModel> deputados;
  final int payloadSizeBytes;

  DeputadosDataResponse({
    required this.deputados,
    required this.payloadSizeBytes,
  });
}

class DeputadoDetailsDataResponse {
  final DeputadoDetailsModel details;
  final int payloadSizeBytes;

  DeputadoDetailsDataResponse({
    required this.details,
    required this.payloadSizeBytes,
  });
}

abstract class IDeputadosDataSource {
  Future<DeputadosDataResponse> listar({bool forceRefresh = false});
  Future<DeputadoDetailsDataResponse> obterPorId(int id, {bool forceRefresh = false});
}
