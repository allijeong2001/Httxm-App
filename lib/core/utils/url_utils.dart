/// URL 归一化与拼接工具。
///
/// 核心防坑目标：
///   用户可能填写 https://api.xxx.com、https://api.xxx.com/、
///   https://api.xxx.com/v1、https://api.xxx.com/v1/、
///   https://api.xxx.com/v1/chat/completions 等任意形式，
///   最终都必须且只能得到 https://api.xxx.com/v1/chat/completions，
///   绝不能出现 //v1、/v1/v1、/v1/v1/chat/completions 等重复。
///
/// 实现策略：先把已知「尾缀」全部剥离，得到一个干净 origin[/prefix]，
/// 再统一追加标准端点；整个过程是幂等的。
class UrlUtils {
  UrlUtils._();

  /// 需要在归一化时剥离的 OpenAI 端点尾缀（按从长到短匹配）。
  static final RegExp _endpointSuffix = RegExp(
    r'(?:/v1)?/chat/completions/?$',
    caseSensitive: false,
  );

  /// 需要剥离的版本尾缀，如 /v1、/v2 之类。这里只处理 v\d+。
  static final RegExp _versionSuffix = RegExp(
    r'/v\d+/?$',
    caseSensitive: false,
  );

  /// 所有连续斜杠（协议头里的 :// 除外）。
  static final RegExp _multiSlash = RegExp(r'(?<!:)//+');

  /// 去掉 URL 末尾所有斜杠。
  static String _trimTrailingSlash(String s) =>
      s.replaceAll(RegExp(r'/+$'), '');

  /// 归一化「基础地址」：
  ///   - 去除首尾空白
  ///   - 折叠路径中的重复斜杠
  ///   - 剥离 chat/completions 端点与 /vN 版本尾缀
  /// 返回形如 https://api.xxx.com 或 https://api.xxx.com/custom/prefix。
  static String normalizeBaseUrl(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return s;
    // 折叠重复斜杠，避免 //v1。
    s = s.replaceAllMapped(_multiSlash, (_) => '/');
    s = _trimTrailingSlash(s);
    // 先剥端点，再剥版本；循环两次以覆盖 /v1/chat/completions 叠加的情况。
    for (var i = 0; i < 2; i++) {
      final afterEndpoint = s.replaceFirst(_endpointSuffix, '');
      final afterVersion = _trimTrailingSlash(afterEndpoint)
          .replaceFirst(_versionSuffix, '');
      if (afterVersion == s) break;
      s = _trimTrailingSlash(afterVersion);
    }
    return _trimTrailingSlash(s);
  }

  /// 拼出标准的 /v1/chat/completions 完整地址。
  ///
  /// [customPath] 若非空，则视为用户自定义的「完整 API 路径」，
  /// 例如用户填 /api/v1/chat/completions，此时会基于 origin 拼接该路径，
  /// 并同样做重复斜杠清洗。留空则走标准 OpenAI 路径。
  static String buildChatCompletionsUrl(
    String rawBaseUrl, {
    String? customPath,
  }) {
    final base = normalizeBaseUrl(rawBaseUrl);
    if (base.isEmpty) return '';

    final path = (customPath ?? '').trim();
    if (path.isNotEmpty) {
      // 自定义路径：以 / 开头，折叠重复斜杠，拼到 origin 之后。
      var p = path.startsWith('/') ? path : '/$path';
      p = p.replaceAllMapped(_multiSlash, (_) => '/');
      return '$base${_trimTrailingSlash(p)}';
    }
    return '$base/v1/chat/completions';
  }

  /// 从任意输入中提取 origin（协议 + 主机 + 端口），用于展示。
  static String originOf(String raw) {
    final s = normalizeBaseUrl(raw);
    final uri = Uri.tryParse(s);
    if (uri == null || uri.host.isEmpty) return s;
    return '${uri.scheme}://${uri.host}${uri.port == 0 ? '' : ':${uri.port}'}';
  }
}
