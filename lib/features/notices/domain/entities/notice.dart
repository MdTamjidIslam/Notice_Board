class Notice {
  final String id;
  final String category;
  final String titleEn;
  final String titleBn;
  final String bodyEn;
  final String bodyBn;
  final DateTime publishedAt;
  final bool isRead;

  const Notice({
    required this.id,
    required this.category,
    required this.titleEn,
    required this.titleBn,
    required this.bodyEn,
    required this.bodyBn,
    required this.publishedAt,
    required this.isRead,
  });

  Notice copyWith({
    String? id,
    String? category,
    String? titleEn,
    String? titleBn,
    String? bodyEn,
    String? bodyBn,
    DateTime? publishedAt,
    bool? isRead,
  }) {
    return Notice(
      id: id ?? this.id,
      category: category ?? this.category,
      titleEn: titleEn ?? this.titleEn,
      titleBn: titleBn ?? this.titleBn,
      bodyEn: bodyEn ?? this.bodyEn,
      bodyBn: bodyBn ?? this.bodyBn,
      publishedAt: publishedAt ?? this.publishedAt,
      isRead: isRead ?? this.isRead,
    );
  }

  factory Notice.fromJson(Map<String, dynamic> json) {
    return Notice(
      id: json['id'] as String,
      category: json['category'] as String,
      titleEn: json['title_en'] as String,
      titleBn: json['title_bn'] as String,
      bodyEn: json['body_en'] as String,
      bodyBn: json['body_bn'] as String,
      publishedAt: DateTime.parse(json['published_at'] as String),
      isRead: json['is_read'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'title_en': titleEn,
        'title_bn': titleBn,
        'body_en': bodyEn,
        'body_bn': bodyBn,
        'published_at': publishedAt.toIso8601String(),
        'is_read': isRead,
      };
}

class NoticesResponse {
  final DateTime serverTime;
  final List<Notice> notices;

  const NoticesResponse({
    required this.serverTime,
    required this.notices,
  });

  factory NoticesResponse.fromJson(Map<String, dynamic> json) {
    return NoticesResponse(
      serverTime: DateTime.parse(json['server_time'] as String),
      notices: (json['notices'] as List)
          .map((e) => Notice.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
