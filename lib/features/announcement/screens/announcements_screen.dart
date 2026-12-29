import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/api/magang_api.dart';
import '../announcement_read_store.dart';

class _C {
  static const primary      = Color(0xFFDC2626);
  static const background   = Color(0xFFF1F5F9);
  static const surface      = Color(0xFFFFFFFF);
  static const onSurface    = Color(0xFF0F172A);
  static const onSurfaceVar = Color(0xFF64748B);
  static const outlineVar   = Color(0xFFE2E8F0);
  static const success      = Color(0xFF16A34A);
}

class AnnouncementsScreen extends ConsumerStatefulWidget {
  const AnnouncementsScreen({super.key});

  @override
  ConsumerState<AnnouncementsScreen> createState() => _AnnouncementsScreenState();
}

class _AnnouncementsScreenState extends ConsumerState<AnnouncementsScreen> {
  List<Map<String, dynamic>> _items = [];
  Set<String> _readKeys = {};
  bool _loading = true;
  String? _error;
  String _selectedCategory = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final resp = await ref.read(magangApiProvider).getAnnouncements();
      final list = (resp['data'] as List? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();
      final readKeys = await AnnouncementReadStore.getReadKeys();
      if (mounted) {
        setState(() {
          _items = list;
          _readKeys = readKeys;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Gagal memuat pengumuman. Tarik ke bawah untuk coba lagi.';
        });
      }
    }
  }

  List<Map<String, dynamic>> get _filtered {
    if (_selectedCategory == 'all') return _items;
    return _items.where((a) => (a['category'] as String? ?? 'pengumuman') == _selectedCategory).toList();
  }

  (String label, Color bg, Color fg, IconData icon) _categoryMeta(String? cat) {
    return switch (cat) {
      'surat_edaran' => ('Surat Edaran', const Color(0xFFFEF3C7), const Color(0xFFB45309), Icons.description_outlined),
      'libur'        => ('Info Libur',   const Color(0xFFCCFBF1), const Color(0xFF0F766E), Icons.event_available_rounded),
      'penting'      => ('Penting',      const Color(0xFFFEE2E2), const Color(0xFFB91C1C), Icons.priority_high_rounded),
      _              => ('Pengumuman',   const Color(0xFFE0E7FF), const Color(0xFF4338CA), Icons.campaign_rounded),
    };
  }

  String _formatDate(dynamic raw) {
    if (raw == null) return '—';
    final dt = DateTime.tryParse(raw.toString())?.toLocal();
    if (dt == null) return '—';
    return DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(dt);
  }

  bool _isImageUrl(String url) {
    final clean = url.split('?').first.toLowerCase();
    return clean.endsWith('.jpg') ||
        clean.endsWith('.jpeg') ||
        clean.endsWith('.png') ||
        clean.endsWith('.webp');
  }

  bool _isPdfUrl(String url) {
    final clean = url.split('?').first.toLowerCase();
    return clean.endsWith('.pdf');
  }

  String _fileExtension(String url) {
    final clean = url.split('?').first;
    final dot = clean.lastIndexOf('.');
    if (dot != -1 && dot < clean.length - 1) {
      return clean.substring(dot);
    }
    return '.pdf';
  }

  Future<void> _downloadAttachment(String url, String title) async {
    try {
      final bytes = await ref.read(magangApiProvider).downloadFromUrl(url);
      final dir = await getApplicationDocumentsDirectory();
      final safe = title.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final shortName = safe.length > 40 ? safe.substring(0, 40) : safe;
      final ext = _fileExtension(url);
      final file = File('${dir.path}/pengumuman_$shortName$ext');
      await file.writeAsBytes(bytes, flush: true);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Lampiran berhasil diunduh (${file.path.split('/').last}).',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _C.success,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal mengunduh lampiran.',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _C.primary,
          ),
        );
      }
    }
  }

  void _openInAppPdf(String url, String title) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _AnnouncementPdfViewerPage(
          url: url,
          title: title,
        ),
      ),
    );
  }

  void _openFullImage(String url, String title) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(
                child: CachedNetworkImage(
                  imageUrl: url,
                  fit: BoxFit.contain,
                  placeholder: (_, _) => const CircularProgressIndicator(color: _C.primary),
                  errorWidget: (_, _, _) => const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 42),
                ),
              ),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: IconButton(
                style: IconButton.styleFrom(backgroundColor: Colors.black54),
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.pop(ctx),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openDetail(Map<String, dynamic> item) {
    AnnouncementReadStore.markRead(item).then((_) {
      if (mounted) {
        setState(() => _readKeys = {..._readKeys, AnnouncementReadStore.keyFor(item)});
      }
    });
    final (label, bg, fg, icon) = _categoryMeta(item['category'] as String?);
    final attachmentUrl = (item['attachment_url'] as String?)?.trim() ?? '';
    final title = item['title'] as String? ?? 'Pengumuman';
    final dateStr = _formatDate(item['published_at'] ?? item['created_at']);
    final isPdf = attachmentUrl.isNotEmpty && _isPdfUrl(attachmentUrl);
    final isImg = attachmentUrl.isNotEmpty && _isImageUrl(attachmentUrl);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        bool downloading = false;
        return StatefulBuilder(
          builder: (ctx, setSheetState) => DraggableScrollableSheet(
            initialChildSize: 0.78,
            minChildSize: 0.45,
            maxChildSize: 0.95,
            builder: (_, ctrl) => Container(
              decoration: const BoxDecoration(
                color: _C.surface,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _C.outlineVar,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      controller: ctrl,
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(icon, size: 13, color: fg),
                                  const SizedBox(width: 5),
                                  Text(
                                    label,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: fg,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Spacer(),
                            Text(
                              dateStr,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.5,
                                color: _C.onSurfaceVar,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          title,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: _C.onSurface,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Divider(height: 1, color: _C.outlineVar),
                        const SizedBox(height: 14),
                        SelectableText(
                          item['content'] as String? ?? '',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            height: 1.65,
                            color: const Color(0xFF334155),
                          ),
                        ),
                        if (attachmentUrl.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          if (isImg) ...[
                            GestureDetector(
                              onTap: () => _openFullImage(attachmentUrl, title),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: CachedNetworkImage(
                                  imageUrl: attachmentUrl,
                                  fit: BoxFit.cover,
                                  placeholder: (_, _) => const SizedBox(
                                    height: 180,
                                    child: Center(child: CircularProgressIndicator(color: _C.primary)),
                                  ),
                                  errorWidget: (_, _, _) => const SizedBox.shrink(),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          Row(
                            children: [
                              if (isPdf) ...[
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: () {
                                      Navigator.pop(ctx);
                                      _openInAppPdf(attachmentUrl, title);
                                    },
                                    icon: const Icon(Icons.picture_as_pdf_rounded, size: 18),
                                    label: const Text('Preview PDF'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF0F172A),
                                      padding: const EdgeInsets.symmetric(vertical: 13),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      textStyle: GoogleFonts.plusJakartaSans(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                              ],
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: downloading
                                      ? null
                                      : () async {
                                          setSheetState(() => downloading = true);
                                          await _downloadAttachment(attachmentUrl, title);
                                          if (ctx.mounted) {
                                            setSheetState(() => downloading = false);
                                          }
                                        },
                                  icon: downloading
                                      ? const SizedBox(
                                          width: 15,
                                          height: 15,
                                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                        )
                                      : const Icon(Icons.download_rounded, size: 18),
                                  label: Text(downloading ? 'Mengunduh...' : 'Unduh ${isPdf ? "PDF" : "File"}'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: _C.primary,
                                    padding: const EdgeInsets.symmetric(vertical: 13),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    textStyle: GoogleFonts.plusJakartaSans(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const filters = [
      ('all', 'Semua'),
      ('libur', 'Info Libur'),
      ('surat_edaran', 'Surat Edaran'),
      ('penting', 'Penting'),
      ('pengumuman', 'Pengumuman'),
    ];

    return Scaffold(
      backgroundColor: _C.background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 19),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Pengumuman & Edaran',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Colors.white,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 21),
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter chips
          Container(
            color: _C.surface,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: filters.map((f) {
                  final active = _selectedCategory == f.$1;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f.$2),
                      selected: active,
                      onSelected: (_) => setState(() => _selectedCategory = f.$1),
                      selectedColor: _C.primary,
                      backgroundColor: _C.background,
                      labelStyle: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: active ? Colors.white : _C.onSurfaceVar,
                      ),
                      side: BorderSide(color: active ? _C.primary : _C.outlineVar),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                      showCheckmark: false,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const Divider(height: 1, color: _C.outlineVar),

          // Body
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _C.primary))
                : RefreshIndicator(
                    color: _C.primary,
                    onRefresh: _load,
                    child: _error != null
                        ? ListView(
                            padding: const EdgeInsets.all(24),
                            children: [
                              const SizedBox(height: 80),
                              const Icon(Icons.error_outline_rounded, size: 46, color: _C.onSurfaceVar),
                              const SizedBox(height: 10),
                              Text(_error!, textAlign: TextAlign.center, style: GoogleFonts.plusJakartaSans(color: _C.onSurfaceVar)),
                            ],
                          )
                        : _filtered.isEmpty
                            ? ListView(
                                padding: const EdgeInsets.all(24),
                                children: [
                                  const SizedBox(height: 80),
                                  const Icon(Icons.campaign_outlined, size: 52, color: _C.onSurfaceVar),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Belum ada pengumuman saat ini.',
                                    textAlign: TextAlign.center,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: _C.onSurfaceVar,
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                                itemCount: _filtered.length,
                                itemBuilder: (_, i) {
                                  final item = _filtered[i];
                                  final isUnread = !_readKeys.contains(AnnouncementReadStore.keyFor(item));
                                  final (label, bg, fg, icon) = _categoryMeta(item['category'] as String?);
                                  final attachUrl = ((item['attachment_url'] as String?) ?? '').trim();
                                  final hasAttachment = attachUrl.isNotEmpty;
                                  final isPdf = hasAttachment && _isPdfUrl(attachUrl);
                                  final dateStr = _formatDate(item['published_at'] ?? item['created_at']);

                                  return GestureDetector(
                                    onTap: () => _openDetail(item),
                                    child: Container(
                                      margin: const EdgeInsets.only(bottom: 12),
                                      padding: const EdgeInsets.all(15),
                                      decoration: BoxDecoration(
                                        color: _C.surface,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(color: _C.outlineVar),
                                        boxShadow: [
                                          BoxShadow(
                                            color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                                            blurRadius: 10,
                                            offset: const Offset(0, 3),
                                          ),
                                        ],
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              if (isUnread) ...[
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: _C.primary,
                                                    borderRadius: BorderRadius.circular(999),
                                                  ),
                                                  child: Text(
                                                    'BARU',
                                                    style: GoogleFonts.plusJakartaSans(
                                                      fontSize: 9,
                                                      fontWeight: FontWeight.w800,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                              ],
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                decoration: BoxDecoration(
                                                  color: bg,
                                                  borderRadius: BorderRadius.circular(999),
                                                ),
                                                child: Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    Icon(icon, size: 12, color: fg),
                                                    const SizedBox(width: 4),
                                                    Text(
                                                      label,
                                                      style: GoogleFonts.plusJakartaSans(
                                                        fontSize: 10.5,
                                                        fontWeight: FontWeight.w700,
                                                        color: fg,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              if (hasAttachment) ...[
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: isPdf ? const Color(0xFFFEE2E2) : _C.background,
                                                    borderRadius: BorderRadius.circular(999),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        isPdf ? Icons.picture_as_pdf_rounded : Icons.attach_file_rounded,
                                                        size: 11,
                                                        color: isPdf ? _C.primary : _C.onSurfaceVar,
                                                      ),
                                                      const SizedBox(width: 3),
                                                      Text(
                                                        isPdf ? 'PDF' : 'Lampiran',
                                                        style: GoogleFonts.plusJakartaSans(
                                                          fontSize: 10,
                                                          fontWeight: FontWeight.w700,
                                                          color: isPdf ? _C.primary : _C.onSurfaceVar,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                              const Spacer(),
                                              Text(
                                                dateStr,
                                                style: GoogleFonts.plusJakartaSans(
                                                  fontSize: 10.5,
                                                  color: _C.onSurfaceVar,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 9),
                                          Text(
                                            item['title'] as String? ?? 'Pengumuman',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w800,
                                              color: _C.onSurface,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          Text(
                                            item['content'] as String? ?? '',
                                            maxLines: 3,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 12.5,
                                              height: 1.45,
                                              color: _C.onSurfaceVar,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _AnnouncementPdfViewerPage extends ConsumerStatefulWidget {
  const _AnnouncementPdfViewerPage({
    required this.url,
    required this.title,
  });

  final String url;
  final String title;

  @override
  ConsumerState<_AnnouncementPdfViewerPage> createState() => _AnnouncementPdfViewerPageState();
}

class _AnnouncementPdfViewerPageState extends ConsumerState<_AnnouncementPdfViewerPage> {
  String? _localPath;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  int _currentPage = 0;
  int _totalPages = 0;

  @override
  void initState() {
    super.initState();
    _loadPdf();
  }

  Future<void> _loadPdf() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final bytes = await ref.read(magangApiProvider).downloadFromUrl(widget.url);
      final dir = await getTemporaryDirectory();
      final safe = widget.title.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final shortName = safe.length > 40 ? safe.substring(0, 40) : safe;
      final file = File('${dir.path}/preview_pengumuman_$shortName.pdf');
      await file.writeAsBytes(bytes, flush: true);
      if (mounted) {
        setState(() {
          _localPath = file.path;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Gagal memuat file PDF surat edaran.';
        });
      }
    }
  }

  Future<void> _savePdf() async {
    setState(() => _saving = true);
    try {
      final bytes = _localPath != null && await File(_localPath!).exists()
          ? await File(_localPath!).readAsBytes()
          : await ref.read(magangApiProvider).downloadFromUrl(widget.url);
      final dir = await getApplicationDocumentsDirectory();
      final safe = widget.title.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final shortName = safe.length > 40 ? safe.substring(0, 40) : safe;
      final file = File('${dir.path}/surat_edaran_$shortName.pdf');
      await file.writeAsBytes(bytes, flush: true);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'PDF berhasil disimpan (${file.path.split('/').last}).',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _C.success,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gagal menyimpan file PDF.',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _C.primary,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(fontSize: 14.5, fontWeight: FontWeight.w700),
            ),
            if (_totalPages > 0)
              Text(
                'Halaman ${_currentPage + 1} dari $_totalPages',
                style: GoogleFonts.plusJakartaSans(fontSize: 11, color: Colors.white70),
              ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _saving ? null : _savePdf,
            tooltip: 'Unduh PDF',
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.download_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: _C.primary))
          : _error != null || _localPath == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.picture_as_pdf_outlined, size: 48, color: Colors.white54),
                        const SizedBox(height: 12),
                        Text(
                          _error ?? 'File PDF tidak tersedia.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(color: Colors.white70),
                        ),
                        const SizedBox(height: 14),
                        FilledButton(
                          onPressed: _loadPdf,
                          style: FilledButton.styleFrom(backgroundColor: _C.primary),
                          child: const Text('Coba Lagi'),
                        ),
                      ],
                    ),
                  ),
                )
              : PDFView(
                  filePath: _localPath!,
                  enableSwipe: true,
                  swipeHorizontal: false,
                  autoSpacing: true,
                  pageFling: false,
                  fitPolicy: FitPolicy.BOTH,
                  onRender: (pages) {
                    if (mounted) setState(() => _totalPages = pages ?? 0);
                  },
                  onPageChanged: (page, total) {
                    if (mounted) {
                      setState(() {
                        _currentPage = page ?? 0;
                        _totalPages = total ?? _totalPages;
                      });
                    }
                  },
                ),
    );
  }
}
