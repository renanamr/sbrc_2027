import '../models/deputado_details_model.dart';
import '../models/deputado_model.dart';

abstract class IDeputadosDataSource {
  Future<List<DeputadoModel>> listar({bool forceRefresh = false});
  Future<DeputadoDetailsModel> obterPorId(int id, {bool forceRefresh = false});
}
