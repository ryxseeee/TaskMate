class TaskAttachment {
  final String id;
  final String name;
  final String url;
  final String storagePath;
  final int size; // Size in bytes
  final String mimeType;
  final DateTime uploadedAt;

  const TaskAttachment({
    required this.id,
    required this.name,
    required this.url,
    required this.storagePath,
    required this.size,
    required this.mimeType,
    required this.uploadedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'url': url,
      'storagePath': storagePath,
      'size': size,
      'mimeType': mimeType,
      'uploadedAt': uploadedAt.toIso8601String(),
    };
  }

  factory TaskAttachment.fromMap(Map<String, dynamic> map) {
    return TaskAttachment(
      id: map['id'] as String? ?? '',
      name: map['name'] as String? ?? 'Attachment',
      url: map['url'] as String? ?? '',
      storagePath: map['storagePath'] as String? ?? '',
      size: (map['size'] as num?)?.toInt() ?? 0,
      mimeType: map['mimeType'] as String? ?? 'application/octet-stream',
      uploadedAt: map['uploadedAt'] != null
          ? DateTime.tryParse(map['uploadedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  String get formattedSize {
    if (size < 1024) return '$size B';
    if (size < 1024 * 1024) return '${(size / 1024).toStringAsFixed(1)} KB';
    return '${(size / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  bool get isImage {
    final lower = name.toLowerCase();
    return mimeType.startsWith('image/') ||
        lower.endsWith('.png') ||
        lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.gif') ||
        lower.endsWith('.webp');
  }

  bool get isPdf {
    final lower = name.toLowerCase();
    return mimeType == 'application/pdf' || lower.endsWith('.pdf');
  }
}
