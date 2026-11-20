import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';
import '../../../core/api/magang_api.dart';

// ── DESIGN TOKENS ────────────────────────────────────────────────────────────
class _C {
  static const primary      = Color(0xFFDC2626);
  static const primaryDark  = Color(0xFF991B1B);
  static const primaryFixed = Color(0xFFFEE2E2);
  static const background   = Color(0xFFF1F5F9);
  static const surface      = Color(0xFFFFFFFF);
  static const onSurface    = Color(0xFF0F172A);
  static const onSurfaceVar = Color(0xFF64748B);
  static const outlineVar   = Color(0xFFE2E8F0);
  static const success      = Color(0xFF16A34A);
  static const successBg    = Color(0xFFDCFCE7);
  static const error        = Color(0xFFDC2626);
  static const errorBg      = Color(0xFFFEE2E2);
}

class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key, this.isEdit = false});
  final bool isEdit;
  @override
  ConsumerState<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> {
  final _nisnCtrl          = TextEditingController();
  final _phoneCtrl         = TextEditingController();
  final _emergencyCtrl     = TextEditingController();
  final _majorCtrl         = TextEditingController();
  final _bpjsCtrl          = TextEditingController();
  final _notesCtrl         = TextEditingController();
  final _schoolNameCtrl    = TextEditingController();

  String? _schoolId;
  String? _programId;

  String? _fotoPath;
  String? _ktmPath,  _ktmName;
  String? _cvPath,   _cvName;
  String? _suratPath, _suratName;
  String? _rekeningPath, _rekeningName;
  String? _portfolioPath, _portfolioName;

  List<Map<String, dynamic>> _schools  = [];
  List<Map<String, dynamic>> _programs = [];

  bool _loading    = false;
  bool _submitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadDropdowns();
    if (widget.isEdit) _loadExisting();
  }

  @override
  void dispose() {
    _nisnCtrl.dispose(); _phoneCtrl.dispose(); _majorCtrl.dispose();
    _emergencyCtrl.dispose(); _bpjsCtrl.dispose();
    _notesCtrl.dispose(); _schoolNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDropdowns() async {
    try {
      final api = ref.read(magangApiProvider);
      final sr  = await api.getSchools();
      final pr  = await api.getPrograms();
      if (mounted) {
        setState(() {
          _schools  = List<Map<String, dynamic>>.from(sr['data'] as List? ?? []);
          _programs = List<Map<String, dynamic>>.from(pr['data'] as List? ?? []);
        });
      }
    } catch (_) {}
  }

  Future<void> _loadExisting() async {
    setState(() => _loading = true);
    try {
      final resp = await ref.read(magangApiProvider).getProfile();
      final d    = resp['data'] as Map<String, dynamic>? ?? {};
      _nisnCtrl.text      = d['nisn']            as String? ?? '';
      _phoneCtrl.text     = d['phone']           as String? ?? '';
      _emergencyCtrl.text = d['emergency_phone'] as String? ?? '';
      _majorCtrl.text     = d['major']           as String? ?? '';
      _bpjsCtrl.text      = d['bpjs_number']     as String? ?? '';
      _schoolNameCtrl.text = d['school_name']    as String? ?? '';
      final school = d['school'] as Map<String, dynamic>?;
      if (school != null) {
        _schoolId = school['id'] as String?;
      }
      final pl = d['placement'] as Map<String, dynamic>?;
      if (pl != null) {
        _notesCtrl.text = pl['notes'] as String? ?? '';
        final prog = pl['program'] as Map<String, dynamic>?;
        if (prog != null) {
          _programId = prog['id'] as String?;
        }
      }
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _pickFoto() async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (img != null) setState(() => _fotoPath = img.path);
  }

  Future<void> _pickFile(String field) async {
    final allowed = switch (field) {
      'foto'      => ['jpg', 'jpeg', 'png'],
      'portfolio' => ['pdf'],
      'cv'        => ['pdf', 'doc', 'docx'],
      _           => ['jpg', 'jpeg', 'png', 'pdf'],
    };
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom, allowedExtensions: allowed,
    );
    if (result == null) return;
    final path = result.files.single.path!;
    final name = result.files.single.name;
    setState(() {
      if (field == 'ktm')       { _ktmPath = path;      _ktmName = name; }
      if (field == 'cv')        { _cvPath = path;       _cvName = name; }
      if (field == 'surat')     { _suratPath = path;    _suratName = name; }
      if (field == 'rekening')  { _rekeningPath = path; _rekeningName = name; }
      if (field == 'portfolio') { _portfolioPath = path; _portfolioName = name; }
    });
  }

  Future<void> _submit() async {
    final nisn  = _nisnCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final major = _majorCtrl.text.trim();

    if (nisn.isEmpty || phone.isEmpty || major.isEmpty) {
      setState(() => _error = 'NISN, No. HP, dan Jurusan wajib diisi.');
      return;
    }
    if (_schoolId == null && _schoolNameCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Asal sekolah wajib diisi.');
      return;
    }
    if (!widget.isEdit && _ktmPath == null) {
      setState(() => _error = 'KTP / KTM wajib diunggah.');
      return;
    }
    if (!widget.isEdit && (_cvPath == null || _suratPath == null)) {
      setState(() => _error = 'CV dan Surat Pengantar wajib diunggah.');
      return;
    }

    setState(() { _submitting = true; _error = null; });
    try {
      final api = ref.read(magangApiProvider);
      if (widget.isEdit) {
        await api.updatePlacementDocs(
          nisn: nisn, phone: phone, major: major,
          emergencyPhone: _emergencyCtrl.text.trim().isEmpty ? null : _emergencyCtrl.text.trim(),
          schoolId: _schoolId, schoolName: _schoolId == null ? _schoolNameCtrl.text.trim() : null,
          bpjsNumber: _bpjsCtrl.text.trim().isEmpty ? null : _bpjsCtrl.text.trim(),
          notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
          programId: _programId,
          fotoPath: _fotoPath,
          ktmPath: _ktmPath,
          cvPath: _cvPath,
          suratPklPath: _suratPath,
          rekeningPath: _rekeningPath,
          portfolioPath: _portfolioPath,
        );
      } else {
        await api.completeProfile(
          nisn: nisn, phone: phone, major: major,
          emergencyPhone: _emergencyCtrl.text.trim().isEmpty ? null : _emergencyCtrl.text.trim(),
          schoolId: _schoolId, schoolName: _schoolId == null ? _schoolNameCtrl.text.trim() : null,
          bpjsNumber: _bpjsCtrl.text.trim().isEmpty ? null : _bpjsCtrl.text.trim(),
          notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
          programId: _programId,
          fotoPath: _fotoPath,
          ktmPath: _ktmPath!,
          cvPath: _cvPath!,
          suratPklPath: _suratPath!,
          rekeningPath: _rekeningPath,
          portfolioPath: _portfolioPath,
        );
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Text(
                  widget.isEdit ? 'Data pendaftaran berhasil diperbarui.' : 'Pendaftaran berhasil dikirim!',
                  style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            backgroundColor: _C.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
        context.go('/home');
      }
    } on DioException catch (e) {
      final msg = (e.response?.data as Map?)?['message'] as String? ?? 'Gagal mengirim data.';
      setState(() { _error = msg; _submitting = false; });
    } catch (_) {
      setState(() { _error = 'Terjadi kesalahan. Silakan coba lagi.'; _submitting = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.background,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 110,
            pinned: true,
            backgroundColor: const Color(0xFF0F172A),
            elevation: 0,
            centerTitle: true,
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
              ),
              onPressed: () => context.pop(),
            ),
            title: Text(
              widget.isEdit ? 'Edit Pendaftaran' : 'Lengkapi Berkas Profil',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: Colors.white,
              ),
            ),
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.pin,
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/dashboard_banner.jpg',
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          const Color(0xFF0F172A).withValues(alpha: 0.55),
                          const Color(0xFF0F172A).withValues(alpha: 0.88),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_loading)
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(color: _C.primary),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (!widget.isEdit) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFBFDBFE)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline_rounded, color: Color(0xFF2563EB), size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Verifikasi Data Calon Peserta',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: const Color(0xFF1E3A8A),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Pastikan biodata dan berkas dokumen yang Anda unggah valid untuk verifikasi HRD.',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    color: const Color(0xFF3B82F6),
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  // ── SECTION: DATA DIRI ─────────────────────────────────────
                  _buildCard(
                    title: 'Data Diri Peserta',
                    icon: Icons.person_rounded,
                    children: [
                      _inputField(_nisnCtrl, 'NISN / NIM', hint: 'Nomor induk siswa / mahasiswa *', keyboardType: TextInputType.number),
                      const SizedBox(height: 14),
                      _inputField(_phoneCtrl, 'No. WhatsApp Aktif', hint: '08xxxxxxxxxx *', keyboardType: TextInputType.phone),
                      const SizedBox(height: 14),
                      _inputField(_emergencyCtrl, 'Kontak Darurat (Wali / Ortu)', hint: 'Nomor telepon keluarga terdekat', keyboardType: TextInputType.phone),
                      const SizedBox(height: 14),
                      _inputField(_majorCtrl, 'Jurusan / Kompetensi', hint: 'Contoh: Teknik Komputer Jaringan *'),
                      const SizedBox(height: 14),
                      _inputField(_bpjsCtrl, 'Nomor BPJS Ketenagakerjaan / Kesehatan', hint: 'Opsional jika memiliki', keyboardType: TextInputType.number),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // ── SECTION: ASAL INSTITUSI ────────────────────────────────
                  _buildCard(
                    title: 'Institusi & Pilihan Program',
                    icon: Icons.school_rounded,
                    children: [
                      Text(
                        'Asal Sekolah / Kampus *',
                        style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: _C.onSurfaceVar),
                      ),
                      const SizedBox(height: 8),
                      if (_schools.isNotEmpty) ...[
                        _dropdownField(
                          value: _schoolId,
                          hint: 'Pilih Sekolah Terdaftar',
                          items: _schools
                              .map((s) => DropdownMenuItem(
                                    value: s['id'] as String,
                                    child: Text(s['name'] as String? ?? '', overflow: TextOverflow.ellipsis),
                                  ))
                              .toList(),
                          onChange: (v) => setState(() => _schoolId = v),
                        ),
                        const SizedBox(height: 10),
                        Center(
                          child: Text(
                            'atau masukkan manual jika tidak ada di daftar:',
                            style: GoogleFonts.plusJakartaSans(fontSize: 11, color: _C.onSurfaceVar),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      _inputField(
                        _schoolNameCtrl,
                        'Nama Sekolah Manual',
                        hint: 'Ketik nama sekolah lengkap',
                        enabled: _schoolId == null,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Pilihan Program Magang',
                        style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: _C.onSurfaceVar),
                      ),
                      const SizedBox(height: 8),
                      _dropdownField(
                        value: _programId,
                        hint: 'Pilih Divisi / Jalur Magang (Opsional)',
                        items: _programs
                            .map((p) => DropdownMenuItem(
                                  value: p['id'] as String,
                                  child: Text(p['name'] as String? ?? '', overflow: TextOverflow.ellipsis),
                                ))
                            .toList(),
                        onChange: (v) => setState(() => _programId = v),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // ── SECTION: DOKUMEN & BERKAS ──────────────────────────────
                  _buildCard(
                    title: 'Dokumen & Lampiran Berkas',
                    icon: Icons.folder_shared_rounded,
                    children: [
                      _fileTile(
                        title: 'Foto Profil / Pas Foto',
                        subtitle: _fotoPath != null ? 'Foto berhasil dipilih' : 'Maksimal 5MB (JPG, PNG)',
                        icon: Icons.camera_alt_rounded,
                        hasFile: _fotoPath != null,
                        isRequired: false,
                        onTap: _pickFoto,
                        onClear: () => setState(() => _fotoPath = null),
                      ),
                      const SizedBox(height: 12),
                      _fileTile(
                        title: 'KTP / Kartu Pelajar (KTM)',
                        subtitle: _ktmName ?? 'Unggah identitas diri sah (PDF / Foto)',
                        icon: Icons.badge_rounded,
                        hasFile: _ktmPath != null,
                        isRequired: !widget.isEdit,
                        onTap: () => _pickFile('ktm'),
                        onClear: () => setState(() { _ktmPath = null; _ktmName = null; }),
                      ),
                      const SizedBox(height: 12),
                      _fileTile(
                        title: 'Curriculum Vitae (CV)',
                        subtitle: _cvName ?? 'Format PDF atau Word',
                        icon: Icons.description_rounded,
                        hasFile: _cvPath != null,
                        isRequired: !widget.isEdit,
                        onTap: () => _pickFile('cv'),
                        onClear: () => setState(() { _cvPath = null; _cvName = null; }),
                      ),
                      const SizedBox(height: 12),
                      _fileTile(
                        title: 'Surat Pengantar Sekolah / Kampus',
                        subtitle: _suratName ?? 'Surat rekomendasi / permohonan magang resmi',
                        icon: Icons.mark_email_read_rounded,
                        hasFile: _suratPath != null,
                        isRequired: !widget.isEdit,
                        onTap: () => _pickFile('surat'),
                        onClear: () => setState(() { _suratPath = null; _suratName = null; }),
                      ),
                      const SizedBox(height: 12),
                      _fileTile(
                        title: 'Buku Rekening Bank (Opsional)',
                        subtitle: _rekeningName ?? 'Untuk penerimaan uang saku jika ada',
                        icon: Icons.account_balance_rounded,
                        hasFile: _rekeningPath != null,
                        isRequired: false,
                        onTap: () => _pickFile('rekening'),
                        onClear: () => setState(() { _rekeningPath = null; _rekeningName = null; }),
                      ),
                      const SizedBox(height: 12),
                      _fileTile(
                        title: 'Portofolio Project (Opsional)',
                        subtitle: _portfolioName ?? 'Format PDF hasil karya terdahulu',
                        icon: Icons.workspace_premium_rounded,
                        hasFile: _portfolioPath != null,
                        isRequired: false,
                        onTap: () => _pickFile('portfolio'),
                        onClear: () => setState(() { _portfolioPath = null; _portfolioName = null; }),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // ── SECTION: CATATAN TAMBAHAN ──────────────────────────────
                  _buildCard(
                    title: 'Catatan Tambahan',
                    icon: Icons.comment_rounded,
                    children: [
                      _inputField(
                        _notesCtrl,
                        'Catatan untuk Tim Seleksi / HRD',
                        hint: 'Sampaikan motivasi, jadwal ketersediaan, atau catatan penting lainnya...',
                        maxLines: 3,
                      ),
                    ],
                  ),

                  if (_error != null) ...[
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _C.errorBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFFCA5A5)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.error_outline_rounded, color: _C.error, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _error!,
                              style: GoogleFonts.plusJakartaSans(
                                color: const Color(0xFF991B1B),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 28),

                  // Submit Button
                  Container(
                    width: double.infinity,
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: const LinearGradient(
                        colors: [_C.primary, _C.primaryDark],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _C.primary.withValues(alpha: 0.35),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ElevatedButton(
                      onPressed: _submitting ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                      child: _submitting
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  widget.isEdit ? Icons.check_circle_outline_rounded : Icons.send_rounded,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  widget.isEdit ? 'Simpan Perubahan Berkas' : 'Kirim Berkas Pendaftaran',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _C.outlineVar, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _C.primaryFixed,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: _C.primary, size: 18),
              ),
              const SizedBox(width: 12),
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: _C.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _inputField(
    TextEditingController ctrl,
    String label, {
    String? hint,
    TextInputType? keyboardType,
    int maxLines = 1,
    bool enabled = true,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: enabled ? _C.onSurfaceVar : _C.onSurfaceVar.withValues(alpha: 0.5),
          ),
        ),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: keyboardType,
          maxLines: maxLines,
          enabled: enabled,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _C.onSurface,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.plusJakartaSans(fontSize: 13, color: _C.onSurfaceVar.withValues(alpha: 0.5)),
            filled: true,
            fillColor: enabled ? _C.background : const Color(0xFFE2E8F0).withValues(alpha: 0.5),
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _C.outlineVar)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _C.outlineVar)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _C.primary, width: 1.5)),
            disabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _C.outlineVar.withValues(alpha: 0.5))),
          ),
        ),
      ],
    );
  }

  Widget _dropdownField({
    required String? value,
    required String hint,
    required List<DropdownMenuItem<String>> items,
    required ValueChanged<String?> onChange,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: _C.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.outlineVar),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          hint: Text(
            hint,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              color: _C.onSurfaceVar.withValues(alpha: 0.6),
            ),
          ),
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _C.onSurface,
          ),
          isExpanded: true,
          items: items,
          onChanged: onChange,
        ),
      ),
    );
  }

  Widget _fileTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool hasFile,
    required bool isRequired,
    required VoidCallback onTap,
    required VoidCallback onClear,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: hasFile ? _C.successBg.withValues(alpha: 0.35) : _C.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: hasFile ? _C.success.withValues(alpha: 0.4) : _C.outlineVar,
            width: hasFile ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: hasFile ? _C.success.withValues(alpha: 0.15) : _C.surface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                size: 20,
                color: hasFile ? _C.success : _C.onSurfaceVar,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: _C.onSurface,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isRequired)
                        Text(
                          ' *',
                          style: GoogleFonts.plusJakartaSans(
                            color: _C.error,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: hasFile ? FontWeight.w600 : FontWeight.w500,
                      color: hasFile ? _C.success : _C.onSurfaceVar,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (hasFile)
              GestureDetector(
                onTap: onClear,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: _C.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: _C.outlineVar),
                  ),
                  child: const Icon(Icons.close_rounded, size: 16, color: _C.onSurfaceVar),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _C.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: _C.outlineVar),
                ),
                child: Text(
                  'Unggah',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _C.primary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
