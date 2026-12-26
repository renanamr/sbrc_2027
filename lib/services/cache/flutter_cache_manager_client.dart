import 'dart:convert';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'cache_client_interface.dart';

class FlutterCacheManagerClient implements ICacheClient {
  static const String _cacheKey = 'flutter_cache_manager_store';

  late final CacheManager _cacheManager;
  bool _initialized = false;

  @override
  CacheStrategyType get type => CacheStrategyType.flutterCacheManager;

  @override
  String get name => type.displayName;

  @override
  Future<void> init() async {
    if (_initialized) return;

    _cacheManager = CacheManager(
      Config(
        _cacheKey,
        stalePeriod: const Duration(days: 7),
        maxNrOfCacheObjects: 100,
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

    Uri uri = Uri.parse(url);
    if (queryParameters != null && queryParameters.isNotEmpty) {
      uri = uri.replace(
        queryParameters: queryParameters.map((k, v) => MapEntry(k, v.toString())),
      );
    }
    final fullUrl = uri.toString();

    if (forceRefresh) {
      final fileInfo = await _cacheManager.downloadFile(fullUrl);
      final jsonString = await fileInfo.file.readAsString();
      return jsonDecode(jsonString);
    } else {
      final fileInfo = await _cacheManager.getFileFromCache(fullUrl);
      if (fileInfo != null && await fileInfo.file.exists()) {
        final jsonString = await fileInfo.file.readAsString();
        return jsonDecode(jsonString);
      }
      final file = await _cacheManager.getSingleFile(fullUrl);
      final jsonString = await file.readAsString();
      return jsonDecode(jsonString);
    }
  }

  @override
  Future<void> clearCache() async {
    await init();
    await _cacheManager.emptyCache();
  }
}
