import '../repositories/interface_deputados_repository.dart';

abstract class IGetDeputadoById {
  Future<DeputadoDetailsFetchResult> call(int id, {bool forceRefresh = false});
}

class GetDeputadoByIdImpl implements IGetDeputadoById {
  final IDeputadosRepository repository;

  GetDeputadoByIdImpl({required this.repository});

  @override
  Future<DeputadoDetailsFetchResult> call(int id, {bool forceRefresh = false}) async {
    return await repository.getDeputadoById(id, forceRefresh: forceRefresh);
  }
}
