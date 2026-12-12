import 'package:flutter/material.dart';

import 'account_access_page.dart';

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key});
  @override
  Widget build(BuildContext context) =>
      const AccountAccessPage(recovery: false);
}
