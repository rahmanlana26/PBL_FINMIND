import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/login_response.dart';
import 'package:finmind/data/models/user.dart';

void main() {
  group('User — UserOut', () {
    test('fromJson memetakan seluruh field', () {
      final user = User.fromJson({
        'id': 7,
        'nim': '244107020195',
        'email': 'arya.ramadhan@finmind.app',
        'nama': 'Arya Ramadhan',
        'role': 'mahasiswa',
        'created_at': '2024-10-01T08:30:00',
      });

      expect(user.id, 7);
      expect(user.nim, '244107020195');
      expect(user.email, 'arya.ramadhan@finmind.app');
      expect(user.nama, 'Arya Ramadhan');
      expect(user.role, UserRole.mahasiswa);
      expect(user.createdAt, DateTime(2024, 10, 1, 8, 30));
      expect(user.isAdmin, isFalse);
    });

    test('nim kosong/null menjadi null karena NIM opsional', () {
      final withoutNim = User.fromJson({
        'id': 2,
        'nim': null,
        'email': 'admin@finmind.app',
        'nama': 'Administrator',
        'role': 'admin',
      });
      expect(withoutNim.nim, isNull);
      expect(withoutNim.email, 'admin@finmind.app');

      final blankNim = User.fromJson({
        'id': 3,
        'nim': '   ',
        'email': 'budi@mail.com',
        'nama': 'Budi',
        'role': 'mahasiswa',
      });
      expect(blankNim.nim, isNull, reason: 'string kosong bukan NIM');
    });

    test('created_at null tetap null, bukan epoch', () {
      final user = User.fromJson({
        'id': 1,
        'nim': '123',
        'email': 'admin@finmind.app',
        'nama': 'Test',
        'role': 'admin',
        'created_at': null,
      });

      expect(user.createdAt, isNull);
      expect(user.role, UserRole.admin);
      expect(user.isAdmin, isTrue);
    });

    test('created_at rusak menjadi null tanpa melempar', () {
      final user = User.fromJson({
        'id': 1,
        'nim': '123',
        'email': 'budi@mail.com',
        'nama': 'Test',
        'role': 'mahasiswa',
        'created_at': 'bukan-tanggal',
      });

      expect(user.createdAt, isNull);
    });

    test('role tak dikenal jatuh ke mahasiswa', () {
      final user = User.fromJson({
        'id': 1,
        'nim': '123',
        'email': 'budi@mail.com',
        'nama': 'Test',
        'role': 'dosen',
      });

      expect(user.role, UserRole.mahasiswa);
    });

    test('initials diambil dari kata pertama dan terakhir', () {
      const user = User(
        id: 1,
        email: 'arya@finmind.app',
        nim: '1',
        nama: 'Arya Ramadhan',
        role: UserRole.mahasiswa,
      );
      expect(user.initials, 'AR');

      const single = User(
        id: 2,
        email: 'sinta@finmind.app',
        nim: '2',
        nama: 'Sinta',
        role: UserRole.mahasiswa,
      );
      expect(single.initials, 'S');

      const empty = User(
        id: 3,
        email: 'kosong@finmind.app',
        nim: '3',
        nama: '   ',
        role: UserRole.mahasiswa,
      );
      expect(empty.initials, '?');
    });

    test('toCreateJson memakai email sebagai kredensial, nim opsional', () {
      final body = User.toCreateJson(
        email: ' Budi@Mail.com ',
        password: 'rahasia',
        nama: ' Arya ',
        nim: ' 244107020195 ',
      );

      expect(body, {
        'email': 'budi@mail.com',
        'password': 'rahasia',
        'nama': 'Arya',
        'role': 'mahasiswa',
        'nim': '244107020195',
      });
    });

    test('toCreateJson tanpa nim tidak mengirim kunci nim', () {
      final body = User.toCreateJson(
        email: 'admin@finmind.app',
        password: 'rahasia',
        nama: 'Admin',
        role: UserRole.admin,
      );

      expect(body.containsKey('nim'), isFalse);
      expect(body['role'], 'admin');
    });

    test('round-trip toJson/fromJson menjaga nilai', () {
      final original = User.fromJson({
        'id': 9,
        'nim': '999',
        'email': 'budi@mail.com',
        'nama': 'Budi',
        'role': 'admin',
        'created_at': '2024-05-02T10:00:00',
      });

      final restored = User.fromJson(original.toJson());
      expect(restored, original);
    });
  });

  group('LoginResponse', () {
    Map<String, dynamic> validPayload() => {
      'access_token': 'abc.def.ghi',
      'token_type': 'bearer',
      'redirect_url': '/mahasiswa/dashboard',
      'user': {
        'id': 1,
        'nim': '244107020195',
        'email': 'arya.ramadhan@finmind.app',
        'nama': 'Arya',
        'role': 'mahasiswa',
        'created_at': null,
      },
    };

    test('fromJson memetakan token dan user', () {
      final response = LoginResponse.fromJson(validPayload());

      expect(response.accessToken, 'abc.def.ghi');
      expect(response.tokenType, 'bearer');
      expect(response.redirectUrl, '/mahasiswa/dashboard');
      expect(response.user.email, 'arya.ramadhan@finmind.app');
      expect(response.user.nim, '244107020195');
      expect(response.role, UserRole.mahasiswa);
      expect(response.isAdmin, isFalse);
    });

    test('authorizationHeader memakai skema bearer', () {
      final response = LoginResponse.fromJson(validPayload());
      expect(response.authorizationHeader, 'Bearer abc.def.ghi');
    });

    test('authorizationHeader tetap valid bila token_type kosong', () {
      final payload = validPayload()..['token_type'] = '';
      final response = LoginResponse.fromJson(payload);
      expect(response.authorizationHeader, 'Bearer abc.def.ghi');
    });

    test('redirect_url adalah path web, bukan route Flutter', () {
      final response = LoginResponse.fromJson(validPayload());

      // Nilai dari dashboard_url_for_role() di backend.
      expect(response.redirectUrl, startsWith('/mahasiswa/'));
      // Navigasi harus memakai role, bukan redirectUrl.
      expect(response.role, UserRole.mahasiswa);
    });

    test('role admin dikenali dari objek user', () {
      final payload = validPayload();
      (payload['user'] as Map<String, dynamic>)['role'] = 'admin';

      final response = LoginResponse.fromJson(payload);
      expect(response.role, UserRole.admin);
      expect(response.isAdmin, isTrue);
    });

    test('access_token kosong ditolak', () {
      final payload = validPayload()..['access_token'] = '   ';
      expect(
        () => LoginResponse.fromJson(payload),
        throwsA(isA<FormatException>()),
      );
    });

    test('objek user hilang ditolak', () {
      final payload = validPayload()..remove('user');
      expect(
        () => LoginResponse.fromJson(payload),
        throwsA(isA<FormatException>()),
      );
    });

    test('LoginRequest memakai email dan menormalkannya', () {
      const request = LoginRequest(
        email: '  Arya.Ramadhan@FinMind.App ',
        password: ' pass ',
      );
      expect(request.toJson(), {
        'email': 'arya.ramadhan@finmind.app',
        'password': ' pass ',
      });
    });
  });
}
