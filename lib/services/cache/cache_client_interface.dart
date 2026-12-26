enum CacheStrategyType {
  dioCacheInterceptor,
  flutterCacheManager,
  flutterSecureHttpCache,
}

extension CacheStrategyTypeExtension on CacheStrategyType {
  String get displayName {
    switch (this) {
      case CacheStrategyType.dioCacheInterceptor:
        return 'Dio Cache Interceptor';
      case CacheStrategyType.flutterCacheManager:
        return 'Flutter Cache Manager';
      case CacheStrategyType.flutterSecureHttpCache:
        return 'Flutter Secure HTTP Cache';
    }
  }

  String get description {
    switch (this) {
      case CacheStrategyType.dioCacheInterceptor:
        return 'Interceptor para Dio com FileCacheStore isolado em diretório exclusivo.';
      case CacheStrategyType.flutterCacheManager:
        return 'CacheManager do Flutter com gerenciamento de arquivos e cache store isolado.';
      case CacheStrategyType.flutterSecureHttpCache:
        return 'Cliente HTTP seguro com persistência criptografada e verificação de integridade.';
    }
  }
}

abstract class ICacheClient {
  CacheStrategyType get type;
  String get name;

  /// Inicializa recursos específicos da biblioteca (diretórios, DBs, etc) se necessário.
  Future<void> init();

  /// Realiza uma requisição GET e retorna a resposta decodificada em JSON (Map ou List).
  /// Se [forceRefresh] for true, requisita à API e atualiza/criptografa o cache.
  /// Se [forceRefresh] for false, lê/descriptografa diretamente do cache.
  Future<dynamic> getJson(
    String url, {
    Map<String, dynamic>? queryParameters,
    bool forceRefresh = false,
  });

  /// Apaga todo o cache do banco/diretório exclusivo desta implementação.
  Future<void> clearCache();
}
