class GalleryImage {
  final String id;
  final String? userId;
  final String? title;
  final String? description;
  final String? imageUrl;
  final String? category;
  final DateTime? createdAt;

  GalleryImage({
    required this.id,
    this.userId,
    this.title,
    this.description,
    this.imageUrl,
    this.category,
    this.createdAt,
  });

  factory GalleryImage.fromMap(Map<String, dynamic> map) {
    return GalleryImage(
      id: map['id'] as String,
      userId: map['user_id'] as String?,
      title: map['title'] as String?,
      description: map['description'] as String?,
      imageUrl: map['image_url'] as String?,
      category: map['category'] as String?,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'description': description,
      'image_url': imageUrl,
      'category': category,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
