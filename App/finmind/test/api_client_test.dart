import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/api_config.dart';
import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/token_storage.dart';

/// [HttpClientAdapter] palsu yang merekam request terakhir dan membalas
/// respons yang sudah ditentukan, sehingga tes tidak butuh server sungguhan.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.statusCode, this.body);

  final int statusCode;
  final Object? body;

  RequestOptions? lastRequest;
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

/// Adapter yang selalu melempar [DioException] untuk menguji jalur kegagalan
/// koneksi/timeout.
class _ThrowingAdapter implements HttpClientAdapter {
  _ThrowingAdapter(this.error);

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

/// [TokenStorage] palsu berbasis memori agar tes tidak menyentuh
/// `flutter_secure_storage` yang membutuhkan platform channel.
class _FakeTokenStorage implements TokenStorage {
  _FakeTokenStorage({this.token, this.tokenType = 'bearer'});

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

ApiClient _buildClient({
  required HttpClientAdapter adapter,
  TokenStorage? tokenStorage,
  void Function()? onUnauthorized,
}) {
  final dio = Dio()..httpClientAdapter = adapter;
  return ApiClient(
    dio: dio,
    tokenStorage: tokenStorage ?? _FakeTokenStorage(),
    baseUrl: 'http://127.0.0.1:8000',
    onUnauthorized: onUnauthorized,
  );
}

void main() {
  group('ApiConfig', () {
    test('normalizeBaseUrl membuang spasi, garis miring, dan /api ganda', () {
      expect(
        ApiConfig.normalizeBaseUrl(' http://host:8000/ '),
        'http://host:8000',
      );
      expect(
        ApiConfig.normalizeBaseUrl('http://host:8000/api/'),
        'http://host:8000',
      );
      expect(
        ApiConfig.normalizeBaseUrl('http://host:8000///'),
        'http://host:8000',
      );
    });

    test('endpoint menyisipkan prefiks /api tepat satu kali', () {
      expect(
        ApiConfig.endpoint('/auth/login'),
        '${ApiConfig.baseUrl}/api/auth/login',
      );
      expect(
        ApiConfig.endpoint('auth/login'),
        '${ApiConfig.baseUrl}/api/auth/login',
      );
      expect(
        ApiConfig.endpoint('/api/auth/login'),
        '${ApiConfig.baseUrl}/api/auth/login',
      );
    });
  });

  group('ApiEndpoints', () {
    test('path sesuai kontrak backend finmind-BE', () {
      expect(ApiEndpoints.login, '/api/auth/login');
      expect(ApiEndpoints.me, '/api/auth/me');
      expect(ApiEndpoints.logout, '/api/auth/logout');
      expect(ApiEndpoints.transactions, '/api/transactions');
      expect(ApiEndpoints.transaction(12), '/api/transactions/12');
      expect(ApiEndpoints.categories, '/api/categories');
      expect(ApiEndpoints.category(3), '/api/categories/3');
      expect(ApiEndpoints.budgets, '/api/budgets');
      expect(ApiEndpoints.budget('2024-10'), '/api/budgets/2024-10');
      expect(ApiEndpoints.dashboardSummary, '/api/dashboard/summary');
      expect(ApiEndpoints.mlPredict, '/api/ml/predict');
      expect(
        ApiEndpoints.mlPredictions('2024-10'),
        '/api/ml/predictions/2024-10',
      );
      expect(ApiEndpoints.health, '/api/health');
      expect(ApiEndpoints.healthMl, '/api/health/ml');
    });
  });

  group('TokenStorage (fake in-memory)', () {
    test('menyimpan, membaca, dan menghapus token', () async {
      final storage = _FakeTokenStorage();
      expect(await storage.hasToken(), isFalse);
      expect(await storage.readAuthorizationHeader(), isNull);

      await storage.saveToken(accessToken: 'abc.def.ghi');
      expect(await storage.hasToken(), isTrue);
      expect(await storage.readToken(), 'abc.def.ghi');
      expect(await storage.readAuthorizationHeader(), 'Bearer abc.def.ghi');

      await storage.clearToken();
      expect(await storage.hasToken(), isFalse);
      expect(await storage.readToken(), isNull);
    });

    test('token_type backend "bearer" menjadi "Bearer"', () async {
      final storage = _FakeTokenStorage(token: 'xyz', tokenType: 'bearer');
      expect(await storage.readAuthorizationHeader(), 'Bearer xyz');
    });
  });

  group('ApiClient', () {
    test('GET mengirim header Authorization Bearer', () async {
      final adapter = _FakeAdapter(200, {'id': 1, 'nim': '244107020195'});
      final client = _buildClient(
        adapter: adapter,
        tokenStorage: _FakeTokenStorage(token: 'token-jwt'),
      );

      final data = await client.get(ApiEndpoints.me);

      expect(data['nim'], '244107020195');
      expect(adapter.lastRequest?.headers['Authorization'], 'Bearer token-jwt');
      expect(adapter.lastRequest?.method, 'GET');
      expect(adapter.lastRequest?.path, '/api/auth/me');
    });

    test('request tanpa token tidak mengirim header Authorization', () async {
      final adapter = _FakeAdapter(200, {'access_token': 'jwt'});
      final client = _buildClient(adapter: adapter);

      final data = await client.post(
        ApiEndpoints.login,
        data: {'nim': '244107020195', 'password': '244107020195'},
        authenticated: false,
      );

      expect(data['access_token'], 'jwt');
      expect(
        adapter.lastRequest?.headers.containsKey('Authorization'),
        isFalse,
      );
    });

    test('query parameter kosong tidak dikirim', () async {
      final adapter = _FakeAdapter(200, <dynamic>[]);
      final client = _buildClient(adapter: adapter);

      await client.getList(
        ApiEndpoints.transactions,
        queryParameters: {'target_month': '', 'jenis': null, 'limit': 10},
      );

      expect(adapter.lastRequest?.queryParameters, {'limit': 10});
    });

    test('GET list mengembalikan List', () async {
      final adapter = _FakeAdapter(200, [
        {'id': 1, 'nama': 'Makanan & Minuman', 'jenis': 'pengeluaran'},
      ]);
      final client = _buildClient(adapter: adapter);

      final list = await client.getList(
        ApiEndpoints.categories,
        queryParameters: {'jenis': 'pengeluaran'},
      );

      expect(list, hasLength(1));
      expect((list.first as Map)['nama'], 'Makanan & Minuman');
    });

    test('400 menjadi ApiException.validation dengan pesan detail', () async {
      final adapter = _FakeAdapter(400, {
        'detail': 'Nominal transaksi harus lebih dari 0.',
      });
      final client = _buildClient(adapter: adapter);

      await expectLater(
        client.post(ApiEndpoints.transactions, data: {'nominal': 0}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.validation)
              .having((e) => e.statusCode, 'statusCode', 400)
              .having(
                (e) => e.message,
                'message',
                'Nominal transaksi harus lebih dari 0.',
              ),
        ),
      );
    });

    test('422 Pydantic merangkum pesan validasi per field', () async {
      final adapter = _FakeAdapter(422, {
        'detail': [
          {
            'loc': ['body', 'tanggal'],
            'msg': 'Input should be a valid date',
            'type': 'date_from_datetime_parsing',
          },
        ],
      });
      final client = _buildClient(adapter: adapter);

      await expectLater(
        client.post(ApiEndpoints.transactions, data: {'tanggal': 'x'}),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.validation)
              .having(
                (e) => e.message,
                'message',
                'tanggal: Input should be a valid date',
              )
              .having((e) => e.details, 'details', hasLength(1)),
        ),
      );
    });

    test('401 menghapus token dan memanggil onUnauthorized', () async {
      final adapter = _FakeAdapter(401, {'detail': 'Token tidak valid.'});
      final storage = _FakeTokenStorage(token: 'token-basi');
      var unauthorizedCalled = 0;
      final client = _buildClient(
        adapter: adapter,
        tokenStorage: storage,
        onUnauthorized: () => unauthorizedCalled++,
      );

      await expectLater(
        client.get(ApiEndpoints.me),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.unauthorized)
              .having(
                (e) => e.requiresReauthentication,
                'requiresReauthentication',
                isTrue,
              ),
        ),
      );

      expect(unauthorizedCalled, 1);
      expect(await storage.hasToken(), isFalse);
    });

    test('404 menjadi notFound', () async {
      final adapter = _FakeAdapter(404, {
        'detail': 'Anggaran untuk periode 2024-10 tidak ditemukan.',
      });
      final client = _buildClient(adapter: adapter);

      await expectLater(
        client.get(ApiEndpoints.budget('2024-10')),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.notFound)
              .having((e) => e.statusCode, 'statusCode', 404),
        ),
      );
    });

    test('500 menjadi server dengan pesan detail', () async {
      final adapter = _FakeAdapter(500, {'detail': 'Internal Server Error'});
      final client = _buildClient(adapter: adapter);

      await expectLater(
        client.get(ApiEndpoints.dashboardSummary),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', ApiErrorType.server)
              .having((e) => e.message, 'message', 'Internal Server Error'),
        ),
      );
    });

    test('body non-JSON tidak diteruskan mentah ke pengguna', () async {
      final adapter = _FakeAdapter(400, null);
      final client = _buildClient(adapter: adapter);

      await expectLater(
        client.get(ApiEndpoints.health),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Data yang dikirim belum sesuai. Periksa kembali isian Anda.',
          ),
        ),
      );
    });

    test('DELETE membaca body {"detail": "..."} dari backend', () async {
      final adapter = _FakeAdapter(200, {
        'detail': 'Transaksi berhasil dihapus.',
      });
      final client = _buildClient(
        adapter: adapter,
        tokenStorage: _FakeTokenStorage(token: 'token-jwt'),
      );

      final result = await client.delete(ApiEndpoints.transaction(7));

      expect(result['detail'], 'Transaksi berhasil dihapus.');
      expect(adapter.lastRequest?.method, 'DELETE');
      expect(adapter.lastRequest?.path, '/api/transactions/7');
    });

    test('PUT mengirim body JSON ke endpoint periode', () async {
      final adapter = _FakeAdapter(200, {
        'periode_bulan': '2024-10',
        'monthly_budget': 2450000,
      });
      final client = _buildClient(
        adapter: adapter,
        tokenStorage: _FakeTokenStorage(token: 'token-jwt'),
      );

      final result = await client.put(
        ApiEndpoints.budget('2024-10'),
        data: {'monthly_budget': 2450000},
      );

      expect(result['monthly_budget'], 2450000);
      expect(adapter.lastRequest?.method, 'PUT');
      expect(adapter.lastRequest?.data, {'monthly_budget': 2450000});
    });

    test('kegagalan koneksi menjadi ApiErrorType.network', () async {
      final client = ApiClient(
        dio: Dio()
          ..httpClientAdapter = _ThrowingAdapter(
            DioException(
              requestOptions: RequestOptions(path: ApiEndpoints.health),
              type: DioExceptionType.connectionError,
            ),
          ),
        tokenStorage: _FakeTokenStorage(token: 'token-jwt'),
        baseUrl: 'http://127.0.0.1:8000',
      );

      await expectLater(
        client.get(ApiEndpoints.health),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.network,
          ),
        ),
      );
    });

    test('timeout menjadi ApiErrorType.timeout', () async {
      final client = ApiClient(
        dio: Dio()
          ..httpClientAdapter = _ThrowingAdapter(
            DioException(
              requestOptions: RequestOptions(path: ApiEndpoints.health),
              type: DioExceptionType.receiveTimeout,
            ),
          ),
        tokenStorage: _FakeTokenStorage(token: 'token-jwt'),
        baseUrl: 'http://127.0.0.1:8000',
      );

      await expectLater(
        client.get(ApiEndpoints.health),
        throwsA(
          isA<ApiException>().having(
            (e) => e.type,
            'type',
            ApiErrorType.timeout,
          ),
        ),
      );
    });
  });
}
