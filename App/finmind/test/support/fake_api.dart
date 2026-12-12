import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/token_storage.dart';

/// [HttpClientAdapter] palsu yang membalas satu respons tetap dan merekam
/// request terakhir, sehingga tes repository tidak membutuhkan server.
class FakeResponseAdapter implements HttpClientAdapter {
  FakeResponseAdapter(this.statusCode, this.body);

  /// Membuat adapter yang membalas `200` dengan [body].
  factory FakeResponseAdapter.ok(Object? body) =>
      FakeResponseAdapter(200, body);

  /// Membuat adapter yang membalas galat FastAPI `{ "detail": message }`.
  factory FakeResponseAdapter.error(int statusCode, String message) =>
      FakeResponseAdapter(statusCode, {'detail': message});

  final int statusCode;
  final Object? body;

  /// Request terakhir yang diterima adapter.
  RequestOptions? lastRequest;

  /// Jumlah request yang sudah diterima.
  int callCount = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    callCount++;
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// [TokenStorage] palsu berbasis memori; tidak menyentuh platform channel
/// `flutter_secure_storage`.
class FakeTokenStorage implements TokenStorage {
  FakeTokenStorage({this.token, this.tokenType = 'bearer'});

  String? token;
  String tokenType;

  @override
  Future<void> saveToken({
    required String accessToken,
    String tokenType = 'bearer',
  }) async {
    token = accessToken.trim();
    this.tokenType = tokenType;
  }

  @override
  Future<String?> readToken() async => token;

  @override
  Future<String> readTokenType() async => tokenType;

  @override
  Future<String?> readAuthorizationHeader() async {
    if (token == null) return null;
    final type = tokenType.isEmpty
        ? 'Bearer'
        : tokenType[0].toUpperCase() + tokenType.substring(1).toLowerCase();
    return '$type $token';
  }

  @override
  Future<bool> hasToken() async => token != null;

  @override
  Future<void> clearToken() async {
    token = null;
    tokenType = 'bearer';
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// [HttpClientAdapter] palsu yang memilih respons berdasarkan **path** request.
///
/// [FakeResponseAdapter] hanya membalas satu respons tetap, sehingga alur yang
/// membutuhkan beberapa endpoint berurutan (mis. `login` → `me` → `logout`)
/// tidak dapat diuji dengannya. Adapter ini mencocokkan `options.path` dengan
/// kunci pada [responses] dan memakai [fallback] bila tidak ada yang cocok.
///
/// Semua request dicatat pada [requestPaths] agar tes dapat memastikan
/// endpoint mana saja yang benar-benar dipanggil.
class RoutingResponseAdapter implements HttpClientAdapter {
  RoutingResponseAdapter({
    required this.responses,
    this.fallback,
    this.statusCode = 200,
  });

  /// Respons per path, mis. `{'/api/auth/me': {...}}`.
  final Map<String, Object?> responses;

  /// Respons untuk path yang tidak terdaftar; `null` berarti body kosong.
  final Object? fallback;

  final int statusCode;

  /// Path setiap request, berurutan.
  final List<String> requestPaths = [];

  /// Request terakhir yang diterima adapter.
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    requestPaths.add(options.path);
    final body = responses[options.path] ?? fallback;
    return ResponseBody.fromString(
      body == null ? '' : jsonEncode(body),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Membangun [ApiClient] dengan adapter palsu dan token default `token-uji`.
ApiClient buildTestApiClient({
  required HttpClientAdapter adapter,
  TokenStorage? tokenStorage,
  void Function()? onUnauthorized,
}) {
  final dio = Dio()..httpClientAdapter = adapter;
  return ApiClient(
    dio: dio,
    tokenStorage: tokenStorage ?? FakeTokenStorage(token: 'token-uji'),
    baseUrl: 'http://127.0.0.1:8000',
    onUnauthorized: onUnauthorized,
  );
}
