import '../../domain/repositories/interface_deputados_repository.dart';
import '../datasources/interface_deputados_datasource.dart';

class DeputadosRepositoryImpl implements IDeputadosRepository {
  final IDeputadosDataSource remoteDataSource;

  DeputadosRepositoryImpl({
    required this.remoteDataSource,
  });

  @override
  Future<DeputadosFetchResult> getDeputados({bool forceRefresh = false}) async {
    final response = await remoteDataSource.listar(forceRefresh: forceRefresh);
    return DeputadosFetchResult(
      deputados: response.deputados,
      payloadSizeBytes: response.payloadSizeBytes,
    );
  }

  @override
  Future<DeputadoDetailsFetchResult> getDeputadoById(int id, {bool forceRefresh = false}) async {
    final response = await remoteDataSource.obterPorId(id, forceRefresh: forceRefresh);
    return DeputadoDetailsFetchResult(
      details: response.details,
      payloadSizeBytes: response.payloadSizeBytes,
    );
  }
}
