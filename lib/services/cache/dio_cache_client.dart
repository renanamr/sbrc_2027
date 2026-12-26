import 'dart:convert';
import 'dart:io';
import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:path_provider/path_provider.dart';
import 'cache_client_interface.dart';

class EncryptedCacheStore extends CacheStore {
  final Directory directory;
  late final AesGcm _aesGcm;
  SecretKey? _secretKey;

  EncryptedCacheStore({required this.directory}) {
    _aesGcm = AesGcm.with256bits();
  }

  Future<SecretKey> _getOrCreateKey() async {
    if (_secretKey != null) return _secretKey!;
    final keyBytes = utf8.encode('sbrc_2027_secure_dio_cache_key!!');
    _secretKey = await _aesGcm.newSecretKeyFromBytes(keyBytes);
    return _secretKey!;
  }

  File _getCacheFile(String key) {
    final safeKey = key.replaceAll(RegExp(r'[^\w.-]'), '_');
    return File('${directory.path}/$safeKey.enc');
  }

  @override
  Future<bool> exists(String key) async {
    final file = _getCacheFile(key);
    return await file.exists();
  }

  @override
  Future<CacheResponse?> get(String key) async {
    final file = _getCacheFile(key);
    if (!await file.exists()) return null;

    try {
      final encryptedBytes = await file.readAsBytes();
      if (encryptedBytes.length < 12 + 16) return null;

      final nonce = encryptedBytes.sublist(0, 12);
      final macBytes = encryptedBytes.sublist(encryptedBytes.length - 16);
      final cipherText = encryptedBytes.sublist(12, encryptedBytes.length - 16);

      final secretKey = await _getOrCreateKey();
      final secretBox = SecretBox(
        cipherText,
        nonce: nonce,
        mac: Mac(macBytes),
      );

      final clearBytes = await _aesGcm.decrypt(
        secretBox,
        secretKey: secretKey,
      );

      final jsonStr = utf8.decode(clearBytes);
      final map = jsonDecode(jsonStr) as Map<String, dynamic>;
      final resp = _cacheResponseFromMap(map);

      if (resp.isStaled()) {
        await delete(key);
        return null;
      }

      return resp;
    } catch (e) {
      try {
        await file.delete();
      } catch (_) {}
      return null;
    }
  }

  @override
  Future<List<CacheResponse>> getFromPath(
    RegExp pathPattern, {
    Map<String, String?>? queryParams,
  }) async {
    final results = <CacheResponse>[];
    if (!await directory.exists()) return results;

    final files = directory.listSync();
    for (final file in files) {
      if (file is File && file.path.endsWith('.enc')) {
        final keyName = file.uri.pathSegments.last.replaceAll('.enc', '');
        final resp = await get(keyName);
        if (resp != null && pathExists(resp.url, pathPattern, queryParams: queryParams)) {
          results.add(resp);
        }
      }
    }
    return results;
  }

  @override
  Future<void> set(CacheResponse response) async {
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    final file = _getCacheFile(response.key);
    final map = _cacheResponseToMap(response);
    final jsonStr = jsonEncode(map);
    final clearBytes = utf8.encode(jsonStr);

    final secretKey = await _getOrCreateKey();
    final nonce = _aesGcm.newNonce();

    final secretBox = await _aesGcm.encrypt(
      clearBytes,
      secretKey: secretKey,
      nonce: nonce,
    );

    final payload = <int>[
      ...secretBox.nonce,
      ...secretBox.cipherText,
      ...secretBox.mac.bytes,
    ];

    await file.writeAsBytes(payload, flush: true);
  }

  @override
  Future<void> delete(String key, {bool staleOnly = false}) async {
    if (staleOnly) {
      final resp = await get(key);
      if (resp != null && !resp.isStaled()) {
        return;
      }
    }

    final file = _getCacheFile(key);
    if (await file.exists()) {
      try {
        await file.delete();
      } catch (_) {}
    }
  }

  @override
  Future<void> deleteFromPath(
    RegExp pathPattern, {
    Map<String, String?>? queryParams,
  }) async {
    final list = await getFromPath(pathPattern, queryParams: queryParams);
    for (final resp in list) {
      await delete(resp.key);
    }
  }

  @override
  Future<void> clean({
    CachePriority priorityOrBelow = CachePriority.high,
    bool staleOnly = false,
  }) async {
    if (await directory.exists()) {
      final files = directory.listSync();
      for (final file in files) {
        if (file is File && file.path.endsWith('.enc')) {
          final keyName = file.uri.pathSegments.last.replaceAll('.enc', '');
          await delete(keyName, staleOnly: staleOnly);
        }
      }
    }
  }

  @override
  Future<void> close() async {}

  Map<String, dynamic> _cacheResponseToMap(CacheResponse resp) {
    return {
      'cacheControl': resp.cacheControl.toHeader(),
      'content': resp.content,
      'date': resp.date?.toIso8601String(),
      'eTag': resp.eTag,
      'expires': resp.expires?.toIso8601String(),
      'headers': resp.headers,
      'key': resp.key,
      'lastModified': resp.lastModified,
      'maxStale': resp.maxStale?.toIso8601String(),
      'priority': resp.priority.index,
      'requestDate': resp.requestDate.toIso8601String(),
      'responseDate': resp.responseDate.toIso8601String(),
      'url': resp.url,
    };
  }

  CacheResponse _cacheResponseFromMap(Map<String, dynamic> map) {
    return CacheResponse(
      cacheControl: CacheControl.fromHeader(
        map['cacheControl'] != null ? [map['cacheControl'] as String] : null,
      ),
      content: (map['content'] as List?)?.cast<int>(),
      date: map['date'] != null ? DateTime.parse(map['date'] as String) : null,
      eTag: map['eTag'] as String?,
      expires: map['expires'] != null ? DateTime.parse(map['expires'] as String) : null,
      headers: (map['headers'] as List?)?.cast<int>(),
      key: map['key'] as String,
      lastModified: map['lastModified'] as String?,
      maxStale: map['maxStale'] != null ? DateTime.parse(map['maxStale'] as String) : null,
      priority: CachePriority.values[map['priority'] as int? ?? 0],
      requestDate: DateTime.parse(map['requestDate'] as String),
      responseDate: DateTime.parse(map['responseDate'] as String),
      url: map['url'] as String,
    );
  }
}

class DioCacheClient implements ICacheClient {
  late final Dio _dio;
  late final CacheStore _cacheStore;
  late final CacheOptions _cacheOptions;
  bool _initialized = false;

  @override
  CacheStrategyType get type => CacheStrategyType.dioCacheInterceptor;

  @override
  String get name => type.displayName;

  @override
  Future<void> init() async {
    if (_initialized) return;

    final appDir = await getApplicationDocumentsDirectory();
    final cacheDir = Directory('${appDir.path}/dio_encrypted_cache_store');
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }

    _cacheStore = EncryptedCacheStore(directory: cacheDir);
    _cacheOptions = CacheOptions(
      store: _cacheStore,
      policy: CachePolicy.refreshForceCache,
      hitCacheOnErrorExcept: [401, 403],
      maxStale: const Duration(days: 7),
      priority: CachePriority.normal,
      keyBuilder: CacheOptions.defaultCacheKeyBuilder,
      allowPostMethod: false,
    );

    _dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );

    _dio.interceptors.add(DioCacheInterceptor(options: _cacheOptions));
    _initialized = true;
  }

  @override
  Future<dynamic> getJson(
    String url, {
    Map<String, dynamic>? queryParameters,
    bool forceRefresh = false,
  }) async {
    await init();

    final policy = forceRefresh ? CachePolicy.refresh : CachePolicy.forceCache;

    try {
      final response = await _dio.get(
        url,
        queryParameters: queryParameters,
        options: _cacheOptions.copyWith(policy: policy).toOptions(),
      );

      if (response.data is String) {
        return jsonDecode(response.data as String);
      }
      return response.data;
    } on DioException catch (e) {
      if (!forceRefresh &&
          (e.type == DioExceptionType.connectionError ||
              e.type == DioExceptionType.connectionTimeout ||
              e.type == DioExceptionType.unknown)) {
        final cacheResponse = await _dio.get(
          url,
          queryParameters: queryParameters,
          options: _cacheOptions.copyWith(policy: CachePolicy.forceCache).toOptions(),
        );
        if (cacheResponse.data is String) {
          return jsonDecode(cacheResponse.data as String);
        }
        return cacheResponse.data;
      }
      rethrow;
    }
  }

  @override
  Future<void> clearCache() async {
    await init();
    await _cacheStore.clean();

    final appDir = await getApplicationDocumentsDirectory();
    final cacheDir = Directory('${appDir.path}/dio_encrypted_cache_store');
    if (await cacheDir.exists()) {
      await cacheDir.delete(recursive: true);
      await cacheDir.create(recursive: true);
    }
  }
}
