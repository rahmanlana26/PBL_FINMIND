import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/user.dart';
import 'package:finmind/presentation/bloc/auth/auth_state.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';
import 'package:finmind/presentation/helpers/profile_view.dart';

import 'support/fake_repositories.dart';

void main() {
  /// State terautentikasi dengan profil yang dapat disesuaikan per tes.
  AuthState authenticated({
    int id = 7,
    String? nim = '244107020195',
    String email = 'arya.ramadhan@finmind.app',
    String nama = 'Arya Ramadhan',
    UserRole role = UserRole.mahasiswa,
    DateTime? createdAt,
  }) => AuthState(
    status: AuthStatus.authenticated,
    user: User(
      id: id,
      email: email,
      nim: nim,
      nama: nama,
      role: role,
      createdAt: createdAt,
    ),
  );

  group('ProfileView data profil', () {
    test('nama diambil dari user.nama apa adanya', () {
      final state = authenticated(nama: 'Meita Sari Wulandari');

      expect(ProfileView.displayName(state), 'Meita Sari Wulandari');
      expect(ProfileView.hasProfile(state), isTrue);
    });

    test('nama hanya berisi spasi dianggap tidak tersedia', () {
      expect(ProfileView.displayName(authenticated(nama: '   ')), isNull);
      expect(ProfileView.hasProfile(authenticated(nama: '   ')), isTrue);
    });

    test('email login diambil dari user.email', () {
      expect(
        ProfileView.email(authenticated(email: 'arya.ramadhan@finmind.app')),
        'arya.ramadhan@finmind.app',
      );
    });

    test('email kosong menampilkan placeholder, bukan teks karangan', () {
      expect(ProfileView.email(authenticated(email: '')), ProfileView.unavailable);
      expect(
        ProfileView.email(authenticated(email: '   ')),
        ProfileView.unavailable,
      );
    });

    test('NIM diambil dari user.nim', () {
      expect(
        ProfileView.nim(authenticated(nim: '244107020195')),
        '244107020195',
      );
      expect(ProfileView.hasNim(authenticated(nim: '244107020195')), isTrue);
    });

    test('NIM kosong/null menampilkan placeholder karena NIM opsional', () {
      expect(ProfileView.nim(authenticated(nim: '')), ProfileView.unavailable);
      expect(ProfileView.nim(authenticated(nim: '  ')), ProfileView.unavailable);
      expect(ProfileView.nim(authenticated(nim: null)), ProfileView.unavailable);
      expect(ProfileView.hasNim(authenticated(nim: null)), isFalse);
    });

    test('role mahasiswa memakai label enum', () {
      expect(
        ProfileView.roleLabel(authenticated(role: UserRole.mahasiswa)),
        'Mahasiswa',
      );
    });

    test('role admin memakai label enum', () {
      expect(
        ProfileView.roleLabel(authenticated(role: UserRole.admin)),
        'Administrator',
      );
    });

    test('subtitle memuat peran dan tidak menyebut semester', () {
      final state = authenticated(role: UserRole.mahasiswa);

      expect(ProfileView.subtitle(state), 'Mahasiswa FinMind');
      expect(ProfileView.subtitle(state), isNot(contains('Semester')));
    });
  });

  group('ProfileView avatar', () {
    test('dua kata menghasilkan dua inisial', () {
      expect(ProfileView.initials(authenticated(nama: 'Arya Ramadhan')), 'AR');
    });

    test('satu kata menghasilkan satu inisial', () {
      expect(ProfileView.initials(authenticated(nama: 'Meita')), 'M');
    });

    test('tiga kata memakai huruf awal dan huruf akhir', () {
      expect(
        ProfileView.initials(authenticated(nama: 'Meita Sari Wulandari')),
        'MW',
      );
    });

    test('spasi berlebih diabaikan', () {
      expect(
        ProfileView.initials(authenticated(nama: '  arya   ramadhan  ')),
        'AR',
      );
    });
  });

  group('ProfileView tanggal bergabung', () {
    test('created_at valid diformat bahasa Indonesia', () {
      final state = authenticated(createdAt: DateTime(2024, 10, 1));

      expect(ProfileView.joinedAt(state), '1 Oktober 2024');
    });

    test('created_at null menyembunyikan baris tanggal', () {
      expect(ProfileView.joinedAt(authenticated()), isNull);
    });

    test('created_at dari JSON tidak valid menjadi null tanpa melempar', () {
      final user = User.fromJson({
        'id': 1,
        'nim': '244107020195',
        'email': 'arya.ramadhan@finmind.app',
        'nama': 'Arya Ramadhan',
        'role': 'mahasiswa',
        'created_at': 'bukan-tanggal',
      });

      final state = AuthState(status: AuthStatus.authenticated, user: user);

      expect(user.createdAt, isNull);
      expect(ProfileView.joinedAt(state), isNull);
    });

    test('created_at kosong dari JSON menjadi null', () {
      final user = User.fromJson({
        'id': 1,
        'nim': '244107020195',
        'email': 'arya.ramadhan@finmind.app',
        'nama': 'Arya Ramadhan',
        'role': 'mahasiswa',
        'created_at': '   ',
      });

      expect(user.createdAt, isNull);
    });
  });

  group('ProfileView penanganan state', () {
    test('state initial dianggap sedang memuat', () {
      const state = AuthState.initial();

      expect(ProfileView.isLoading(state), isTrue);
      expect(ProfileView.hasProfile(state), isFalse);
      expect(ProfileView.displayName(state), isNull);
    });

    test('semua getter aman saat user null', () {
      const state = AuthState(status: AuthStatus.unauthenticated);

      expect(ProfileView.displayName(state), isNull);
      expect(ProfileView.initials(state), ProfileView.unavailable);
      expect(ProfileView.nim(state), ProfileView.unavailable);
      expect(ProfileView.email(state), ProfileView.unavailable);
      expect(ProfileView.hasNim(state), isFalse);
      expect(ProfileView.roleLabel(state), ProfileView.unavailable);
      expect(ProfileView.joinedAt(state), isNull);
      expect(ProfileView.subtitle(state), 'Profil belum tersedia');
      expect(ProfileView.errorMessage(state), isNull);
      expect(ProfileView.canRetry(state), isFalse);
    });

    test('state authenticated dengan user tidak dianggap memuat', () {
      expect(ProfileView.isLoading(authenticated()), isFalse);
    });

    test(
      'error sesi kedaluwarsa terbaca sebagai pesan yang dapat dicoba ulang',
      () {
        final state = AuthState(
          status: AuthStatus.unauthenticated,
          error: CubitError.fromException(
            const ApiException(
              'Sesi Anda sudah berakhir. Silakan login kembali.',
              type: ApiErrorType.unauthorized,
              statusCode: 401,
            ),
          ),
        );

        expect(ProfileView.canRetry(state), isTrue);
        expect(ProfileView.errorMessage(state), contains('Sesi'));
      },
    );

    test('galat jaringan terbaca sebagai pesan yang dapat dicoba ulang', () {
      final state = AuthState(
        status: AuthStatus.authenticated,
        user: const User(
          id: 1,
          email: 'arya.ramadhan@finmind.app',
          nim: '244107020195',
          nama: 'Arya Ramadhan',
          role: UserRole.mahasiswa,
        ),
        error: CubitError.fromException(kNetworkError),
      );

      expect(ProfileView.canRetry(state), isTrue);
      expect(ProfileView.errorMessage(state), isNotNull);
    });
  });
}
