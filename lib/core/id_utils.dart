import 'package:uuid/uuid.dart';

/// 生成全局唯一 ID。用于 mask_id、message_id 等主键。
class IdUtils {
  IdUtils._();
  static const _uuid = Uuid();

  static String newId() => _uuid.v4();

  /// 生成带前缀的 ID，便于在数据库里一眼识别类型。
  static String prefixed(String prefix) => '${prefix}_${_uuid.v4()}';
}
