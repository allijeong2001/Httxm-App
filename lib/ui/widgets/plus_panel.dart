import 'package:flutter/material.dart';
import 'package:xiaoshouji/core/theme.dart';

/// 十字扩展面板（微信风）：相册 / 语音通话 / 位置 / 红包转账 / 礼物 / 面具 / 表情。
/// 每项通过 [onAction] 回传 key，由聊天页决定具体跳转或弹窗。
class PlusPanel extends StatelessWidget {
  final void Function(String key) onAction;
  final List<MaskItem> masks;

  const PlusPanel({
    super.key,
    required this.onAction,
    this.masks = const [],
  });

  @override
  Widget build(BuildContext context) {
    final items = <_Action>[
      _Action('album', Icons.photo_outlined, '相册'),
      _Action('call', Icons.call_outlined, '语音通话'),
      _Action('location', Icons.location_on_outlined, '位置'),
      _Action('redpacket', Icons.card_giftcard_outlined, '红包'),
      _Action('transfer', Icons.payments_outlined, '转账'),
      _Action('gift', Icons.redeem_outlined, '礼物'),
      _Action('mask', Icons.theater_comedy_outlined, '面具'),
      _Action('sticker', Icons.emoji_emotions_outlined, '表情包'),
    ];

    return Container(
      height: 232,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: const BoxDecoration(
        color: Color(0xFFF7F7F8),
        border: Border(top: BorderSide(color: AppTheme.line)),
      ),
      child: GridView.count(
        crossAxisCount: 4,
        mainAxisSpacing: 16,
        childAspectRatio: 0.78,
        children: [
          ...items.map((item) => _gridItem(item)),
          // 额外：把当前拥有的面具作为快捷切换项展示前 4 个
          ...masks.take(4).map(
                (m) => _gridItem(
                  _Action('mask:${m.id}', Icons.person_outline, m.name),
                ),
              ),
        ],
      ),
    );
  }

  Widget _gridItem(_Action item) {
    return GestureDetector(
      onTap: () => onAction(item.key),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: AppTheme.paper,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.line),
            ),
            child: Icon(item.icon, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppTheme.ink),
          ),
        ],
      ),
    );
  }
}

class MaskItem {
  final String id;
  final String name;
  const MaskItem({required this.id, required this.name});
}

class _Action {
  final String key;
  final IconData icon;
  final String label;
  const _Action(this.key, this.icon, this.label);
}
