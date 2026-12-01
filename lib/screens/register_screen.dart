import 'package:material_ui/material_ui.dart';

import '../models/api_exception.dart';
import '../services/api_service.dart';
import '../services/auth_session.dart';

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
        _errorBanner = 'Anda wajib menyetujui syarat & ketentuan serta kebijakan privasi Singgah Medan.';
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
      // Jika API langsung mengembalikan token, session otomatis terisi.
      // Jika tidak, kembali ke halaman Masuk dengan notifikasi sukses.
      if (widget.session.token == null || widget.session.token!.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Akun berhasil dibuat! Silakan masuk.'),
            backgroundColor: Color(0xFF0F766E),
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

  Widget _fieldLabel(String text, {bool optional = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1C1917),
          ),
          children: optional
              ? const [
                  TextSpan(
                    text: ' (opsional)',
                    style: TextStyle(
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF78716C),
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
    const primaryTeal = Color(0xFF0F766E);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F4),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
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
                        'Daftar',
                        style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1C1917),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Buat akun baru untuk menjelajahi penginapan & kuliner Medan.',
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

                      // Nama Lengkap
                      _fieldLabel('Nama Lengkap'),
                      TextFormField(
                        controller: _namaController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: _inputDecoration(
                          hint: 'Masukkan nama lengkap',
                          errorText:
                              _serverError('nama') ?? _serverError('name'),
                        ),
                        validator: (v) {
                          if (v == null || v.trim().length < 2) {
                            return 'Nama lengkap minimal 2 karakter';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),

                      // Email
                      _fieldLabel('Email'),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        decoration: _inputDecoration(
                          hint: 'nama@email.com',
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

                      // Nomor HP / WhatsApp
                      _fieldLabel('Nomor HP / WhatsApp'),
                      TextFormField(
                        controller: _noHpController,
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        decoration: _inputDecoration(
                          hint: '081234567890',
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

                      // Jenis Kelamin (opsional)
                      _fieldLabel('Jenis Kelamin', optional: true),
                      DropdownButtonFormField<String>(
                        initialValue: _jenisKelamin,
                        decoration: _inputDecoration(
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
                        onChanged: (val) => setState(() => _jenisKelamin = val),
                      ),
                      const SizedBox(height: 14),

                      // Tanggal Lahir (opsional)
                      _fieldLabel('Tanggal Lahir', optional: true),
                      TextFormField(
                        controller: _tanggalLahirController,
                        readOnly: true,
                        onTap: _pilihTanggalLahir,
                        decoration: _inputDecoration(
                          hint: 'YYYY-MM-DD',
                          errorText: _serverError('tanggal_lahir'),
                          suffixIcon: IconButton(
                            onPressed: _pilihTanggalLahir,
                            icon: const Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Kota Asal (opsional)
                      _fieldLabel('Kota Asal', optional: true),
                      TextFormField(
                        controller: _kotaAsalController,
                        textCapitalization: TextCapitalization.words,
                        textInputAction: TextInputAction.next,
                        decoration: _inputDecoration(
                          hint: 'Contoh: Medan',
                          errorText: _serverError('kota_asal'),
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Password
                      _fieldLabel('Password'),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.next,
                        decoration: _inputDecoration(
                          hint: 'Min. 8 karakter, huruf & angka',
                          errorText: _serverError('password'),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 20,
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

                      // Ulangi Password
                      _fieldLabel('Ulangi password'),
                      TextFormField(
                        controller: _password2Controller,
                        obscureText: _obscurePassword2,
                        textInputAction: TextInputAction.done,
                        decoration: _inputDecoration(
                          hint: 'Ketik ulang password',
                          errorText: _serverError('password2'),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _obscurePassword2 = !_obscurePassword2,
                            ),
                            icon: Icon(
                              _obscurePassword2
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 20,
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
                      const SizedBox(height: 14),

                      // Checkbox Syarat & Ketentuan
                      InkWell(
                        onTap: () => setState(() => _setuju = !_setuju),
                        borderRadius: BorderRadius.circular(8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: Checkbox(
                                value: _setuju,
                                activeColor: primaryTeal,
                                onChanged: (val) =>
                                    setState(() => _setuju = val ?? false),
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

                      // Tombol Buat Akun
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
                                'Buat akun',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                      const SizedBox(height: 18),

                      // Tautan ke Halaman Masuk
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Sudah punya akun? ',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: Color(0xFF78716C),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.of(context).pop(),
                            child: const Text(
                              'Masuk',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: primaryTeal,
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
