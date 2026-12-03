import 'package:material_ui/material_ui.dart';

import '../models/api_exception.dart';
import '../services/api_service.dart';
import '../services/auth_session.dart';

/// Halaman Daftar Akun Singgah Medan dengan identitas visual modern & logo resmi.
class RegisterScreen extends StatefulWidget {
  final AuthSession session;
  final ApiService apiService;

  const RegisterScreen({
    super.key,
    required this.session,
    required this.apiService,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const Color _brandDark = Color(0xFF0E4740);
  static const Color _brandTeal = Color(0xFF14534B);
  static const Color _accentGold = Color(0xFFD9A84E);
  static const Color _pageBg = Color(0xFFF6F3EC);
  static const Color _textDark = Color(0xFF182421);
  static const Color _textMuted = Color(0xFF6B7280);
  static const Color _borderSoft = Color(0xFFE6E1D6);

  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _emailController = TextEditingController();
  final _noHpController = TextEditingController();
  final _tanggalLahirController = TextEditingController();
  final _kotaAsalController = TextEditingController();
  final _passwordController = TextEditingController();
  final _password2Controller = TextEditingController();

  String? _jenisKelamin;
  bool _setuju = false;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscurePassword2 = true;
  String? _errorBanner;
  Map<String, List<String>> _fieldErrors = {};

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _noHpController.dispose();
    _tanggalLahirController.dispose();
    _kotaAsalController.dispose();
    _passwordController.dispose();
    _password2Controller.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggalLahir() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 20, now.month, now.day),
      firstDate: DateTime(1940),
      lastDate: now,
    );
    if (picked != null) {
      final y = picked.year.toString().padLeft(4, '0');
      final m = picked.month.toString().padLeft(2, '0');
      final d = picked.day.toString().padLeft(2, '0');
      setState(() {
        _tanggalLahirController.text = '$y-$m-$d';
      });
    }
  }

  Future<void> _submit() async {
    setState(() {
      _errorBanner = null;
      _fieldErrors = {};
    });

    if (!_formKey.currentState!.validate()) return;

    if (!_setuju) {
      setState(() {
        _errorBanner =
            'Anda wajib menyetujui syarat & ketentuan serta kebijakan privasi Singgah Medan.';
      });
      return;
    }

    setState(() => _isLoading = true);
    try {
      await widget.apiService.register(
        nama: _namaController.text,
        email: _emailController.text,
        noHp: _noHpController.text,
        jenisKelamin: _jenisKelamin,
        tanggalLahir: _tanggalLahirController.text,
        kotaAsal: _kotaAsalController.text,
        password: _passwordController.text,
        passwordConfirmation: _password2Controller.text,
      );

      if (!mounted) return;
      if (widget.session.token == null || widget.session.token!.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Akun berhasil dibuat! Silakan masuk.'),
            backgroundColor: _brandTeal,
          ),
        );
        Navigator.of(context).pop();
      } else {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorBanner = e.message;
        _fieldErrors = e.fieldErrors;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorBanner = 'Terjadi kesalahan saat mendaftarkan akun.';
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

  InputDecoration _inputDecoration({
    String? hint,
    IconData? prefixIcon,
    String? errorText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
      errorText: errorText,
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, size: 20, color: _brandTeal)
          : null,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: const Color(0xFFFAF9F6),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderSoft),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderSoft),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _brandTeal, width: 1.7),
      ),
    );
  }

  Widget _fieldLabel(String text, {bool optional = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: _textDark,
          ),
          children: optional
              ? const [
                  TextSpan(
                    text: ' (opsional)',
                    style: TextStyle(
                      fontWeight: FontWeight.w400,
                      color: _textMuted,
                    ),
                  ),
                ]
              : [],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _pageBg,
      body: Stack(
        children: [
          Positioned(
            top: -85,
            right: -65,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _brandTeal.withValues(alpha: 0.08),
              ),
            ),
          ),
          Positioned(
            top: 40,
            left: -75,
            child: Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _accentGold.withValues(alpha: 0.14),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 18,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Column(
                    children: [
                      // Tombol kembali + Logo Singgah Medan transparan tanpa kotak background
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => Navigator.of(context).pop(),
                          style: TextButton.styleFrom(
                            foregroundColor: _brandTeal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                          ),
                          icon: const Icon(Icons.arrow_back_rounded, size: 20),
                          label: const Text(
                            'Kembali ke Masuk',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Image.asset(
                        'logo.png',
                        height: 86,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 16),

                      Container(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: _borderSoft),
                          boxShadow: [
                            BoxShadow(
                              color: _brandDark.withValues(alpha: 0.08),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Buat Akun Baru',
                                style: TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.w800,
                                  color: _textDark,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Daftar untuk menjelajahi penginapan & kuliner khas Medan.',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: _textMuted,
                                ),
                              ),
                              const SizedBox(height: 20),

                              if (_errorBanner != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF2F2),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFFECACA),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.error_outline_rounded,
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

                              _fieldLabel('Nama Lengkap'),
                              TextFormField(
                                controller: _namaController,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                decoration: _inputDecoration(
                                  hint: 'Masukkan nama lengkap',
                                  prefixIcon: Icons.person_outline_rounded,
                                  errorText: _serverError('nama') ??
                                      _serverError('name'),
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().length < 2) {
                                    return 'Nama lengkap minimal 2 karakter';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),

                              _fieldLabel('Email'),
                              TextFormField(
                                controller: _emailController,
                                keyboardType: TextInputType.emailAddress,
                                textInputAction: TextInputAction.next,
                                decoration: _inputDecoration(
                                  hint: 'nama@email.com',
                                  prefixIcon: Icons.email_outlined,
                                  errorText: _serverError('email'),
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Email wajib diisi';
                                  }
                                  if (!v.contains('@')) {
                                    return 'Format email tidak valid';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),

                              _fieldLabel('Nomor HP / WhatsApp'),
                              TextFormField(
                                controller: _noHpController,
                                keyboardType: TextInputType.phone,
                                textInputAction: TextInputAction.next,
                                decoration: _inputDecoration(
                                  hint: '081234567890',
                                  prefixIcon: Icons.phone_outlined,
                                  errorText: _serverError('no_hp'),
                                ),
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Nomor HP / WhatsApp wajib diisi';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),

                              _fieldLabel('Jenis Kelamin', optional: true),
                              DropdownButtonFormField<String>(
                                initialValue: _jenisKelamin,
                                decoration: _inputDecoration(
                                  prefixIcon: Icons.wc_outlined,
                                  errorText: _serverError('jenis_kelamin'),
                                ),
                                hint: const Text('— Pilih —'),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'Laki-laki',
                                    child: Text('Laki-laki'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Perempuan',
                                    child: Text('Perempuan'),
                                  ),
                                ],
                                onChanged: (val) =>
                                    setState(() => _jenisKelamin = val),
                              ),
                              const SizedBox(height: 14),

                              _fieldLabel('Tanggal Lahir', optional: true),
                              TextFormField(
                                controller: _tanggalLahirController,
                                readOnly: true,
                                onTap: _pilihTanggalLahir,
                                decoration: _inputDecoration(
                                  hint: 'YYYY-MM-DD',
                                  prefixIcon: Icons.cake_outlined,
                                  errorText: _serverError('tanggal_lahir'),
                                  suffixIcon: IconButton(
                                    onPressed: _pilihTanggalLahir,
                                    icon: const Icon(
                                      Icons.calendar_today_outlined,
                                      size: 18,
                                      color: _textMuted,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),

                              _fieldLabel('Kota Asal', optional: true),
                              TextFormField(
                                controller: _kotaAsalController,
                                textCapitalization: TextCapitalization.words,
                                textInputAction: TextInputAction.next,
                                decoration: _inputDecoration(
                                  hint: 'Contoh: Medan',
                                  prefixIcon: Icons.location_city_outlined,
                                  errorText: _serverError('kota_asal'),
                                ),
                              ),
                              const SizedBox(height: 14),

                              _fieldLabel('Password'),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.next,
                                decoration: _inputDecoration(
                                  hint: 'Min. 8 karakter, huruf & angka',
                                  prefixIcon: Icons.lock_outline_rounded,
                                  errorText: _serverError('password'),
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(
                                      () => _obscurePassword =
                                          !_obscurePassword,
                                    ),
                                    icon: Icon(
                                      _obscurePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      size: 20,
                                      color: _textMuted,
                                    ),
                                  ),
                                ),
                                validator: (v) {
                                  if (v == null || v.length < 8) {
                                    return 'Password minimal 8 karakter';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 14),

                              _fieldLabel('Ulangi password'),
                              TextFormField(
                                controller: _password2Controller,
                                obscureText: _obscurePassword2,
                                textInputAction: TextInputAction.done,
                                decoration: _inputDecoration(
                                  hint: 'Ketik ulang password',
                                  prefixIcon: Icons.lock_reset_rounded,
                                  errorText: _serverError('password2'),
                                  suffixIcon: IconButton(
                                    onPressed: () => setState(
                                      () => _obscurePassword2 =
                                          !_obscurePassword2,
                                    ),
                                    icon: Icon(
                                      _obscurePassword2
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      size: 20,
                                      color: _textMuted,
                                    ),
                                  ),
                                ),
                                validator: (v) {
                                  if (v == null || v.isEmpty) {
                                    return 'Konfirmasi password wajib diisi';
                                  }
                                  if (v != _passwordController.text) {
                                    return 'Password tidak sama';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 16),

                              InkWell(
                                onTap: () =>
                                    setState(() => _setuju = !_setuju),
                                borderRadius: BorderRadius.circular(10),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: Checkbox(
                                        value: _setuju,
                                        activeColor: _brandTeal,
                                        onChanged: (val) => setState(
                                          () => _setuju = val ?? false,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Expanded(
                                      child: Text(
                                        'Saya menyetujui syarat & ketentuan serta kebijakan privasi Singgah Medan.',
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Color(0xFF44403C),
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              FilledButton(
                                onPressed: _isLoading ? null : _submit,
                                style: FilledButton.styleFrom(
                                  backgroundColor: _brandTeal,
                                  foregroundColor: Colors.white,
                                  elevation: 2,
                                  shadowColor: _brandTeal.withValues(
                                    alpha: 0.4,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 15,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: _isLoading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          color: Colors.white,
                                        ),
                                      )
                                    : const Text(
                                        'Buat Akun',
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                              ),
                              const SizedBox(height: 18),

                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    'Sudah punya akun? ',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: _textMuted,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => Navigator.of(context).pop(),
                                    child: const Text(
                                      'Masuk',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: _brandTeal,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
