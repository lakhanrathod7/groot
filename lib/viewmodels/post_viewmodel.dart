// lib/viewmodels/post_viewmodel.dart
import 'package:flutter/foundation.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/post.dart';
import '../services/api_service.dart';
import '../services/db_service.dart';

enum PostSyncStatus { idle, syncing }

class PostViewModel with ChangeNotifier {
  final ApiService _apiService;
  final DatabaseService _dbService;

  List<Post> _posts = [];
  bool _isOnline = false;
  PostSyncStatus _syncStatus = PostSyncStatus.idle;
  String? _errorMessage;

  List<Post> get posts => _posts;
  bool get isOnline => _isOnline;
  PostSyncStatus get syncStatus => _syncStatus;
  String? get errorMessage => _errorMessage;

  PostViewModel({
    ApiService? apiService,
    DatabaseService? dbService
  }) : _apiService = apiService ?? ApiService(),
        _dbService = dbService ?? DatabaseService() {
    _init();
  }

  Future<void> _init() async {
    Connectivity().onConnectivityChanged.listen((results) {
      _handleConnectionChange(results);
        });
    await _checkInitialConnection();
  }

  Future<void> _checkInitialConnection() async {
    final initialStatus = await Connectivity().checkConnectivity();
    await _handleConnectionChange(initialStatus);
  }

  Future<void> _handleConnectionChange(ConnectivityResult result) async {
    final isConnected = result == ConnectivityResult.mobile || result == ConnectivityResult.wifi || result == ConnectivityResult.ethernet;

    if (_isOnline != isConnected) {
      _isOnline = isConnected;
      _errorMessage = null;
      notifyListeners();

      if (_isOnline) {
        await syncUnsyncedPosts();
        await fetchPosts(isFresh: true);
      } else {
        await fetchPosts(isFresh: false);
      }
    }
  }

  Future<void> fetchPosts({required bool isFresh}) async {
    if (isFresh && _isOnline) {
      _syncStatus = PostSyncStatus.syncing;
      notifyListeners();
      try {
        final freshPosts = await _apiService.fetchPostsWithRetry();

        await _dbService.clearAllPosts();
        for (var post in freshPosts) {
          await _dbService.insertPost(post);
        }
        _posts = freshPosts;
        _errorMessage = null;

      } catch (e) {
        _errorMessage = 'Fetch failed. Showing cached data.';
        await _loadPostsFromCache();
      } finally {
        _syncStatus = PostSyncStatus.idle;
        notifyListeners();
      }
    } else {
      await _loadPostsFromCache();
    }
  }

  Future<void> _loadPostsFromCache() async {
    _posts = await _dbService.getPosts();
    notifyListeners();
  }

  Future<void> syncUnsyncedPosts() async {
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
      _errorMessage = null;
    } catch (e) {
      _errorMessage = 'Failed to sync local posts.';
    } finally {
      _syncStatus = PostSyncStatus.idle;
      notifyListeners();
    }
  }

  Future<void> createPost({required String title, required String body}) async {
    final newLocalPost = Post(
      id: 0,
      userId: 1,
      title: title,
      body: body,
      isSynced: false,
    );

    await _dbService.insertPost(newLocalPost);

    await _loadPostsFromCache();

    if (_isOnline) {
      await syncUnsyncedPosts();
      await fetchPosts(isFresh: true);
    }
  }

  void clearErrorMessage() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }
}