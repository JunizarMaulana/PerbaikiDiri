import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/app_theme.dart';

class PlaceItem {
  final String id;
  final String title;
  final String category; // 'Event Kurator', 'Toko Buku', 'Perpustakaan', 'Ruang Belajar'
  final String description;
  final LatLng latLng;
  double distanceKm;

  PlaceItem({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.latLng,
    this.distanceKm = 0.0,
  });
}

class MapExplorePage extends StatefulWidget {
  final LatLng? targetLatLng;
  final String? targetTitle;
  const MapExplorePage({super.key, this.targetLatLng, this.targetTitle});

  @override
  State<MapExplorePage> createState() => _MapExplorePageState();
}

class _MapExplorePageState extends State<MapExplorePage> {
  final MapController _mapController = MapController();
  final PageController _pageController = PageController(viewportFraction: 0.85);
  final TextEditingController _searchController = TextEditingController();
  
  LatLng _currentPosition = const LatLng(-2.5489, 118.0149); // Pusat Indonesia fallback
  bool _isLoading = true;
  String _selectedFilter = 'Semua';
  List<PlaceItem> _allPlaces = [];
  List<PlaceItem> _filteredPlaces = [];
  
  // Search suggestions
  List<PlaceItem> _searchResults = [];

  // Route state
  List<LatLng> _polylinePoints = [];
  double? _routeDistanceKm;
  double? _routeDurationMin;
  String? _destinationName;
  bool _isRouteActive = false;
  LatLng? _selectedDestinationLatLng;

  final Distance _distance = const Distance();

  @override
  void initState() {
    super.initState();
    _initLocationAndData();
  }

  @override
  void dispose() {
    _mapController.dispose();
    _pageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _initLocationAndData() async {
    setState(() {
      _isLoading = true;
      _isRouteActive = false;
      _polylinePoints = [];
    });

    await _determinePosition();
    await _fetchData();

    if (widget.targetLatLng != null) {
      final dest = PlaceItem(
        id: 'target',
        title: widget.targetTitle ?? 'Lokasi Tujuan',
        category: 'Kurasi / Pilihan',
        description: 'Titik Lokasi Tujuan',
        latLng: widget.targetLatLng!,
        distanceKm: _distance.as(LengthUnit.Meter, _currentPosition, widget.targetLatLng!) / 1000.0,
      );
      await _getRoute(dest);
    }

    setState(() {
      _isLoading = false;
    });
  }

  Future<void> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    try {
      serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      if (permission == LocationPermission.deniedForever) return;

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
      });
    } catch (e) {
      // Fallback tetap ke pusat Indonesia
    }
  }

  bool _isWithinIndonesia(double lat, double lng) {
    return lat >= -11.2 && lat <= 6.2 && lng >= 94.5 && lng <= 141.2;
  }

  Future<void> _fetchData() async {
    List<PlaceItem> fetchedPlaces = [];

    // 1. Fetch Overpass API data for Toko Buku, Perpustakaan, Ruang Belajar di Indonesia
    try {
      final lat = _currentPosition.latitude;
      final lng = _currentPosition.longitude;

      final query = '''
        [out:json][timeout:25];
        (
          node["shop"="books"](around:25000,$lat,$lng);
          way["shop"="books"](around:25000,$lat,$lng);
          relation["shop"="books"](around:25000,$lat,$lng);
          node["amenity"="library"](around:25000,$lat,$lng);
          way["amenity"="library"](around:25000,$lat,$lng);
          relation["amenity"="library"](around:25000,$lat,$lng);
          node["amenity"="coworking_space"](around:25000,$lat,$lng);
          way["amenity"="coworking_space"](around:25000,$lat,$lng);
          relation["amenity"="coworking_space"](around:25000,$lat,$lng);
        );
        out center;
      ''';

      final response = await http.post(
        Uri.parse('https://overpass-api.de/api/interpreter'),
        body: {'data': query},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final elements = data['elements'] as List<dynamic>? ?? [];

        for (var el in elements) {
          final tags = el['tags'] as Map<String, dynamic>? ?? {};
          final name = tags['name'] ?? tags['brand'] ?? 'Lokasi Tanpa Nama';

          double? itemLat;
          double? itemLng;

          if (el['lat'] != null && el['lon'] != null) {
            itemLat = (el['lat'] as num).toDouble();
            itemLng = (el['lon'] as num).toDouble();
          } else if (el['center'] != null) {
            itemLat = (el['center']['lat'] as num?)?.toDouble();
            itemLng = (el['center']['lon'] as num?)?.toDouble();
          }

          if (itemLat != null && itemLng != null && _isWithinIndonesia(itemLat, itemLng)) {
            final itemLatLng = LatLng(itemLat, itemLng);
            final distMeters = _distance.as(LengthUnit.Meter, _currentPosition, itemLatLng);
            final distKm = distMeters / 1000.0;

            String category = 'Toko Buku';
            final shop = tags['shop'];
            final amenity = tags['amenity'];

            if (shop == 'books') {
              category = 'Toko Buku';
            } else if (amenity == 'library') {
              category = 'Perpustakaan';
            } else if (amenity == 'coworking_space') {
              category = 'Ruang Belajar';
            }

            final addressParts = <String>[];
            if (tags['addr:street'] != null) addressParts.add(tags['addr:street']);
            if (tags['addr:city'] != null) addressParts.add(tags['addr:city']);
            final address = addressParts.isNotEmpty ? addressParts.join(', ') : 'Alamat di Indonesia';

            fetchedPlaces.add(PlaceItem(
              id: el['id'].toString(),
              title: name,
              category: category,
              description: address,
              latLng: itemLatLng,
              distanceKm: distKm,
            ));
          }
        }
      }
    } catch (e) {
      // Handle overpass error
    }

    // 2. Fetch Event Kurator dari Firestore
    try {
      final firestoreSnapshot = await FirebaseFirestore.instance.collection('curated_links').get();
      for (var doc in firestoreSnapshot.docs) {
        final data = doc.data();
        final lat = (data['lat'] ?? data['latitude']) as num?;
        final lng = (data['lng'] ?? data['longitude']) as num?;
        final title = (data['title'] ?? 'Event Kurator') as String;
        final description = (data['description'] ?? data['summary'] ?? 'Tidak ada deskripsi') as String;

        if (lat != null && lng != null) {
          final latVal = lat.toDouble();
          final lngVal = lng.toDouble();
          if (_isWithinIndonesia(latVal, lngVal)) {
            final itemLatLng = LatLng(latVal, lngVal);
            final distMeters = _distance.as(LengthUnit.Meter, _currentPosition, itemLatLng);
            final distKm = distMeters / 1000.0;

            fetchedPlaces.add(PlaceItem(
              id: doc.id,
              title: title,
              category: 'Event Kurator',
              description: description,
              latLng: itemLatLng,
              distanceKm: distKm,
            ));
          }
        }
      }
    } catch (e) {
      // Handle firestore error
    }

    _allPlaces = fetchedPlaces;
    _filterPlaces();
  }

  void _filterPlaces() {
    setState(() {
      if (_selectedFilter == 'Semua') {
        _filteredPlaces = List.from(_allPlaces);
      } else {
        _filteredPlaces = _allPlaces.where((p) => p.category == _selectedFilter).toList();
      }
      _filteredPlaces.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    });
  }

  void _onFilterChanged(String filter) {
    setState(() {
      _selectedFilter = filter;
    });
    _filterPlaces();
  }

  // 3. Nominatim OpenStreetMap Search API Integration khusus Indonesia
  Future<void> _searchNominatim(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
      });
      return;
    }

    try {
      final encodedQuery = Uri.encodeComponent(query);
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search?q=$encodedQuery&format=json&countrycodes=id&accept-language=id&limit=6',
      );
      final response = await http.get(
        url,
        headers: {'User-Agent': 'com.example.perbaikidiri'},
      );

      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        List<PlaceItem> results = [];

        for (var item in data) {
          final lat = double.tryParse(item['lat'].toString()) ?? 0.0;
          final lon = double.tryParse(item['lon'].toString()) ?? 0.0;
          
          // Saring semua koordinat hasil agar hanya di wilayah Indonesia
          if (_isWithinIndonesia(lat, lon)) {
            final latLng = LatLng(lat, lon);
            final distKm = _distance.as(LengthUnit.Meter, _currentPosition, latLng) / 1000.0;

            results.add(PlaceItem(
              id: item['place_id'].toString(),
              title: item['display_name'] ?? 'Lokasi di Indonesia',
              category: 'Pencarian Nominatim',
              description: 'OpenStreetMap Indonesia',
              latLng: latLng,
              distanceKm: distKm,
            ));
          }
        }

        final localMatches = _allPlaces.where((p) =>
            p.title.toLowerCase().contains(query.toLowerCase()) ||
            p.description.toLowerCase().contains(query.toLowerCase()));

        setState(() {
          _searchResults = [...localMatches, ...results];
        });
      }
    } catch (e) {
      // Handle search error
    }
  }

  Future<void> _getRoute(PlaceItem destination) async {
    final start = _currentPosition;
    final end = destination.latLng;
    final url = 'https://router.project-osrm.org/route/v1/driving/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?overview=full&geometries=geojson';

    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['routes'] != null && data['routes'].isNotEmpty) {
          final route = data['routes'][0];
          final geometry = route['geometry']['coordinates'] as List;
          
          setState(() {
            _polylinePoints = geometry.map((coord) => LatLng(coord[1].toDouble(), coord[0].toDouble())).toList();
            _routeDistanceKm = (route['distance'] as num).toDouble() / 1000.0;
            _routeDurationMin = (route['duration'] as num).toDouble() / 60.0;
            _destinationName = destination.title;
            _isRouteActive = true;
            _selectedDestinationLatLng = destination.latLng;
          });

          final bounds = LatLngBounds.fromPoints([start, end, ..._polylinePoints]);
          _mapController.fitCamera(CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(60)));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal mengambil rute jalan OSRM.')),
        );
      }
    }
  }

  Future<void> _openGoogleMaps(LatLng destination, String title) async {
    final url = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${destination.latitude},${destination.longitude}&travelmode=driving',
    );
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      final fallbackUrl = Uri.parse(
        'https://maps.google.com/?q=${destination.latitude},${destination.longitude}',
      );
      if (await canLaunchUrl(fallbackUrl)) {
        await launchUrl(fallbackUrl, mode: LaunchMode.externalApplication);
      }
    }
  }

  void _showPlaceDetailModal(PlaceItem place) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardLembayung,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.lembayungHitam,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppTheme.orangeGlow.withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      place.category,
                      style: const TextStyle(color: AppTheme.orangeGlow, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Text(
                    '${place.distanceKm.toStringAsFixed(2)} km dari Anda',
                    style: const TextStyle(color: AppTheme.textWhiteMuted, fontSize: 13),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                place.title,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.textWhite),
              ),
              const SizedBox(height: 8),
              Text(
                place.description,
                style: const TextStyle(fontSize: 14, color: AppTheme.textWhiteMuted),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: GlowingOrangeInteractive(
                      onPressed: () {
                        Navigator.pop(context);
                        _getRoute(place);
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.map_rounded, color: AppTheme.textWhite, size: 20),
                          SizedBox(width: 8),
                          Text('Lihat Rute di Peta', style: TextStyle(color: AppTheme.textWhite, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () => _openGoogleMaps(place.latLng, place.title),
                    icon: const Icon(Icons.directions, color: AppTheme.orangeGlow, size: 28),
                    tooltip: 'Buka di Google Maps',
                  ),
                ],
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Event Kurator':
        return Icons.event_rounded;
      case 'Toko Buku':
        return Icons.book_rounded;
      case 'Perpustakaan':
        return Icons.local_library_rounded;
      case 'Ruang Belajar':
        return Icons.computer_rounded;
      default:
        return Icons.place_rounded;
    }
  }

  // Panel GPS Aktif (Atas)
  Widget _buildRoutePanel() {
    if (!_isRouteActive) return const SizedBox.shrink();

    return Positioned(
      top: 130,
      left: 16,
      right: 16,
      child: Card(
        color: AppTheme.cardLembayung,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppTheme.orangeGlow, width: 1.2),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Icon(Icons.navigation_rounded, color: AppTheme.orangeGlow, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _destinationName ?? 'Rute GPS Aktif Indonesia',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppTheme.textWhite),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_routeDistanceKm?.toStringAsFixed(1)} km • ${_routeDurationMin?.toStringAsFixed(0)} menit perjalanan',
                          style: const TextStyle(fontSize: 13, color: AppTheme.orangeGlow),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppTheme.textWhiteMuted),
                    onPressed: () {
                      setState(() {
                        _isRouteActive = false;
                        _polylinePoints = [];
                        _selectedDestinationLatLng = null;
                      });
                    },
                  ),
                ],
              ),
              const Divider(color: AppTheme.orangeLembayung),
              Row(
                children: [
                  Expanded(
                    child: GlowingOrangeInteractive(
                      onPressed: () {
                        if (_selectedDestinationLatLng != null) {
                          _openGoogleMaps(_selectedDestinationLatLng!, _destinationName ?? 'Tujuan');
                        }
                      },
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.directions_car_rounded, color: AppTheme.textWhite, size: 20),
                          SizedBox(width: 8),
                          Text('Mulai Navigasi GPS', style: TextStyle(color: AppTheme.textWhite, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _isRouteActive = false;
                        _polylinePoints = [];
                        _selectedDestinationLatLng = null;
                      });
                    },
                    child: const Text('Tutup', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Carousel Kartu Lokasi di Bawah
  Widget _buildPlaceCarousel() {
    if (_filteredPlaces.isEmpty) return const SizedBox.shrink();

    return Positioned(
      bottom: 20,
      left: 0,
      right: 0,
      height: 130,
      child: PageView.builder(
        controller: _pageController,
        itemCount: _filteredPlaces.length,
        onPageChanged: (index) {
          final place = _filteredPlaces[index];
          _mapController.move(place.latLng, 15.0);
        },
        itemBuilder: (context, index) {
          final place = _filteredPlaces[index];
          return GestureDetector(
            onTap: () {
              _mapController.move(place.latLng, 16.0);
              _getRoute(place);
            },
            child: Card(
              color: AppTheme.cardLembayung,
              margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              elevation: 6,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: AppTheme.orangeLembayung.withValues(alpha: 0.3), width: 1),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: AppTheme.lembayungHitam,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.orangeGlow.withValues(alpha: 0.3)),
                      ),
                      child: Icon(
                        _getCategoryIcon(place.category),
                        color: AppTheme.orangeGlow,
                        size: 28,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            place.title,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.textWhite),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            place.category,
                            style: const TextStyle(
                              color: AppTheme.orangeGlow,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${place.distanceKm.toStringAsFixed(1)} km • ${place.description}',
                            style: const TextStyle(fontSize: 11, color: AppTheme.textWhiteMuted),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filters = ['Semua', 'Event Kurator', 'Toko Buku', 'Perpustakaan', 'Ruang Belajar'];

    return Scaffold(
      backgroundColor: AppTheme.lembayungHitam,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PerbaikiDiriLogo(size: 32),
            const SizedBox(width: 8),
            const Text('Peta Navigasi Indonesia', style: TextStyle(color: AppTheme.textWhite, fontWeight: FontWeight.bold)),
          ],
        ),
        backgroundColor: AppTheme.lembayungHitam,
        iconTheme: const IconThemeData(color: AppTheme.textWhite),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.orangeGlow))
          : Stack(
              children: [
                // 1. Peta Penuh Layar dengan pembatas wilayah Indonesia & minZoom 4.5
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _currentPosition,
                    initialZoom: 5.5,
                    minZoom: 4.5,
                    cameraConstraint: CameraConstraint.contain(
                      bounds: LatLngBounds(
                        const LatLng(-11.2, 94.5),
                        const LatLng(6.2, 141.2),
                      ),
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.perbaikidiri',
                    ),
                    if (_isRouteActive && _polylinePoints.isNotEmpty)
                      PolylineLayer(
                        polylines: [
                          Polyline(
                            points: _polylinePoints,
                            color: AppTheme.orangeGlow,
                            strokeWidth: 6.0,
                          ),
                        ],
                      ),
                    MarkerLayer(
                      markers: [
                        // Marker Posisi Saya
                        Marker(
                          point: _currentPosition,
                          width: 44,
                          height: 44,
                          child: const Icon(
                            Icons.my_location_rounded,
                            color: Colors.blueAccent,
                            size: 38,
                          ),
                        ),
                        // Marker Tujuan Aktif
                        if (_selectedDestinationLatLng != null)
                          Marker(
                            point: _selectedDestinationLatLng!,
                            width: 44,
                            height: 44,
                            child: const Icon(
                              Icons.location_pin,
                              color: AppTheme.orangeGlow,
                              size: 42,
                            ),
                          ),
                        // Marker Tempat Lainnya
                        ..._filteredPlaces.map((place) {
                          return Marker(
                            point: place.latLng,
                            width: 40,
                            height: 40,
                            child: GestureDetector(
                              onTap: () {
                                _mapController.move(place.latLng, 16.0);
                                _getRoute(place);
                                _showPlaceDetailModal(place);
                              },
                              child: const Icon(
                                Icons.location_pin,
                                color: AppTheme.orangeLembayung,
                                size: 38,
                              ),
                            ),
                          );
                        }),
                      ],
                    ),
                  ],
                ),

                // 2. Kolom Pencarian Tempat / URL Lokasi (Atas) dengan efek cahaya hidup
                Positioned(
                  top: 10,
                  left: 16,
                  right: 16,
                  child: Column(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.cardLembayung,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: AppTheme.orangeLembayung, width: 1),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.orangeGlow.withValues(alpha: 0.3),
                              blurRadius: 12,
                              spreadRadius: 2,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _searchController,
                          onChanged: (val) => _searchNominatim(val),
                          style: const TextStyle(color: AppTheme.textWhite, fontSize: 14),
                          decoration: InputDecoration(
                            hintText: 'Cari tempat, toko buku, atau wilayah di Indonesia...',
                            hintStyle: const TextStyle(color: AppTheme.textWhiteMuted, fontSize: 13),
                            prefixIcon: const Icon(Icons.search_rounded, color: AppTheme.orangeGlow),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear, color: AppTheme.textWhiteMuted, size: 18),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchResults = []);
                                    },
                                  )
                                : null,
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          ),
                        ),
                      ),
                      // Dropdown Hasil Pencarian Nominatim Indonesia
                      if (_searchResults.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(top: 6),
                          decoration: BoxDecoration(
                            color: AppTheme.cardLembayung,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppTheme.orangeLembayung),
                          ),
                          constraints: const BoxConstraints(maxHeight: 200),
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: _searchResults.length,
                            itemBuilder: (context, index) {
                              final place = _searchResults[index];
                              return ListTile(
                                dense: true,
                                leading: const Icon(Icons.place_rounded, color: AppTheme.orangeGlow, size: 20),
                                title: Text(
                                  place.title,
                                  style: const TextStyle(color: AppTheme.textWhite, fontSize: 12),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onTap: () {
                                  _searchController.text = place.title;
                                  setState(() {
                                    _searchResults = [];
                                  });
                                  _mapController.move(place.latLng, 16.0);
                                  _getRoute(place);
                                },
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),

                // 3. Pilihan Kategori / Filter Chips Wilayah Indonesia
                Positioned(
                  top: 74,
                  left: 16,
                  right: 16,
                  child: SizedBox(
                    height: 44,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: filters.length,
                      separatorBuilder: (context, index) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final filter = filters[index];
                        final isSelected = _selectedFilter == filter;
                        return ChoiceChip(
                          label: Text(filter),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              _onFilterChanged(filter);
                            }
                          },
                          selectedColor: AppTheme.orangeLembayung,
                          backgroundColor: AppTheme.cardLembayung,
                          labelStyle: TextStyle(
                            color: isSelected ? AppTheme.textWhite : AppTheme.textWhiteMuted,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            fontSize: 12,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isSelected ? AppTheme.orangeGlow : AppTheme.orangeLembayung.withValues(alpha: 0.5),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                _buildRoutePanel(),
                _buildPlaceCarousel(),
              ],
            ),
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: _filteredPlaces.isNotEmpty ? 130 : 0),
        child: FloatingActionButton(
          onPressed: () {
            _mapController.move(_currentPosition, 15.0);
          },
          backgroundColor: AppTheme.orangeLembayung,
          foregroundColor: AppTheme.textWhite,
          tooltip: 'Fokus Lokasi Saya',
          child: const Icon(Icons.my_location_rounded),
        ),
      ),
    );
  }
}
