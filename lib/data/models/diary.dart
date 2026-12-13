/// 日记（我的日记 / 他的日记共用）。[maskId] 为空表示「我的日记」，
/// 否则为某个角色生成的日记，天然隔离。
class Diary {
  final String id;
  final String maskId; // '' = 我的；其他 = 某个 char
  final String title;
  final String content;
  final String? coverPath;
  final DateTime createdAt;

  const Diary({
    required this.id,
    required this.maskId,
    required this.title,
    required this.content,
    this.coverPath,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'mask_id': maskId,
        'title': title,
        'content': content,
        'cover_path': coverPath,
        'created_at': createdAt.millisecondsSinceEpoch,
      };

  factory Diary.fromMap(Map<String, dynamic> map) => Diary(
        id: map['id'] as String,
        maskId: map['mask_id'] as String? ?? '',
        title: map['title'] as String? ?? '',
        content: map['content'] as String? ?? '',
        coverPath: map['cover_path'] as String?,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
            map['created_at'] as int? ?? 0),
      );
}
