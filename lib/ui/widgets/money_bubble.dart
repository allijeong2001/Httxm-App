import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:xiaoshouji/core/constants.dart';
import 'package:xiaoshouji/data/models/chat_message.dart';

/// 红包 / 转账气泡（UI 壳子，高度模拟微信）。
/// 点击弹出详情；红包需输入「密码」才能领取（纯 UI 假动作）。
class MoneyBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isUser;

  const MoneyBubble({
    super.key,
    required this.message,
    required this.isUser,
  });

  bool get _isRedPacket => message.type == AppConstants.msgRedPacket;

  Map<String, dynamic> get _extra {
    if (message.extraJson == null) return {};
    try {
      return jsonDecode(message.extraJson!) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount = _extra['amount'];
    final amountText =
        amount != null ? '¥${double.parse(amount.toString()).toStringAsFixed(2)}' : '';
    return GestureDetector(
      onTap: () => _showDetail(context, amountText),
      child: Container(
        width: 230,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF8F3),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFE8E2D5)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _isRedPacket
                    ? const Color(0xFFE7C98A)
                    : const Color(0xFFD9DEE8),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _isRedPacket ? Icons.card_giftcard_rounded : Icons.payments_rounded,
                color: Colors.white,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.content,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, color: Color(0xFF333333)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _isRedPacket ? '恭喜发财，大吉大利' : '转账',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                ],
              ),
            ),
            if (amountText.isNotEmpty)
              Text(amountText,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  void _showDetail(BuildContext context, String amountText) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_isRedPacket ? '领取红包' : '确认收款'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message.content, style: const TextStyle(fontSize: 15)),
            if (amountText.isNotEmpty)
              Text(amountText,
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 6,
              decoration: const InputDecoration(
                hintText: '请输入 6 位支付密码',
                counterText: '',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('密码校验通过（演示）')),
              );
            },
            child: const Text('确定'),
          ),
        ],
      ),
    );
  }
}
