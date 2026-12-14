import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:finmind/common/widgets/button/basic_app_button.dart';
import 'package:finmind/common/widgets/finmind_app_bar.dart';
import 'package:finmind/core/configs/app_constants.dart';
import 'package:finmind/core/configs/theme/app_colors.dart';
import 'package:finmind/data/api_exception.dart';
import 'package:finmind/data/repositories/auth_repository.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  static const submitButtonKey = Key('register_submit_button');
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _nim = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _loading = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    for (final c in [_nama, _nim, _email, _password, _confirmation]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !(_form.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final user = await context.read<AuthRepository>().register(
        nama: _nama.text,
        nim: _nim.text,
        email: _email.text,
        password: _password.text,
      );
      if (mounted) Navigator.pop(context, user.email);
    } on ApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Pendaftaran gagal. Silakan coba kembali.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _field(
    String label,
    TextEditingController controller,
    IconData icon,
    String? Function(String?) validator, {
    bool password = false,
    TextInputType? keyboardType,
    List<String>? autofillHints,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      controller: controller,
      enabled: !_loading,
      validator: validator,
      obscureText: password && _obscure,
      keyboardType: keyboardType,
      autofillHints: autofillHints,
      textInputAction: controller == _confirmation
          ? TextInputAction.done
          : TextInputAction.next,
      onFieldSubmitted: controller == _confirmation ? (_) => _submit() : null,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: const Color(0xFFF1F5F9),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        suffixIcon: password
            ? IconButton(
                tooltip: _obscure
                    ? 'Tampilkan kata sandi'
                    : 'Sembunyikan kata sandi',
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                ),
              )
            : null,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_loading,
    child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: const FinMindAppBar.subPage(
        title: 'Daftar Akun',
        showLogo: true,
        showProfileButton: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(
            AppConstants.responsiveHorizontalPadding(
              MediaQuery.sizeOf(context).width,
            ),
          ),
          child: AutofillGroup(
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Buat Akun FinMind',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Daftar dengan email aktif. Gunakan email dan kata sandi yang sama untuk masuk.',
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _field(
                          'Nama lengkap',
                          _nama,
                          Icons.person_outline,
                          (v) =>
                              (v?.trim().length ?? 0) < 2 ||
                                  v!.trim().length > 120
                              ? 'Nama harus 2–120 karakter.'
                              : null,
                          autofillHints: const [AutofillHints.name],
                        ),
                        _field(
                          'NIM (opsional)',
                          _nim,
                          Icons.badge_outlined,
                          (v) => (v?.trim().length ?? 0) > 50
                              ? 'NIM maksimal 50 karakter.'
                              : null,
                        ),
                        _field(
                          'Email',
                          _email,
                          Icons.alternate_email,
                          (v) =>
                              (v?.trim().length ?? 0) > 160 ||
                                  !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                      .hasMatch(v?.trim() ?? '')
                              ? 'Masukkan email yang valid.'
                              : null,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                        ),
                        _field(
                          'Kata sandi',
                          _password,
                          Icons.lock_outline,
                          (v) => (v?.length ?? 0) < 8
                              ? 'Kata sandi minimal 8 karakter.'
                              : utf8.encode(v!).length > 72
                              ? 'Kata sandi maksimal 72 byte.'
                              : null,
                          password: true,
                          autofillHints: const [AutofillHints.newPassword],
                        ),
                        _field(
                          'Konfirmasi kata sandi',
                          _confirmation,
                          Icons.lock_outline,
                          (v) => v != _password.text
                              ? 'Konfirmasi kata sandi tidak sama.'
                              : null,
                          password: true,
                        ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: Text(
                              _error!,
                              style: const TextStyle(color: AppColors.danger),
                            ),
                          ),
                        BasicAppButton(
                          key: RegisterPage.submitButtonKey,
                          title: 'Daftar Akun',
                          isLoading: _loading,
                          isEnabled: !_loading,
                          onPressed: _submit,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: _loading ? null : () => Navigator.pop(context),
                    child: const Text('Sudah punya akun? Masuk'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
