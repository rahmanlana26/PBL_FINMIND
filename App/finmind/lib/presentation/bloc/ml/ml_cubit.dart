import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:finmind/core/utils/date_period.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/models/ml_prediction.dart';
import 'package:finmind/data/repositories/ml_repository.dart';
import 'package:finmind/presentation/bloc/budget/budget_change.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';
import 'package:finmind/presentation/bloc/ml/ml_state.dart';
import 'package:finmind/presentation/bloc/transaction/transaction_change.dart';

/// Navigation/refresh reads snapshots. Only predict() explicitly requests ML.
class MlCubit extends Cubit<MlState> {
  MlCubit({
    required MlRepository mlRepository,
    TransactionChangeNotifier? changeNotifier,
    BudgetChangeNotifier? budgetChangeNotifier,
  }) : _repository = mlRepository,
       super(const MlState.initial()) {
    _changeSubscription = changeNotifier?.stream.listen((_) => _changed());
    _budgetSubscription = budgetChangeNotifier?.stream.listen(
      (_) => _changed(),
    );
  }
  final MlRepository _repository;
  StreamSubscription<TransactionChange>? _changeSubscription;
  StreamSubscription<BudgetChange>? _budgetSubscription;
  Future<void>? _readTask;
  String? _readMonth;
  int _revision = 0;
  bool _reloadPending = false;

  bool get listensToTransactionChanges => _changeSubscription != null;
  bool get listensToBudgetChanges => _budgetSubscription != null;

  Future<void> loadPrediction({String? targetMonth}) =>
      loadSaved(targetMonth ?? DatePeriod.currentApiMonth());

  Future<void> loadSaved(String month) {
    if (isClosed) return Future.value();
    if (state.isPredicting) {
      _reloadPending = true;
      return Future.value();
    }
    if (_readTask != null && _readMonth == month) return _readTask!;
    _readMonth = month;
    final revision = ++_revision;
    final sameMonth = state.targetMonth == month;
    emit(
      MlState(
        status: MlStatus.loading,
        targetMonth: month,
        prediction: sameMonth ? state.prediction : null,
      ),
    );
    final task = _read(month, revision);
    _readTask = task;
    return task;
  }

  Future<void> _read(String month, int revision) async {
    try {
      final prediction = await _repository.fetchPrediction(month);
      if (isClosed || revision != _revision) return;
      emit(
        MlState(
          status: MlStatus.success,
          targetMonth: month,
          prediction: prediction,
        ),
      );
    } on ApiException catch (error) {
      if (isClosed || revision != _revision) return;
      emit(
        state.copyWith(
          status: state.prediction == null
              ? MlStatus.failure
              : MlStatus.success,
          error: CubitError.fromException(error),
        ),
      );
    } finally {
      if (revision == _revision) {
        _readTask = null;
        _readMonth = null;
      }
      if (!isClosed && _reloadPending && revision == _revision) {
        _reloadPending = false;
        unawaited(refresh());
      }
    }
  }

  Future<MlPrediction?> predict({String? targetMonth}) async {
    if (isClosed || state.isPredicting) return null;
    final month =
        targetMonth ?? state.targetMonth ?? DatePeriod.currentApiMonth();
    final revision = ++_revision;
    _readTask = null;
    emit(
      state.copyWith(isPredicting: true, targetMonth: month, clearError: true),
    );
    try {
      final prediction = await _repository.predict(targetMonth: month);
      if (isClosed || revision != _revision) return null;
      emit(
        MlState(
          status: MlStatus.success,
          targetMonth: month,
          prediction: prediction,
        ),
      );
      return prediction;
    } on ApiException catch (error) {
      if (isClosed || revision != _revision) return null;
      emit(
        state.copyWith(
          isPredicting: false,
          error: CubitError.fromException(error),
        ),
      );
      return null;
    } finally {
      if (!isClosed && _reloadPending) {
        _reloadPending = false;
        unawaited(refresh());
      }
    }
  }

  Future<void> refresh() =>
      loadSaved(state.targetMonth ?? DatePeriod.currentApiMonth());
  void clearError() {
    if (!isClosed) emit(state.copyWith(clearError: true));
  }

  void _changed() {
    if (isClosed || state.status == MlStatus.initial) return;
    if (_readTask != null || state.isPredicting) {
      _reloadPending = true;
      return;
    }
    unawaited(refresh());
  }

  Future<void> disposeChangesSubscription() async {
    await _changeSubscription?.cancel();
    _changeSubscription = null;
    await _budgetSubscription?.cancel();
    _budgetSubscription = null;
  }

  @override
  Future<void> close() async {
    ++_revision;
    await disposeChangesSubscription();
    return super.close();
  }
}
