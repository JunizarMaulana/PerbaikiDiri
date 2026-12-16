import '../models/curated_link.dart';
import '../db/local_database_helper.dart';
import '../services/firestore_service.dart';
import '../services/metadata_api_service.dart';

class LinkRepository {
  final LocalDatabaseHelper _localDb = LocalDatabaseHelper.instance;
  final FirestoreService _firestoreService = FirestoreService();

  // 1. Fetch Metadata otomatis dari URL
  Future<Map<String, String>> fetchMetadata(String url) async {
    return await MetadataApiService.fetchUrlMetadata(url);
  }

  // 2. SQLite Operations (Draft Lokal / Bookmark)
  Future<int> saveLocalDraft(CuratedLink link) async {
    return await _localDb.insertLink(link);
  }

  Future<List<CuratedLink>> getLocalDrafts() async {
    return await _localDb.getLinks();
  }

  Future<List<CuratedLink>> searchLocalDrafts(String query) async {
    return await _localDb.searchLinksByTitle(query);
  }

  Future<int> updateLocalDraft(CuratedLink link) async {
    return await _localDb.updateLink(link);
  }

  Future<int> deleteLocalDraft(int id) async {
    return await _localDb.deleteLink(id);
  }

  // 3. Firestore Operations (Public Feed)
  Stream<List<CuratedLink>> getPublicLinksStream() {
    return _firestoreService.getPublicLinksStream();
  }

  Future<String> publishToCloud(CuratedLink link) async {
    return await _firestoreService.publishLink(link);
  }

  Future<void> updateCloudLink(String firestoreId, CuratedLink link) async {
    await _firestoreService.updatePublicLink(firestoreId, link);
  }

  Future<void> deleteCloudLink(String firestoreId) async {
    await _firestoreService.deletePublicLink(firestoreId);
  }
}
