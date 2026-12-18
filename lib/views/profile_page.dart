import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import '../widgets/app_theme.dart';
import '../models/curated_link.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> with SingleTickerProviderStateMixin {
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _storage = FirebaseStorage.instance;
  final _firestoreService = FirestoreService();
  final _picker = ImagePicker();
  final _notificationService = NotificationService();

  bool _isLoading = false;
  Map<String, dynamic>? _userData;
  String? _activeReminderStatus;

  late final AnimationController _animController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 1.0, curve: Curves.easeOutCubic),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: const Interval(0.0, 1.0, curve: Curves.easeOutCubic),
    ));
    _scaleAnimation = Tween<double>(begin: 0.92, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _loadUserData();
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _pickAndScheduleReminder() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {
      await _notificationService.scheduleReminderAtTime(
        picked,
        'Waktunya membaca dan membuat kurasi inspiratif hari ini!',
      );
      await _notificationService.scheduleIn15Minutes(
        'Pengingat 15 menit: Waktunya fokus membaca kurasi pilihan!',
      );

      final formattedTime = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      setState(() {
        _activeReminderStatus = 'Pengingat aktif pukul $formattedTime & 15 menit lagi';
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Pengingat aktif pukul $formattedTime & 15 menit lagi!'),
          backgroundColor: AppTheme.primaryOrange,
        ),
      );
    }
  }

  Future<void> _loadUserData() async {
    final user = _auth.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final localPath = prefs.getString('local_photo_path_${user.uid}');

      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (doc.exists) {
        _userData = doc.data();
        if ((_userData?['photoUrl'] == null || (_userData?['photoUrl'] as String).isEmpty) && localPath != null) {
          _userData?['photoUrl'] = localPath;
        }
      } else {
        final initialUrl = user.photoURL ?? localPath ?? '';
        await _firestore.collection('users').doc(user.uid).set({
          'displayName': user.displayName ?? 'Kurator Baru',
          'bio': 'Belum ada bio.',
          'photoUrl': initialUrl,
          'email': user.email,
        }, SetOptions(merge: true));
        _userData = {
          'displayName': user.displayName ?? 'Kurator Baru',
          'bio': 'Belum ada bio.',
          'photoUrl': initialUrl,
          'email': user.email,
        };
      }
    } catch (e) {
      debugPrint('Error load user: $e');
      final prefs = await SharedPreferences.getInstance();
      final localPath = prefs.getString('local_photo_path_${user.uid}');
      _userData = {
        'displayName': user.displayName ?? 'Kurator Baru',
        'bio': 'Belum ada bio.',
        'photoUrl': localPath ?? user.photoURL ?? '',
        'email': user.email,
      };
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _uploadProfilePhoto(ImageSource source) async {
    final user = _auth.currentUser;
    if (user == null) return;

    final XFile? image = await _picker.pickImage(
      source: source,
      imageQuality: 70,
      maxWidth: 600,
    );

    if (image == null) return;

    setState(() => _isLoading = true);
    try {
      // 1. Simpan salinan lokal di SharedPreferences sebagai cadangan offline permanen
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('local_photo_path_${user.uid}', image.path);

      // 2. Unggah ke Firebase Storage
      final ref = _storage.ref().child('profile_photos').child('${user.uid}.jpg');
      await ref.putFile(File(image.path));
      final downloadUrl = await ref.getDownloadURL();

      // 3. Simpan photoUrl ke Firestore menggunakan SetOptions(merge: true)
      await _firestore.collection('users').doc(user.uid).set({
        'photoUrl': downloadUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // 4. Perbarui auth user photoURL
      await user.updatePhotoURL(downloadUrl);

      if (!mounted) return;
      setState(() {
        _userData ??= {};
        _userData!['photoUrl'] = downloadUrl;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Foto profil berhasil disimpan secara permanen!'),
          backgroundColor: AppTheme.primaryOrange,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      // Fallback lokal jika penyimpanan online/Firebase Storage gagal
      final prefs = await SharedPreferences.getInstance();
      final localPath = prefs.getString('local_photo_path_${user.uid}');
      if (localPath != null && mounted) {
        setState(() {
          _userData ??= {};
          _userData!['photoUrl'] = localPath;
        });
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Foto disimpan secara offline lokal: $e'),
          backgroundColor: AppTheme.primaryOrange,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showImagePickerModal() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardDark,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Ganti Foto Profil',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppTheme.accentWarm),
              title: const Text('Pilih dari Galeri', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _uploadProfilePhoto(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppTheme.accentWarm),
              title: const Text('Ambil dari Kamera', style: TextStyle(color: Colors.white)),
              onTap: () {
                Navigator.pop(context);
                _uploadProfilePhoto(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _editProfile() {
    final nameController = TextEditingController(text: _userData?['displayName']);
    final bioController = TextEditingController(text: _userData?['bio']);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: const Text('Edit Profil Kurator', style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Nama Tampilan'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: bioController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(labelText: 'Bio Singkat'),
              maxLines: 2,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: Colors.white70)),
          ),
          TextButton(
            onPressed: () async {
              final user = _auth.currentUser;
              if (user != null) {
                await _firestore.collection('users').doc(user.uid).set({
                  'displayName': nameController.text,
                  'bio': bioController.text,
                  'updatedAt': FieldValue.serverTimestamp(),
                }, SetOptions(merge: true));
                await user.updateDisplayName(nameController.text);
                await _loadUserData();
              }
              if (!context.mounted) return;
              Navigator.pop(context);
            },
            child: const Text('Simpan', style: TextStyle(color: AppTheme.accentWarm)),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteCloudLink(CuratedLink link) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardDark,
        title: const Text('Hapus Kurasi?', style: TextStyle(color: Colors.white)),
        content: Text(
          'Apakah Anda yakin ingin menghapus "${link.title}"?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal', style: TextStyle(color: Colors.white70)),
          ),
          TextButton(
            onPressed: () async {
              if (link.firestoreId != null) {
                await _firestoreService.deletePublicLink(link.firestoreId!);
              }
              if (!context.mounted) return;
              Navigator.pop(context);
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileAvatar(String photoUrl) {
    if (photoUrl.isEmpty) {
      return const CircleAvatar(
        radius: 38,
        backgroundColor: AppTheme.softDarkOrange,
        child: Icon(Icons.person, size: 38, color: AppTheme.primaryOrange),
      );
    }
    if (photoUrl.startsWith('http')) {
      return CircleAvatar(
        radius: 38,
        backgroundColor: AppTheme.softDarkOrange,
        backgroundImage: NetworkImage(photoUrl),
      );
    } else {
      return CircleAvatar(
        radius: 38,
        backgroundColor: AppTheme.softDarkOrange,
        backgroundImage: FileImage(File(photoUrl)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = _auth.currentUser;
    if (user == null) {
      return Scaffold(
        backgroundColor: AppTheme.lembayungDark,
        appBar: AppBar(
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const PerbaikiDiriLogo(size: 32),
              const SizedBox(width: 8),
              const Text('Profil Kurator'),
            ],
          ),
          backgroundColor: AppTheme.primaryOrange,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const PerbaikiDiriLogo(size: 80),
                const SizedBox(height: 16),
                const Text(
                  'Silakan login terlebih dahulu untuk melihat profil.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => context.push('/login'),
                  child: const Text('Login Kurator'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final photoUrl = _userData?['photoUrl'] ?? user.photoURL ?? '';

    return Scaffold(
      backgroundColor: AppTheme.lembayungDark,
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const PerbaikiDiriLogo(size: 32),
            const SizedBox(width: 8),
            const Text('Profil Kurator'),
          ],
        ),
        backgroundColor: AppTheme.primaryOrange,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: 'Logout',
            onPressed: () async {
              final router = GoRouter.of(context);
              await _auth.signOut();
              if (!context.mounted) return;
              router.go('/home');
            },
          ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryOrange))
            : FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. KARTU PROFIL KURATOR UTAMA (Dark Sunset Orange Gradient)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFD84315), Color(0xFF4E1D11)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.4),
                                blurRadius: 14,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              // Foto wajah bulat di kiri dengan tombol kamera & pendar ring oranye lembayung
                              GestureDetector(
                                onTap: _showImagePickerModal,
                                child: ScaleTransition(
                                  scale: _scaleAnimation,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppTheme.primaryOrange.withValues(alpha: 0.35),
                                          blurRadius: 10,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                    child: Stack(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(3),
                                          decoration: const BoxDecoration(
                                            color: Colors.white,
                                            shape: BoxShape.circle,
                                          ),
                                          child: _buildProfileAvatar(photoUrl),
                                        ),
                                        Positioned(
                                          bottom: 0,
                                          right: 0,
                                          child: Container(
                                            padding: const EdgeInsets.all(4),
                                            decoration: const BoxDecoration(
                                              color: AppTheme.primaryOrange,
                                              shape: BoxShape.circle,
                                            ),
                                            child: const Icon(Icons.camera_alt, size: 14, color: Colors.white),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          const SizedBox(width: 16),
                          // Nama, Bio, Email
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _userData?['displayName'] ?? user.displayName ?? 'Kurator',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  user.email ?? 'email@domain.com',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.white70,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  _userData?['bio'] ?? 'Belum ada bio.',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xE6FFFFFF),
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          // Tombol Edit Profil
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.white),
                            onPressed: _editProfile,
                            tooltip: 'Edit Profil',
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // 2. KARTU MENU PENGINGAT BACA & KURASI (Notifikasi 15 Menit & Jadwal Kustom)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.white12, width: 1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: const [
                              Icon(Icons.timer_rounded, color: AppTheme.accentWarm, size: 22),
                              SizedBox(width: 8),
                              Text(
                                'Pengingat Baca & Kurasi (15 Menit)',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _activeReminderStatus ?? 'Atur jam jadwal atau mulai hitung mundur 15 menit untuk pengingat baca otomatis.',
                            style: const TextStyle(fontSize: 12, color: Colors.white70),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppTheme.primaryOrange,
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                  onPressed: () async {
                                    await _notificationService.scheduleIn15Minutes(
                                      'Pengingat 15 menit: Waktunya membaca & kurasi artikel pilihan!',
                                    );
                                    setState(() {
                                      _activeReminderStatus = 'Pengingat aktif: 15 menit lagi';
                                    });
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Pengingat 15 menit berhasil dijadwalkan!'),
                                        backgroundColor: AppTheme.primaryOrange,
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.timer_outlined, size: 18),
                                  label: const Text('Mulai 15 Menit'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(color: AppTheme.accentWarm),
                                    padding: const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                  onPressed: _pickAndScheduleReminder,
                                  icon: const Icon(Icons.alarm_add_rounded, size: 18, color: AppTheme.accentWarm),
                                  label: const Text('Setel & Mulai Jadwal', style: TextStyle(color: AppTheme.accentWarm)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFD84315),
                                padding: const EdgeInsets.symmetric(vertical: 10),
                              ),
                              onPressed: () async {
                                await _notificationService.showNotification(
                                  id: 777,
                                  title: 'PerbaikiDiri • Pengingat',
                                  body: 'Waktunya membaca referensi & evaluasi diri hari ini.',
                                );
                                if (!context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Notifikasi uji berhasil dikirim!'),
                                    backgroundColor: AppTheme.primaryOrange,
                                  ),
                                );
                              },
                              icon: const Icon(Icons.notifications_active_rounded, size: 18),
                              label: const Text('Tes Notifikasi Sekarang'),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // 3. BAGIAN "KURASI SAYA" (CRUD Penuh Langsung di Profil)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '📂 Kurasi Saya',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryOrange,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          ),
                          onPressed: () => context.push('/add'),
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Tambah (+)', style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    StreamBuilder<List<CuratedLink>>(
                      stream: _firestoreService.getPublicLinksStream(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: CircularProgressIndicator(color: AppTheme.primaryOrange),
                            ),
                          );
                        }

                        final allLinks = snapshot.data ?? [];
                        if (allLinks.isEmpty) {
                          return Container(
                            padding: const EdgeInsets.all(30),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppTheme.cardDark,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Text(
                              'Belum ada kurasi yang dibuat.',
                              style: TextStyle(color: Colors.white70),
                            ),
                          );
                        }

                        return ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: allLinks.length,
                          itemBuilder: (context, index) {
                            final link = allLinks[index];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                color: AppTheme.cardDark,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: Colors.white12, width: 0.5),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                leading: ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: link.thumbnail.isNotEmpty
                                      ? Image.network(
                                          link.thumbnail,
                                          width: 48,
                                          height: 48,
                                          fit: BoxFit.cover,
                                          errorBuilder: (ctx, err, stack) => const Icon(Icons.link, color: AppTheme.accentWarm),
                                        )
                                      : const Icon(Icons.link, color: AppTheme.accentWarm, size: 30),
                                ),
                                title: Text(
                                  link.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13),
                                ),
                                subtitle: Text(
                                  '${link.category} • ${link.tanggal}',
                                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (link.latitude != null && link.longitude != null)
                                      IconButton(
                                        icon: const Icon(Icons.location_on_outlined, color: AppTheme.accentWarm, size: 20),
                                        onPressed: () => context.push('/map', extra: {
                                          'latLng': LatLng(link.latitude!, link.longitude!),
                                          'title': link.title,
                                        }),
                                        tooltip: 'Navigasi Peta',
                                      ),
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, color: AppTheme.accentWarm, size: 20),
                                      onPressed: () => context.push('/add', extra: link),
                                      tooltip: 'Edit',
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                      onPressed: () => _confirmDeleteCloudLink(link),
                                      tooltip: 'Hapus',
                                    ),
                                  ],
                                ),
                                onTap: () => context.push('/detail', extra: link),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
      ),
    );
  }
}
