// lib/services/db_service.dart
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/post.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    String path = join(await getDatabasesPath(), 'posts_database.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  void _onCreate(Database db, int version) async {
    await db.execute(
      'CREATE TABLE posts(localId INTEGER PRIMARY KEY AUTOINCREMENT, id INTEGER, userId INTEGER, title TEXT, body TEXT, isSynced INTEGER)',
    );
  }

  Future<void> insertPost(Post post) async {
    final db = await database;
    await db.insert(
      'posts',
      post.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Post>> getPosts() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'posts',
      orderBy: 'localId DESC',
    );

    return List.generate(maps.length, (i) {
      return Post.fromMap(maps[i]).copyWith(localId: maps[i]['localId']);
    });
  }

  Future<List<Post>> getUnsyncedPosts() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'posts',
      where: 'isSynced = ?',
      whereArgs: [0],
    );
    return List.generate(maps.length, (i) {
      return Post.fromMap(maps[i]).copyWith(localId: maps[i]['localId']);
    });
  }

  Future<void> markPostAsSynced(int localId, int apiId) async {
    final db = await database;
    await db.update(
      'posts',
      {'isSynced': 1, 'id': apiId},
      where: 'localId = ?',
      whereArgs: [localId],
    );
  }

  Future<void> clearAllPosts() async {
    final db = await database;
    await db.delete('posts');
  }
}