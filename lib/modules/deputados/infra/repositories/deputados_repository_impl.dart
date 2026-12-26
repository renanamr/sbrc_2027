import '../../domain/entities/deputado.dart';
import '../../domain/entities/deputado_details.dart';
import '../../domain/repositories/interface_deputados_repository.dart';
import '../datasources/interface_deputados_datasource.dart';

class DeputadosRepositoryImpl implements IDeputadosRepository {
  final IDeputadosDataSource remoteDataSource;

  DeputadosRepositoryImpl({
    required this.remoteDataSource,
  });

  @override
  Future<List<Deputado>> getDeputados({bool forceRefresh = false}) async {
    return await remoteDataSource.listar(forceRefresh: forceRefresh);
  }

  @override
  Future<DeputadoDetails> getDeputadoById(int id, {bool forceRefresh = false}) async {
    return await remoteDataSource.obterPorId(id, forceRefresh: forceRefresh);
  }
}
