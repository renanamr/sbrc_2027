import 'dart:convert';
import 'package:flutter_secure_http_cache/flutter_secure_http_cache.dart';
import 'cache_client_interface.dart';

class FlutterSecureHttpCacheClient implements ICacheClient {
  late final FlutterSecureHttpCache _client;
  bool _initialized = false;

  @override
  CacheStrategyType get type => CacheStrategyType.flutterSecureHttpCache;

  @override
  String get name => type.displayName;

  @override
  Future<void> init() async {
    if (_initialized) return;

    _client = FlutterSecureHttpCache(
      defaultConfig: const CacheDefaultConfig(
        ttlDuration: Duration(days: 7),
        maxStorageDuration: Duration(days: 7),
        cacheStrategy: CacheStrategy.cacheFirst,
      ),
    );
    _initialized = true;
  }

  @override
  Future<dynamic> getJson(
    String url, {
    Map<String, dynamic>? queryParameters,
    bool forceRefresh = false,
  }) async {
    await init();

    final strategy = forceRefresh
        ? CacheStrategy.networkFirstFallbackCache
        : CacheStrategy.cacheOnly;

    final result = await _client.get(
      endpoint: url,
      queryParams: queryParameters,
      options: Options(
        cache: CacheOptions(strategy: strategy),
      ),
    );

    if (result.body is String) {
      return jsonDecode(result.body as String);
    }
    return result.body;
  }

  @override
  Future<void> clearCache() async {
    await init();
    await _client.deleteAllCache();
  }
}
