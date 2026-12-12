import 'package:finmind/data/models/spending_pattern.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';

class SpendingPatternState {
  const SpendingPatternState({
    this.month,
    this.data,
    this.loading = false,
    this.error,
  });
  final String? month;
  final SpendingPattern? data;
  final bool loading;
  final CubitError? error;
}
