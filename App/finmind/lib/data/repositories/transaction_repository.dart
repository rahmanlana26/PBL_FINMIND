import 'package:finmind/core/configs/api_endpoints.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/data/api_client.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/api_enums.dart';
import 'package:finmind/data/models/transaction.dart';

/// Sumber data transaksi (`app/routers/transactions.py`).
///
/// | Aksi | Endpoint |
/// |---|---|
/// | Daftar | `GET /api/transactions` (filter `target_month`, `jenis`, `kategori`, `limit`, `offset`) |
/// | Detail | `GET /api/transactions/{id}` |
/// | Buat | `POST /api/transactions` → HTTP 201 |
/// | Ubah | `PUT /api/transactions/{id}` |
/// | Hapus | `DELETE /api/transactions/{id}` |
///
/// Catatan kontrak: setiap perubahan transaksi membuat backend menyinkronkan
/// anggaran & proyeksi bulan terkait, sehingga pemanggil sebaiknya memuat ulang
/// data dashboard/anggaran setelah operasi tulis berhasil.
class TransactionRepository {
  TransactionRepository({required this._apiClient});

  /// Batas `limit` pada backend (`Query(default=100, ge=1, le=500)`).
  static const int maxLimit = 500;

  final ApiClient _apiClient;

  /// Mengambil daftar transaksi, terbaru lebih dulu.
  ///
  /// [targetMonth] berformat `YYYY-MM`; nilai `null`/tidak valid tidak dikirim
  /// sehingga backend memakai seluruh periode. [limit] dibatasi ke
  /// 1..[maxLimit] agar tidak ditolak validasi FastAPI.
  Future<List<Transaction>> fetchAll({
    String? targetMonth,
    TransactionType? jenis,
    String? kategori,
    int limit = 100,
    int offset = 0,
  }) async {
    final month = targetMonth != null && DatePeriod.isValidMonth(targetMonth)
        ? targetMonth
        : null;

    final raw = await _apiClient.getList(
      ApiEndpoints.transactions,
      queryParameters: {
        'target_month': ?month,
        if (jenis != null) 'jenis': jenis.apiValue,
        if (kategori != null && kategori.trim().isNotEmpty)
          'kategori': kategori.trim(),
        'limit': limit.clamp(1, maxLimit),
        'offset': offset < 0 ? 0 : offset,
      },
    );
    return _parseList(raw);
  }

  /// Mengambil transaksi pada satu bulan (`YYYY-MM`).
  Future<List<Transaction>> fetchByMonth(
    String targetMonth, {
    TransactionType? jenis,
    String? kategori,
    int limit = 100,
    int offset = 0,
  }) => fetchAll(
    targetMonth: targetMonth,
    jenis: jenis,
    kategori: kategori,
    limit: limit,
    offset: offset,
  );

  /// Mengambil satu transaksi; HTTP 404 menjadi [ApiErrorType.notFound].
  Future<Transaction> fetchById(int id) async {
    final json = await _apiClient.get(ApiEndpoints.transaction(id));
    return _parseOne(json, ApiEndpoints.transaction(id));
  }

  /// Membuat transaksi baru dari [Transaction].
  ///
  /// Nilai `id`/`userId` pada [draft] diabaikan; yang dikirim hanya `kategori`
  /// (atau `category_id` bila diisi), `nominal`, `tanggal`, `jenis`, dan
  /// `catatan` sesuai [Transaction.toCreateJson].
  Future<Transaction> create(Transaction draft) async {
    final json = await _apiClient.post(
      ApiEndpoints.transactions,
      data: draft.toCreateJson(),
    );
    return _parseOne(json, ApiEndpoints.transactions);
  }

  /// Mengubah transaksi; hanya field yang tidak `null` yang dikirim.
  Future<Transaction> update(
    int id, {
    int? categoryId,
    String? kategori,
    double? nominal,
    DateTime? tanggal,
    TransactionType? jenis,
    String? catatan,
  }) async {
    final path = ApiEndpoints.transaction(id);
    final payload =
        Transaction(
          id: id,
          userId: 0,
          kategori: kategori ?? '',
          nominal: nominal ?? 0,
          tanggal: tanggal ?? DateTime.now(),
          jenis: jenis ?? TransactionType.expense,
        ).toUpdateJson(
          categoryId: categoryId,
          kategori: kategori,
          nominal: nominal,
          tanggal: tanggal,
          jenis: jenis,
          catatan: catatan,
        );
    final json = await _apiClient.put(path, data: payload);
    return _parseOne(json, path);
  }

  /// Menghapus transaksi; mengembalikan `true` bila server mengonfirmasi.
  Future<bool> delete(int id) async {
    final json = await _apiClient.delete(ApiEndpoints.transaction(id));
    return json.isEmpty || json['id'] == id || json.containsKey('message');
  }

  List<Transaction> _parseList(List<dynamic> raw) {
    final transactions = <Transaction>[];
    for (final item in raw) {
      if (item is Map) {
        transactions.add(
          _parseOne(Map<String, dynamic>.from(item), ApiEndpoints.transactions),
        );
      }
    }
    return transactions;
  }

  Transaction _parseOne(Map<String, dynamic> json, String path) {
    if (json.isEmpty) {
      throw ApiException(
        'Respons transaksi kosong dari server.',
        type: ApiErrorType.invalidResponse,
        path: path,
      );
    }
    try {
      return Transaction.fromJson(json);
    } on FormatException catch (error) {
      throw ApiException(
        error.message.isEmpty
            ? 'Respons transaksi tidak sesuai format yang diharapkan.'
            : error.message,
        type: ApiErrorType.invalidResponse,
        path: path,
      );
    } on Object catch (error) {
      throw ApiException(
        'Respons transaksi tidak sesuai format yang diharapkan.',
        type: ApiErrorType.invalidResponse,
        path: path,
        details: ['$error'],
      );
    }
  }
}
