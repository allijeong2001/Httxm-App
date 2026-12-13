/// 自定义表情包。支持通过链接或本地图片添加。
/// 表情是全局资源，不绑定单个 mask，但可设置「归属角色」便于管理。
class Sticker {
  final String id;
  final String name;
  final String? localPath; // 本地路径（优先）
  final String? remoteUrl; // 链接来源
  final String ownerMaskId; // '' = 通用；其他 = 某个 char 的表情

  const Sticker({
    required this.id,
    required this.name,
    this.localPath,
    this.remoteUrl,
    this.ownerMaskId = '',
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'local_path': localPath,
        'remote_url': remoteUrl,
        'owner_mask_id': ownerMaskId,
      };

  factory Sticker.fromMap(Map<String, dynamic> map) => Sticker(
        id: map['id'] as String,
        name: map['name'] as String? ?? '',
        localPath: map['local_path'] as String?,
        remoteUrl: map['remote_url'] as String?,
        ownerMaskId: map['owner_mask_id'] as String? ?? '',
      );
}
