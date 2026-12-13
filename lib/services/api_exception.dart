/// 面向用户的 API 异常。[userMessage] 可直接弹窗展示，无技术黑话。
class ApiException implements Exception {
  final String userMessage;
  final int? statusCode;

  const ApiException(this.userMessage, {this.statusCode});

  @override
  String toString() => userMessage;

  /// 根据 HTTP 状态码构造友好提示。
  factory ApiException.fromStatus(int? code) {
    switch (code) {
      case 401:
        return const ApiException(
          'API Key 无效或已过期，请到「API」配置里检查密钥。',
          statusCode: 401,
        );
      case 403:
        return const ApiException(
          '没有权限访问该接口，请检查 API Key 的权限范围。',
          statusCode: 403,
        );
      case 404:
        return const ApiException(
          '接口地址不存在，请检查 Base URL 和 API 路径是否填写正确。',
          statusCode: 404,
        );
      case 429:
        return const ApiException(
          '请求太频繁或额度已用完（429），请稍后再试或更换渠道。',
          statusCode: 429,
        );
      case 500:
      case 502:
      case 503:
        return ApiException(
          '服务方暂时不可用（$code），请稍后重试。',
          statusCode: code,
        );
      default:
        return ApiException(
          '网络请求失败（${code ?? '未知错误'}），请检查网络或接口配置。',
          statusCode: code,
        );
    }
  }
}
