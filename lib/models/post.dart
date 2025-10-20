// lib/models/post.dart
class Post {
  final int id;
  final int userId;
  final String title;
  final String body;
  final bool isSynced;
  final int? localId;

  Post({
    required this.id,
    required this.userId,
    required this.title,
    required this.body,
    this.isSynced = true,
    this.localId,
  });

  factory Post.fromMap(Map<String, dynamic> map) {
    final bool isFromDb = map.containsKey('localId');
    return Post(
      id: map['id'] ?? 0,
      userId: map['userId'] ?? 1,
      title: map['title'] as String,
      body: map['body'] as String,
      isSynced: isFromDb ? (map['isSynced'] as int?) == 1 : map['isSynced'] ?? true,
      localId: map['localId'] as int?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'body': body,
      'isSynced': isSynced ? 1 : 0,
    };
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'body': body,
      'userId': userId,
    };
  }
}

extension PostCopyExtension on Post {
  Post copyWith({
    int? id,
    int? userId,
    String? title,
    String? body,
    bool? isSynced,
    int? localId,
  }) {
    return Post(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      body: body ?? this.body,
      isSynced: isSynced ?? this.isSynced,
      localId: localId ?? this.localId,
    );
  }
}