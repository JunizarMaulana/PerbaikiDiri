import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/curated_link.dart';

class LocalDatabaseHelper {
  static final LocalDatabaseHelper instance = LocalDatabaseHelper._init();
  static Database? _database;

  LocalDatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('perbaikidiri_hub.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE saved_links(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        firestoreId TEXT,
        title TEXT NOT NULL,
        summary TEXT NOT NULL,
        url TEXT NOT NULL,
        thumbnail TEXT NOT NULL,
        category TEXT NOT NULL,
        tanggal TEXT NOT NULL,
        isPublic INTEGER NOT NULL,
        latitude REAL,
        longitude REAL
      )
    ''');
  }

  // 1. Insert Link
  Future<int> insertLink(CuratedLink link) async {
    final db = await instance.database;
    return await db.insert('saved_links', link.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // 2. Get All Links
  Future<List<CuratedLink>> getLinks() async {
    final db = await instance.database;
    final result = await db.query('saved_links', orderBy: 'id DESC');
    return result.map((json) => CuratedLink.fromMap(json)).toList();
  }

  // 3. Search Links by Title
  Future<List<CuratedLink>> searchLinksByTitle(String query) async {
    final db = await instance.database;
    final result = await db.query(
      'saved_links',
      where: 'title LIKE ?',
      whereArgs: ['%$query%'],
      orderBy: 'id DESC',
    );
    return result.map((json) => CuratedLink.fromMap(json)).toList();
  }

  // 4. Update Link
  Future<int> updateLink(CuratedLink link) async {
    final db = await instance.database;
    return await db.update(
      'saved_links',
      link.toMap(),
      where: 'id = ?',
      whereArgs: [link.id],
    );
  }

  // 5. Delete Link
  Future<int> deleteLink(int id) async {
    final db = await instance.database;
    return await db.delete(
      'saved_links',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> close() async {
    final db = await instance.database;
    await db.close();
  }
}
