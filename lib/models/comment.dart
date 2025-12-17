class Comment {
  final int id;
  final int postId;
  final String body;
  final String creator;
  final DateTime createdAt;
  final int score;

  Comment({
    required this.id,
    required this.postId,
    required this.body,
    required this.creator,
    required this.createdAt,
    required this.score,
  });

  factory Comment.fromJson(Map<String, dynamic> json) {
    return Comment(
      id: json['id'],
      postId: json['post_id'],
      body: json['body'],
      creator: json['creator_name'] ?? 'Unknown',
      createdAt: DateTime.parse(json['created_at']),
      score: json['score'],
    );
  }
}
