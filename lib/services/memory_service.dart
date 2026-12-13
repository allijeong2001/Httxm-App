import 'package:xiaoshouji/core/id_utils.dart';
import 'package:xiaoshouji/data/database/repositories/content_repository.dart';
import 'package:xiaoshouji/data/database/repositories/message_repository.dart';
import 'package:xiaoshouji/data/models/chat_message.dart';
import 'package:xiaoshouji/data/models/mask.dart';
import 'package:xiaoshouji/data/models/memory.dart';
import 'package:xiaoshouji/services/api_service.dart';

/// 记忆管理服务（落地附件 CWC / Conversation Working Context 方法论）：
///
/// 三条线严格分离，杜绝「摘要覆盖原始对话、记错还深信不疑」：
///  1. Recent Raw   —— 最近若干轮原始消息，原样进入上下文，绝不压缩
///  2. Exact Pins   —— 用户明确纠正/约定的关键事实，精确固定，优先于摘要
///  3. Summary      —— 更早历史的派生摘要（有损），带 sourceHash 可判定过期
///
/// 压缩触发不只看「固定 N 轮」，还看字符预算（对应 PDF「压缩不能只按固定轮数」）；
/// 每个 mask 独立一份，物理隔离。
class MemoryService {
  final MemoryRepository _memoryRepo = MemoryRepository();
  final MessageRepository _messageRepo = MessageRepository();

  /// 进入模型上下文的字符预算（粗略按中文 1 字 ≈ 1 单位）。
  static const int _recentCharBudget = 4000;

  /// 组装发给模型的上下文消息（OpenAI messages 数组）。
  Future<List<Map<String, dynamic>>> buildContext({
    required Mask mask,
    required String systemPrompt,
    required List<String> worldBookInjections,
    int recentWindow = 30,
  }) async {
    final messages = <Map<String, dynamic>>[
      {'role': 'system', 'content': systemPrompt},
      for (final injection in worldBookInjections)
        {'role': 'system', 'content': injection},
    ];

    final all = await _messageRepo.getMessages(mask.id, limit: 100000);
    final record = await _memoryRepo.get(mask.id);

    // ---- 第 2 层：精确锚点（最新纠正优先）----
    if (record != null && record.pinnedTexts.isNotEmpty) {
      final pinText = record.pinnedTexts
          .map((p) => '- $p')
          .join('\n');
      messages.add({
        'role': 'system',
        'content': '【必须记住的明确约定与纠正（优先级最高）】\n$pinText',
      });
    }

    // ---- 第 3 层：派生摘要（带来源，可判定过期）----
    final earlySource = _sourceOf(all, record?.upToMessageIndex ?? 0);
    if (record != null && record.summary.isNotEmpty) {
      final staleTag =
          record.isStaleAgainst(earlySource) ? '（来源已变化，仅供参考）' : '';
      messages.add({
        'role': 'system',
        'content': '【此前对话的长期记忆摘要$staleTag】\n${record.summary}',
      });
    }

    // ---- 第 1 层：Recent Raw（原始对话，动态预算裁剪）----
    final recent = _takeRecentWithinBudget(all, recentWindow);
    for (final msg in recent) {
      final text = msg.rawText ?? msg.content;
      if (text.isEmpty) continue;
      messages.add({
        'role': msg.isUser ? 'user' : 'assistant',
        'content': text,
      });
    }

    // ---- 触发压缩：固定轮数 OR 字符预算超限 ----
    final overBudget = _charCount(all) > _recentCharBudget * 3;
    final unsummarized =
        record == null ? all.length : all.length - record.upToMessageIndex;
    if (unsummarized >= mask.memorySummaryRounds || overBudget) {
      _summarizeAsync(mask, record, all);
    }
    return messages;
  }

  /// 从最新往前取窗口内的原始消息，同时受字符预算约束，返回正序。
  List<ChatMessage> _takeRecentWithinBudget(
    List<ChatMessage> all,
    int window,
  ) {
    final picked = <ChatMessage>[];
    var used = 0;
    for (var i = all.length - 1; i >= 0 && picked.length < window; i--) {
      final len = (all[i].rawText ?? all[i].content).length;
      if (used + len > _recentCharBudget && picked.isNotEmpty) break;
      picked.add(all[i]);
      used += len;
    }
    return picked.reversed.toList();
  }

  /// 生成某段历史的来源指纹（只取真正进入摘要的部分）。
  String _sourceOf(List<ChatMessage> all, int upTo) {
    final end = upTo.clamp(0, all.length).toInt();
    return MemoryRecord.computeHash(
      all.take(end).map((m) => m.rawText ?? m.content).join('|'),
    );
  }

  int _charCount(List<ChatMessage> all) =>
      all.fold(0, (n, m) => n + (m.rawText ?? m.content).length);

  /// 异步把旧消息压缩进摘要，并更新 pins / sourceHash（不阻塞本次回复）。
  void _summarizeAsync(Mask mask, MemoryRecord? record, List<ChatMessage> all) {
    final base = record ??
        MemoryRecord(
          id: IdUtils.prefixed('mem'),
          maskId: mask.id,
          summary: '',
          upToMessageIndex: 0,
          updatedAt: DateTime.now(),
        );
    final keepRecent = 10;
    final end = (all.length - keepRecent).clamp(0, all.length).toInt();
    final start = base.upToMessageIndex.clamp(0, end).toInt();
    if (start >= end) return;

    final toSummarize = all.sublist(start, end);
    final source = _sourceOf(all, end);
    // 来源未变化则无需重复总结（幂等，避免无谓消耗 token）。
    if (base.summary.isNotEmpty && base.sourceHash == source) return;

    Future(() async {
      final summarizer = _summarizer;
      if (summarizer == null) return;
      try {
        final transcript = toSummarize
            .map((m) =>
                '${m.isUser ? "用户" : mask.name}：${m.rawText ?? m.content}')
            .join('\n');
        final prompt =
            '请把下面的对话压缩成一段第三人称的长期记忆摘要，'
            '保留关键事实、人物关系、偏好、明确约定与纠正，丢弃寒暄。'
            '只输出摘要正文：\n\n$transcript';
        final newSummary = await summarizer(prompt, mask.summaryModel);
        final merged = base.summary.isEmpty
            ? newSummary
            : '${base.summary}\n$newSummary';

        // 精确锚点：从新摘要里抽取用户明确纠正/约定的句子（保守策略：整句含关键词）。
        final newPins = <String>[...base.pinnedTexts];
        for (final m in toSummarize) {
          final text = (m.rawText ?? m.content).trim();
          if (m.isUser && _isPinWorthy(text) && !newPins.contains(text)) {
            newPins.add(text);
            if (newPins.length >= 20) break; // 锚点上限，防止膨胀
          }
        }

        await _memoryRepo.upsert(MemoryRecord(
          id: base.id,
          maskId: mask.id,
          summary: merged.trim(),
          pinnedTexts: newPins,
          sourceHash: source,
          upToMessageIndex: end,
          updatedAt: DateTime.now(),
        ));
      } catch (_) {
        // 摘要失败不影响主流程：sourceHash 不变，下次会以 stale 状态重试。
      }
    });
  }

  /// 判断用户这句话是否值得作为精确锚点固定（明确的纠正/约定信号词）。
  bool _isPinWorthy(String text) {
    const signals = [
      '记住', '我不是', '不要', '别再', '改成', '其实', '其实我',
      '我喜欢', '我讨厌', '我是', '我叫', '我们约定', '以后',
    ];
    return text.length <= 80 && signals.any(text.contains);
  }

  /// 总结回调注入点，避免 MemoryService 直接依赖渠道仓库造成循环。
  Future<String> Function(String prompt, String? modelOverride)? _summarizer;
  void setSummarizer(
      Future<String> Function(String prompt, String? modelOverride) fn) {
    _summarizer = fn;
  }

  /// 取全部历史（导出 / 调试 / 日记生成用）。
  Future<List<ChatMessage>> allMessages(String maskId) =>
      _messageRepo.getMessages(maskId, limit: 100000);
}
