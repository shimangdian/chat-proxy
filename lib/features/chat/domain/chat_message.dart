enum ChatRole { user, assistant, system }

enum ChatMessageStatus { sending, streaming, completed, failed }

enum MessagePartType {
  text,
  markdown,
  reasoning,
  imageUrl,
  imageFile,
  imageBase64,
}

enum ReasoningEffort { off, low, medium, high }

extension ReasoningEffortLabel on ReasoningEffort {
  String get label {
    return switch (this) {
      ReasoningEffort.off => '关闭',
      ReasoningEffort.low => '轻量',
      ReasoningEffort.medium => '标准',
      ReasoningEffort.high => '深度',
    };
  }

  String? get apiValue {
    return switch (this) {
      ReasoningEffort.off => null,
      ReasoningEffort.low => 'low',
      ReasoningEffort.medium => 'medium',
      ReasoningEffort.high => 'high',
    };
  }
}

class ChatOptions {
  const ChatOptions({
    this.webSearchEnabled = false,
    this.reasoningEffort = ReasoningEffort.off,
    this.showReasoning = true,
  });

  final bool webSearchEnabled;
  final ReasoningEffort reasoningEffort;
  final bool showReasoning;

  bool get reasoningEnabled => reasoningEffort != ReasoningEffort.off;

  ChatOptions copyWith({
    bool? webSearchEnabled,
    ReasoningEffort? reasoningEffort,
    bool? showReasoning,
  }) {
    return ChatOptions(
      webSearchEnabled: webSearchEnabled ?? this.webSearchEnabled,
      reasoningEffort: reasoningEffort ?? this.reasoningEffort,
      showReasoning: showReasoning ?? this.showReasoning,
    );
  }
}

class Conversation {
  const Conversation({
    required this.id,
    required this.title,
    required this.updatedAt,
    this.pinned = false,
  });

  final String id;
  final String title;
  final DateTime updatedAt;
  final bool pinned;

  Conversation copyWith({String? title, DateTime? updatedAt, bool? pinned}) {
    return Conversation(
      id: id,
      title: title ?? this.title,
      updatedAt: updatedAt ?? this.updatedAt,
      pinned: pinned ?? this.pinned,
    );
  }
}

class ComposerAttachment {
  const ComposerAttachment({
    required this.id,
    required this.name,
    required this.path,
    this.mimeType,
  });

  final String id;
  final String name;
  final String path;
  final String? mimeType;
}

class MessagePart {
  const MessagePart({required this.type, this.text, this.uri, this.mimeType});

  final MessagePartType type;
  final String? text;
  final Uri? uri;
  final String? mimeType;
}

class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.role,
    required this.parts,
    required this.createdAt,
    this.status = ChatMessageStatus.completed,
    this.model,
    this.errorText,
  });

  final String id;
  final ChatRole role;
  final List<MessagePart> parts;
  final DateTime createdAt;
  final ChatMessageStatus status;
  final String? model;
  final String? errorText;

  String get plainText {
    return parts
        .where((part) => part.text != null)
        .map((part) => part.text!)
        .join('\n\n');
  }

  ChatMessage copyWith({
    List<MessagePart>? parts,
    ChatMessageStatus? status,
    String? model,
    String? errorText,
  }) {
    return ChatMessage(
      id: id,
      role: role,
      parts: parts ?? this.parts,
      createdAt: createdAt,
      status: status ?? this.status,
      model: model ?? this.model,
      errorText: errorText ?? this.errorText,
    );
  }
}
