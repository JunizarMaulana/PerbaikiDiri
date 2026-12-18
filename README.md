# PerbaikiDiri 🚀

Aplikasi mobile kurasi referensi dan pengembangan diri berbasis **Flutter** dengan tema **Dark Sunset Orange** (Lembayung Hitam `#140E0C` / `#D84315`). Dibangun untuk mengintegrasikan seluruh materi **Praktikum I–X Pemrograman Mobile Lanjut**.

---

## ✨ Fitur Utama

- **20 Kurasi Referensi Terverifikasi (5 per Kategori):**
  - **Tools:** Notion, Canva, Figma, Visual Studio Code, GitHub
  - **Artikel:** Wikipedia Indonesia, Narasi, Tirto.id, Harvard Business Review, Medium
  - **Belajar:** Dicoding Indonesia, freeCodeCamp, Khan Academy, Coursera, Perpusnas RI
  - **Event:** SIM Belmawa (PKM), Eventbrite Indonesia, Dicoding Events, GDG Indonesia, UMMAT
- **Ekstraksi Metadata & Pratinjau Website Otomatis:** Cukup tempelkan tautan website, aplikasi otomatis mengambil `og:image` atau screenshot halaman live via `thum.io`.
- **Mode Offline-First (Brankas SQLite):** Seluruh kurasi tersimpan lokal sehingga tetap dapat diakses saat tanpa koneksi internet, lengkap dengan indikator *Mode Offline*.
- **Eksplorasi Peta & Rute (OpenStreetMap & OSRM):** Seluruh kurasi kategori *Event* yang memiliki koordinat otomatis tampil sebagai marker di peta lengkap dengan perhitungan jarak tempuh dan rute.
- **Notifikasi & Pengingat Harian:** Integrasi *Firebase Cloud Messaging (FCM)* dan *Local Notifications* lengkap dengan tombol **Tes Notifikasi Sekarang** di halaman Profil.
- **UI/UX Modern & Halus:**
  - Transisi *fade-in* halus tanpa *loading flicker*
  - Kartu **Motivasi Hari Ini** dengan ikon modern dan animasi *typewriter*
  - Animasi masuk bertahap (*staggered*) pada halaman Profil
  - Validasi form URL (`http://` / `https://`), dialog konfirmasi hapus, dan `SnackBar` umpan balik CRUD.

---

## 🛠️ Teknologi & Paket (Praktikum I–X)

- **Framework:** Flutter & Dart
- **State Management & Navigasi:** `provider`, `flutter_bloc`, `go_router`
- **Backend & Cloud:** `firebase_core`, `firebase_auth`, `cloud_firestore`, `firebase_messaging`
- **Penyimpanan Lokal:** `sqflite`, `path`
- **Jaringan & Lokasi:** `http`, `flutter_map`, `geolocator` (OpenStreetMap / Nominatim / OSRM)
- **Utilitas:** `flutter_local_notifications`, `share_plus`, `image_picker`, `audioplayers`

---

## 📦 Unduh & Instalasi

1. **Unduh APK Rilis:** File rilis siap pasang tersedia pada menu **Releases** (`app-release.apk`, ~59.0 MB).
2. **Menjalankan dari Source Code:**
   ```bash
   git clone [https://github.com/JunizarMaulana/PerbaikiDiri.git](https://github.com/JunizarMaulana/PerbaikiDiri.git)
   cd PerbaikiDiri
   flutter pub get
   flutter run
