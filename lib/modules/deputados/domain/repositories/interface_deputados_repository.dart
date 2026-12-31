import '../../domain/entities/deputado.dart';
import '../../domain/entities/deputado_details.dart';

class DeputadosFetchResult {
  final List<Deputado> deputados;
  final int payloadSizeBytes;

  DeputadosFetchResult({
    required this.deputados,
    required this.payloadSizeBytes,
  });
}

class DeputadoDetailsFetchResult {
  final DeputadoDetails details;
  final int payloadSizeBytes;

  DeputadoDetailsFetchResult({
    required this.details,
    required this.payloadSizeBytes,
  });
}

abstract class IDeputadosRepository {
  Future<DeputadosFetchResult> getDeputados({bool forceRefresh = false});
  Future<DeputadoDetailsFetchResult> getDeputadoById(int id, {bool forceRefresh = false});
}
