import 'package:material_ui/material_ui.dart';

import '../config/api_config.dart';
import '../models/api_exception.dart';
import '../services/api_service.dart';
import '../services/auth_session.dart';
import 'register_screen.dart';

/// Halaman Login App 2 (Mobile Flutter) selaras dengan tampilan auth CI4 Singgah Medan.
class LoginScreen extends StatefulWidget {
  final AuthSession session;
  final ApiService apiService;

  const LoginScreen({
    super.key,
    required this.session,
    required this.apiService,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorBanner;
  Map<String, List<String>> _fieldErrors = {};

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _errorBanner = null;
      _fieldErrors = {};
    });

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      await widget.apiService.login(
        email: _emailController.text,
        password: _passwordController.text,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorBanner = e.message;
        _fieldErrors = e.fieldErrors;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorBanner = 'Terjadi kesalahan tidak terduga saat login.';
      });
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String? _serverError(String field) {
    final list = _fieldErrors[field];
    return (list != null && list.isNotEmpty) ? list.first : null;
  }

  Future<void> _bukaLupaSandiDialog() async {
    final formKey = GlobalKey<FormState>();
    final emailCtrl = TextEditingController(text: _emailController.text.trim());
    final tglCtrl = TextEditingController();
    final pwCtrl = TextEditingController();
    final pw2Ctrl = TextEditingController();
    bool submitting = false;
    String? dialogError;

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Lupa Sandi'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Verifikasi email & tanggal lahir akun Anda untuk mengatur ulang kata sandi.',
                    style: TextStyle(fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  if (dialogError != null) ...[
                    Text(
                      dialogError!,
                      style: const TextStyle(
                        color: Color(0xFFDC2626),
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  TextFormField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'Email tidak valid.'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: tglCtrl,
                    readOnly: true,
                    onTap: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: ctx,
                        initialDate: DateTime(
                          now.year - 20,
                          now.month,
                          now.day,
                        ),
                        firstDate: DateTime(1930),
                        lastDate: now,
                      );
                      if (picked != null) {
                        final mm = picked.month.toString().padLeft(2, '0');
                        final dd = picked.day.toString().padLeft(2, '0');
                        tglCtrl.text = '${picked.year}-$mm-$dd';
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: 'Tanggal Lahir (YYYY-MM-DD)',
                      border: OutlineInputBorder(),
                      isDense: true,
                      suffixIcon: Icon(Icons.calendar_today, size: 18),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Tanggal lahir wajib diisi.'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: pwCtrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password Baru (min. 8 karakter)',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) => (v == null || v.length < 8)
                        ? 'Password minimal 8 karakter.'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: pw2Ctrl,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Ulangi Password Baru',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    validator: (v) => (v != pwCtrl.text)
                        ? 'Konfirmasi password tidak sama.'
                        : null,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: submitting ? null : () => Navigator.of(ctx).pop(),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: submitting
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;
                      setDialogState(() {
                        submitting = true;
                        dialogError = null;
                      });
                      try {
                        final msg = await widget.apiService.lupaSandi(
                          email: emailCtrl.text,
                          tanggalLahir: tglCtrl.text,
                          password: pwCtrl.text,
                          password2: pw2Ctrl.text,
                        );
                        if (ctx.mounted) Navigator.of(ctx).pop(msg);
                      } on ApiException catch (e) {
                        setDialogState(() {
                          submitting = false;
                          dialogError = e.message;
                        });
                      } catch (_) {
                        setDialogState(() {
                          submitting = false;
                          dialogError = 'Gagal mereset password.';
                        });
                      }
                    },
              child: submitting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Simpan Password'),
            ),
          ],
        ),
      ),
    );

    emailCtrl.dispose();
    tglCtrl.dispose();
    pwCtrl.dispose();
    pw2Ctrl.dispose();

    if (result != null && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(result)));
    }
  }

  InputDecoration _inputDecoration({
    String? hint,
    String? errorText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      errorText: errorText,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFD6D3D1)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFFD6D3D1)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF0F766E), width: 1.6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryTeal = Color(0xFF0F766E);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F4),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFE7E5E4)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Identitas Singgah Medan
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: primaryTeal.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.hotel_rounded,
                              color: primaryTeal,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Singgah Medan',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: primaryTeal,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Masuk',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1C1917),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Masuk ke akun Singgah Medan Anda untuk melanjutkan.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: Color(0xFF78716C),
                        ),
                      ),
                      const SizedBox(height: 20),

                      if (_errorBanner != null) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: const Color(0xFFFECACA)),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                color: Color(0xFFDC2626),
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _errorBanner!,
                                  style: const TextStyle(
                                    color: Color(0xFF991B1B),
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Email atau Username
                      const Padding(
                        padding: EdgeInsets.only(bottom: 6),
                        child: Text(
                          'Email atau Username',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1C1917),
                          ),
                        ),
                      ),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: _inputDecoration(
                          hint: 'Masukkan email atau username',
                          errorText: _serverError('email'),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Email atau username wajib diisi';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Password
                      const Padding(
                        padding: EdgeInsets.only(bottom: 6),
                        child: Text(
                          'Password',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF1C1917),
                          ),
                        ),
                      ),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _isLoading ? null : _submit(),
                        decoration: _inputDecoration(
                          hint: 'Masukkan password',
                          errorText: _serverError('password'),
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                _obscurePassword = !_obscurePassword;
                              });
                            },
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 20,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Password wajib diisi';
                          }
                          return null;
                        },
                      ),

                      // Lupa Sandi?
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _bukaLupaSandiDialog,
                          style: TextButton.styleFrom(
                            foregroundColor: primaryTeal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text(
                            'Lupa sandi?',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Tombol Masuk
                      FilledButton(
                        onPressed: _isLoading ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: primaryTeal,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: _isLoading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Masuk',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                      const SizedBox(height: 18),

                      // Tautan Daftar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Belum punya akun? ',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Color(0xFF78716C),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => RegisterScreen(
                                    session: widget.session,
                                    apiService: widget.apiService,
                                  ),
                                ),
                              );
                            },
                            child: const Text(
                              'Daftar',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: primaryTeal,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(height: 1, color: Color(0xFFE7E5E4)),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            widget.session.baseUrl == ApiConfig.localBaseUrl
                                ? 'Server: Lokal (127.0.0.1:8080)'
                                : 'Server: Ngrok',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF78716C),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: _isLoading
                                ? null
                                : () async {
                                    final nextUrl =
                                        widget.session.baseUrl ==
                                            ApiConfig.localBaseUrl
                                        ? ApiConfig.defaultBaseUrl
                                        : ApiConfig.localBaseUrl;
                                    await widget.session.setBaseUrl(nextUrl);
                                    if (mounted) setState(() {});
                                  },
                            style: TextButton.styleFrom(
                              foregroundColor: primaryTeal,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              widget.session.baseUrl == ApiConfig.localBaseUrl
                                  ? 'Pakai Ngrok'
                                  : 'Pakai Server Lokal',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
