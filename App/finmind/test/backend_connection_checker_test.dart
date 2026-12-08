import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/backend_connection_checker.dart';
import 'package:finmind/data/models/api_health.dart';
import 'package:finmind/data/token_storage.dart';

/// Adapter palsu yang membalas status/body tetap dan merekam request terakhir.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.statusCode, [this.body]);

  final int statusCode;
  final Object? body;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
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

/// Adapter yang selalu melempar [DioException].
class _FailingAdapter implements HttpClientAdapter {
  _FailingAdapter(this.error);

  final DioException error;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    throw error;
  }

  @override
  void close({bool force = false}) {}
}

/// [TokenStorage] palsu berbasis memori (tanpa platform channel).
class _MemoryTokenStorage implements TokenStorage {
  _MemoryTokenStorage({this.token});

  String? token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<String?> readAuthorizationHeader() async =>
      token == null ? null : 'Bearer $token';

  @override
  Future<bool> hasToken() async => token != null;

  @override
  Future<String> readTokenType() async => 'bearer';

  @override
  Future<void> clearToken() async => token = null;

  @override
  Future<void> saveToken({
    required String accessToken,
    String tokenType = 'bearer',
  }) async => token = accessToken.trim();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ApiClient _clientWith(
  HttpClientAdapter adapter, {
  TokenStorage? storage,
  String baseUrl = 'http://127.0.0.1:8000',
}) {
  return ApiClient(
    dio: Dio()..httpClientAdapter = adapter,
    tokenStorage: storage ?? _MemoryTokenStorage(),
    baseUrl: baseUrl,
  );
}

void main() {
  group('ApiException.fromDetail', () {
    test('membaca detail berbentuk string', () {
      final error = ApiException.fromDetail(
        {'detail': 'NIM atau password tidak valid.'},
        statusCode: 401,
        path: ApiEndpoints.login,
      );

      expect(error.message, 'NIM atau password tidak valid.');
      expect(error.type, ApiErrorType.unauthorized);
      expect(error.statusCode, 401);
      expect(error.path, ApiEndpoints.login);
      expect(error.requiresReauthentication, isTrue);
      expect(error.userFacingMessage, contains('login kembali'));
    });

    test('membaca detail validasi Pydantic beserta nama field', () {
      final error = ApiException.fromDetail({
        'detail': [
          {
            'loc': ['body', 'nominal'],
            'msg': 'Input should be greater than 0',
            'type': 'greater_than',
          },
          {
            'loc': ['body', 'tanggal'],
            'msg': 'Input should be a valid date',
            'type': 'date_parsing',
          },
        ],
      }, statusCode: 422);

      expect(error.type, ApiErrorType.validation);
      expect(error.message, 'nominal: Input should be greater than 0');
      expect(error.details, hasLength(2));
      expect(error.details[1], 'tanggal: Input should be a valid date');
    });

    test('memakai fallback bila body tidak dikenali', () {
      final error = ApiException.fromDetail(
        '<html>500 Internal Server Error</html>',
        statusCode: 500,
        fallbackMessage: 'Server bermasalah.',
      );

      expect(error.message, 'Server bermasalah.');
      expect(error.type, ApiErrorType.server);
    });

    test('memetakan status ke tipe yang tepat', () {
      expect(
        ApiException.fromDetail({}, statusCode: 400).type,
        ApiErrorType.validation,
      );
      expect(
        ApiException.fromDetail({}, statusCode: 403).type,
        ApiErrorType.forbidden,
      );
      expect(
        ApiException.fromDetail({}, statusCode: 404).type,
        ApiErrorType.notFound,
      );
      expect(
        ApiException.fromDetail({}, statusCode: 503).type,
        ApiErrorType.server,
      );
    });
  });

  group('ApiHealth', () {
    test('mem-parse respons /api/health backend', () {
      final health = ApiHealth.fromJson({
        'status': 'ok',
        'app': 'FinMind',
        'env': 'development',
      });

      expect(health.status, 'ok');
      expect(health.app, 'FinMind');
      expect(health.env, 'development');
      expect(health.isHealthy, isTrue);
    });

    test('field yang hilang tidak membuat crash', () {
      final health = ApiHealth.fromJson({});
      expect(health.status, '');
      expect(health.isHealthy, isFalse);
    });
  });

  group('BackendConnectionChecker', () {
    test('check() sukses membaca /api/health tanpa token', () async {
      final adapter = _FakeAdapter(200, {
        'status': 'ok',
        'app': 'FinMind',
        'env': 'development',
      });
      final checker = BackendConnectionChecker(apiClient: _clientWith(adapter));

      final result = await checker.check();

      expect(result.isConnected, isTrue);
      expect(result.health?.isHealthy, isTrue);
      expect(result.error, isNull);
      expect(result.summary, contains('Terhubung'));
      expect(result.baseUrl, 'http://127.0.0.1:8000');
      expect(adapter.lastRequest?.path, ApiEndpoints.health);
      expect(
        adapter.lastRequest?.headers.containsKey('Authorization'),
        isFalse,
      );
    });

    test('check() melaporkan kegagalan koneksi dengan base URL', () async {
      final client = _clientWith(
        _FailingAdapter(
          DioException(
            requestOptions: RequestOptions(path: ApiEndpoints.health),
            type: DioExceptionType.connectionError,
          ),
        ),
        baseUrl: 'http://10.0.2.2:8000',
      );
      final checker = BackendConnectionChecker(apiClient: client);

      final result = await checker.check();

      expect(result.isConnected, isFalse);
      expect(result.error?.type, ApiErrorType.network);
      expect(result.summary, contains('Gagal terhubung'));
      expect(result.summary, contains('http://10.0.2.2:8000'));
    });

    test('checkAuthenticatedEndpoint() menolak bila belum ada token', () async {
      final adapter = _FakeAdapter(200, {});
      final checker = BackendConnectionChecker(apiClient: _clientWith(adapter));

      final result = await checker.checkAuthenticatedEndpoint();

      expect(result.isConnected, isFalse);
      expect(result.error?.type, ApiErrorType.unauthorized);
      expect(result.error?.message, contains('Belum ada token'));
      expect(adapter.lastRequest, isNull);
    });

    test('checkAuthenticatedEndpoint() sukses dengan header Bearer', () async {
      final adapter = _FakeAdapter(200, {
        'id': 1,
        'nim': '244107020195',
        'nama': 'Arya Ramadhan',
        'role': 'mahasiswa',
      });
      final checker = BackendConnectionChecker(
        apiClient: _clientWith(
          adapter,
          storage: _MemoryTokenStorage(token: 'token-jwt'),
        ),
      );

      final result = await checker.checkAuthenticatedEndpoint();

      expect(result.isConnected, isTrue);
      expect(adapter.lastRequest?.path, ApiEndpoints.me);
      expect(adapter.lastRequest?.headers['Authorization'], 'Bearer token-jwt');
    });

    test(
      'checkAuthenticatedEndpoint() melaporkan 401 dan menghapus token',
      () async {
        final adapter = _FakeAdapter(401, {'detail': 'Token tidak valid.'});
        final storage = _MemoryTokenStorage(token: 'token-basi');
        final checker = BackendConnectionChecker(
          apiClient: _clientWith(adapter, storage: storage),
        );

        final result = await checker.checkAuthenticatedEndpoint();

        expect(result.isConnected, isFalse);
        expect(result.error?.type, ApiErrorType.unauthorized);
        expect(await storage.hasToken(), isFalse);
      },
    );

    test('describeConfig() menyebut sumber base URL', () {
      final description = BackendConnectionChecker.describeConfig();
      expect(description, contains('Base URL'));
      expect(description, contains('deteksi platform'));
    });
  });
}
