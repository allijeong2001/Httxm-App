/// API 渠道配置。OpenAI 标准格式，base_url 由 UrlUtils 归一化后拼接。
/// [apiPath] 可为空；非空时作为自定义完整路径覆盖标准路径。
class ApiChannel {
  final String id;
  final String name;
  final String apiKey;
  final String baseUrl;
  final String apiPath;
  final String model;
  final bool enabled;

  const ApiChannel({
    required this.id,
    required this.name,
    required this.apiKey,
    required this.baseUrl,
    this.apiPath = '',
    required this.model,
    this.enabled = true,
  });

  ApiChannel copyWith({
    String? name,
    String? apiKey,
    String? baseUrl,
    String? apiPath,
    String? model,
    bool? enabled,
  }) =>
      ApiChannel(
        id: id,
        name: name ?? this.name,
        apiKey: apiKey ?? this.apiKey,
        baseUrl: baseUrl ?? this.baseUrl,
        apiPath: apiPath ?? this.apiPath,
        model: model ?? this.model,
        enabled: enabled ?? this.enabled,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'api_key': apiKey,
        'base_url': baseUrl,
        'api_path': apiPath,
        'model': model,
        'enabled': enabled ? 1 : 0,
      };

  factory ApiChannel.fromMap(Map<String, dynamic> map) => ApiChannel(
        id: map['id'] as String,
        name: map['name'] as String? ?? '',
        apiKey: map['api_key'] as String? ?? '',
        baseUrl: map['base_url'] as String? ?? '',
        apiPath: map['api_path'] as String? ?? '',
        model: map['model'] as String? ?? 'gpt-4o-mini',
        enabled: (map['enabled'] as int? ?? 1) == 1,
      );
}
