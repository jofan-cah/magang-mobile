import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../../core/api/magang_api.dart';
import '../../../core/theme/app_colors.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _nameCtrl    = TextEditingController();
  final _emailCtrl   = TextEditingController();
  final _passCtrl    = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure1     = true;
  bool _obscure2     = true;
  bool _loading      = false;
  bool _done         = false;
  String? _error;

  // School & supervisor state
  List<Map<String, dynamic>> _schools     = [];
  List<Map<String, dynamic>> _supervisors = [];
  String? _selectedSchoolId;
  String? _selectedSupervisorId;
  bool _loadingSchools      = false;
  bool _loadingSupervisors  = false;

  @override
  void initState() {
    super.initState();
    _loadSchools();
  }

  @override
  void dispose() {
    _nameCtrl.dispose(); _emailCtrl.dispose();
    _passCtrl.dispose(); _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSchools() async {
    setState(() => _loadingSchools = true);
    try {
      final resp = await ref.read(magangApiProvider).getSchools();
      final list = (resp['data'] as List?) ?? [];
      setState(() {
        _schools = list.map((e) => e as Map<String, dynamic>).toList();
      });
    } catch (_) {}
    setState(() => _loadingSchools = false);
  }

  Future<void> _onSchoolChanged(String? schoolId) async {
    setState(() {
      _selectedSchoolId      = schoolId;
      _selectedSupervisorId  = null;
      _supervisors           = [];
    });
    if (schoolId == null) return;

    setState(() => _loadingSupervisors = true);
    try {
      final resp = await ref.read(magangApiProvider).getSchoolSupervisors(schoolId);
      final list = (resp['data'] as List?) ?? [];
      setState(() {
        _supervisors = list.map((e) => e as Map<String, dynamic>).toList();
      });
    } catch (_) {}
    setState(() => _loadingSupervisors = false);
  }

  Future<void> _submit() async {
    final name  = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final pass  = _passCtrl.text;
    final conf  = _confirmCtrl.text;

    if (name.isEmpty || email.isEmpty || pass.isEmpty) {
      setState(() => _error = 'Semua field wajib diisi.'); return;
    }
    if (pass != conf) {
      setState(() => _error = 'Password tidak cocok.'); return;
    }
    if (pass.length < 8) {
      setState(() => _error = 'Password minimal 8 karakter.'); return;
    }

    setState(() { _loading = true; _error = null; });
    try {
      final resp = await ref.read(magangApiProvider).register(
        name: name,
        email: email,
        password: pass,
        passwordConfirmation: conf,
        schoolId: _selectedSchoolId,
        supervisorId: _selectedSupervisorId,
      );
      final data = resp['data'] as Map<String, dynamic>? ?? {};

      if (data['auto_verified'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Akun aktif. Silakan login.'), backgroundColor: kSuccess),
          );
          context.go('/login');
        }
      } else {
        setState(() { _done = true; _loading = false; });
      }
    } on DioException catch (e) {
      final msg = (e.response?.data as Map?)?['message'] as String? ?? 'Terjadi kesalahan.';
      setState(() { _error = msg; _loading = false; });
    } catch (_) {
      setState(() { _error = 'Terjadi kesalahan. Coba lagi.'; _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(child: _done ? _SuccessView(_emailCtrl.text.trim()) : _formView()),
    );
  }

  Widget _formView() => SingleChildScrollView(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        GestureDetector(
          onTap: () => context.pop(),
          child: const Icon(Icons.arrow_back_rounded, color: kPrimary),
        ),
        const SizedBox(height: 28),
        const Text('Buat Akun', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: kPrimary)),
        const SizedBox(height: 6),
        const Text('Daftarkan diri untuk program magang Rasi Group.', style: TextStyle(color: Colors.black54, fontSize: 14)),
        const SizedBox(height: 32),

        _buildField(_nameCtrl, 'Nama Lengkap', Icons.person_outline_rounded),
        const SizedBox(height: 14),
        _buildField(_emailCtrl, 'Email', Icons.email_outlined, keyboardType: TextInputType.emailAddress),
        const SizedBox(height: 14),
        _buildPasswordField(_passCtrl, 'Password', _obscure1, () => setState(() => _obscure1 = !_obscure1)),
        const SizedBox(height: 14),
        _buildPasswordField(_confirmCtrl, 'Konfirmasi Password', _obscure2, () => setState(() => _obscure2 = !_obscure2)),

        const SizedBox(height: 20),
        const Text('Asal Sekolah (opsional)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black54)),
        const SizedBox(height: 8),
        _buildSchoolDropdown(),

        if (_selectedSchoolId != null) ...[
          const SizedBox(height: 14),
          const Text('Guru Pendamping', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black54)),
          const SizedBox(height: 8),
          _buildSupervisorDropdown(),
        ],

        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: kError, fontSize: 13)),
        ],

        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _loading ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: kPrimary, foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _loading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Text('Daftar', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: () => context.pop(),
            child: const Text('Sudah punya akun? Masuk', style: TextStyle(color: kPrimary)),
          ),
        ),
      ],
    ),
  );

  Widget _buildSchoolDropdown() {
    if (_loadingSchools) {
      return const Center(child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)));
    }
    return DropdownButtonFormField<String>(
      value: _selectedSchoolId,
      hint: const Text('Pilih sekolah...', style: TextStyle(fontSize: 14, color: Colors.black38)),
      isExpanded: true,
      decoration: _dropdownDecoration(),
      items: [
        const DropdownMenuItem(value: null, child: Text('— Tidak ada —', style: TextStyle(fontSize: 14, color: Colors.black45))),
        ..._schools.map((s) => DropdownMenuItem(
          value: s['id'] as String,
          child: Text(s['name'] as String? ?? '', style: const TextStyle(fontSize: 14)),
        )),
      ],
      onChanged: (val) => _onSchoolChanged(val),
    );
  }

  Widget _buildSupervisorDropdown() {
    if (_loadingSupervisors) {
      return const Center(child: SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2)));
    }
    if (_supervisors.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: kSurface, borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.black12),
        ),
        child: const Text('Tidak ada guru pendamping terdaftar untuk sekolah ini.', style: TextStyle(fontSize: 13, color: Colors.black45)),
      );
    }
    return DropdownButtonFormField<String>(
      value: _selectedSupervisorId,
      hint: const Text('Pilih guru pendamping...', style: TextStyle(fontSize: 14, color: Colors.black38)),
      isExpanded: true,
      decoration: _dropdownDecoration(),
      items: [
        const DropdownMenuItem(value: null, child: Text('— Tidak dipilih —', style: TextStyle(fontSize: 14, color: Colors.black45))),
        ..._supervisors.map((s) => DropdownMenuItem(
          value: s['id'] as String,
          child: Text(s['name'] as String? ?? '', style: const TextStyle(fontSize: 14)),
        )),
      ],
      onChanged: (val) => setState(() => _selectedSupervisorId = val),
    );
  }

  InputDecoration _dropdownDecoration() => InputDecoration(
    filled: true, fillColor: kSurface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.black12)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.black12)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kPrimary)),
  );

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, {TextInputType? keyboardType}) =>
    TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20, color: Colors.black38),
        filled: true, fillColor: kSurface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.black12)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.black12)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kPrimary)),
      ),
    );

  Widget _buildPasswordField(TextEditingController ctrl, String label, bool obscure, VoidCallback onToggle) =>
    TextField(
      controller: ctrl,
      obscureText: obscure,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.lock_outline_rounded, size: 20, color: Colors.black38),
        suffixIcon: IconButton(
          icon: Icon(obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined, size: 20, color: Colors.black38),
          onPressed: onToggle,
        ),
        filled: true, fillColor: kSurface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.black12)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Colors.black12)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kPrimary)),
      ),
    );
}

class _SuccessView extends ConsumerStatefulWidget {
  const _SuccessView(this.email);
  final String email;

  @override
  ConsumerState<_SuccessView> createState() => _SuccessViewState();
}

class _SuccessViewState extends ConsumerState<_SuccessView> {
  int _countdown = 0;
  bool _resending = false;
  String? _resendMsg;

  Future<void> _resend() async {
    if (_countdown > 0 || _resending) return;
    setState(() { _resending = true; _resendMsg = null; });
    try {
      await ref.read(magangApiProvider).resendVerification(widget.email);
      setState(() { _countdown = 60; _resendMsg = 'Link baru sudah dikirim!'; });
      _startCountdown();
    } catch (_) {
      setState(() { _resendMsg = 'Gagal kirim ulang. Coba lagi.'; });
    } finally {
      setState(() => _resending = false);
    }
  }

  void _startCountdown() {
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      setState(() => _countdown = (_countdown - 1).clamp(0, 60));
      return _countdown > 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80, height: 80,
            decoration: BoxDecoration(color: kSuccess.withValues(alpha: 0.12), shape: BoxShape.circle),
            child: const Icon(Icons.mark_email_read_rounded, size: 40, color: kSuccess),
          ),
          const SizedBox(height: 24),
          const Text('Cek Email Kamu!', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: kPrimary)),
          const SizedBox(height: 10),
          Text(
            'Link verifikasi telah dikirim ke\n${widget.email}\n\nKlik link tersebut untuk mengaktifkan akun.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: Colors.black54, height: 1.6),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => context.go('/login'),
              style: ElevatedButton.styleFrom(
                backgroundColor: kPrimary, foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Kembali ke Login', style: TextStyle(fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 14),
          // Resend button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: (_countdown > 0 || _resending) ? null : _resend,
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
                side: const BorderSide(color: kPrimary),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _resending
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: kPrimary))
                  : Text(
                      _countdown > 0 ? 'Kirim Ulang (${_countdown}s)' : 'Kirim Ulang Email',
                      style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w600),
                    ),
            ),
          ),
          if (_resendMsg != null) ...[
            const SizedBox(height: 10),
            Text(_resendMsg!, textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: _resendMsg!.contains('Gagal') ? kError : kSuccess)),
          ],
        ],
      ),
    );
  }
}
