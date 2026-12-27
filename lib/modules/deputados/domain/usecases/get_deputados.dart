import '../repositories/interface_deputados_repository.dart';

abstract class IGetDeputados {
  Future<DeputadosFetchResult> call({bool forceRefresh = false});
}

class GetDeputadosImpl implements IGetDeputados {
  final IDeputadosRepository repository;

  GetDeputadosImpl({required this.repository});

  @override
  Future<DeputadosFetchResult> call({bool forceRefresh = false}) async {
    return await repository.getDeputados(forceRefresh: forceRefresh);
  }
}
