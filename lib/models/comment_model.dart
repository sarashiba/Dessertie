class CommentModel {
  final int id;
  final String content;
  final String userId;
  final int resepId;
  final DateTime createdAt;

  CommentModel({
    required this.id,
    required this.content,
    required this.userId,
    required this.resepId,
    required this.createdAt,
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    return CommentModel(
      id: json['id'],
      content: json['content'],
      userId: json['user_id'],
      resepId: json['resep_id'],
      createdAt: DateTime.parse(json['created_at']),
    );
  }
}