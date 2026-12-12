import 'package:flutter/material.dart';

import 'account_access_page.dart';

class ResetPasswordPage extends StatelessWidget {
  const ResetPasswordPage({super.key});
  @override
  Widget build(BuildContext context) => const AccountAccessPage(recovery: true);
}
