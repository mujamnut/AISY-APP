import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sawah_app/models/gallery_image.dart';
import 'package:sawah_app/services/repositories.dart';

class GalleryDetailScreen extends StatefulWidget {
  final GalleryImage item;
  const GalleryDetailScreen({super.key, required this.item});

  @override
  State<GalleryDetailScreen> createState() => _GalleryDetailScreenState();
}

class _GalleryDetailScreenState extends State<GalleryDetailScreen> {
  final GalleryRepository _repo = GalleryRepository();
  List<GalleryImage> _related = const [];
  bool _loadingRelated = true;

  @override
  void initState() {
    super.initState();
    _loadRelated();
  }

  Future<void> _loadRelated() async {
    try {
      // Fallback: fetch by same user (if available) and filter by category
      final userId = widget.item.userId;
      if (userId == null) {
        if (!mounted) return;
        setState(() {
          _related = const [];
          _loadingRelated = false;
        });
        return;
      }
      final list = await _repo.listByUser(userId);
      final related = list
          .where((g) => g.id != widget.item.id)
          .where((g) => (g.category ?? '').toLowerCase() == (widget.item.category ?? '').toLowerCase())
          .take(10)
          .toList();
      if (!mounted) return;
      setState(() {
        _related = related;
        _loadingRelated = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _related = const [];
        _loadingRelated = false;
      });
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '-';
    return '${dt.day.toString().padLeft(2, '0')} ${_monthName(dt.month)} ${dt.year}, ${_formatTime(dt)}';
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour;
    final m = dt.minute.toString().padLeft(2, '0');
    final isAm = h < 12;
    final hr12 = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$hr12:$m ${isAm ? 'AM' : 'PM'}';
  }

  String _monthName(int m) {
    const names = [
      'Jan', 'Feb', 'Mac', 'Apr', 'Mei', 'Jun', 'Jul', 'Ogos', 'Sep', 'Okt', 'Nov', 'Dis'
    ];
    return names[(m - 1).clamp(0, 11)];
  }

  void _copyLink() {
    final url = widget.item.imageUrl;
    if (url == null || url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tiada pautan untuk dikongsi')),
      );
      return;
    }
    Clipboard.setData(ClipboardData(text: url));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Pautan disalin ke papan klip')),
    );
  }

  void _saveBookmark() {
    // Placeholder action
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Disimpan (placeholder)')),
    );
  }

  void _download() {
    // Placeholder action (downloading requires platform implementation)
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Muat turun bermula (placeholder)')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        foregroundColor: Colors.black87,
        title: Text(item.title ?? 'Butiran', style: const TextStyle(color: Colors.black87)),
        actions: [
          IconButton(onPressed: () {}, icon: const Icon(Icons.more_vert)),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Image
            AspectRatio(
              aspectRatio: 16/9,
              child: item.imageUrl != null
                  ? Hero(
                      tag: 'gallery:${item.id}',
                      child: Image.network(
                        item.imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: Colors.grey[200],
                          child: const Center(child: Icon(Icons.broken_image, size: 40, color: Colors.grey)),
                        ),
                      ),
                    )
                  : Container(
                      color: Colors.green[100],
                      child: const Center(child: Icon(Icons.landscape, size: 40, color: Colors.green)),
                    ),
            ),

            // Chips
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if ((item.category ?? '').isNotEmpty)
                    _chip((item.category ?? '').toUpperCase()),
                ],
              ),
            ),

            // Title & Description
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Text(
                item.title ?? 'Tanpa Tajuk',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
            if ((item.description ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  item.description!,
                  style: TextStyle(fontSize: 14, color: Colors.grey[700], height: 1.4),
                ),
              ),

            // Metadata
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: const Text('Metadata', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            _metaRow('Kategori', item.category ?? '-'),
            _divider(),
            _metaRow('Tarikh & Masa', _formatDate(item.createdAt)),
            _divider(),
            _metaRow('ID Pengguna', item.userId ?? '-'),

            // Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _actionButton(Icons.share, 'Kongsi', _copyLink),
                  _actionButton(Icons.bookmark_border, 'Simpan', _saveBookmark),
                  _actionButton(Icons.download_rounded, 'Muat Turun', _download),
                ],
              ),
            ),

            // Related
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: const Text('Berkaitan', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            SizedBox(
              height: 140,
              child: _loadingRelated
                  ? const Center(child: CircularProgressIndicator())
                  : (_related.isEmpty
                      ? Center(child: Text('Tiada berkaitan', style: TextStyle(color: Colors.grey[600])))
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          scrollDirection: Axis.horizontal,
                          itemBuilder: (context, index) {
                            final g = _related[index];
                            return GestureDetector(
                              onTap: () {
                                Navigator.of(context).pushReplacement(
                                  MaterialPageRoute(
                                    builder: (_) => GalleryDetailScreen(item: g),
                                  ),
                                );
                              },
                              child: SizedBox(
                                width: 200,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: g.imageUrl != null
                                            ? Hero(
                                                tag: 'gallery:${g.id}',
                                                child: Image.network(
                                                  g.imageUrl!,
                                                  fit: BoxFit.cover,
                                                ),
                                              )
                                            : Container(
                                                color: Colors.green[100],
                                                child: const Center(
                                                  child: Icon(Icons.landscape, color: Colors.green),
                                                ),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      g.title ?? 'Tanpa Tajuk',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w600),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                          separatorBuilder: (_, __) => const SizedBox(width: 12),
                          itemCount: _related.length,
                        )),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _chip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.green[50],
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(text, style: TextStyle(color: Colors.green[700], fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }

  Widget _metaRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: Colors.grey)),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _divider() => const Divider(height: 1);

  Widget _actionButton(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.black87),
            const SizedBox(width: 8),
            Text(label),
          ],
        ),
      ),
    );
  }
}
