import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/state_view.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';

/// Account creation/recovery is administered; no public endpoint is available.
class AccountAccessPage extends StatelessWidget {
  const AccountAccessPage({super.key, required this.recovery});
  final bool recovery;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: FinMindAppBar.subPage(
      title: recovery ? 'Pemulihan Akun' : 'Pendaftaran Akun',
      showLogo: true,
      showProfileButton: false,
    ),
    body: SafeArea(
      child: ListView(
        padding: EdgeInsets.all(
          AppConstants.responsiveHorizontalPadding(
            MediaQuery.sizeOf(context).width,
          ),
        ),
        children: [
          const SizedBox(height: 24),
          StateView.info(
            title: recovery
                ? 'Hubungi administrator FinMind'
                : 'Akun dibuat oleh administrator',
            message: recovery
                ? 'Pemulihan kata sandi mandiri belum tersedia. Hubungi administrator atau pengelola FinMind di kampus Anda untuk verifikasi kepemilikan akun. Jangan kirim kata sandi Anda.'
                : 'Mintalah administrator atau pengelola FinMind di kampus Anda membuat akun dengan email aktif. Setelah akun tersedia, gunakan email tersebut untuk masuk.',
            icon: recovery
                ? Icons.lock_reset_rounded
                : Icons.person_add_alt_1_rounded,
          ),
          const SizedBox(height: 24),
          BasicAppButton(
            title: 'Kembali ke Masuk',
            onPressed: () => Navigator.maybePop(context),
          ),
        ],
      ),
    ),
  );
}
