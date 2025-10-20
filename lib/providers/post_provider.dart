import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/post.dart';
import '../services/api_service.dart';
import '../services/db_service.dart';

enum PostSyncStatus { idle, syncing }

class PostProvider with ChangeNotifier {
  final ApiService _apiService = ApiService();
  final DatabaseService _dbService = DatabaseService();

  List<Post> _posts = [];
  bool _isOnline = false;
  PostSyncStatus _syncStatus = PostSyncStatus.idle;
  String? _errorMessage;

  List<Post> get posts => _posts;
  bool get isOnline => _isOnline;
  PostSyncStatus get syncStatus => _syncStatus;
  String? get errorMessage => _errorMessage;

  PostProvider() {
    _loadInitialData();
    Connectivity().onConnectivityChanged.listen(_updateConnectionStatus as void Function(ConnectivityResult event)?);
  }

  Future<void> _updateConnectionStatus(List<ConnectivityResult> results) async {
    final isConnected = results.contains(ConnectivityResult.mobile) ||
        results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet);

    if (_isOnline != isConnected) {
      _isOnline = isConnected;
      _errorMessage = null;
      notifyListeners();

      if (_isOnline) {
        await syncAndFetchPosts();
      }
    }
  }

  Future<void> _loadInitialData() async {
    try {
      final initialStatus = await Connectivity().checkConnectivity();
      await _updateConnectionStatus(initialStatus as List<ConnectivityResult>);

      if (_isOnline) {
        await syncAndFetchPosts();
      } else {
        await _loadPostsFromCache();
      }
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<void> syncAndFetchPosts() async {
    if (!_isOnline) return;

    _syncStatus = PostSyncStatus.syncing;
    notifyListeners();

    try {
      final unsyncedPosts = await _dbService.getUnsyncedPosts();

      for (var post in unsyncedPosts) {
        final syncedPost = await _apiService.createPost(post);
        if (post.localId != null) {
          await _dbService.markPostAsSynced(post.localId!, syncedPost.id);
        }
      }

      final freshPosts = await _apiService.fetchPostsWithRetry();

      await _dbService.clearAllPosts();
      for (var post in freshPosts) {
        await _dbService.insertPost(post);
      }

      _posts = freshPosts;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Sync Failed. Error: ${e.toString().split(':')[1].trim()}';
    } finally {
      _syncStatus = PostSyncStatus.idle;
      notifyListeners();
    }
  }

  Future<void> _loadPostsFromCache() async {
    _posts = await _dbService.getPosts();
    _errorMessage = null;
    notifyListeners();
  }

  Future<void> createPost({required String title, required String body}) async {
    final newLocalPost = Post(
      id: 0, // Temporary ID
      userId: 1,
      title: title,
      body: body,
      isSynced: false,
    );

    await _dbService.insertPost(newLocalPost);
    await _loadPostsFromCache();

    if (_isOnline) {
      await syncAndFetchPosts();
    }
  }
}