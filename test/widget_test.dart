import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:dio_cache_interceptor/dio_cache_interceptor.dart';
import 'package:cryptography/cryptography.dart';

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

void main() {
  test('Test EncryptedCacheStore set, get and delete', () async {
    final tempDir = Directory.systemTemp.createTempSync('encrypted_cache_test');
    final store = EncryptedCacheStore(directory: tempDir);

    final response = CacheResponse(
      cacheControl: CacheControl(maxAge: 3600),
      content: utf8.encode('{"deputados": [1, 2, 3]}'),
      date: DateTime.now(),
      eTag: 'etag_abc',
      expires: DateTime.now().add(const Duration(days: 1)),
      headers: utf8.encode('{"content-type": "application/json"}'),
      key: 'test_key_1',
      lastModified: 'Mon, 01 Jan 2024 00:00:00 GMT',
      maxStale: DateTime.now().add(const Duration(days: 7)),
      priority: CachePriority.high,
      requestDate: DateTime.now(),
      responseDate: DateTime.now(),
      url: 'https://dadosabertos.camara.leg.br/api/v2/deputados',
    );

    await store.set(response);

    final exists = await store.exists('test_key_1');
    expect(exists, true);

    // Verify file on disk is encrypted binary
    final file = File('${tempDir.path}/test_key_1.enc');
    expect(await file.exists(), true);
    final rawBytesOnDisk = await file.readAsBytes();
    final rawStrOnDisk = utf8.decode(rawBytesOnDisk, allowMalformed: true);
    expect(rawStrOnDisk.contains('{"deputados": [1, 2, 3]}'), false);

    // Retrieve from store
    final fetched = await store.get('test_key_1');
    expect(fetched, isNotNull);
    expect(fetched!.key, 'test_key_1');
    expect(utf8.decode(fetched.content!), '{"deputados": [1, 2, 3]}');

    await store.clean();
    expect(await store.exists('test_key_1'), false);

    tempDir.deleteSync(recursive: true);
  });
}
