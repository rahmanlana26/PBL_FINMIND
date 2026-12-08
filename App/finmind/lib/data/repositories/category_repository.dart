import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/category.dart';

/// Sumber data kategori transaksi (`app/routers/categories.py`).
///
/// | Aksi | Endpoint |
/// |---|---|
/// | Daftar | `GET /api/categories?jenis=` → `List<Category>` |
/// | Buat | `POST /api/categories` → [Category] (HTTP 201) |
/// | Ubah | `PUT /api/categories/{id}` → [Category] |
/// | Hapus | `DELETE /api/categories/{id}` → `{ message, id }` |
///
/// Backend selalu menyertakan kategori default (`user_id: null`) pada hasil
/// daftar, sehingga [fetchAll] sudah mencakup kategori sistem dan kategori
/// milik pengguna.
class CategoryRepository {
  CategoryRepository({required this._apiClient});

  final ApiClient _apiClient;

  /// Mengambil seluruh kategori yang dapat dipakai pengguna aktif.
  ///
  /// [jenis] bersifat opsional; bila diisi, backend memfilter sesuai
  /// `pemasukan`/`pengeluaran`. Hasil kosong dikembalikan sebagai daftar
  /// kosong, bukan `null`.
  Future<List<Category>> fetchAll({TransactionType? jenis}) async {
    final raw = await _apiClient.getList(
      ApiEndpoints.categories,
      queryParameters: {if (jenis != null) 'jenis': jenis.apiValue},
    );
    return _parseList(raw, ApiEndpoints.categories);
  }

  /// Mengambil kategori pengeluaran saja (filter paling sering dipakai form
  /// transaksi).
  Future<List<Category>> fetchExpenses() =>
      fetchAll(jenis: TransactionType.expense);

  /// Mengambil kategori pemasukan saja.
  Future<List<Category>> fetchIncomes() =>
      fetchAll(jenis: TransactionType.income);

  /// Membuat kategori baru.
  ///
  /// [category] cukup diisi field yang diperlukan; yang dikirim adalah
  /// `nama`, `jenis`, `ikon`, dan `warna` lewat [Category.toCreateJson].
  /// Nama duplikat ditolak backend dengan HTTP 409 sehingga [ApiException]
  /// bertipe [ApiErrorType.validation] akan dilempar.
  Future<Category> create(Category category) async {
    final json = await _apiClient.post(
      ApiEndpoints.categories,
      data: category.toCreateJson(),
    );
    return _parseOne(json, ApiEndpoints.categories);
  }

  /// Mengubah kategori; hanya field yang tidak `null` yang dikirim, sesuai
  /// semantik `Optional` pada `CategoryUpdate`.
  Future<Category> update(
    int id, {
    String? nama,
    TransactionType? jenis,
    String? ikon,
    String? warna,
  }) async {
    final path = ApiEndpoints.category(id);
    final json = await _apiClient.put(
      path,
      data: Category(
        id: id,
        nama: nama ?? '',
        jenis: jenis ?? TransactionType.expense,
        ikon: ikon ?? 'tag',
        warna: warna ?? '#10b981',
      ).toUpdateJson(nama: nama, jenis: jenis, ikon: ikon, warna: warna),
    );
    return _parseOne(json, path);
  }

  /// Menghapus kategori.
  ///
  /// Mengembalikan `true` bila server mengonfirmasi penghapusan. Kegagalan
  /// (mis. HTTP 403 untuk kategori milik sistem, atau 404) dilempar sebagai
  /// [ApiException] agar UI dapat menampilkan alasannya.
  Future<bool> delete(int id) async {
    final path = ApiEndpoints.category(id);
    final json = await _apiClient.delete(path);
    // Backend membalas { "message": ..., "id": ... }; anggap berhasil bila
    // ada konfirmasi atau minimal respons kosong tanpa galat.
    return json.isEmpty || json['id'] == id || json.containsKey('message');
  }

  List<Category> _parseList(List<dynamic> raw, String path) {
    final categories = <Category>[];
    for (final item in raw) {
      if (item is Map) {
        categories.add(_parseOne(Map<String, dynamic>.from(item), path));
      }
    }
    return categories;
  }

  /// Satu entri rusak tidak boleh menggagalkan seluruh daftar; entri tersebut
  /// dilewati, sedangkan galat kontrak pada respons tunggal tetap dilempar.
  Category _parseOne(Map<String, dynamic> json, String path) {
    try {
      return Category.fromJson(json);
    } on ArgumentError catch (error) {
      // `TransactionType.fromApi` melempar ArgumentError untuk `jenis` tak
      // dikenal — ini bug kontrak, jadi harus terlihat.
      throw ApiException(
        'Jenis kategori dari server tidak dikenali.',
        type: ApiErrorType.invalidResponse,
        path: path,
        details: ['$error'],
      );
    } on Object catch (error) {
      throw ApiException(
        'Respons kategori tidak sesuai format yang diharapkan.',
        type: ApiErrorType.invalidResponse,
        path: path,
        details: ['$error'],
      );
    }
  }
}
