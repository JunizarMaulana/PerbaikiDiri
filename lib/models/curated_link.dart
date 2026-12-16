import 'package:cloud_firestore/cloud_firestore.dart';

class CuratedLink {
  final int? id; // SQLite ID
  final String? firestoreId; // Firestore ID
  final String title;
  final String summary;
  final String url;
  final String thumbnail;
  final String category;
  final String tanggal;
  final bool isPublic;
  final double? latitude;
  final double? longitude;

  CuratedLink({
    this.id,
    this.firestoreId,
    required this.title,
    required this.summary,
    required this.url,
    required this.thumbnail,
    required this.category,
    required this.tanggal,
    required this.isPublic,
    this.latitude,
    this.longitude,
  });

  // Konversi dari Map SQLite
  factory CuratedLink.fromMap(Map<String, dynamic> map) {
    return CuratedLink(
      id: map['id'] as int?,
      firestoreId: map['firestoreId'] as String?,
      title: map['title'] as String? ?? '',
      summary: map['summary'] as String? ?? '',
      url: map['url'] as String? ?? '',
      thumbnail: map['thumbnail'] as String? ?? '',
      category: map['category'] as String? ?? 'Umum',
      tanggal: map['tanggal'] as String? ?? '',
      isPublic: (map['isPublic'] as int? ?? 1) == 1,
      latitude: map['latitude'] as double?,
      longitude: map['longitude'] as double?,
    );
  }

  // Konversi ke Map SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'firestoreId': firestoreId,
      'title': title,
      'summary': summary,
      'url': url,
      'thumbnail': thumbnail,
      'category': category,
      'tanggal': tanggal,
      'isPublic': isPublic ? 1 : 0,
      'latitude': latitude,
      'longitude': longitude,
    };
  }

  // Konversi dari Firestore Document
  factory CuratedLink.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    return CuratedLink(
      firestoreId: doc.id,
      title: data['title'] as String? ?? '',
      summary: data['summary'] as String? ?? '',
      url: data['url'] as String? ?? '',
      thumbnail: data['thumbnail'] as String? ?? '',
      category: data['category'] as String? ?? 'Umum',
      tanggal: data['tanggal'] as String? ?? '',
      isPublic: data['isPublic'] as bool? ?? true,
      latitude: (data['latitude'] as num?)?.toDouble(),
      longitude: (data['longitude'] as num?)?.toDouble(),
    );
  }

  // Konversi ke Map Firestore
  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'summary': summary,
      'url': url,
      'thumbnail': thumbnail,
      'category': category,
      'tanggal': tanggal,
      'isPublic': isPublic,
      'latitude': latitude,
      'longitude': longitude,
    };
  }
}
