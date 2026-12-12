# finmind

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.


Snapshot reads are GET-only; they never trigger ML. Missing snapshots return
prediction_state=never and model_status=NOT_GENERATED. Only the explicit
prediction action uses POST, for the current month. Expense analytics uses
GET /api/analysis/spending-pattern with a selected YYYY-MM period. Account
registration and recovery currently require the campus administrator; the app
does not simulate successful registration or sent recovery email.
