import 'package:flutter_test/flutter_test.dart';

import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/presentation/bloc/category/category_cubit.dart';
import 'package:finmind/presentation/bloc/category/category_state.dart';

import 'support/fake_repositories.dart';

void main() {
  group('CategoryCubit.load', () {
    test('state awal adalah initial tanpa data', () {
      final cubit = CategoryCubit(categoryRepository: FakeCategoryRepository());

      expect(cubit.state.status, CategoryStatus.initial);
      expect(cubit.state.categories, isEmpty);
      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.error, isNull);
    });

    test('memuat daftar dan memisahkan pemasukan/pengeluaran', () async {
      final repo = FakeCategoryRepository(
        categories: [
          FakeModels.category(id: 1, jenis: TransactionType.expense),
          FakeModels.category(
            id: 2,
            nama: 'Uang Saku',
            jenis: TransactionType.income,
          ),
        ],
      );
      final cubit = CategoryCubit(categoryRepository: repo);

      await cubit.load();

      expect(cubit.state.status, CategoryStatus.success);
      expect(cubit.state.categories, hasLength(2));
      expect(cubit.state.expenses, hasLength(1));
      expect(cubit.state.incomes, hasLength(1));
      expect(cubit.state.expenses.single.id, 1);
      expect(cubit.state.incomes.single.id, 2);
      expect(cubit.state.hasData, isTrue);
      expect(cubit.state.isEmpty, isFalse);
      expect(repo.fetchCalls, 1);
      expect(repo.lastJenis, isNull);
    });

    test('meneruskan filter jenis ke repository', () async {
      final repo = FakeCategoryRepository();
      final cubit = CategoryCubit(categoryRepository: repo);

      await cubit.load(jenis: TransactionType.income);

      expect(repo.lastJenis, TransactionType.income);
    });

    test('memancarkan loading sebelum success', () async {
      final cubit = CategoryCubit(categoryRepository: FakeCategoryRepository());
      final statuses = <CategoryStatus>[];
      final sub = cubit.stream.listen((s) => statuses.add(s.status));

      await cubit.load();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(statuses, [CategoryStatus.loading, CategoryStatus.success]);
    });

    test('daftar kosong tetap success dan menandai isEmpty', () async {
      final cubit = CategoryCubit(
        categoryRepository: FakeCategoryRepository(categories: []),
      );

      await cubit.load();

      expect(cubit.state.status, CategoryStatus.success);
      expect(cubit.state.isEmpty, isTrue);
      expect(cubit.state.hasError, isFalse);
    });

    test('kegagalan jaringan menjadi failure + error', () async {
      final cubit = CategoryCubit(
        categoryRepository: FakeCategoryRepository(fetchError: kNetworkError),
      );

      await cubit.load();

      expect(cubit.state.status, CategoryStatus.failure);
      expect(cubit.state.hasError, isTrue);
      expect(cubit.state.error?.type, ApiErrorType.network);
      expect(cubit.state.categories, isEmpty);
    });

    test('401 ditandai sessionExpired', () async {
      final cubit = CategoryCubit(
        categoryRepository: FakeCategoryRepository(
          fetchError: kUnauthorizedError,
        ),
      );

      await cubit.load();

      expect(cubit.state.error?.sessionExpired, isTrue);
      expect(cubit.state.error?.statusCode, 401);
    });
  });

  group('CategoryCubit.create', () {
    test('berhasil menambah kategori dan memuat ulang daftar', () async {
      final repo = FakeCategoryRepository();
      final cubit = CategoryCubit(categoryRepository: repo);
      await cubit.load();
      final before = cubit.state.categories.length;

      final created = await cubit.create(
        FakeModels.category(id: 9, nama: 'Jajan Kampus'),
      );

      expect(created, isNotNull);
      expect(created!.nama, 'Jajan Kampus');
      expect(repo.createCalls, 1);
      expect(repo.fetchCalls, 2);
      expect(cubit.state.categories, hasLength(before + 1));
      expect(cubit.state.isSubmitting, isFalse);
      expect(cubit.state.error, isNull);
    });

    test(
      'duplikat nama dari backend tersimpan sebagai error validasi',
      () async {
        final repo = FakeCategoryRepository(
          createError: const ApiException(
            'Kategori dengan nama tersebut sudah ada.',
            type: ApiErrorType.validation,
            statusCode: 409,
          ),
        );
        final cubit = CategoryCubit(categoryRepository: repo);

        final created = await cubit.create(FakeModels.category());

        expect(created, isNull);
        expect(cubit.state.error?.type, ApiErrorType.validation);
        expect(cubit.state.error?.statusCode, 409);
        expect(cubit.state.isSubmitting, isFalse);
        expect(cubit.state.categories, isEmpty);
      },
    );

    test('operasi tulis kedua diabaikan selama masih submitting', () async {
      final repo = FakeCategoryRepository();
      final cubit = CategoryCubit(categoryRepository: repo);

      final first = cubit.create(FakeModels.category(id: 21));
      final second = cubit.create(FakeModels.category(id: 22));
      await Future.wait([first, second]);

      expect(repo.createCalls, 1);
    });
  });

  group('CategoryCubit.update', () {
    test('berhasil mengubah kategori dan memuat ulang', () async {
      final repo = FakeCategoryRepository();
      final cubit = CategoryCubit(categoryRepository: repo);
      await cubit.load();

      final updated = await cubit.update(3, nama: 'Makan Harian');

      expect(updated, isNotNull);
      expect(updated!.nama, 'Makan Harian');
      expect(repo.updateCalls, 1);
      expect(repo.fetchCalls, 2);
      expect(cubit.state.isSubmitting, isFalse);
      expect(cubit.state.status, CategoryStatus.success);
    });

    test('gagal mengubah menyimpan error tanpa menghapus daftar', () async {
      final repo = FakeCategoryRepository(updateError: kNetworkError);
      final cubit = CategoryCubit(categoryRepository: repo);
      await cubit.load();

      final updated = await cubit.update(3, nama: 'X');

      expect(updated, isNull);
      expect(cubit.state.error?.type, ApiErrorType.network);
      expect(cubit.state.categories, isNotEmpty);
      expect(cubit.state.isSubmitting, isFalse);
    });
  });

  group('CategoryCubit.delete', () {
    test('berhasil menghapus kategori dan memuat ulang', () async {
      final repo = FakeCategoryRepository();
      final cubit = CategoryCubit(categoryRepository: repo);
      await cubit.load();
      expect(cubit.state.categories, hasLength(1));

      final deleted = await cubit.delete(3);

      expect(deleted, isTrue);
      expect(repo.deleteCalls, 1);
      expect(cubit.state.categories, isEmpty);
      expect(cubit.state.isSubmitting, isFalse);
    });

    test('kategori sistem (403) tidak dihapus dan error diteruskan', () async {
      final repo = FakeCategoryRepository(
        deleteError: const ApiException(
          'Kategori default tidak dapat dihapus.',
          type: ApiErrorType.forbidden,
          statusCode: 403,
        ),
      );
      final cubit = CategoryCubit(categoryRepository: repo);
      await cubit.load();

      final deleted = await cubit.delete(3);

      expect(deleted, isFalse);
      expect(cubit.state.error?.type, ApiErrorType.forbidden);
      expect(cubit.state.categories, hasLength(1));
    });
  });

  group('CategoryCubit.refresh & clearError', () {
    test(
      'refresh memperbarui daftar tanpa mengubah status menjadi loading',
      () async {
        final repo = FakeCategoryRepository();
        final cubit = CategoryCubit(categoryRepository: repo);
        await cubit.load();

        repo.categories = [
          FakeModels.category(id: 1),
          FakeModels.category(id: 2, nama: 'Transportasi'),
        ];
        await cubit.refresh();

        expect(cubit.state.status, CategoryStatus.success);
        expect(cubit.state.categories, hasLength(2));
      },
    );

    test('refresh gagal hanya mencatat error, status tetap success', () async {
      final repo = FakeCategoryRepository();
      final cubit = CategoryCubit(categoryRepository: repo);
      await cubit.load();

      repo.fetchError = kNetworkError;
      await cubit.refresh();

      expect(cubit.state.status, CategoryStatus.success);
      expect(cubit.state.error?.type, ApiErrorType.network);
    });

    test('clearError mengosongkan pesan kesalahan', () async {
      final cubit = CategoryCubit(
        categoryRepository: FakeCategoryRepository(fetchError: kNetworkError),
      );
      await cubit.load();
      expect(cubit.state.error, isNotNull);

      cubit.clearError();

      expect(cubit.state.error, isNull);
      expect(cubit.state.status, CategoryStatus.failure);
    });

    test('findById mengembalikan kategori yang cocok atau null', () async {
      final cubit = CategoryCubit(
        categoryRepository: FakeCategoryRepository(
          categories: [
            FakeModels.category(id: 1),
            FakeModels.category(id: 2, nama: 'Lain'),
          ],
        ),
      );
      await cubit.load();

      expect(cubit.state.findById(2)?.nama, 'Lain');
      expect(cubit.state.findById(99), isNull);
    });
  });
}
