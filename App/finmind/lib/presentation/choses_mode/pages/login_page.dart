import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/core/di/app_dependencies.dart';
import 'package:finmind/presentation/bloc/auth/auth_cubit.dart';
import 'package:finmind/presentation/bloc/auth/auth_state.dart';
import 'package:finmind/presentation/bloc/common/cubit_error.dart';

import 'register_page.dart';
import 'reset_password_page.dart';

/// Pola email yang dipakai validasi login.
///
/// Cukup ketat untuk menangkap salah ketik (`budi@mail`, `budi.mail.com`) tanpa
/// menolak alamat sah yang tidak lazim. Otoritas akhir tetap backend.
final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

/// Halaman login FinMind.
///
/// Memakai **email** dan password sesuai `POST /api/auth/login`. Seluruh proses
/// (loading, penyimpanan JWT, penanganan error, navigasi berdasarkan peran)
/// didelegasikan ke [AuthCubit] supaya halaman ini hanya mengurus input dan
/// tampilan.
///
/// Navigasi setelah berhasil **tidak** dilakukan di sini: `RootGate`
/// mendengarkan perubahan [AuthState] dan memindahkan halaman sesuai
/// [AuthState.role]. Dengan begitu auto-login dan login manual memakai jalur
/// yang sama.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  /// Kunci untuk mengisi kolom email dari tes maupun autofill.
  static const Key emailFieldKey = Key('login_email_field');

  /// Kunci untuk mengisi kolom kata sandi.
  static const Key passwordFieldKey = Key('login_password_field');

  /// Kunci tombol "Masuk".
  static const Key submitButtonKey = Key('login_submit_button');

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Mengirim kredensial ke [AuthCubit.login].
  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    // Tutup keyboard agar pesan error/loading terlihat.
    FocusScope.of(context).unfocus();
    await AppDependencies.authOf(context).login(
      email: _emailController.text.trim(),
      password: _passwordController.text,
    );
  }

  /// Kolom kata sandi dengan tombol tampil/sembunyikan.
  ///
  /// `obscureText` dijaga di state halaman (bukan di cubit) karena murni
  /// urusan tampilan.
  Widget _buildPasswordField(bool isSubmitting) {
    return TextFormField(
      key: LoginPage.passwordFieldKey,
      controller: _passwordController,
      enabled: !isSubmitting,
      obscureText: _obscurePassword,
      textInputAction: TextInputAction.done,
      autofillHints: const [AutofillHints.password],
      validator: _validatePassword,
      onFieldSubmitted: (_) {
        if (!isSubmitting) _submit();
      },
      decoration: InputDecoration(
        hintText: 'Masukkan kata sandi',
        hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
        prefixIcon: const Icon(Icons.lock_outline, color: Color(0xFF64748B)),
        suffixIcon: IconButton(
          icon: Icon(
            _obscurePassword
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: const Color(0xFF64748B),
          ),
          onPressed: () {
            setState(() {
              _obscurePassword = !_obscurePassword;
            });
          },
        ),
        filled: true,
        fillColor: const Color(0xFFF1F5F9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final horizontalPad = AppConstants.responsiveHorizontalPadding(
      MediaQuery.sizeOf(context).width,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const FinMindAppBar.subPage(
        title: 'Login',
        showLogo: true,
        showProfileButton: false,
      ),
      body: SafeArea(
        child: BlocBuilder<AuthCubit, AuthState>(
          builder: (context, authState) {
            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                horizontalPad,
                16.0,
                horizontalPad,
                AppConstants.bottomScrollPadding,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeaderCard(),
                    const SizedBox(height: 20),
                    _buildFormCard(
                      isSubmitting: authState.isSubmitting,
                      error: authState.error,
                    ),
                    const SizedBox(height: 16),
                    _buildSecurityBanner(),
                    const SizedBox(height: 36),
                    _buildFooter(),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Bagian tampilan [LoginPage]; dipisah agar blok `build` utama tetap ringkas
/// dan setiap kartu mudah ditinjau sendiri.
extension _LoginPageSections on _LoginPageState {
  /// Kartu header berisi judul dan subjudul (desain tidak berubah).
  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.lightBlueBackground,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.account_balance_wallet_outlined,
              color: AppColors.accentBlue,
              size: 32,
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Login ke Dompetmu',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Kelola keuanganmu hari ini',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Banner kegagalan login; memakai pesan dari backend apa adanya.
  Widget _buildErrorBanner(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.dangerLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.danger,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                height: 1.4,
                color: AppColors.danger,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSecurityBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.lightBlueBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.blueBorder, width: 1),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.verified_user_outlined,
            color: AppColors.accentBlue,
            size: 20,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Aman terenkripsi',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Color(0xFF1E3A8A),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter() {
    return Center(
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text(
            'Belum punya akun? ',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
          GestureDetector(
            onTap: () async {
              final email = await Navigator.push<String>(
                context,
                MaterialPageRoute(builder: (context) => const RegisterPage()),
              );
              if (!mounted || email == null) return;
              _emailController.text = email;
              _passwordController.clear();
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Akun berhasil dibuat. Silakan masuk.'),
                ),
              );
            },
            child: const Text(
              'Daftar Akun',
              style: TextStyle(
                color: AppColors.primaryDark,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

extension _LoginPageForm on _LoginPageState {
  /// Kartu form login: NIM, kata sandi, pesan error, dan tombol masuk.
  Widget _buildFormCard({
    required bool isSubmitting,
    required CubitError? error,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Email',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1D3557),
            ),
          ),
          const SizedBox(height: 8),
          TextFormField(
            key: LoginPage.emailFieldKey,
            controller: _emailController,
            enabled: !isSubmitting,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.username, AutofillHints.email],
            validator: _validateEmail,
            decoration: InputDecoration(
              hintText: 'nama@email.com',
              hintStyle: const TextStyle(color: Color(0xFF94A3B8)),
              prefixIcon: const Icon(
                Icons.alternate_email,
                color: Color(0xFF64748B),
              ),
              filled: true,
              fillColor: const Color(0xFFF1F5F9),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Flexible(
                child: Text(
                  'Kata Sandi',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1D3557),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: isSubmitting
                    ? null
                    : () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ResetPasswordPage(),
                          ),
                        );
                      },
                child: const Text(
                  'Pemulihan Akun',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF3B82F6),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildPasswordField(isSubmitting),
          if (error != null) ...[
            const SizedBox(height: 16),
            _buildErrorBanner(error.message),
          ],
          const SizedBox(height: 24),
          BasicAppButton(
            key: LoginPage.submitButtonKey,
            title: 'Masuk',
            icon: Icons.arrow_forward,
            iconAfterText: true,
            backgroundColor: AppColors.primaryNavy,
            isLoading: isSubmitting,
            isEnabled: !isSubmitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }

  /// Email wajib diisi dan harus berbentuk alamat email.
  ///
  /// Pemeriksaan di klien sengaja longgar (ada `@` dan domain bertitik) karena
  /// aturan sebenarnya milik backend; tujuannya hanya menahan salah ketik yang
  /// jelas sebelum request dikirim.
  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Email wajib diisi.';
    }
    if (!_emailPattern.hasMatch(email)) {
      return 'Format email tidak valid.';
    }
    return null;
  }

  /// Password wajib diisi. Panjang minimum **tidak** diperiksa di klien karena
  /// aturan sebenarnya milik backend; pesan `detail` dari server yang
  /// ditampilkan bila kredensial salah.
  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Kata sandi wajib diisi.';
    }
    return null;
  }
}
