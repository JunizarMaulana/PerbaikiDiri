import 'dart:async';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/curated_link.dart';
import '../widgets/app_theme.dart';
import '../services/metadata_api_service.dart';

class LinkDetailPage extends StatefulWidget {
  final CuratedLink link;

  const LinkDetailPage({super.key, required this.link});

  @override
  State<LinkDetailPage> createState() => _LinkDetailPageState();
}

class _LinkDetailPageState extends State<LinkDetailPage> {
  Timer? _readingTimer;
  bool _timerActive = false;
  late String _currentThumbnail;

  String _getLinkImageUrl(CuratedLink link) {
    if (link.thumbnail.isNotEmpty && link.thumbnail.startsWith('http')) {
      return link.thumbnail;
    }
    return 'https://image.thum.io/get/width/800/crop/500/noanimate/${link.url}';
  }

  @override
  void initState() {
    super.initState();
    _currentThumbnail = _getLinkImageUrl(widget.link);
    if (widget.link.thumbnail.isEmpty) {
      _fetchThumbnailAutomatically();
    }
  }

  Future<void> _fetchThumbnailAutomatically() async {
    try {
      final meta = await MetadataApiService.fetchUrlMetadata(widget.link.url);
      final fetchedImage = meta['image'] ?? '';
      if (fetchedImage.isNotEmpty && mounted) {
        setState(() {
          _currentThumbnail = fetchedImage;
        });
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _readingTimer?.cancel();
    super.dispose();
  }

  void _launchURL(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tidak dapat membuka URL.')),
        );
      }
    }
  }

  void _shareBroadcastFormat() async {
    final broadcastText = '''
📢 *${widget.link.title}*
🏷️ Kategori: #${widget.link.category}
📅 Tanggal: ${widget.link.tanggal}

${widget.link.summary}

🔗 Akses link: ${widget.link.url}
_Dibagikan dari PerbaikiDiri_
''';

    // ignore: deprecated_member_use
    await Share.share(broadcastText);
  }

  void _setReadingReminder() {
    if (_timerActive) return;

    setState(() => _timerActive = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Pengingat baca diatur selama 10 detik ke depan!'),
        backgroundColor: AppTheme.primaryOrange,
      ),
    );

    _readingTimer = Timer(const Duration(seconds: 10), () {
      if (mounted) {
        setState(() => _timerActive = false);
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Waktu Baca Selesai!'),
            content: Text(
                'Sudah 10 detik berlalu. Apakah Anda selesai membaca "${widget.link.title}"?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tutup'),
              ),
            ],
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final link = widget.link;
    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PerbaikiDiriLogo(size: 32),
            const SizedBox(width: 8),
            Text(link.category),
          ],
        ),
        backgroundColor: AppTheme.primaryOrange,
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: double.infinity,
              height: 220,
              child: Image.network(
                _currentThumbnail.isNotEmpty ? _currentThumbnail : _getLinkImageUrl(link),
                width: double.infinity,
                height: 220,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;
                  return Container(
                    height: 220,
                    color: AppTheme.softOrange,
                    child: Center(
                      child: SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                              : null,
                          valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.orangeLembayung),
                        ),
                      ),
                    ),
                  );
                },
                errorBuilder: (ctx, err, stack) => Image.network(
                  'https://www.google.com/s2/favicons?sz=256&domain=${Uri.tryParse(link.url)?.host ?? ""}',
                  width: double.infinity,
                  height: 220,
                  fit: BoxFit.cover,
                  errorBuilder: (c, e, s) => Container(
                    height: 220,
                    color: AppTheme.softOrange,
                    child: const Center(
                      child: Icon(Icons.link, size: 48, color: AppTheme.primaryOrange),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.softOrange,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          link.category,
                          style: const TextStyle(
                            color: AppTheme.primaryOrange,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Text(
                        link.tanggal,
                        style: const TextStyle(color: Colors.grey, fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    link.title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textColor,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    link.summary,
                    style: const TextStyle(
                      fontSize: 15,
                      color: Color(0xFF4B5563),
                      height: 1.6,
                    ),
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton.icon(
                      onPressed: () => _launchURL(link.url),
                      icon: const Icon(Icons.open_in_browser),
                      label: const Text('Buka Tautan Asli', style: TextStyle(fontSize: 16)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryOrange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _shareBroadcastFormat,
                          icon: const Icon(Icons.share, color: AppTheme.primaryOrange),
                          label: const Text('Bagikan Format', style: TextStyle(color: AppTheme.primaryOrange)),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppTheme.primaryOrange),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _setReadingReminder,
                          icon: Icon(
                            _timerActive ? Icons.timer : Icons.timer_outlined,
                            color: AppTheme.primaryOrange,
                          ),
                          label: Text(
                            _timerActive ? 'Pengingat Aktif' : 'Ingatkan Baca',
                            style: const TextStyle(color: AppTheme.primaryOrange),
                          ),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppTheme.primaryOrange),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (link.latitude != null && link.longitude != null) ...[
                    const SizedBox(height: 28),
                    const Text(
                      'Lokasi Terkait',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textColor,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 200,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: FlutterMap(
                          options: MapOptions(
                            initialCenter: LatLng(link.latitude!, link.longitude!),
                            initialZoom: 15.0,
                          ),
                          children: [
                            TileLayer(
                              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                              userAgentPackageName: 'com.example.perbaikidiri_hub',
                            ),
                            MarkerLayer(
                              markers: [
                                Marker(
                                  point: LatLng(link.latitude!, link.longitude!),
                                  width: 40,
                                  height: 40,
                                  child: const Icon(Icons.location_pin, color: AppTheme.primaryOrange, size: 38),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
