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

abstract class IDeputadosRepository {
  Future<DeputadosFetchResult> getDeputados({bool forceRefresh = false});
  Future<DeputadoDetails> getDeputadoById(int id, {bool forceRefresh = false});
}
