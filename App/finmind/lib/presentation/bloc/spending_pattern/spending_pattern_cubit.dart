import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/repositories/spending_pattern_repository.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';
import 'package:finmind/presentation/bloc/spending_pattern/spending_pattern_state.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';

class SpendingPatternCubit extends Cubit<SpendingPatternState> {
  SpendingPatternCubit({
    required SpendingPatternRepository repository,
    TransactionChangeNotifier? changes,
  }) : this._(repository, changes);

  SpendingPatternCubit._(this._repository, TransactionChangeNotifier? changes)
    : super(const SpendingPatternState()) {
    _subscription = changes?.stream.listen((_) {
      final month = state.month;
      if (month != null) unawaited(load(month, refresh: true));
    });
  }
  final SpendingPatternRepository _repository;
  StreamSubscription<TransactionChange>? _subscription;
  int _revision = 0;

  Future<void> load(String month, {bool refresh = false}) async {
    if (isClosed) return;
    if (!refresh &&
        state.month == month &&
        (state.loading || state.data != null)) {
      return;
    }
    final revision = ++_revision;
    final previous = state.month == month ? state.data : null;
    emit(SpendingPatternState(month: month, data: previous, loading: true));
    try {
      final data = await _repository.fetch(month);
      if (isClosed || revision != _revision) return;
      emit(SpendingPatternState(month: month, data: data));
    } on ApiException catch (error) {
      if (isClosed || revision != _revision) return;
      emit(
        SpendingPatternState(
          month: month,
          data: previous,
          error: CubitError.fromException(error),
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    ++_revision;
    await _subscription?.cancel();
    return super.close();
  }
}
