// ignore_for_file: avoid_print
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/curated_link.dart';
import '../db/local_database_helper.dart';

class FirestoreService {
  final CollectionReference _curatedLinksCollection =
      FirebaseFirestore.instance.collection('curated_links');

  // 1. Real-time Stream dari curated_links diurutkan terbaru
  Stream<List<CuratedLink>> getPublicLinksStream() {
    return _curatedLinksCollection
        .orderBy('tanggal', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => CuratedLink.fromFirestore(doc))
          .toList();
    });
  }

  // 2. Publish Link baru ke Firestore
  Future<String> publishLink(CuratedLink link) async {
    final docRef = await _curatedLinksCollection.add(link.toFirestore());
    return docRef.id;
  }

  // 3. Update Public Link di Firestore
  Future<void> updatePublicLink(String firestoreId, CuratedLink link) async {
    await _curatedLinksCollection.doc(firestoreId).update(link.toFirestore());
  }

  // 4. Delete Public Link dari Firestore
  Future<void> deletePublicLink(String firestoreId) async {
    await _curatedLinksCollection.doc(firestoreId).delete();
  }

  // 5. Seed 20 Initial Curated Links jika belum ada
  Future<void> seedInitialCuratedLinks() async {
    final List<Map<String, dynamic>> initialItems = [
      // [KATEGORI: Tools]
      {
        'title': 'Notion',
        'url': 'https://www.notion.so',
        'category': 'Tools',
        'summary': 'Platform catatan, wiki, dan manajemen tugas terpadu untuk produktivitas harian. Asal: Notion Labs, Inc. (Amerika Serikat).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://www.notion.so',
        'tanggal': '2026-06-01',
        'isPublic': true,
        'latitude': null,
        'longitude': null,
      },
      {
        'title': 'Canva',
        'url': 'https://www.canva.com',
        'category': 'Tools',
        'summary': 'Alat desain grafis berbasis web untuk poster, presentasi, dan konten edukasi. Asal: Canva Pty Ltd (Australia).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://www.canva.com',
        'tanggal': '2026-06-02',
        'isPublic': true,
        'latitude': null,
        'longitude': null,
      },
      {
        'title': 'Figma',
        'url': 'https://www.figma.com',
        'category': 'Tools',
        'summary': 'Alat desain antarmuka UI/UX kolaboratif berbasis cloud untuk tim dan pengembang. Asal: Figma, Inc. (Amerika Serikat).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://www.figma.com',
        'tanggal': '2026-06-03',
        'isPublic': true,
        'latitude': null,
        'longitude': null,
      },
      {
        'title': 'Visual Studio Code',
        'url': 'https://code.visualstudio.com',
        'category': 'Tools',
        'summary': 'Editor kode sumber ringan dan gratis dengan ribuan ekstensi pemrograman. Asal: Microsoft Corporation (Amerika Serikat).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://code.visualstudio.com',
        'tanggal': '2026-06-04',
        'isPublic': true,
        'latitude': null,
        'longitude': null,
      },
      {
        'title': 'GitHub',
        'url': 'https://github.com',
        'category': 'Tools',
        'summary': 'Platform hosting kode sumber, kolaborasi open-source, dan portofolio developer. Asal: GitHub, Inc. / Microsoft (Amerika Serikat).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://github.com',
        'tanggal': '2026-06-05',
        'isPublic': true,
        'latitude': null,
        'longitude': null,
      },

      // [KATEGORI: Artikel]
      {
        'title': 'Wikipedia Bahasa Indonesia',
        'url': 'https://id.wikipedia.org',
        'category': 'Artikel',
        'summary': 'Ensiklopedia bebas dan terbuka untuk riset dasar berbagai disiplin ilmu. Asal: Wikimedia Foundation (Global / Komunitas Indonesia).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://id.wikipedia.org',
        'tanggal': '2026-06-06',
        'isPublic': true,
        'latitude': null,
        'longitude': null,
      },
      {
        'title': 'Narasi',
        'url': 'https://narasi.tv',
        'category': 'Artikel',
        'summary': 'Portal jurnalisme independen, esai, dan edukasi kritis untuk generasi muda Indonesia. Asal: Narasi TV (Jakarta, Indonesia).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://narasi.tv',
        'tanggal': '2026-06-07',
        'isPublic': true,
        'latitude': null,
        'longitude': null,
      },
      {
        'title': 'Tirto.id',
        'url': 'https://tirto.id',
        'category': 'Artikel',
        'summary': 'Media berita berbasis riset data, analisis mendalam, dan infografik faktual. Asal: PT Tirta Adi Surya (Jakarta, Indonesia).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://tirto.id',
        'tanggal': '2026-06-08',
        'isPublic': true,
        'latitude': null,
        'longitude': null,
      },
      {
        'title': 'Harvard Business Review',
        'url': 'https://hbr.org',
        'category': 'Artikel',
        'summary': 'Artikel riset manajemen, kepemimpinan, dan pengembangan karier profesional. Asal: Harvard Business Publishing (Amerika Serikat).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://hbr.org',
        'tanggal': '2026-06-09',
        'isPublic': true,
        'latitude': null,
        'longitude': null,
      },
      {
        'title': 'Medium',
        'url': 'https://medium.com',
        'category': 'Artikel',
        'summary': 'Platform publikasi artikel teknologi, desain, dan pengembangan diri dari praktisi dunia. Asal: A Medium Corporation (Amerika Serikat).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://medium.com',
        'tanggal': '2026-06-10',
        'isPublic': true,
        'latitude': null,
        'longitude': null,
      },

      // [KATEGORI: Belajar]
      {
        'title': 'Dicoding Indonesia',
        'url': 'https://www.dicoding.com',
        'category': 'Belajar',
        'summary': 'Akademi pemrograman dan kurikulum developer terstandar industri di Indonesia. Asal: PT Presentologics / Dicoding (Bandung, Indonesia).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://www.dicoding.com',
        'tanggal': '2026-06-11',
        'isPublic': true,
        'latitude': null,
        'longitude': null,
      },
      {
        'title': 'freeCodeCamp',
        'url': 'https://www.freecodecamp.org',
        'category': 'Belajar',
        'summary': 'Platform belajar coding dan proyek web gratis dengan sertifikasi terbuka. Asal: freeCodeCamp.org (Amerika Serikat).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://www.freecodecamp.org',
        'tanggal': '2026-06-12',
        'isPublic': true,
        'latitude': null,
        'longitude': null,
      },
      {
        'title': 'Khan Academy',
        'url': 'https://www.khanacademy.org',
        'category': 'Belajar',
        'summary': 'Materi belajar matematika, sains, dan logika gratis untuk semua jenjang. Asal: Khan Academy Non-Profit (Amerika Serikat).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://www.khanacademy.org',
        'tanggal': '2026-06-13',
        'isPublic': true,
        'latitude': null,
        'longitude': null,
      },
      {
        'title': 'Coursera',
        'url': 'https://www.coursera.org',
        'category': 'Belajar',
        'summary': 'Kursus daring dari universitas dan perusahaan teknologi ternama dunia. Asal: Coursera Inc. (Amerika Serikat).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://www.coursera.org',
        'tanggal': '2026-06-14',
        'isPublic': true,
        'latitude': null,
        'longitude': null,
      },
      {
        'title': 'Perpustakaan Nasional RI',
        'url': 'https://e-resources.perpusnas.go.id',
        'category': 'Belajar',
        'summary': 'Akses koleksi buku digital (e-Resources) dan literasi nasional gratis. Asal: Perpusnas RI (Jakarta, Indonesia).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://e-resources.perpusnas.go.id',
        'tanggal': '2026-06-15',
        'isPublic': true,
        'latitude': null,
        'longitude': null,
      },

      // [KATEGORI: Event]
      {
        'title': 'SIM Belmawa (PKM Nasional)',
        'url': 'https://simbelmawa.kemdikbud.go.id',
        'category': 'Event',
        'summary': 'Portal resmi Program Kreativitas Mahasiswa dan pengajuan proposal nasional. Asal: Kemendiktisaintek RI (Jakarta, Indonesia).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://simbelmawa.kemdikbud.go.id',
        'tanggal': '2026-06-16',
        'isPublic': true,
        'latitude': -6.2241,
        'longitude': 106.8012,
      },
      {
        'title': 'Eventbrite Indonesia',
        'url': 'https://www.eventbrite.com/d/indonesia/events/',
        'category': 'Event',
        'summary': 'Platform penemuan seminar, workshop teknologi, dan acara komunitas lokal. Asal: Eventbrite, Inc. (Global / Indonesia).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://www.eventbrite.com/d/indonesia/events/',
        'tanggal': '2026-06-17',
        'isPublic': true,
        'latitude': -6.2088,
        'longitude': 106.8456,
      },
      {
        'title': 'Dicoding Events',
        'url': 'https://www.dicoding.com/events',
        'category': 'Event',
        'summary': 'Agenda webinar, tech talk, dan sesi mentoring developer rutin berbahasa Indonesia. Asal: Dicoding Indonesia (Bandung, Indonesia).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://www.dicoding.com/events',
        'tanggal': '2026-06-18',
        'isPublic': true,
        'latitude': -6.8959,
        'longitude': 107.6338,
      },
      {
        'title': 'GDG Indonesia (Google Developers)',
        'url': 'https://gdg.community.dev/',
        'category': 'Event',
        'summary': 'Komunitas dan agenda pertemuan pengembang aplikasi serta teknologi Google di Indonesia. Asal: Google Developer Groups Indonesia.',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://gdg.community.dev/',
        'tanggal': '2026-06-19',
        'isPublic': true,
        'latitude': -6.2146,
        'longitude': 106.8451,
      },
      {
        'title': 'Universitas Muhammadiyah Mataram',
        'url': 'https://ummat.ac.id',
        'category': 'Event',
        'summary': 'Portal informasi akademik, seminar, dan agenda kemahasiswaan kampus UMMAT. Asal: UMMAT (Mataram, NTB, Indonesia).',
        'thumbnail': 'https://image.thum.io/get/width/800/crop/500/noanimate/https://ummat.ac.id',
        'tanggal': '2026-06-20',
        'isPublic': true,
        'latitude': -8.5904,
        'longitude': 116.1030,
      },
    ];

    try {
      final querySnapshot = await _curatedLinksCollection.limit(1).get();
      if (querySnapshot.docs.isEmpty) {
        for (var item in initialItems) {
          final existing = await _curatedLinksCollection.where('url', isEqualTo: item['url']).get();
          if (existing.docs.isEmpty) {
            await _curatedLinksCollection.add(item);
          }
        }
        print('SEED OK: Successfully seeded 20 initial curated links to Firestore.');
      } else {
        print('SEED OK: Firestore curated links already exist.');
      }
    } catch (e) {
      print('SEED ERROR: Failed to seed to Firestore: $e');
    }

    try {
      for (var item in initialItems) {
        final link = CuratedLink(
          title: item['title'],
          url: item['url'],
          category: item['category'],
          summary: item['summary'],
          thumbnail: item['thumbnail'],
          tanggal: item['tanggal'],
          isPublic: item['isPublic'] ?? true,
          latitude: item['latitude'],
          longitude: item['longitude'],
        );
        await LocalDatabaseHelper.instance.insertLink(link);
      }
      print('SEED OK: Successfully populated SQLite local database with 20 initial curated links.');
    } catch (e2) {
      print('SEED ERROR: Failed to populate SQLite local database: $e2');
    }
  }
}
