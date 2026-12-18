import '../config/api_config.dart';

/// Model Berita & Informasi Anti-Pungli publik dari API /api/berita.
class BeritaModel {
  final int id;
  final String title;
  final String slug;
  final String excerpt;
  final String content;
  final String? imageUrl;
  final DateTime? publishedAt;
  final DateTime? createdAt;

  const BeritaModel({
    required this.id,
    required this.title,
    required this.slug,
    required this.excerpt,
    required this.content,
    this.imageUrl,
    this.publishedAt,
    this.createdAt,
  });

  String? get resolvedImageUrl => ApiConfig.resolveMediaUrl(imageUrl);

  factory BeritaModel.fromJson(Map<String, dynamic> json) {
    return BeritaModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      title: (json['title'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      excerpt: (json['excerpt'] ?? '').toString(),
      content: (json['content'] ?? '').toString(),
      imageUrl: (json['image_url'] ?? json['image'])?.toString(),
      publishedAt: DateTime.tryParse(json['published_at']?.toString() ?? ''),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'slug': slug,
    'excerpt': excerpt,
    'content': content,
    'image_url': imageUrl,
    'published_at': publishedAt?.toIso8601String(),
    'created_at': createdAt?.toIso8601String(),
  };
}
