import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/curated_link.dart';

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
}
