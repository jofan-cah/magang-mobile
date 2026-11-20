import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/api/magang_api.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_format.dart';

class _C {
  static const primary      = Color(0xFFDC2626);
  static const primaryFixed = Color(0xFFFEE2E2);
  static const background   = Color(0xFFF8F9FA);
  static const surface      = Colors.white;
  static const onSurface    = Color(0xFF0F172A);
  static const onSurfaceVar = Color(0xFF475569);
  static const outlineVar   = Color(0xFFE2E8F0);
  static const success      = Color(0xFF16A34A);
}

class ContractScreen extends ConsumerStatefulWidget {
  const ContractScreen({super.key});
  @override
  ConsumerState<ContractScreen> createState() => _ContractScreenState();
}

class _ContractScreenState extends ConsumerState<ContractScreen> {
  List<Map<String, dynamic>> _contracts = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final resp = await ref.read(magangApiProvider).getMyContracts();
      setState(() {
        _contracts = List<Map<String, dynamic>>.from(resp['data'] as List? ?? []);
        _loading   = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.background,
      body: RefreshIndicator(
        color: _C.primary,
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
              SliverAppBar(
                expandedHeight: 110,
                pinned: true,
                backgroundColor: const Color(0xFF0F172A),
                surfaceTintColor: Colors.transparent,
                centerTitle: true,
                leading: IconButton(
                  icon: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                    ),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 15),
                  ),
                  onPressed: () => context.pop(),
                ),
                title: Text(
                  'Kontrak & NDA',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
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
                actions: [
                  if (_contracts.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(right: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                      ),
                      child: Text(
                        '${_contracts.length} dokumen',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(20),
                  child: Container(
                    height: 20,
                    decoration: const BoxDecoration(
                      color: _C.background,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                  ),
                ),
              ),

              if (_loading)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator(color: _C.primary)),
                )
              else if (_contracts.isEmpty)
                SliverFillRemaining(
                  child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: const BoxDecoration(color: _C.outlineVar, shape: BoxShape.circle),
                        child: const Icon(Icons.description_outlined, size: 40, color: _C.onSurfaceVar),
                      ),
                      const SizedBox(height: 16),
                      Text('Belum ada kontrak',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 16, fontWeight: FontWeight.w700, color: _C.onSurface)),
                      const SizedBox(height: 6),
                      Text('Kontrak akan muncul setelah dikirim oleh HR',
                          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: _C.onSurfaceVar)),
                    ]),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, i) => _ContractCard(
                        contract: _contracts[i],
                        onSign: () => context.push('/contract/${_contracts[i]['id']}/sign')
                            .then((_) => _load()),
                        onRefresh: _load,
                      ),
                      childCount: _contracts.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
    );
  }
}

class _ContractCard extends StatelessWidget {
  const _ContractCard({required this.contract, required this.onSign, required this.onRefresh});
  final Map<String, dynamic> contract;
  final VoidCallback onSign;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final status   = contract['status'] as String? ?? 'pending';
    final type     = contract['type'] as String? ?? '';
    final color    = statusColor(status);
    final signedAt = contract['signed_at'] != null
        ? DateFmt.datetime(DateTime.parse(contract['signed_at'] as String))
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.outlineVar),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                color: _C.primaryFixed,
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.description_rounded, color: _C.primary, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    type == 'magang' ? 'Perjanjian Magang' : 'NDA (Non-Disclosure Agreement)',
                    style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700, fontSize: 14, color: _C.onSurface),
                  ),
                  if (signedAt != null) ...[
                    const SizedBox(height: 2),
                    Row(children: [
                      const Icon(Icons.check_circle_rounded, size: 12, color: _C.success),
                      const SizedBox(width: 4),
                      Text('Ditandatangani: $signedAt',
                          style: GoogleFonts.plusJakartaSans(fontSize: 11, color: _C.success)),
                    ]),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(statusLabel(status),
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 11, fontWeight: FontWeight.w600, color: color)),
            ),
          ]),
          if (contract['notes'] != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _C.background,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _C.outlineVar),
              ),
              child: Text(contract['notes'] as String,
                  style: GoogleFonts.plusJakartaSans(fontSize: 12, color: _C.onSurfaceVar, height: 1.5)),
            ),
          ],
          if (status == 'pending') ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.draw_rounded, size: 16),
                label: Text('Tanda Tangan Sekarang',
                    style: GoogleFonts.plusJakartaSans(fontSize: 13, fontWeight: FontWeight.w600)),
                onPressed: onSign,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _C.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
