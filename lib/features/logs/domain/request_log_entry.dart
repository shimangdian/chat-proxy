class RequestLogEntry {
  const RequestLogEntry({
    required this.id,
    required this.createdAt,
    required this.endpointName,
    required this.method,
    required this.url,
    required this.requestHeaders,
    required this.requestBody,
    required this.responseStatusCode,
    required this.responseHeaders,
    required this.responseBody,
    required this.errorMessage,
    required this.durationMs,
    required this.transport,
  });

  final int id;
  final DateTime createdAt;
  final String endpointName;
  final String method;
  final String url;
  final String requestHeaders;
  final String requestBody;
  final int? responseStatusCode;
  final String? responseHeaders;
  final String? responseBody;
  final String? errorMessage;
  final int durationMs;
  final String transport;

  bool get isSuccess => errorMessage == null;

  factory RequestLogEntry.fromMap(Map<String, Object?> map) {
    return RequestLogEntry(
      id: map['id'] as int,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      endpointName: map['endpoint_name'] as String,
      method: map['method'] as String,
      url: map['url'] as String,
      requestHeaders: map['request_headers'] as String,
      requestBody: map['request_body'] as String,
      responseStatusCode: map['response_status_code'] as int?,
      responseHeaders: map['response_headers'] as String?,
      responseBody: map['response_body'] as String?,
      errorMessage: map['error_message'] as String?,
      durationMs: map['duration_ms'] as int? ?? 0,
      transport: map['transport'] as String? ?? 'http',
    );
  }
}

class RequestLogDraft {
  const RequestLogDraft({
    required this.createdAt,
    required this.endpointName,
    required this.method,
    required this.url,
    required this.requestHeaders,
    required this.requestBody,
    required this.responseStatusCode,
    required this.responseHeaders,
    required this.responseBody,
    required this.errorMessage,
    required this.durationMs,
    required this.transport,
  });

  final DateTime createdAt;
  final String endpointName;
  final String method;
  final String url;
  final String requestHeaders;
  final String requestBody;
  final int? responseStatusCode;
  final String? responseHeaders;
  final String? responseBody;
  final String? errorMessage;
  final int durationMs;
  final String transport;

  Map<String, Object?> toMap() {
    return {
      'created_at': createdAt.millisecondsSinceEpoch,
      'endpoint_name': endpointName,
      'method': method,
      'url': url,
      'request_headers': requestHeaders,
      'request_body': requestBody,
      'response_status_code': responseStatusCode,
      'response_headers': responseHeaders,
      'response_body': responseBody,
      'error_message': errorMessage,
      'duration_ms': durationMs,
      'transport': transport,
    };
  }
}
