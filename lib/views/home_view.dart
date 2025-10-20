// lib/views/home_view.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/post.dart';
import '../viewmodels/post_viewmodel.dart';
import 'create_post_view.dart';

PageRouteBuilder slideTransitionRoute(Widget page) {
  return PageRouteBuilder(
    transitionDuration: const Duration(milliseconds: 400),
    pageBuilder: (context, animation, secondaryAnimation) => page,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      const begin = Offset(1.0, 0.0);
      const end = Offset.zero;
      const curve = Curves.easeOut;

      var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));

      return SlideTransition(
        position: animation.drive(tween),
        child: child,
      );
    },
  );
}

Future<void> _showSyncConfirmationDialog(BuildContext context, PostViewModel viewModel) async {
  final unsyncedCount = viewModel.posts.where((p) => !p.isSynced).length;

  return showDialog<void>(
    context: context,
    builder: (BuildContext dialogContext) {
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Text('Offline Sync Required 💾'),
        content: Text(
          'You have $unsyncedCount post(s) saved locally while you were offline.\n\nDo you want to attempt to sync these now?',
          style: const TextStyle(height: 1.4),
        ),
        actions: <Widget>[
          TextButton(
            child: const Text('Cancel', style: TextStyle(color: Colors.red)),
            onPressed: () {
              Navigator.of(dialogContext).pop();
            },
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.cloud_upload),
            label: const Text('Sync Now'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue.shade700,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              Navigator.of(dialogContext).pop();

              await viewModel.syncUnsyncedPosts();
              await viewModel.fetchPosts(isFresh: false);

              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Synchronization complete!')),
              );
            },
          ),
        ],
      );
    },
  );
}

class PostListItem extends StatelessWidget {
  final Post post;
  final int index;

  const PostListItem({
    required this.post,
    required this.index,
    super.key
  });

  @override
  Widget build(BuildContext context) {
    final syncColor = post.isSynced ? Colors.green.shade700 : Colors.red.shade700;
    final syncText = post.isSynced ? 'Synced' : 'Local Only';

    return FadeTransition(
      opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: ModalRoute.of(context)!.animation!,
          curve: Interval(
            (index * 0.05).clamp(0.0, 0.5),
            1.0,
            curve: Curves.easeOut,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
        child: Card(
          elevation: post.isSynced ? 2 : 4,
          color: post.isSynced ? Colors.white : Colors.amber.shade50,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          child: ListTile(
            contentPadding: const EdgeInsets.all(12),
            leading: Icon(
              post.isSynced ? Icons.cloud_done : Icons.pending_actions,
              color: syncColor,
            ),
            title: Text(
              post.title,
              style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade800),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text('ID: ${post.id == 0 ? 'Pending' : post.id} | ${post.body}', maxLines: 2, overflow: TextOverflow.ellipsis),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: syncColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: syncColor, width: 0.5),
              ),
              child: Text(
                syncText,
                style: TextStyle(color: syncColor, fontSize: 10, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<PostViewModel>(
      builder: (context, viewModel, child) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('MVVM Sync Posts'),
            backgroundColor: Colors.blue.shade700,
            foregroundColor: Colors.white,
            elevation: 4,
            actions: [
              if (!viewModel.isOnline && viewModel.posts.any((p) => !p.isSynced))
                IconButton(
                  icon: const Icon(Icons.upload_file, color: Colors.redAccent),
                  onPressed: () => _showSyncConfirmationDialog(context, viewModel),
                  tooltip: 'Sync Offline Posts',
                ),
              IconButton(
                icon: Icon(Icons.refresh, color: viewModel.isOnline ? Colors.white : Colors.amber),
                onPressed: () => viewModel.fetchPosts(isFresh: true),
                tooltip: 'Refresh/Force Sync',
              ),
              Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: Icon(
                  viewModel.isOnline ? Icons.signal_wifi_4_bar : Icons.signal_wifi_off,
                  color: viewModel.isOnline ? Colors.greenAccent : Colors.amber,
                ),
              ),
            ],
          ),
          body: _buildBody(viewModel,context),
          floatingActionButton: FloatingActionButton(
            onPressed: () => Navigator.of(context).push(
              slideTransitionRoute(const CreatePostView()),
            ),
            backgroundColor: Colors.blue.shade700,
            foregroundColor: Colors.white,
            child: const Icon(Icons.add),
          ),
        );
      },
    );
  }

  Widget _buildBody(PostViewModel viewModel,BuildContext context) {
    if (viewModel.syncStatus == PostSyncStatus.syncing) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            Padding(
              padding: EdgeInsets.all(8.0),
              child: Text('Synchronizing data...', style: TextStyle(color: Colors.blueGrey, fontSize: 16)),
            ),
          ],
        ),
      );
    }

    if (viewModel.errorMessage != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(viewModel.errorMessage!),
            backgroundColor: Colors.orange.shade700,
          ),
        );
        viewModel.clearErrorMessage();
      });
    }

    if (viewModel.posts.isEmpty && viewModel.errorMessage == null) {
      return const Center(child: Text('No posts available. Tap "+" to create one.'));
    }

    return RefreshIndicator(
      onRefresh: () => viewModel.fetchPosts(isFresh: true),
      child: ListView.builder(
        itemCount: viewModel.posts.length,
        itemBuilder: (context, index) {
          final post = viewModel.posts[index];
          return PostListItem(post: post, index: index);
        },
      ),
    );
  }
}