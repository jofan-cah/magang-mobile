import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/api/magang_api.dart';

class _C {
  static const primary      = Color(0xFFDC2626);
  static const background   = Color(0xFFF8F9FA);
  static const surface      = Colors.white;
  static const onSurface    = Color(0xFF0F172A);
  static const onSurfaceVar = Color(0xFF475569);
  static const outline      = Color(0xFF94A3B8);
  static const outlineVar   = Color(0xFFE2E8F0);
  static const success      = Color(0xFF16A34A);
  static const successBg    = Color(0xFFF0FDF4);
  static const warning      = Color(0xFFD97706);
  static const error        = Color(0xFFDC2626);
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  Map<String, dynamic>? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final resp = await ref.read(magangApiProvider).getMyOnboarding();
      setState(() {
        _data    = resp['data'] as Map<String, dynamic>?;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _complete(String id) async {
    try {
      await ref.read(magangApiProvider).completeOnboardingTask(id);
      _load();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal menyelesaikan task.'), backgroundColor: _C.error),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasks     = (_data?['tasks'] as List? ?? []).cast<Map<String, dynamic>>();
    final done      = tasks.where((t) => t['completed_at'] != null).length;
    final total     = tasks.length;
    final completed = _data?['onboarding_completed'] as bool? ?? false;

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
                'Checklist Onboarding',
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
                if (total > 0)
                  Container(
                    margin: const EdgeInsets.only(right: 16),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
                    ),
                    child: Text(
                      '$done/$total selesai',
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
              else ...[
                // Progress card
                if (total > 0)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: completed ? _C.successBg : _C.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: completed
                                ? _C.success.withValues(alpha: 0.3)
                                : _C.outlineVar,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(children: [
                              Container(
                                width: 36, height: 36,
                                decoration: BoxDecoration(
                                  color: (completed ? _C.success : _C.warning).withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  completed ? Icons.check_circle_rounded : Icons.pending_actions_rounded,
                                  color: completed ? _C.success : _C.warning,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  completed ? 'Onboarding Selesai!' : 'Onboarding Berlangsung',
                                  style: GoogleFonts.plusJakartaSans(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: completed ? _C.success : _C.onSurface),
                                ),
                              ),
                              Text('$done/$total',
                                  style: GoogleFonts.plusJakartaSans(
                                      fontSize: 18, fontWeight: FontWeight.w800,
                                      color: completed ? _C.success : _C.primary)),
                            ]),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: total > 0 ? done / total : 0,
                                backgroundColor: _C.outlineVar,
                                color: completed ? _C.success : _C.primary,
                                minHeight: 8,
                              ),
                            ),
                            if (!completed && total > 0) ...[
                              const SizedBox(height: 8),
                              Text('${total - done} task tersisa',
                                  style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12, color: _C.onSurfaceVar)),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),

                if (tasks.isEmpty)
                  SliverFillRemaining(
                    child: Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: const BoxDecoration(color: _C.outlineVar, shape: BoxShape.circle),
                          child: const Icon(Icons.checklist_outlined, size: 40, color: _C.onSurfaceVar),
                        ),
                        const SizedBox(height: 16),
                        Text('Belum ada checklist',
                            style: GoogleFonts.plusJakartaSans(
                                fontSize: 16, fontWeight: FontWeight.w700, color: _C.onSurface)),
                        const SizedBox(height: 6),
                        Text('Checklist akan dikirim oleh HR',
                            style: GoogleFonts.plusJakartaSans(fontSize: 13, color: _C.onSurfaceVar)),
                      ]),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (_, i) => _TaskCard(
                          task: tasks[i],
                          onComplete: () => _complete(tasks[i]['id'] as String),
                        ),
                        childCount: tasks.length,
                      ),
                    ),
                  ),
                ],
            ],
          ),
        ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.task, required this.onComplete});
  final Map<String, dynamic> task;
  final VoidCallback onComplete;

  static const _catColors = {
    'orientasi': Color(0xFF6366F1),
    'aset':      Color(0xFF0284C7),
    'sop':       Color(0xFF16A34A),
    'dokumen':   Color(0xFFD97706),
    'lainnya':   Color(0xFF94A3B8),
  };

  @override
  Widget build(BuildContext context) {
    final done     = task['completed_at'] != null;
    final required = task['is_required'] as bool? ?? true;
    final category = task['category'] as String? ?? 'lainnya';
    final catColor = _catColors[category] ?? const Color(0xFF94A3B8);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _C.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: done ? _C.success.withValues(alpha: 0.3) : _C.outlineVar,
          width: done ? 1.5 : 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: done ? null : onComplete,
            child: Container(
              width: 26, height: 26,
              margin: const EdgeInsets.only(top: 1),
              decoration: BoxDecoration(
                color: done ? _C.success : Colors.transparent,
                border: Border.all(
                  color: done ? _C.success : _C.outline,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(7),
              ),
              child: done
                  ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(task['title'] as String? ?? '',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                          color: done ? _C.outline : _C.onSurface,
                          decoration: done ? TextDecoration.lineThrough : null,
                          decorationColor: _C.outline,
                        )),
                  ),
                  if (required)
                    Container(
                      margin: const EdgeInsets.only(left: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _C.error.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text('Wajib',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 10, color: _C.error, fontWeight: FontWeight.w600)),
                    ),
                ]),
                if (task['description'] != null) ...[
                  const SizedBox(height: 3),
                  Text(task['description'] as String,
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 11, color: _C.onSurfaceVar, height: 1.4),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                ],
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: catColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(category,
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 10, color: catColor, fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
