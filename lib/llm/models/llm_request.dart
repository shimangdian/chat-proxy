import 'package:chat_proxy/features/chat/domain/chat_message.dart';
import 'package:chat_proxy/features/endpoints/domain/endpoint_config.dart';

class LlmRequest {
  const LlmRequest({
    required this.endpoint,
    required this.model,
    required this.messages,
    required this.options,
  });

  final EndpointConfig endpoint;
  final String model;
  final List<ChatMessage> messages;
  final ChatOptions options;
}

sealed class LlmStreamEvent {
  const LlmStreamEvent();
}

class LlmTextDelta extends LlmStreamEvent {
  const LlmTextDelta(this.text);

  final String text;
}

class LlmImagePart extends LlmStreamEvent {
  const LlmImagePart(this.uri, {this.mimeType});

  final Uri uri;
  final String? mimeType;
}

class LlmReasoningDelta extends LlmStreamEvent {
  const LlmReasoningDelta(this.text);

  final String text;
}

class LlmCompleted extends LlmStreamEvent {
  const LlmCompleted();
}

class LlmFailure extends LlmStreamEvent {
  const LlmFailure(this.message);

  final String message;
}
