// ignore_for_file: avoid_print
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:latlong2/latlong.dart';
import '../widgets/app_theme.dart';
import '../models/curated_link.dart';
import '../services/firestore_service.dart';
import '../db/local_database_helper.dart';
import '../services/auth_service.dart';
import '../viewmodels/app_state_viewmodel.dart';
import '../bloc/link_bloc.dart';
import '../bloc/link_event.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  int _currentTabIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  late final AnimationController _searchHintAnimController;
  int _hintIndex = 0;
  final List<String> _hintTexts = [
    'Telusuri saluran & referensi...',
    'Cari tools produktif & artikel...',
    'Temukan event & materi belajar...',
  ];
  Timer? _hintTimer;

  @override
  void initState() {
    super.initState();
    _checkAndSeedInitialLinks();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _searchHintAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();

    _hintTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (mounted) {
        setState(() {
          _hintIndex = (_hintIndex + 1) % _hintTexts.length;
        });
      }
    });
  }

  Future<void> _checkAndSeedInitialLinks() async {
    try {
      print('SEED START: Checking/Seeding initial curated links in HomePage...');
      await _firestoreService.seedInitialCuratedLinks();
      print('SEED OK: Initial curated links check/seed completed.');
    } catch (e) {
      print('SEED ERROR: $e');
    }
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _searchHintAnimController.dispose();
    _hintTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _shareBroadcastFormat(CuratedLink link) async {
    final broadcastText = '''
📢 *${link.title}*
🏷️ Kategori: #${link.category}
📅 Tanggal: ${link.tanggal}

${link.summary}

🔗 Akses link: ${link.url}
_Dibagikan dari PerbaikiDiri_
''';

    // ignore: deprecated_member_use
    await Share.share(broadcastText);
  }

  void _confirmDelete(CuratedLink link) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: const Text('Hapus Kurasi?', style: TextStyle(color: Colors.white)),
        content: Text(
          'Apakah Anda yakin ingin menghapus "${link.title}" dari publik?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: Colors.white70)),
          ),
          TextButton(
            onPressed: () {
              if (link.firestoreId != null) {
                context.read<LinkBloc>().add(DeleteLinkEvent(firestoreId: link.firestoreId));
              }
              Navigator.pop(context);
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppStateViewModel>(context);

    return Scaffold(
      backgroundColor: AppTheme.lembayungDark,
      extendBody: true,
      appBar: AppBar(
        backgroundColor: AppTheme.primaryOrange,
        elevation: 0,
        title: Row(
          children: [
            const PerbaikiDiriLogo(size: 38),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _pulseAnimation.value,
                      child: child,
                    );
                  },
                  child: const Text(
                    'PerbaikiDiri',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                StreamBuilder<User?>(
                  stream: _authService.authStateChanges,
                  builder: (context, authSnapshot) {
                    final user = authSnapshot.data ?? _authService.currentUser;
                    return AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) {
                        return Opacity(
                          opacity: 0.7 + (_pulseAnimation.value * 0.3),
                          child: Text(
                            user != null ? 'Mode Kurator Aktif' : 'Kurasi & Referensi',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ],
        ),
        actions: [
          StreamBuilder<User?>(
            stream: _authService.authStateChanges,
            builder: (context, authSnapshot) {
              final user = authSnapshot.data ?? _authService.currentUser;
              if (user == null) {
                return IconButton(
                  icon: const Icon(Icons.login, color: Colors.white),
                  tooltip: 'Login Kurator',
                  onPressed: () => context.push('/login'),
                );
              }

              return StreamBuilder<DocumentSnapshot>(
                stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
                builder: (context, snapshot) {
                  String? photoUrl = user.photoURL;
                  if (snapshot.hasData && snapshot.data!.exists) {
                    final data = snapshot.data!.data() as Map<String, dynamic>?;
                    photoUrl = data?['photoUrl'] as String? ?? data?['photoURL'] as String? ?? photoUrl;
                  }

                  return FutureBuilder<SharedPreferences>(
                    future: SharedPreferences.getInstance(),
                    builder: (context, prefSnapshot) {
                      String? effectivePhoto = photoUrl;
                      if ((effectivePhoto == null || effectivePhoto.isEmpty) && prefSnapshot.hasData) {
                        effectivePhoto = prefSnapshot.data!.getString('local_photo_path_${user.uid}');
                      }

                      final bool hasPhoto = effectivePhoto != null && effectivePhoto.isNotEmpty;

                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: CircleAvatar(
                              radius: 16,
                              backgroundColor: Colors.white,
                              backgroundImage: hasPhoto
                                  ? (effectivePhoto.startsWith('http')
                                      ? NetworkImage(effectivePhoto) as ImageProvider
                                      : FileImage(File(effectivePhoto)))
                                  : null,
                              child: !hasPhoto
                                  ? const Icon(Icons.person, size: 18, color: AppTheme.primaryOrange)
                                  : null,
                            ),
                            tooltip: 'Profil Kurator',
                            onPressed: () async {
                              await context.push('/profile');
                              if (mounted) setState(() {});
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.logout, color: Colors.white, size: 20),
                            tooltip: 'Logout',
                            onPressed: () async {
                              await _authService.signOut();
                              setState(() {});
                            },
                          ),
                        ],
                      );
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: _buildCurrentTab(appState),
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        height: 68,
        decoration: BoxDecoration(
          color: AppTheme.cardDark,
          borderRadius: BorderRadius.circular(34),
          border: Border.all(color: Colors.white12, width: 0.5),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.5),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            IconButton(
              icon: Icon(
                Icons.hub_rounded,
                color: _currentTabIndex == 0 ? AppTheme.primaryOrange : Colors.white60,
                size: 26,
              ),
              onPressed: () => setState(() => _currentTabIndex = 0),
            ),
            IconButton(
              icon: const Icon(
                Icons.map_rounded,
                color: Colors.white60,
                size: 26,
              ),
              onPressed: () => context.push('/map'),
            ),
            // Tombol tengah lingkaran besar primaryOrange menonjol untuk Tambah Kurasi (+)
            Transform.translate(
              offset: const Offset(0, -12),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppTheme.primaryOrange.withValues(alpha: 0.6),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.add, color: Colors.white, size: 30),
                  onPressed: () => context.push('/add'),
                ),
              ),
            ),
            IconButton(
              icon: Icon(
                Icons.bookmark_rounded,
                color: _currentTabIndex == 1 ? AppTheme.primaryOrange : Colors.white60,
                size: 26,
              ),
              onPressed: () => setState(() => _currentTabIndex = 1),
            ),
            IconButton(
              icon: const Icon(
                Icons.person_rounded,
                color: Colors.white60,
                size: 26,
              ),
              onPressed: () => context.push('/profile'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentTab(AppStateViewModel appState) {
    switch (_currentTabIndex) {
      case 0:
        return _buildSaluranTab(appState);
      case 1:
        return _buildTersimpanTab();
      default:
        return _buildSaluranTab(appState);
    }
  }

  Widget _buildSaluranTab(AppStateViewModel appState) {
    final user = _authService.currentUser;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. BANNER MOTIVASI HARI INI (Teks Colors.white + Ikon/Emot 3D berwarna dengan bingkai gradasi & shadow 3D)
          const MotivationMarquee(),

          const SizedBox(height: 22),

          // 2. 4 KONTAINER KATEGORI (Tools, Artikel, Belajar, Event) + Semua dengan gradasi 3D berbeda
          const Text(
            '🏷️ Kategori Pilihan',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 90,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _build3DCategoryContainer(appState, 'Semua', Icons.grid_view_rounded),
                const SizedBox(width: 12),
                _build3DCategoryContainer(appState, 'Tools', Icons.build_rounded),
                const SizedBox(width: 12),
                _build3DCategoryContainer(appState, 'Artikel', Icons.article_rounded),
                const SizedBox(width: 12),
                _build3DCategoryContainer(appState, 'Belajar', Icons.school_rounded),
                const SizedBox(width: 12),
                _build3DCategoryContainer(appState, 'Event', Icons.event_rounded),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // 3. KOLOM PENCARIAN DENGAN ANIMASI BERGERAK/HIDUP PADA TEKS HINT SAAT KOSONG
          Container(
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white12, width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (val) {
                setState(() {});
                appState.setSearchQuery(val);
              },
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: _searchController.text.isEmpty ? _hintTexts[_hintIndex] : 'Telusuri saluran & referensi...',
                hintStyle: const TextStyle(fontSize: 13, color: Colors.white54),
                prefixIcon: const Icon(Icons.search, color: AppTheme.primaryOrange, size: 22),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18, color: Colors.white70),
                        onPressed: () {
                          _searchController.clear();
                          appState.setSearchQuery('');
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              ),
            ),
          ),

          const SizedBox(height: 22),

          // 4. DAFTAR SALURAN & REFERENSI
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.cardDark,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white12, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      '📚 Saluran & Referensi',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.softDarkOrange,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        appState.selectedCategory,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.accentWarm,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                StreamBuilder<List<CuratedLink>>(
                  stream: _firestoreService.getPublicLinksStream(),
                  builder: (context, snapshot) {
                    final firestoreLinks = snapshot.data ?? [];
                    if (firestoreLinks.isNotEmpty) {
                      return _buildLinkListView(firestoreLinks, appState, user != null);
                    }

                    return FutureBuilder<List<CuratedLink>>(
                      future: LocalDatabaseHelper.instance.getLinks(),
                      builder: (context, localSnapshot) {
                        final localLinks = localSnapshot.data ?? [];
                        if (localSnapshot.connectionState == ConnectionState.waiting && localLinks.isEmpty) {
                          return Container(
                            padding: const EdgeInsets.all(40),
                            alignment: Alignment.center,
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppTheme.cardLembayung,
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryOrange.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppTheme.primaryOrange.withValues(alpha: 0.4), width: 1),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: const [
                                  Icon(Icons.offline_bolt_rounded, size: 14, color: AppTheme.accentWarm),
                                  SizedBox(width: 6),
                                  Text(
                                    'Mode Offline • Brankas Lokal',
                                    style: TextStyle(fontSize: 11, color: AppTheme.accentWarm, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ),
                            _buildLinkListView(localLinks, appState, user != null),
                          ],
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLinkListView(List<CuratedLink> allLinks, AppStateViewModel appState, bool isLoggedIn) {
    final filteredLinks = allLinks.where((link) {
      final matchCategory = appState.selectedCategory == 'Semua' ||
          link.category.toLowerCase() ==
              appState.selectedCategory.toLowerCase();
      final matchQuery = appState.searchQuery.isEmpty ||
          link.title
              .toLowerCase()
              .contains(appState.searchQuery.toLowerCase()) ||
          link.summary
              .toLowerCase()
              .contains(appState.searchQuery.toLowerCase());
      return matchCategory && matchQuery;
    }).toList();

    if (filteredLinks.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(35),
        alignment: Alignment.center,
        child: Column(
          children: const [
            Icon(Icons.inbox_outlined, size: 52, color: Colors.white38),
            SizedBox(height: 10),
            Text(
              'Belum ada tautan kurasi di kategori ini.',
              style: TextStyle(color: Colors.white70, fontSize: 13),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: filteredLinks.length,
      itemBuilder: (context, index) {
        return _buildCompactLinkCard(filteredLinks[index], isLoggedIn);
      },
    );
  }

  // 3D Category Container dengan Warna Orange Lembayung Seragam
  Widget _build3DCategoryContainer(AppStateViewModel appState, String categoryName, IconData iconData) {
    final isSelected = appState.selectedCategory == categoryName;
    return InkWell(
      onTap: () => appState.setCategory(categoryName),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 85,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isSelected
                ? [AppTheme.primaryOrange, const Color(0xFFBF360C)]
                : [const Color(0xFF211714), const Color(0xFF1B120F)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFFFF8A50) : const Color(0xFFD84315).withValues(alpha: 0.3),
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryOrange.withValues(alpha: isSelected ? 0.4 : 0.15),
              blurRadius: isSelected ? 10 : 4,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.primaryOrange.withValues(alpha: isSelected ? 0.4 : 0.2),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(
                iconData,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              categoryName,
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  String _getLinkImageUrl(CuratedLink link) {
    if (link.thumbnail.isNotEmpty && link.thumbnail.startsWith('http')) {
      return link.thumbnail;
    }
    return 'https://image.thum.io/get/width/800/crop/500/noanimate/${link.url}';
  }

  Widget _buildCompactLinkCard(CuratedLink link, bool isCurator) {
    final imageUrl = _getLinkImageUrl(link);
    final domain = Uri.tryParse(link.url)?.host ?? '';
    final faviconUrl = 'https://www.google.com/s2/favicons?sz=256&domain=$domain';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.softDarkOrange,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12, width: 0.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push('/detail', extra: link),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Foto website tujuan (link.thumbnail / favicon fallback) dengan Image.network (BoxFit.cover, borderRadius: 12)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  imageUrl,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
                    if (wasSynchronouslyLoaded || frame != null) return child;
                    return Container(
                      width: 56,
                      height: 56,
                      color: AppTheme.cardLembayung,
                    );
                  },
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) {
                      return AnimatedOpacity(
                        opacity: 1.0,
                        duration: const Duration(milliseconds: 350),
                        child: child,
                      );
                    }
                    return Container(
                      width: 56,
                      height: 56,
                      color: AppTheme.cardLembayung,
                    );
                  },
                  errorBuilder: (ctx, err, stack) => Image.network(
                    faviconUrl,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => _buildCategoryIconBox(link.category),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          link.category.toUpperCase(),
                          style: const TextStyle(
                            color: AppTheme.accentWarm,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          link.tanggal,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Colors.white54,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      link.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      link.summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Colors.white70,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (isCurator) ...[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        InkWell(
                          onTap: () => context.push('/add', extra: link),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.edit_outlined, color: AppTheme.accentWarm, size: 18),
                          ),
                        ),
                        InkWell(
                          onTap: () => _confirmDelete(link),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                  ],
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: () => _shareBroadcastFormat(link),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.share, color: Colors.white70, size: 18),
                        ),
                      ),
                      InkWell(
                        onTap: () async {
                          await LocalDatabaseHelper.instance.insertLink(link);
                          if (mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Disimpan ke Brankas Offline!'),
                                backgroundColor: AppTheme.primaryOrange,
                                duration: Duration(seconds: 1),
                              ),
                            );
                          }
                        },
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.bookmark_add_outlined, color: AppTheme.accentWarm, size: 18),
                        ),
                      ),
                      // Tombol lokasi yang langsung membuka MapExplorePage ke koordinat tersebut
                      if (link.latitude != null && link.longitude != null)
                        InkWell(
                          onTap: () => context.push('/map', extra: {
                            'latLng': LatLng(link.latitude!, link.longitude!),
                            'title': link.title,
                          }),
                          child: const Padding(
                            padding: EdgeInsets.all(4),
                            child: Icon(Icons.location_on_rounded, color: AppTheme.accentWarm, size: 18),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryIconBox(String category) {
    IconData iconData = Icons.link;
    List<Color> boxGradient = [const Color(0xFFD84315), const Color(0xFF4E1D11)];
    final catLower = category.toLowerCase();
    if (catLower.contains('tool')) {
      iconData = Icons.build_rounded;
      boxGradient = [const Color(0xFF0288D1), const Color(0xFF01579B)];
    } else if (catLower.contains('artikel')) {
      iconData = Icons.article_rounded;
      boxGradient = [const Color(0xFF00897B), const Color(0xFF004D40)];
    } else if (catLower.contains('belajar')) {
      iconData = Icons.school_rounded;
      boxGradient = [const Color(0xFF7B1FA2), const Color(0xFF4A148C)];
    } else if (catLower.contains('event')) {
      iconData = Icons.event_rounded;
      boxGradient = [const Color(0xFFC2185B), const Color(0xFF880E4F)];
    }

    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: boxGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24, width: 1),
        boxShadow: [
          BoxShadow(
            color: boxGradient.first.withValues(alpha: 0.4),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(
        iconData,
        color: Colors.white,
        size: 24,
      ),
    );
  }

  // Tab 2: Tersimpan (SQLite)
  Widget _buildTersimpanTab() {
    return FutureBuilder<List<CuratedLink>>(
      future: LocalDatabaseHelper.instance.getLinks(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: SizedBox(
              width: 30,
              height: 30,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppTheme.cardLembayung,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          );
        }
        final savedLinks = snapshot.data ?? [];
        if (savedLinks.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.bookmark_outline, size: 64, color: Colors.white38),
                SizedBox(height: 12),
                Text('Belum ada tautan tersimpan di SQLite lokal.', style: TextStyle(color: Colors.white70)),
              ],
            ),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
          itemCount: savedLinks.length,
          itemBuilder: (context, index) {
            final link = savedLinks[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              color: AppTheme.cardDark,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: Colors.white12, width: 0.5),
              ),
              child: ListTile(
                title: Text(link.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                subtitle: Text(link.url, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70)),
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  onPressed: () async {
                    if (link.id != null) {
                      await LocalDatabaseHelper.instance.deleteLink(link.id!);
                      setState(() {});
                    }
                  },
                ),
                onTap: () => context.push('/detail', extra: link),
              ),
            );
          },
        );
      },
    );
  }
}

// Banner Motivasi Hari Ini dengan Teks Colors.white & Ikon/Emot Vektor Elegan Bergerak + Typewriter Effect
class MotivationMarquee extends StatefulWidget {
  const MotivationMarquee({super.key});

  @override
  State<MotivationMarquee> createState() => _MotivationMarqueeState();
}

class _MotivationMarqueeState extends State<MotivationMarquee> with SingleTickerProviderStateMixin {
  final List<String> _quotes = [
    "Satu langkah kecil hari ini adalah awal dari perubahan besar.",
    "Jangan bandingkan prosesmu dengan hasil orang lain.",
    "Konsistensi adalah kunci utama dalam pengembangan diri.",
    "Kegagalan adalah guru terbaik untuk meraih kesuksesan.",
    "Terus belajar, terus tumbuh, perbaiki diri setiap hari.",
  ];
  int _quoteIndex = 0;
  late Timer _timer;
  
  // Typewriter logic
  String _currentDisplayedText = "";
  int _charIndex = 0;
  Timer? _typewriterTimer;

  // Icon animation logic
  late final AnimationController _iconAnimController;

  @override
  void initState() {
    super.initState();
    
    _iconAnimController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _startTypewriter();

    _timer = Timer.periodic(const Duration(seconds: 8), (timer) {
      if (mounted) {
        setState(() {
          _quoteIndex = (_quoteIndex + 1) % _quotes.length;
          _startTypewriter();
        });
      }
    });
  }

  void _startTypewriter() {
    _typewriterTimer?.cancel();
    _currentDisplayedText = "";
    _charIndex = 0;
    
    final fullText = _quotes[_quoteIndex];
    
    _typewriterTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (mounted) {
        if (_charIndex < fullText.length) {
          setState(() {
            _currentDisplayedText += fullText[_charIndex];
            _charIndex++;
          });
        } else {
          _typewriterTimer?.cancel();
        }
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _typewriterTimer?.cancel();
    _iconAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      constraints: const BoxConstraints(minHeight: 140),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFD84315), Color(0xFF4E1D11)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2), width: 1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF6E40).withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AnimatedBuilder(
                animation: _iconAnimController,
                builder: (context, child) {
                  return Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFF6E40), Color(0xFFD84315)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 1),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF6E40).withValues(alpha: 0.3 * _iconAnimController.value),
                          blurRadius: 10 * _iconAnimController.value,
                          spreadRadius: 2 * _iconAnimController.value,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 24),
                  );
                },
              ),
              const SizedBox(width: 16),
              const Text(
                'Motivasi Hari Ini',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  _currentDisplayedText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    height: 1.5,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (_charIndex < _quotes[_quoteIndex].length || DateTime.now().millisecond % 1000 > 500)
                Container(
                  width: 2.5,
                  height: 20,
                  margin: const EdgeInsets.only(left: 4, top: 2),
                  color: Colors.white.withValues(alpha: 0.8),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
