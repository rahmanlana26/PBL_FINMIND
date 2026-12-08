import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/common/widgets/cards/metric_card.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/common/widgets/pill_tag.dart';
import 'package:finmind/common/widgets/scaffold_with_navbar.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/utils/formatters.dart';

import 'login_page.dart';
import 'ui_preview_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const int _inactiveTabIndex = -1;

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );

    return ScaffoldWithNavBar(
      currentIndex: _inactiveTabIndex,
      backgroundColor: AppColors.background,
      appBar: FinMindAppBar.subPage(
        title: 'Profil Saya',
        pageIcon: Icons.person_outline_rounded,
        showProfileButton: false,
        extraActions: [
          Padding(
            padding: EdgeInsets.only(right: horizontalPad - 8),
            child: IconButton(
              icon: const Icon(
                Icons.settings_outlined,
                color: AppColors.primaryDark,
              ),
              tooltip: 'Pengaturan',
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Pengaturan Akun')),
                );
              },
            ),
          ),
        ],
      ),
      body: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          scrollbars: false,
          dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse},
        ),
        child: ListView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            horizontalPad,
            12.0,
            horizontalPad,
            AppConstants.bottomScrollPadding,
          ),
          children: [
            // 1. Kartu Identitas Profil Utama
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 62,
                    height: 62,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryDark,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Text(
                        'M',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Meita',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Mahasiswa Aktif • Semester 4',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        SizedBox(height: 6),
                        PillTag(
                          label: 'Politeknik Negeri Malang',
                          variant: PillTagVariant.info,
                          fontSize: 10,
                          padding: EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // 2. Statistik Singkat Akun menggunakan MetricCard reusable
            Row(
              children: [
                const Expanded(
                  child: MetricCard(
                    compact: true,
                    label: 'Status Akun',
                    value: 'Aktif / Pro',
                    icon: Icons.verified_user_outlined,
                    iconColor: AppColors.accentBlue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: MetricCard(
                    compact: true,
                    label: 'Target Menabung',
                    value: formatRupiah(1500000),
                    icon: Icons.savings_outlined,
                    iconColor: AppColors.accentBlue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),

            // 3. Menu Pengaturan & Navigasi Profil
            const Text(
              'Pengaturan & Preferensi',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.primaryDark,
              ),
            ),
            const SizedBox(height: 12),

            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Column(
                children: [
                  _buildMenuItem(
                    Icons.person_outline,
                    'Edit Profil & Identitas',
                    () {},
                  ),
                  _divider(),
                  _buildMenuItem(
                    Icons.account_balance_wallet_outlined,
                    'Atur Sumber Dana Utama (Bank/E-Wallet)',
                    () {},
                  ),
                  _divider(),
                  _buildMenuItem(
                    Icons.notifications_active_outlined,
                    'Pengaturan Notifikasi & Pengingat',
                    () {},
                  ),
                  _divider(),
                  _buildMenuItem(
                    Icons.security_outlined,
                    'Keamanan & Kata Sandi',
                    () {},
                  ),
                  _divider(),
                  _buildMenuItem(
                    Icons.help_outline,
                    'Bantuan & Ketentuan Layanan',
                    () {},
                  ),
                  _divider(),
                  _buildMenuItem(
                    Icons.widgets_outlined,
                    'Preview Komponen UI Kit',
                    () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const UiPreviewPage(),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 4. Tombol Keluar / Logout menggunakan BasicAppButton reusable
            BasicAppButton(
              title: 'Keluar Akun (Logout)',
              isOutlined: true,
              icon: Icons.logout,
              iconSize: 18,
              backgroundColor: AppColors.dangerSoft,
              foregroundColor: AppColors.danger,
              borderColor: const Color(0xFFFCA5A5),
              textStyle: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.danger,
              ),
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const LoginPage()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String title, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.primaryNavy, size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryDark,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppColors.textMuted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() {
    return const Divider(
      height: 1,
      thickness: 1,
      color: AppColors.divider,
      indent: 50,
    );
  }
}
