import 'dart:convert';

class NewApiChannelImport {
  const NewApiChannelImport({required this.apiKey, required this.sourceUrl});

  factory NewApiChannelImport.parse(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('导入内容必须是 JSON 对象。');
    }

    final type = decoded['_type'];
    if (type != 'newapi_channel_conn') {
      throw const FormatException('仅支持导入 newapi_channel_conn 类型。');
    }

    final apiKey = decoded['key'];
    if (apiKey is! String || apiKey.trim().isEmpty) {
      throw const FormatException('导入内容缺少有效的 key。');
    }

    final rawUrl = decoded['url'];
    if (rawUrl is! String || rawUrl.trim().isEmpty) {
      throw const FormatException('导入内容缺少有效的 url。');
    }

    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null ||
        !uri.hasScheme ||
        uri.host.trim().isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw const FormatException('导入内容里的 url 不是有效的 HTTP 地址。');
    }

    return NewApiChannelImport(apiKey: apiKey.trim(), sourceUrl: uri);
  }

  final String apiKey;
  final Uri sourceUrl;

  String get endpointName => primaryDomainFromHost(sourceUrl.host);

  Uri get endpointBaseUrl {
    final normalizedPath = _normalizePath(sourceUrl.path);
    return sourceUrl.replace(path: normalizedPath, query: null, fragment: null);
  }

  static String primaryDomainFromHost(String host) {
    final normalizedHost = host.trim().toLowerCase();
    if (normalizedHost.isEmpty ||
        normalizedHost == 'localhost' ||
        RegExp(r'^\d{1,3}(\.\d{1,3}){3}$').hasMatch(normalizedHost) ||
        normalizedHost.contains(':')) {
      return normalizedHost;
    }

    final parts = normalizedHost
        .split('.')
        .where((segment) => segment.isNotEmpty)
        .toList();
    if (parts.length <= 2) {
      return normalizedHost;
    }
    return parts.sublist(parts.length - 2).join('.');
  }

  static String _normalizePath(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty || trimmed == '/') {
      return '/v1';
    }

    final normalized = trimmed.endsWith('/')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
    return normalized.isEmpty ? '/v1' : normalized;
  }
}
