class AnnouncementModel {
  final String id;
  final String title;
  final String message;
  final bool isActive;
  final int createdAt;
  final String createdByName;

  const AnnouncementModel({
    required this.id,
    required this.title,
    required this.message,
    required this.isActive,
    required this.createdAt,
    required this.createdByName,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title.trim(),
      'message': message.trim(),
      'isActive': isActive,
      'createdAt': createdAt,
      'createdByName': createdByName.trim(),
    };
  }

  factory AnnouncementModel.fromMap(Map<String, dynamic> map, String id) {
    return AnnouncementModel(
      id: id,
      title: (map['title'] as String?) ?? '',
      message: (map['message'] as String?) ?? '',
      isActive: (map['isActive'] as bool?) ?? true,
      createdAt: (map['createdAt'] as num?)?.toInt() ?? 0,
      createdByName: (map['createdByName'] as String?) ?? 'Admin',
    );
  }
}
