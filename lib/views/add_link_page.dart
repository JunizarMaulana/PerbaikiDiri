import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import '../bloc/link_bloc.dart';
import '../bloc/link_event.dart';
import '../bloc/link_state.dart';
import '../models/curated_link.dart';
import '../widgets/app_theme.dart';

class AddLinkPage extends StatefulWidget {
  final CuratedLink? linkToEdit;
  const AddLinkPage({super.key, this.linkToEdit});

  @override
  State<AddLinkPage> createState() => _AddLinkPageState();
}

class _AddLinkPageState extends State<AddLinkPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _urlController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _summaryController = TextEditingController();
  final TextEditingController _thumbnailController = TextEditingController();
  final TextEditingController _latController = TextEditingController();
  final TextEditingController _lngController = TextEditingController();

  String _selectedCategory = 'Tools';
  bool _isPublicCloud = true;

  final List<String> _categories = ['Tools', 'Artikel', 'Belajar', 'Event'];

  @override
  void initState() {
    super.initState();
    if (widget.linkToEdit != null) {
      final l = widget.linkToEdit!;
      _urlController.text = l.url;
      _titleController.text = l.title;
      _summaryController.text = l.summary;
      _thumbnailController.text = l.thumbnail;
      _selectedCategory = l.category;
      _isPublicCloud = l.isPublic;
      if (l.latitude != null) _latController.text = l.latitude.toString();
      if (l.longitude != null) _lngController.text = l.longitude.toString();
    }
  }

  @override
  void dispose() {
    _urlController.dispose();
    _titleController.dispose();
    _summaryController.dispose();
    _thumbnailController.dispose();
    _latController.dispose();
    _lngController.dispose();
    super.dispose();
  }

  void _fetchMetadata() {
    final url = _urlController.text.trim();
    if (url.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Masukkan URL terlebih dahulu!')),
      );
      return;
    }
    BlocProvider.of<LinkBloc>(context).add(FetchPreviewEvent(url));
  }

  Future<void> _pickLocation() async {
    LatLng initialPos = const LatLng(-2.5489, 118.0149); // Pusat Indonesia default
    
    if (_latController.text.isNotEmpty && _lngController.text.isNotEmpty) {
      initialPos = LatLng(
        double.tryParse(_latController.text) ?? initialPos.latitude,
        double.tryParse(_lngController.text) ?? initialPos.longitude,
      );
    } else {
      try {
        Position pos = await Geolocator.getCurrentPosition();
        initialPos = LatLng(pos.latitude, pos.longitude);
      } catch (_) {}
    }

    if (!mounted) return;

    final result = await showDialog<LatLng>(
      context: context,
      builder: (context) => _MapPickerDialong(initialLocation: initialPos),
    );

    if (result != null) {
      setState(() {
        _latController.text = result.latitude.toStringAsFixed(6);
        _lngController.text = result.longitude.toStringAsFixed(6);
      });
    }
  }

  void _saveOrPublish() {
    if (_formKey.currentState!.validate()) {
      final link = CuratedLink(
        id: widget.linkToEdit?.id,
        firestoreId: widget.linkToEdit?.firestoreId,
        title: _titleController.text,
        summary: _summaryController.text,
        url: _urlController.text,
        thumbnail: _thumbnailController.text,
        category: _selectedCategory,
        tanggal: DateTime.now().toString().substring(0, 10),
        isPublic: _isPublicCloud,
        latitude: double.tryParse(_latController.text),
        longitude: double.tryParse(_lngController.text),
      );

      final bloc = BlocProvider.of<LinkBloc>(context);
      bloc.add(PublishLinkEvent(link));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lembayungHitam,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PerbaikiDiriLogo(size: 32),
            const SizedBox(width: 8),
            Text(
              widget.linkToEdit == null ? 'Tambah Kurasi Baru' : 'Sunting Kurasi',
              style: const TextStyle(color: AppTheme.textWhite, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        backgroundColor: AppTheme.lembayungHitam,
        iconTheme: const IconThemeData(color: AppTheme.textWhite),
      ),
      body: BlocConsumer<LinkBloc, LinkState>(
        listener: (context, state) {
          if (state is PreviewSuccess) {
            setState(() {
              _titleController.text = state.metadata['title'] ?? '';
              _summaryController.text = state.metadata['description'] ?? '';
              _thumbnailController.text = state.metadata['image'] ?? '';
            });
          } else if (state is LinkActionSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: AppTheme.orangeLembayung),
            );
            context.go('/home');
          } else if (state is LinkError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: Colors.red),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is LinkLoading;
          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('URL Tautan', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.orangeGlow, fontSize: 15)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _urlController,
                          style: const TextStyle(color: AppTheme.textWhite),
                          decoration: InputDecoration(
                            hintText: 'https://example.com',
                            hintStyle: const TextStyle(color: AppTheme.textWhiteMuted),
                            filled: true,
                            fillColor: AppTheme.cardLembayung,
                          ),
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) {
                              return 'URL wajib diisi';
                            }
                            if (!v.startsWith('http://') && !v.startsWith('https://')) {
                              return 'URL wajib diawali http:// atau https://';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      GlowingOrangeInteractive(
                        onPressed: isLoading ? null : _fetchMetadata,
                        padding: const EdgeInsets.all(14),
                        borderRadius: BorderRadius.circular(12),
                        child: const Icon(Icons.auto_awesome, color: AppTheme.textWhite, size: 22),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  const Text('Judul Kurasi', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.orangeGlow, fontSize: 15)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _titleController,
                    style: const TextStyle(color: AppTheme.textWhite),
                    decoration: InputDecoration(
                      hintText: 'Masukkan judul menarik...',
                      hintStyle: const TextStyle(color: AppTheme.textWhiteMuted),
                      filled: true,
                      fillColor: AppTheme.cardLembayung,
                    ),
                    validator: (v) => v!.isEmpty ? 'Judul wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),

                  const Text('Ringkasan / Deskripsi', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.orangeGlow, fontSize: 15)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _summaryController,
                    maxLines: 3,
                    style: const TextStyle(color: AppTheme.textWhite),
                    decoration: InputDecoration(
                      hintText: 'Tuliskan rangkuman atau ulasan singkat...',
                      hintStyle: const TextStyle(color: AppTheme.textWhiteMuted),
                      filled: true,
                      fillColor: AppTheme.cardLembayung,
                    ),
                    validator: (v) => v!.isEmpty ? 'Ringkasan wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),

                  const Text('URL Thumbnail (Gambar)', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.orangeGlow, fontSize: 15)),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _thumbnailController,
                    style: const TextStyle(color: AppTheme.textWhite),
                    decoration: InputDecoration(
                      hintText: 'https://example.com/image.jpg',
                      hintStyle: const TextStyle(color: AppTheme.textWhiteMuted),
                      filled: true,
                      fillColor: AppTheme.cardLembayung,
                    ),
                  ),
                  const SizedBox(height: 16),

                  const Text('Kategori', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.orangeGlow, fontSize: 15)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    dropdownColor: AppTheme.cardLembayung,
                    style: const TextStyle(color: AppTheme.textWhite),
                    items: _categories
                        .map((cat) => DropdownMenuItem(
                              value: cat,
                              child: Text(cat, style: const TextStyle(color: AppTheme.textWhite)),
                            ))
                        .toList(),
                    onChanged: (val) => setState(() => _selectedCategory = val!),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: AppTheme.cardLembayung,
                    ),
                  ),
                  const SizedBox(height: 16),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Koordinat Lokasi', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.orangeGlow, fontSize: 15)),
                      TextButton.icon(
                        onPressed: _pickLocation,
                        style: TextButton.styleFrom(foregroundColor: AppTheme.orangeGlow),
                        icon: const Icon(Icons.map, size: 18),
                        label: const Text('Pilih Titik di Peta'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _latController,
                          style: const TextStyle(color: AppTheme.textWhite),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: 'Latitude',
                            labelStyle: const TextStyle(color: AppTheme.orangeGlow),
                            filled: true,
                            fillColor: AppTheme.cardLembayung,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: _lngController,
                          style: const TextStyle(color: AppTheme.textWhite),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: 'Longitude',
                            labelStyle: const TextStyle(color: AppTheme.orangeGlow),
                            filled: true,
                            fillColor: AppTheme.cardLembayung,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  SwitchListTile(
                    title: const Text('Publikasikan ke Firestore',
                        style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textWhite, fontSize: 14)),
                    subtitle: const Text('Dapat diakses oleh semua pengguna dan muncul di Peta wilayah Indonesia.',
                        style: TextStyle(color: AppTheme.textWhiteMuted)),
                    value: _isPublicCloud,
                    onChanged: (val) => setState(() => _isPublicCloud = val),
                    activeThumbColor: AppTheme.orangeGlow,
                    activeTrackColor: AppTheme.orangeLembayung,
                  ),
                  const SizedBox(height: 28),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: GlowingOrangeInteractive(
                      onPressed: isLoading ? null : _saveOrPublish,
                      child: isLoading
                          ? const CircularProgressIndicator(color: AppTheme.textWhite)
                          : Text(
                              _isPublicCloud ? 'Terbitkan ke Cloud' : 'Simpan Draf SQLite',
                              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textWhite),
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
}

class _MapPickerDialong extends StatefulWidget {
  final LatLng initialLocation;
  const _MapPickerDialong({required this.initialLocation});

  @override
  State<_MapPickerDialong> createState() => __MapPickerDialongState();
}

class __MapPickerDialongState extends State<_MapPickerDialong> {
  late LatLng _selectedPos;

  @override
  void initState() {
    super.initState();
    _selectedPos = widget.initialLocation;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppTheme.cardLembayung,
      insetPadding: const EdgeInsets.all(10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            AppBar(
              title: const Text('Pilih Lokasi di Indonesia', style: TextStyle(fontSize: 16, color: AppTheme.textWhite)),
              backgroundColor: AppTheme.lembayungHitam,
              iconTheme: const IconThemeData(color: AppTheme.textWhite),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, _selectedPos),
                  child: const Text('PILIH', style: TextStyle(color: AppTheme.orangeGlow, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            Expanded(
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: _selectedPos,
                  initialZoom: 6.0,
                  minZoom: 4.5,
                  cameraConstraint: CameraConstraint.contain(
                    bounds: LatLngBounds(
                      const LatLng(-11.2, 94.5),
                      const LatLng(6.2, 141.2),
                    ),
                  ),
                  onTap: (tapPosition, point) {
                    setState(() {
                      _selectedPos = point;
                    });
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.perbaikidiri',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _selectedPos,
                        width: 50,
                        height: 50,
                        child: const Icon(Icons.location_on, color: AppTheme.orangeGlow, size: 42),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(14),
              color: AppTheme.lembayungHitam,
              width: double.infinity,
              child: Text(
                'Lat: ${_selectedPos.latitude.toStringAsFixed(6)}, Lng: ${_selectedPos.longitude.toStringAsFixed(6)}',
                style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.textWhite),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
