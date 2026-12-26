import 'cache_client_interface.dart';
import 'dio_cache_client.dart';
import 'flutter_cache_manager_client.dart';
import 'flutter_secure_http_cache_client.dart';

class CacheManagerService {
  final Map<CacheStrategyType, ICacheClient> _clients = {};
  CacheStrategyType? _selectedStrategy;

  CacheManagerService() {
    _clients[CacheStrategyType.dioCacheInterceptor] = DioCacheClient();
    _clients[CacheStrategyType.flutterCacheManager] = FlutterCacheManagerClient();
    _clients[CacheStrategyType.flutterSecureHttpCache] = FlutterSecureHttpCacheClient();
  }

  CacheStrategyType? get selectedStrategy => _selectedStrategy;

  ICacheClient get activeClient {
    if (_selectedStrategy == null) {
      throw StateError('Nenhuma estratégia de cache foi selecionada.');
    }
    return _clients[_selectedStrategy]!;
  }

  List<ICacheClient> get availableClients => _clients.values.toList();

  /// Seleciona a estratégia de cache desejada.
  /// Ao selecionar, apaga TODO o cache de TODAS as estruturas para evitar contaminação.
  Future<void> selectStrategy(CacheStrategyType strategy) async {
    // 1. Apaga todo o cache de todas as 3 bibliotecas
    await clearAllCaches();

    // 2. Define e inicializa a nova estratégia ativa
    _selectedStrategy = strategy;
    await _clients[strategy]!.init();
  }

  /// Limpa o cache de TODAS as estruturas (Dio, FlutterCacheManager e FlutterSecureHttpCache).
  Future<void> clearAllCaches() async {
    for (final client in _clients.values) {
      try {
        await client.clearCache();
      } catch (e) {
        // Ignora erros ao limpar para garantir que todas as estruturas sejam processadas
      }
    }
  }

  /// Realiza a requisição utilizando o cliente ativo.
  Future<dynamic> getJson(
    String url, {
    Map<String, dynamic>? queryParameters,
    bool forceRefresh = false,
  }) {
    return activeClient.getJson(
      url,
      queryParameters: queryParameters,
      forceRefresh: forceRefresh,
    );
  }
}
