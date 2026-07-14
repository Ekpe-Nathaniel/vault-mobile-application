class VaultItemModel {
  final String id;
  final String userId;
  final String title;
  final String category;
  final String? coverImageFilename;
  final String? stegoMetadata;
  final bool isHidden;
  final DateTime createdAt;
  final DateTime updatedAt;

  const VaultItemModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.category,
    this.coverImageFilename,
    this.stegoMetadata,
    this.isHidden = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory VaultItemModel.fromJson(Map<String, dynamic> json) {
    return VaultItemModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      title: json['title'] as String,
      category: json['category'] as String,
      coverImageFilename: json['cover_image_filename'] as String?,
      stegoMetadata: json['stego_metadata'] as String?,
      isHidden: json['is_hidden'] as bool? ?? false,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'user_id': userId,
    'title': title,
    'category': category,
    'cover_image_filename': coverImageFilename,
    'stego_metadata': stegoMetadata,
    'is_hidden': isHidden,
    'created_at': createdAt.toIso8601String(),
    'updated_at': updatedAt.toIso8601String(),
  };
}
