import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/repositories/dashboard_repository.dart';

import 'support/fake_api.dart';

/// Fase 5.8 — audit dan pembersihan.
///
/// Tes ini mengunci **temuan audit** agar tidak berubah tanpa sengaja:
///
/// 1. Berkas benar-benar kosong tidak boleh dibiarkan (mereka membingungkan
///    dan gagal dibaca analyzer sebagai "library").
/// 2. Berkas yang masih dipakai tidak boleh dihapus — dijaga dengan memastikan
///    referensinya masih ada.
/// 3. Stub yang sengaja belum diimplementasikan harus tetap melempar kesalahan
///    yang jelas, bukan `NoSuchMethodError`.
///
/// Tes ini **tidak** menghapus berkas apa pun. Penghapusan dilakukan manual
/// setelah referensi terbukti nol; lihat laporan Fase 5.8.
void main() {
  const themeCubitPath = 'lib/presentation/choses_mode/bloc/theme_cubit.dart';
  const choseModePath = 'lib/presentation/choses_mode/pages/chose_mode.dart';

  group('Fase 5.8 Audit berkas yatim', () {
    test('5.8.1 berkas kosong sudah dihapus dari repositori', () {
      // Sebelum Fase 5.8 kedua berkas hanya berisi satu byte newline (0x0a)
      // dan tidak dirujuk berkas mana pun, sehingga dihapus. Tes ini menjaga
      // agar berkas kosong tidak muncul kembali.
      for (final path in <String>[themeCubitPath, choseModePath]) {
        expect(
          File(path).existsSync(),
          isFalse,
          reason: '$path seharusnya sudah dihapus pada Fase 5.8',
        );
      }
    });

    test('5.8.2 tidak ada satu pun berkas yang mengimpor kedua berkas yatim', () {
      final offenders = <String>[];
      // Berkas audit ini sendiri menyebut nama berkas yatim, jadi dikecualikan.
      final sources =
          <File>[
            ...Directory('lib').listSync(recursive: true).whereType<File>(),
            ...Directory('test').listSync(recursive: true).whereType<File>(),
          ].where(
            (f) =>
                f.path.endsWith('.dart') &&
                !f.path.endsWith('audit_cleanup_test.dart'),
          );

      for (final file in sources) {
        final content = file.readAsStringSync();
        if (content.contains('theme_cubit.dart') ||
            content.contains('chose_mode.dart')) {
          offenders.add(file.path);
        }
      }

      expect(
        offenders,
        isEmpty,
        reason: 'berkas berikut masih mengimpor kode yatim: $offenders',
      );
    });

    test('5.8.3 CategoryItem masih dipakai sehingga tidak boleh dihapus', () {
      // Enam berkas masih merujuk CategoryItem lewat pill_tag, insight_card,
      // pola_konsumsi_page, dan recommendation_view. Menghapus app_constants
      // akan mematahkan seluruh build.
      final referencing = <String>[];
      for (final file
          in Directory('lib')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart'))
              .where((f) => !f.path.endsWith('app_constants.dart'))) {
        if (file.readAsStringSync().contains('CategoryItem')) {
          referencing.add(file.uri.pathSegments.last);
        }
      }

      expect(
        referencing,
        isNotEmpty,
        reason: 'CategoryItem masih direferensikan berkas aktif',
      );
      expect(
        referencing,
        containsAll(<String>[
          'pill_tag.dart',
          'insight_card.dart',
          'recommendation_view.dart',
        ]),
      );
    });
  });

  group('Fase 5.8 Stub yang sengaja belum tersedia', () {
    test('5.8.4 fetchAdminSummary melempar UnsupportedError yang jelas', () {
      final repository = DashboardRepository(
        apiClient: ApiClient(
          baseUrl: 'http://127.0.0.1:1',
          tokenStorage: FakeTokenStorage(),
        ),
      );

      expect(
        () => repository.fetchAdminSummary(),
        throwsA(
          isA<UnsupportedError>().having(
            (e) => e.message,
            'message',
            contains('AdminDashboardSummary'),
          ),
        ),
      );
    });

    test('5.8.5 endpoint admin tetap tercatat walau belum dipakai', () {
      expect(
        ApiEndpoints.dashboardAdminSummary,
        '/api/dashboard/admin/summary',
      );
    });
  });
}
