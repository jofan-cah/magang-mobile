import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/api/magang_api.dart';

class _C {
  static const primary      = Color(0xFF4F46E5);
  static const primaryDark  = Color(0xFF3730A3);
  static const primaryFixed = Color(0xFFEEF2FF);
  static const background   = Color(0xFFF8FAFC);
  static const surface      = Colors.white;
  static const onSurface    = Color(0xFF0F172A);
  static const onSurfaceVar = Color(0xFF64748B);
  static const outlineVar   = Color(0xFFE2E8F0);
  static const success      = Color(0xFF10B981);
  static const warning      = Color(0xFFF59E0B);
  static const danger       = Color(0xFFEF4444);
}

class LearningAssignmentScreen extends ConsumerStatefulWidget {
  const LearningAssignmentScreen({super.key});

  @override
  ConsumerState<LearningAssignmentScreen> createState() => _LearningAssignmentScreenState();
}

class _LearningAssignmentScreenState extends ConsumerState<LearningAssignmentScreen> {
  int _selectedMonth = 2; // 2, 3, 4
  List<dynamic> _assignments = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await ref.read(magangApiProvider).getLearningAssignments();
      if (mounted) {
        setState(() {
          _assignments = list;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Map<String, dynamic>? get _currentAssignment {
    for (final item in _assignments) {
      if (item is Map && item['month_period'] == _selectedMonth) {
        return Map<String, dynamic>.from(item);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final asg = _currentAssignment;

    return Scaffold(
      backgroundColor: _C.background,
      appBar: AppBar(
        title: Text(
          'Tugas PPT & Video PKL',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: _C.onSurface,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: _C.onSurface),
          onPressed: () => Navigator.of(context).pop(),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: _C.outlineVar, height: 1),
        ),
      ),
      body: RefreshIndicator(
        color: _C.primary,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            // Hero card banner
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_C.primaryDark, _C.primary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: _C.primary.withValues(alpha: 0.28),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'JUKNIS PEMBELAJARAN',
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Program Pembelajaran Bulanan',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Siklus 4 mingguan: M1 Topik, M2 PPT, M3 Video (kumpul H-2), M4 Presentasi Jum\'at & Evaluasi.',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Month Pills Selector
                  Row(
                    children: [2, 3, 4].map((m) {
                      final isSelected = _selectedMonth == m;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: m < 4 ? 8 : 0),
                          child: InkWell(
                            onTap: () => setState(() => _selectedMonth = m),
                            borderRadius: BorderRadius.circular(14),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: isSelected ? Colors.white : Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                children: [
                                  Text(
                                    'Bulan $m',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: isSelected ? _C.primaryDark : Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    m == 4 ? '+ CV HRD' : 'Siklus ${m - 1}',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: isSelected ? _C.primary : Colors.white70,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            if (_selectedMonth == 4) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.stars_rounded, color: Color(0xFFD97706), size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Bulan 4 dilengkapi Training CV & Lamaran Kerja oleh HRD di Minggu ke-1.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 16),

            if (_loading)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(color: _C.primary),
                ),
              )
            else if (asg == null)
              _buildEmptyCard()
            else ...[
              _buildTopicCard(asg),
              const SizedBox(height: 14),
              _buildGroupCard(asg),
              const SizedBox(height: 14),
              _buildSubmissionCard(asg),
              const SizedBox(height: 14),
              _buildScheduleAndScoreCard(asg),
              const SizedBox(height: 14),
              _buildFeedbackCard(asg),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCard() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Column(
        children: [
          const Icon(Icons.video_library_outlined, size: 48, color: _C.onSurfaceVar),
          const SizedBox(height: 12),
          Text(
            'Belum Ada Penugasan Bulan $_selectedMonth',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _C.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Mentor pembimbing divisi belum menetapkan topik untuk periode ini.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              color: _C.onSurfaceVar,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopicCard(Map<String, dynamic> asg) {
    final title = asg['title'] ?? '-';
    final desc = asg['description'] ?? '';
    final type = asg['assignment_type'] == 'individual' ? 'Individu / Mandiri' : 'Berkelompok';
    final deadline = asg['submission_deadline'] != null ? asg['submission_deadline'].toString() : 'Rabu H-2 (23:59)';
    final group = asg['my_group'] as Map<String, dynamic>?;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _C.primaryFixed,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  type,
                  style: GoogleFonts.plusJakartaSans(
                    color: _C.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
              const Spacer(),
              if (group != null)
                Text(
                  group['name'] ?? '',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: _C.onSurface,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: _C.onSurface,
            ),
          ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              desc,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: _C.onSurfaceVar,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _C.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.timer_outlined, size: 18, color: _C.warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DEADLINE MATERI (RABU H-2)',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: _C.onSurfaceVar,
                        ),
                      ),
                      Text(
                        deadline,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: _C.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGroupCard(Map<String, dynamic> asg) {
    if (asg['assignment_type'] != 'group') return const SizedBox.shrink();

    final group = asg['my_group'] as Map<String, dynamic>?;

    if (group == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFFDE68A)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.group_add_rounded, color: Color(0xFFD97706), size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Belum Terdaftar Kelompok',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF92400E),
                        ),
                      ),
                      Text(
                        'Bentuk kelompok bersama rekan se-divisi atau tunggu pembagian HR.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          color: const Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => _openCreateGroupModal(asg),
                icon: const Icon(Icons.person_add_rounded, size: 16),
                label: Text(
                  'Bentuk Kelompok Sendiri',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 12),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFD97706),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final isLeader = asg['is_leader'] == true;
    final members = (group['members'] as List<dynamic>?) ?? [];
    final hasSubmission = asg['submission'] != null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.groups_rounded, color: _C.primary, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  group['name'] ?? 'Kelompok',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _C.onSurface,
                  ),
                ),
              ),
              if (isLeader)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Ketua',
                    style: GoogleFonts.plusJakartaSans(
                      color: _C.success,
                      fontWeight: FontWeight.w700,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              if (!hasSubmission) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => _confirmLeaveGroup(group['id'], isLeader),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Text(
                      isLeader ? 'Bubarkan' : 'Keluar',
                      style: GoogleFonts.plusJakartaSans(
                        color: _C.danger,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Anggota Kelompok:',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _C.onSurfaceVar,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: members.map((m) {
              final student = m['student'] as Map<String, dynamic>?;
              final name = student?['name'] ?? '-';
              final isMeLeader = m['role'] == 'leader';

              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isMeLeader ? _C.primaryFixed : _C.background,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: isMeLeader ? _C.primary.withValues(alpha: 0.3) : _C.outlineVar),
                ),
                child: Text(
                  isMeLeader ? '$name (Ketua)' : name,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: isMeLeader ? FontWeight.w700 : FontWeight.w500,
                    color: isMeLeader ? _C.primaryDark : _C.onSurface,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLeaveGroup(dynamic groupId, bool isLeader) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isLeader ? 'Bubarkan Kelompok?' : 'Keluar dari Kelompok?'),
        content: Text(
          isLeader
              ? 'Kelompok akan dihapus dan semua anggota dapat memilih kelompok baru.'
              : 'Anda akan keluar dari kelompok ini dan dapat memilih kelompok baru.',
          style: GoogleFonts.plusJakartaSans(fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isLeader ? 'Bubarkan' : 'Keluar', style: const TextStyle(color: _C.danger)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await ref.read(magangApiProvider).leaveStudentGroup(groupId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(isLeader ? 'Kelompok dibubarkan.' : 'Berhasil keluar dari kelompok.')),
          );
          _load();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Gagal: $e'), backgroundColor: _C.danger),
          );
        }
      }
    }
  }

  void _openCreateGroupModal(Map<String, dynamic> asg) {
    final divName = asg['division'] is Map ? (asg['division']['name'] ?? '') : '';
    final nameCtrl = TextEditingController(text: divName.isNotEmpty ? 'Kelompok $divName' : 'Kelompok');
    final searchCtrl = TextEditingController();
    List<dynamic> peers = [];
    bool peersLoading = true;
    final Set<int> selectedPeerIds = {};
    String searchQuery = '';
    bool isSubmitting = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          if (peersLoading && peers.isEmpty) {
            ref.read(magangApiProvider).getAvailablePeers(asg['id']).then((data) {
              setModalState(() {
                peers = data;
                peersLoading = false;
              });
            }).catchError((err) {
              setModalState(() {
                peersLoading = false;
              });
            });
          }

          final filteredPeers = peers.where((p) {
            final name = (p['name'] ?? '').toString().toLowerCase();
            return name.contains(searchQuery.toLowerCase());
          }).toList();

          return Container(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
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
                        child: const Icon(Icons.person_add_rounded, color: _C.primary, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bentuk Kelompok Belajar',
                              style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800, color: _C.onSurface),
                            ),
                            Text(
                              'Bulan $_selectedMonth • ${asg['title'] ?? ''}',
                              style: GoogleFonts.plusJakartaSans(fontSize: 11, color: _C.onSurfaceVar),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Text('Nama Kelompok *', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      hintText: 'Contoh: Kelompok Fiber Pro atau Tim Alpha',
                      filled: true,
                      fillColor: _C.background,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _C.outlineVar)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: _C.outlineVar)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                  ),
                  const SizedBox(height: 14),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Pilih Rekan Satu Divisi (${selectedPeerIds.length} dipilih)',
                        style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: _C.primaryFixed,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Anda jadi Ketua',
                          style: GoogleFonts.plusJakartaSans(fontSize: 10, fontWeight: FontWeight.w700, color: _C.primary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  TextField(
                    controller: searchCtrl,
                    onChanged: (val) => setModalState(() => searchQuery = val),
                    decoration: InputDecoration(
                      hintText: 'Cari nama teman se-divisi...',
                      prefixIcon: const Icon(Icons.search, size: 18, color: _C.onSurfaceVar),
                      filled: true,
                      fillColor: _C.background,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _C.outlineVar)),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: _C.outlineVar)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                      isDense: true,
                    ),
                  ),
                  const SizedBox(height: 8),

                  Container(
                    constraints: const BoxConstraints(maxHeight: 180),
                    decoration: BoxDecoration(
                      border: Border.all(color: _C.outlineVar),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: peersLoading
                        ? const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: CircularProgressIndicator(color: _C.primary),
                            ),
                          )
                        : peers.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(
                                    'Tidak ada rekan yang belum memiliki kelompok di divisi ini.',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.plusJakartaSans(fontSize: 11, color: _C.onSurfaceVar),
                                  ),
                                ),
                              )
                            : ListView.separated(
                                shrinkWrap: true,
                                itemCount: filteredPeers.length,
                                separatorBuilder: (_, _) => const Divider(height: 1),
                                itemBuilder: (ctx, i) {
                                  final p = filteredPeers[i];
                                  final id = p['id'] as int;
                                  final name = p['name'] ?? '-';
                                  final school = p['school'] ?? '';
                                  final isChecked = selectedPeerIds.contains(id);

                                  return CheckboxListTile(
                                    value: isChecked,
                                    onChanged: (val) {
                                      setModalState(() {
                                        if (val == true) {
                                          selectedPeerIds.add(id);
                                        } else {
                                          selectedPeerIds.remove(id);
                                        }
                                      });
                                    },
                                    dense: true,
                                    activeColor: _C.primary,
                                    title: Text(name, style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w600)),
                                    subtitle: school.isNotEmpty ? Text(school, style: GoogleFonts.plusJakartaSans(fontSize: 10, color: _C.onSurfaceVar)) : null,
                                  );
                                },
                              ),
                  ),
                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _C.background,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '💡 Rekan yang Anda pilih akan langsung terdaftar di kelompok ini tanpa perlu mendaftar ulang.',
                      style: GoogleFonts.plusJakartaSans(fontSize: 10.5, color: _C.onSurfaceVar, height: 1.3),
                    ),
                  ),
                  const SizedBox(height: 16),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isSubmitting || nameCtrl.text.trim().isEmpty
                          ? null
                          : () async {
                              setModalState(() => isSubmitting = true);
                              try {
                                final res = await ref.read(magangApiProvider).createStudentGroup(
                                  assignmentId: asg['id'],
                                  name: nameCtrl.text.trim(),
                                  memberIds: selectedPeerIds.toList(),
                                );
                                if (ctx.mounted) {
                                  Navigator.pop(ctx);
                                }
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text(res['message'] ?? 'Kelompok berhasil dibuat!')),
                                  );
                                  _load();
                                }
                              } catch (e) {
                                setModalState(() => isSubmitting = false);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Gagal membuat kelompok: $e'), backgroundColor: _C.danger),
                                  );
                                }
                              }
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _C.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: Text(
                        isSubmitting ? 'Menyimpan...' : 'Bentuk Kelompok',
                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 13),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSubmissionCard(Map<String, dynamic> asg) {
    final sub = asg['submission'] as Map<String, dynamic>?;
    final isLate = sub?['is_late'] == true;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Pengumpulan Materi',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: _C.onSurface,
                ),
              ),
              if (sub != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: isLate ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    isLate ? 'Terlambat (> H-2)' : 'Tepat Waktu',
                    style: GoogleFonts.plusJakartaSans(
                      color: isLate ? _C.danger : _C.success,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (sub == null)
            Text(
              'Belum ada materi PPT atau Video yang dikumpulkan. Harap kumpulkan sebelum batas waktu Rabu 23:59.',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                color: _C.onSurfaceVar,
                height: 1.4,
              ),
            )
          else ...[
            if (sub['presentation_url'] != null || sub['ppt_file_path'] != null)
              _buildItemRow(Icons.slideshow_rounded, 'Slide PPT', sub['presentation_url'] ?? 'File Uploaded', Colors.indigo),
            if (sub['video_url'] != null)
              _buildItemRow(Icons.videocam_rounded, 'Video (${sub['video_platform'] ?? 'Link'})', sub['video_url'], Colors.red),
            if (sub['custom_url'] != null)
              _buildItemRow(Icons.link_rounded, sub['custom_url_title'] ?? 'Tautan Custom', sub['custom_url'], Colors.teal),
            if (sub['mentor_feedback'] != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Text(
                  'Catatan Pembimbing: ${sub['mentor_feedback']}',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF92400E),
                  ),
                ),
              ),
            ],
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _openSubmitModal(asg),
              icon: const Icon(Icons.cloud_upload_rounded, size: 18),
              label: Text(
                sub == null ? 'Kumpulkan PPT & Video' : 'Perbarui Kumpulan Materi',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _C.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemRow(IconData icon, String label, String val, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(
            '$label: ',
            style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700, color: _C.onSurface),
          ),
          Expanded(
            child: Text(
              val,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(fontSize: 11.5, color: _C.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleAndScoreCard(Map<String, dynamic> asg) {
    final sched = asg['schedule'] as Map<String, dynamic>?;
    final score = asg['my_score'] as Map<String, dynamic>?;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Presentasi Jum\'at & Nilai Evaluasi',
            style: GoogleFonts.plusJakartaSans(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: _C.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          if (sched != null) ...[
            Text(
              'Urutan #${sched['order_no']} • ${sched['start_time'] ?? '09:00'} WIB',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, fontSize: 14, color: _C.primaryDark),
            ),
            const SizedBox(height: 2),
            Text(
              '📍 ${sched['room_location'] ?? 'Ruang Rapat'}',
              style: GoogleFonts.plusJakartaSans(fontSize: 12, color: _C.onSurfaceVar),
            ),
            const SizedBox(height: 10),
          ] else
            Text(
              'Jadwal rundown presentasi Jum\'at belum dirilis.',
              style: GoogleFonts.plusJakartaSans(fontSize: 12, color: _C.onSurfaceVar),
            ),
          if (score != null) ...[
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Nilai Akhir Presentasi:',
                  style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                Text(
                  '${score['total_score']} / 100',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: _C.success,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFeedbackCard(Map<String, dynamic> asg) {
    final hasFeedback = asg['has_feedback'] == true;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Form Saran Siswa',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800,
                    fontSize: 13.5,
                    color: _C.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasFeedback ? 'Anda sudah mengisi saran bulan ini' : 'Wajib diisi setelah sesi presentasi selesai',
                  style: GoogleFonts.plusJakartaSans(fontSize: 11, color: _C.onSurfaceVar),
                ),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: () => _openFeedbackModal(asg),
            style: ElevatedButton.styleFrom(
              backgroundColor: hasFeedback ? const Color(0xFFDCFCE7) : _C.primaryFixed,
              foregroundColor: hasFeedback ? _C.success : _C.primary,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(
              hasFeedback ? 'Edit Saran' : 'Isi Form',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  void _openSubmitModal(Map<String, dynamic> asg) {
    final sub = asg['submission'] as Map<String, dynamic>?;
    final presCtrl = TextEditingController(text: sub?['presentation_url'] ?? '');
    final videoCtrl = TextEditingController(text: sub?['video_url'] ?? '');
    final customCtrl = TextEditingController(text: sub?['custom_url'] ?? '');
    final titleCtrl = TextEditingController(text: sub?['custom_url_title'] ?? '');
    final notesCtrl = TextEditingController(text: sub?['student_notes'] ?? '');
    String selectedPlatform = sub?['video_platform'] ?? 'youtube';
    String? pickedFilePath;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Container(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kumpulkan Materi Bulan $_selectedMonth',
                    style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 14),

                  // File upload or Canva
                  Text('1. Slide PPT (File atau Canva/Slides URL)', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final result = await FilePicker.platform.pickFiles(
                        type: FileType.custom,
                        allowedExtensions: ['pdf', 'ppt', 'pptx'],
                      );
                      if (result != null && result.files.single.path != null) {
                        setModalState(() {
                          pickedFilePath = result.files.single.path;
                        });
                      }
                    },
                    icon: const Icon(Icons.attach_file_rounded, size: 16),
                    label: Text(pickedFilePath != null ? 'File Terpilih: ${pickedFilePath!.split('/').last}' : 'Pilih File PPT/PDF'),
                  ),
                  TextField(
                    controller: presCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Atau link Canva / Google Slides',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),

                  const SizedBox(height: 14),
                  // Video platform custom
                  Text('2. Link Video (Drive / YouTube / TikTok / IG)', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: selectedPlatform,
                    items: const [
                      DropdownMenuItem(value: 'youtube', child: Text('YouTube')),
                      DropdownMenuItem(value: 'drive', child: Text('Google Drive')),
                      DropdownMenuItem(value: 'instagram', child: Text('Instagram Reels')),
                      DropdownMenuItem(value: 'tiktok', child: Text('TikTok')),
                      DropdownMenuItem(value: 'loom', child: Text('Loom')),
                      DropdownMenuItem(value: 'other', child: Text('Lainnya')),
                    ],
                    onChanged: (v) => setModalState(() => selectedPlatform = v ?? 'youtube'),
                    decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: videoCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Tempel link video di sini...',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),

                  const SizedBox(height: 14),
                  // Custom extra link
                  Text('3. Tautan Tambahan (Bebas / Custom)', style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Nama Tautan (misal: GitHub / Figma)',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: customCtrl,
                    decoration: const InputDecoration(
                      hintText: 'https://...',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),

                  const SizedBox(height: 14),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'Catatan untuk pembimbing...',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),

                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        try {
                          await ref.read(magangApiProvider).submitLearningMaterial(
                            assignmentId: asg['id'],
                            pptPath: pickedFilePath,
                            presentationUrl: presCtrl.text.trim(),
                            videoUrl: videoCtrl.text.trim(),
                            videoPlatform: selectedPlatform,
                            customUrl: customCtrl.text.trim(),
                            customUrlTitle: titleCtrl.text.trim(),
                            studentNotes: notesCtrl.text.trim(),
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          _load();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Materi berhasil dikumpulkan!')),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Gagal mengirim: $e')),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _C.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text('Kirim Pengumpulan'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openFeedbackModal(Map<String, dynamic> asg) {
    int mentorR = 5;
    int programR = 5;
    int facilityR = 5;
    final suggCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Container(
            padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Form Saran Siswa Bulan $_selectedMonth',
                    style: GoogleFonts.plusJakartaSans(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Bimbingan Mentor:', style: TextStyle(fontSize: 12)),
                      DropdownButton<int>(
                        value: mentorR,
                        items: [1, 2, 3, 4, 5].map((i) => DropdownMenuItem(value: i, child: Text('$i Bintang'))).toList(),
                        onChanged: (v) => setModalState(() => mentorR = v ?? 5),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Materi & Penugasan:', style: TextStyle(fontSize: 12)),
                      DropdownButton<int>(
                        value: programR,
                        items: [1, 2, 3, 4, 5].map((i) => DropdownMenuItem(value: i, child: Text('$i Bintang'))).toList(),
                        onChanged: (v) => setModalState(() => programR = v ?? 5),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Fasilitas & Alat:', style: TextStyle(fontSize: 12)),
                      DropdownButton<int>(
                        value: facilityR,
                        items: [1, 2, 3, 4, 5].map((i) => DropdownMenuItem(value: i, child: Text('$i Bintang'))).toList(),
                        onChanged: (v) => setModalState(() => facilityR = v ?? 5),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: suggCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Tuliskan saran & masukan Anda untuk program PKL...',
                      border: OutlineInputBorder(),
                    ),
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        if (suggCtrl.text.trim().isEmpty) return;
                        try {
                          await ref.read(magangApiProvider).submitLearningFeedback(
                            monthPeriod: _selectedMonth,
                            mentorRating: mentorR,
                            programRating: programR,
                            facilityRating: facilityR,
                            suggestions: suggCtrl.text.trim(),
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                          _load();
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Terima kasih atas saran Anda!')),
                            );
                          }
                        } catch (e) {
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text('Gagal mengirim: $e')),
                            );
                          }
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _C.primary,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Kirim Form Saran'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
