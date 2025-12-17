class WikiPage {
  final int id;
  final String title;
  final String body;
  final DateTime updatedAt;
  final String creatorName;

  WikiPage({
    required this.id,
    required this.title,
    required this.body,
    required this.updatedAt,
    required this.creatorName,
  });

  factory WikiPage.fromJson(Map<String, dynamic> json) {
    return WikiPage(
      id: json['id'],
      title: json['title'],
      body: json['body'] ?? '',
      updatedAt: DateTime.parse(json['updated_at']),
      creatorName: json['creator_name'] ?? 'Unknown',
    );
  }
}
