import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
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

class _HomePageState extends State<HomePage> {
  int _currentTabIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  final FirestoreService _firestoreService = FirestoreService();
  final AuthService _authService = AuthService();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _copyBroadcastFormat(CuratedLink link) async {
    final broadcastText = '''
📢 *${link.title}*
🏷️ Kategori: #${link.category}
📅 Tanggal: ${link.tanggal}

${link.summary}

🔗 Akses link: ${link.url}
_Dikurasi oleh PerbaikiDiri_
''';

    await Clipboard.setData(ClipboardData(text: broadcastText));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text('Format broadcast siap kirim disalin ke Clipboard!'),
              ),
            ],
          ),
          backgroundColor: AppTheme.primaryOrange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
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
    final user = _authService.currentUser;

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
                const Text(
                  'PerbaikiDiri',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  user != null ? 'Mode Kurator Aktif' : 'Kurasi & Referensi',
                  style: const TextStyle(
                    fontSize: 11,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: Colors.white,
              backgroundImage: user?.photoURL != null ? NetworkImage(user!.photoURL!) : null,
              child: user?.photoURL == null
                  ? const Icon(Icons.person, size: 18, color: AppTheme.primaryOrange)
                  : null,
            ),
            onPressed: () => context.push('/profile'),
          ),
          IconButton(
            icon: Icon(
              user != null ? Icons.logout : Icons.login,
              color: Colors.white,
            ),
            tooltip: user != null ? 'Logout' : 'Login Kurator',
            onPressed: () async {
              if (user != null) {
                await _authService.signOut();
                setState(() {});
              } else {
                context.push('/login');
              }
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
          // 1. BANNER MOTIVASI LEBIH BESAR (Dark Sunset Orange #D84315 ke #4E1D11 dengan kilau lembut)
          const MotivationMarquee(),

          const SizedBox(height: 22),

          // 2. 4 KONTAINER KATEGORI BERGAYA 3D (Tools, Artikel, Belajar, Event + Semua)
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
            height: 85,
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

          // 3. KOLOM PENCARIAN DI BAWAH KATEGORI (Tepat di atas daftar saluran & referensi)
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
              onChanged: (val) => appState.setSearchQuery(val),
              style: const TextStyle(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Telusuri saluran & referensi...',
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
                // StreamBuilder untuk Daftar Kurasi
                StreamBuilder<List<CuratedLink>>(
                  stream: _firestoreService.getPublicLinksStream(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(30),
                        child: Center(child: CircularProgressIndicator(color: AppTheme.primaryOrange)),
                      );
                    }

                    final allLinks = snapshot.data ?? [];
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
                        return _buildCompactLinkCard(filteredLinks[index], user != null);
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

  // 3D Category Container dengan Gradasi Berlapis & Glossy Highlight
  Widget _build3DCategoryContainer(AppStateViewModel appState, String categoryName, IconData iconData) {
    final isSelected = appState.selectedCategory == categoryName;
    return InkWell(
      onTap: () => appState.setCategory(categoryName),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 85,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [AppTheme.primaryOrange, Color(0xFFBF360C)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : LinearGradient(
                  colors: [AppTheme.cardDark, AppTheme.softDarkOrange],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFFFFAB91) : Colors.white24,
            width: isSelected ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected ? AppTheme.primaryOrange.withValues(alpha: 0.5) : Colors.black.withValues(alpha: 0.3),
              blurRadius: isSelected ? 10 : 6,
              offset: const Offset(0, 5),
            ),
            BoxShadow(
              color: Colors.white.withValues(alpha: isSelected ? 0.25 : 0.08),
              blurRadius: 2,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white.withValues(alpha: 0.2) : AppTheme.primaryOrange.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(
                iconData,
                color: Colors.white,
                size: 24,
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

  Widget _buildCompactLinkCard(CuratedLink link, bool isCurator) {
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
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: link.thumbnail.isNotEmpty
                    ? Image.network(
                        link.thumbnail,
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, err, stack) => _buildCategoryIconBox(link.category),
                      )
                    : _buildCategoryIconBox(link.category),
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
                        onTap: () => _copyBroadcastFormat(link),
                        child: const Padding(
                          padding: EdgeInsets.all(4),
                          child: Icon(Icons.share_outlined, color: Colors.white70, size: 18),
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
    final catLower = category.toLowerCase();
    if (catLower.contains('tool')) {
      iconData = Icons.build_rounded;
    } else if (catLower.contains('artikel')) {
      iconData = Icons.article_rounded;
    } else if (catLower.contains('belajar')) {
      iconData = Icons.school_rounded;
    } else if (catLower.contains('event')) {
      iconData = Icons.event_rounded;
    }

    return Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: AppTheme.primaryOrange.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.primaryOrange.withValues(alpha: 0.5)),
      ),
      child: Icon(
        iconData,
        color: AppTheme.accentWarm,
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
          return const Center(child: CircularProgressIndicator(color: AppTheme.primaryOrange));
        }
        final savedLinks = snapshot.data ?? [];
        if (savedLinks.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.bookmark_outline, size: 64, color: Colors.white38),
                const SizedBox(height: 12),
                const Text('Belum ada tautan tersimpan di SQLite lokal.', style: TextStyle(color: Colors.white70)),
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

// Banner Motivasi Diperbesar dengan Gradasi Dark Sunset Orange & Kilau Lembut
class MotivationMarquee extends StatefulWidget {
  const MotivationMarquee({super.key});

  @override
  State<MotivationMarquee> createState() => _MotivationMarqueeState();
}

class _MotivationMarqueeState extends State<MotivationMarquee> {
  final List<String> _quotes = [
    "Satu langkah kecil hari ini adalah awal dari perubahan besar.",
    "Jangan bandingkan prosesmu dengan hasil orang lain.",
    "Konsistensi adalah kunci utama dalam pengembangan diri.",
    "Kegagalan adalah guru terbaik untuk meraih kesuksesan.",
    "Terus belajar, terus tumbuh, perbaiki diri setiap hari.",
  ];
  int _quoteIndex = 0;
  late Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 6), (timer) {
      if (mounted) {
        setState(() {
          _quoteIndex = (_quoteIndex + 1) % _quotes.length;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFD84315), Color(0xFF4E1D11)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFFF8A50), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryOrange.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.auto_awesome, color: Color(0xFFFF8A50), size: 18),
              SizedBox(width: 8),
              Text(
                '✨ Motivasi Hari Ini',
                style: TextStyle(
                  color: Color(0xFFFF8A50),
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 600),
              child: Text(
                _quotes[_quoteIndex],
                key: ValueKey<int>(_quoteIndex),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
