enum ChatRole { user, assistant, system }

enum ChatMessageStatus { sending, streaming, completed, failed }

enum MessagePartType {
  text,
  markdown,
  reasoning,
  imageUrl,
  imageFile,
  imageBase64,
  videoFile,
  location,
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
    this.activeSkillIds = const <String>{},
  });

  final bool webSearchEnabled;
  final ReasoningEffort reasoningEffort;
  final bool showReasoning;
  final Set<String> activeSkillIds;

  bool get reasoningEnabled => reasoningEffort != ReasoningEffort.off;

  ChatOptions copyWith({
    bool? webSearchEnabled,
    ReasoningEffort? reasoningEffort,
    bool? showReasoning,
    Set<String>? activeSkillIds,
  }) {
    return ChatOptions(
      webSearchEnabled: webSearchEnabled ?? this.webSearchEnabled,
      reasoningEffort: reasoningEffort ?? this.reasoningEffort,
      showReasoning: showReasoning ?? this.showReasoning,
      activeSkillIds: activeSkillIds ?? this.activeSkillIds,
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
    required this.type,
    this.path,
    this.mimeType,
    this.latitude,
    this.longitude,
    this.summary,
  });

  final String id;
  final String name;
  final ComposerAttachmentType type;
  final String? path;
  final String? mimeType;
  final double? latitude;
  final double? longitude;
  final String? summary;
}

enum ComposerAttachmentType { image, video, location }

class QuotedMessage {
  const QuotedMessage({
    required this.id,
    required this.role,
    required this.previewText,
  });

  final String id;
  final ChatRole role;
  final String previewText;
}

class MessagePart {
  const MessagePart({
    required this.type,
    this.text,
    this.uri,
    this.mimeType,
    this.fileName,
    this.latitude,
    this.longitude,
  });

  final MessagePartType type;
  final String? text;
  final Uri? uri;
  final String? mimeType;
  final String? fileName;
  final double? latitude;
  final double? longitude;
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
    this.quotedMessage,
  });

  final String id;
  final ChatRole role;
  final List<MessagePart> parts;
  final DateTime createdAt;
  final ChatMessageStatus status;
  final String? model;
  final String? errorText;
  final QuotedMessage? quotedMessage;

  String get plainText {
    return parts
        .where((part) => part.text != null)
        .map((part) => part.text!)
        .join('\n\n');
  }

  bool get hasImagePart {
    return parts.any(
      (part) =>
          part.type == MessagePartType.imageFile ||
          part.type == MessagePartType.imageUrl,
    );
  }

  String get previewText {
    final text = plainText.trim();
    if (text.isNotEmpty) {
      return text.length > 90 ? '${text.substring(0, 90)}...' : text;
    }

    for (final part in parts) {
      switch (part.type) {
        case MessagePartType.imageFile:
        case MessagePartType.imageUrl:
        case MessagePartType.imageBase64:
          return '[图片]';
        case MessagePartType.videoFile:
          return '[视频]';
        case MessagePartType.location:
          return '[位置]';
        case MessagePartType.text:
        case MessagePartType.markdown:
        case MessagePartType.reasoning:
          continue;
      }
    }

    return '[消息]';
  }

  ChatMessage copyWith({
    List<MessagePart>? parts,
    ChatMessageStatus? status,
    String? model,
    String? errorText,
    QuotedMessage? quotedMessage,
  }) {
    return ChatMessage(
      id: id,
      role: role,
      parts: parts ?? this.parts,
      createdAt: createdAt,
      status: status ?? this.status,
      model: model ?? this.model,
      errorText: errorText ?? this.errorText,
      quotedMessage: quotedMessage ?? this.quotedMessage,
    );
  }
}
