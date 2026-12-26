import '../../domain/entities/deputado.dart';
import '../../domain/entities/deputado_details.dart';

abstract class IDeputadosRepository {
  Future<List<Deputado>> getDeputados({bool forceRefresh = false});
  Future<DeputadoDetails> getDeputadoById(int id, {bool forceRefresh = false});
}
