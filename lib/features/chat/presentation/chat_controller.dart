import 'dart:async';

import 'package:chat_proxy/features/chat/domain/chat_message.dart';
import 'package:chat_proxy/features/endpoints/domain/endpoint_config.dart';
import 'package:chat_proxy/llm/adapters/llm_adapter_registry.dart';
import 'package:chat_proxy/llm/models/llm_request.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final chatControllerProvider = NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);

class ChatState {
  const ChatState({
    required this.conversations,
    required this.selectedConversationId,
    required this.messagesByConversation,
    this.composerText = '',
    this.attachments = const [],
    this.options = const ChatOptions(),
    this.isStreaming = false,
  });

  final List<Conversation> conversations;
  final String selectedConversationId;
  final Map<String, List<ChatMessage>> messagesByConversation;
  final String composerText;
  final List<ComposerAttachment> attachments;
  final ChatOptions options;
  final bool isStreaming;

  Conversation get selectedConversation {
    return conversations.firstWhere(
      (conversation) => conversation.id == selectedConversationId,
    );
  }

  List<ChatMessage> get currentMessages {
    return messagesByConversation[selectedConversationId] ?? const [];
  }

  ChatState copyWith({
    List<Conversation>? conversations,
    String? selectedConversationId,
    Map<String, List<ChatMessage>>? messagesByConversation,
    String? composerText,
    List<ComposerAttachment>? attachments,
    ChatOptions? options,
    bool? isStreaming,
  }) {
    return ChatState(
      conversations: conversations ?? this.conversations,
      selectedConversationId:
          selectedConversationId ?? this.selectedConversationId,
      messagesByConversation:
          messagesByConversation ?? this.messagesByConversation,
      composerText: composerText ?? this.composerText,
      attachments: attachments ?? this.attachments,
      options: options ?? this.options,
      isStreaming: isStreaming ?? this.isStreaming,
    );
  }
}

class ChatController extends Notifier<ChatState> {
  @override
  ChatState build() {
    final now = DateTime.now();
    final firstConversation = Conversation(
      id: 'welcome',
      title: '新的多模型会话',
      updatedAt: now,
      pinned: true,
    );

    final welcomeMessage = ChatMessage(
      id: 'welcome-assistant',
      role: ChatRole.assistant,
      createdAt: now,
      model: 'gpt-4.1-mini',
      parts: const [
        MessagePart(
          type: MessagePartType.markdown,
          text: '''
你好，我是 Chat Proxy 的本地开发预览。

- 支持多端点和模型切换
- 支持 Markdown、代码块和表格
- 支持图片附件输入与图片消息展示

```dart
final message = '下一步接入真实 LLM adapter';
```
''',
        ),
      ],
    );

    return ChatState(
      conversations: [firstConversation],
      selectedConversationId: firstConversation.id,
      messagesByConversation: {
        firstConversation.id: [welcomeMessage],
      },
    );
  }

  void selectConversation(String conversationId) {
    state = state.copyWith(selectedConversationId: conversationId);
  }

  void startNewConversation() {
    final now = DateTime.now();
    final conversation = Conversation(
      id: now.microsecondsSinceEpoch.toString(),
      title: '新会话',
      updatedAt: now,
    );

    state = state.copyWith(
      conversations: [conversation, ...state.conversations],
      selectedConversationId: conversation.id,
      messagesByConversation: {
        ...state.messagesByConversation,
        conversation.id: const [],
      },
      composerText: '',
      attachments: const [],
      options: state.options,
    );
  }

  void updateComposer(String value) {
    state = state.copyWith(composerText: value);
  }

  void addAttachment(ComposerAttachment attachment) {
    state = state.copyWith(attachments: [...state.attachments, attachment]);
  }

  void removeAttachment(String id) {
    state = state.copyWith(
      attachments: state.attachments
          .where((attachment) => attachment.id != id)
          .toList(),
    );
  }

  void setWebSearchEnabled(bool value) {
    state = state.copyWith(
      options: state.options.copyWith(webSearchEnabled: value),
    );
  }

  void setReasoningEffort(ReasoningEffort effort) {
    state = state.copyWith(
      options: state.options.copyWith(reasoningEffort: effort),
    );
  }

  void setShowReasoning(bool value) {
    state = state.copyWith(
      options: state.options.copyWith(showReasoning: value),
    );
  }

  Future<void> sendMessage(EndpointConfig endpoint) async {
    final text = state.composerText.trim();
    if (text.isEmpty && state.attachments.isEmpty) {
      return;
    }

    final now = DateTime.now();
    final userParts = <MessagePart>[
      if (text.isNotEmpty)
        MessagePart(type: MessagePartType.markdown, text: text),
      for (final attachment in state.attachments)
        MessagePart(
          type: MessagePartType.imageFile,
          uri: Uri.file(attachment.path),
          mimeType: attachment.mimeType,
        ),
    ];

    final userMessage = ChatMessage(
      id: 'user-${now.microsecondsSinceEpoch}',
      role: ChatRole.user,
      parts: userParts,
      createdAt: now,
      status: ChatMessageStatus.completed,
      model: endpoint.defaultModel,
    );

    final assistantMessage = ChatMessage(
      id: 'assistant-${now.microsecondsSinceEpoch}',
      role: ChatRole.assistant,
      parts: const [MessagePart(type: MessagePartType.markdown, text: '')],
      createdAt: now,
      status: ChatMessageStatus.streaming,
      model: endpoint.defaultModel,
    );

    final requestMessages = [
      ...state.currentMessages.where(
        (message) => !message.id.startsWith('welcome'),
      ),
      userMessage,
    ];

    final currentMessages = [
      ...state.currentMessages,
      userMessage,
      assistantMessage,
    ];
    state = state.copyWith(
      messagesByConversation: {
        ...state.messagesByConversation,
        state.selectedConversationId: currentMessages,
      },
      conversations: _touchSelectedConversation(_titleFromText(text)),
      composerText: '',
      attachments: const [],
      options: state.options,
      isStreaming: true,
    );

    await _streamAssistantResponse(
      endpoint: endpoint,
      assistantMessageId: assistantMessage.id,
      requestMessages: requestMessages,
    );
  }

  void stopStreaming() {
    state = state.copyWith(isStreaming: false);
    _replaceMessageStatus(ChatMessageStatus.completed);
  }

  Future<void> _streamAssistantResponse({
    required EndpointConfig endpoint,
    required String assistantMessageId,
    required List<ChatMessage> requestMessages,
  }) async {
    final adapter = ref
        .read(llmAdapterRegistryProvider)
        .adapterFor(endpoint.providerType);
    final buffer = StringBuffer();

    try {
      final request = LlmRequest(
        endpoint: endpoint,
        model: endpoint.defaultModel,
        messages: requestMessages,
        options: state.options,
      );

      await for (final event in adapter.sendMessage(request)) {
        if (!state.isStreaming) {
          return;
        }

        switch (event) {
          case LlmTextDelta(:final text):
            buffer.write(text);
            _replaceMessageParts(
              assistantMessageId,
              buffer.toString(),
              ChatMessageStatus.streaming,
            );
          case LlmImagePart(:final uri, :final mimeType):
            _appendImagePart(assistantMessageId, uri, mimeType);
          case LlmReasoningDelta(:final text):
            if (state.options.showReasoning) {
              _appendReasoningPart(assistantMessageId, text);
            }
          case LlmCompleted():
            _replaceMessageParts(
              assistantMessageId,
              buffer.toString(),
              ChatMessageStatus.completed,
            );
            state = state.copyWith(isStreaming: false);
            return;
          case LlmFailure(:final message):
            _markMessageFailed(assistantMessageId, message);
            return;
        }
      }

      _replaceMessageParts(
        assistantMessageId,
        buffer.toString(),
        ChatMessageStatus.completed,
      );
      state = state.copyWith(isStreaming: false);
    } on Object catch (error) {
      _markMessageFailed(assistantMessageId, _friendlyError(error));
    }
  }

  void _replaceMessageParts(
    String messageId,
    String text,
    ChatMessageStatus status,
  ) {
    final messages = state.currentMessages.map((message) {
      if (message.id != messageId) {
        return message;
      }
      return message.copyWith(
        status: status,
        parts: [
          ...message.parts.where(
            (part) => part.type == MessagePartType.reasoning,
          ),
          MessagePart(type: MessagePartType.markdown, text: text),
        ],
      );
    }).toList();

    state = state.copyWith(
      messagesByConversation: {
        ...state.messagesByConversation,
        state.selectedConversationId: messages,
      },
    );
  }

  void _replaceMessageStatus(ChatMessageStatus status) {
    final messages = state.currentMessages.map((message) {
      if (message.status != ChatMessageStatus.streaming) {
        return message;
      }
      return message.copyWith(status: status);
    }).toList();

    state = state.copyWith(
      messagesByConversation: {
        ...state.messagesByConversation,
        state.selectedConversationId: messages,
      },
    );
  }

  void _appendImagePart(String messageId, Uri uri, String? mimeType) {
    final messages = state.currentMessages.map((message) {
      if (message.id != messageId) {
        return message;
      }
      return message.copyWith(
        status: ChatMessageStatus.streaming,
        parts: [
          ...message.parts.where(
            (part) => part.text != null && part.text!.isNotEmpty,
          ),
          MessagePart(
            type: MessagePartType.imageUrl,
            uri: uri,
            mimeType: mimeType,
          ),
        ],
      );
    }).toList();

    state = state.copyWith(
      messagesByConversation: {
        ...state.messagesByConversation,
        state.selectedConversationId: messages,
      },
    );
  }

  void _appendReasoningPart(String messageId, String text) {
    if (text.isEmpty) {
      return;
    }

    final messages = state.currentMessages.map((message) {
      if (message.id != messageId) {
        return message;
      }

      final parts = [...message.parts];
      final reasoningIndex = parts.indexWhere(
        (part) => part.type == MessagePartType.reasoning,
      );
      if (reasoningIndex == -1) {
        parts.insert(
          0,
          MessagePart(type: MessagePartType.reasoning, text: text),
        );
      } else {
        final current = parts[reasoningIndex];
        parts[reasoningIndex] = MessagePart(
          type: MessagePartType.reasoning,
          text: '${current.text ?? ''}$text',
        );
      }

      return message.copyWith(
        status: ChatMessageStatus.streaming,
        parts: parts,
      );
    }).toList();

    state = state.copyWith(
      messagesByConversation: {
        ...state.messagesByConversation,
        state.selectedConversationId: messages,
      },
    );
  }

  void _markMessageFailed(String messageId, String errorText) {
    final messages = state.currentMessages.map((message) {
      if (message.id != messageId) {
        return message;
      }
      return message.copyWith(
        status: ChatMessageStatus.failed,
        errorText: errorText,
        parts: [
          MessagePart(type: MessagePartType.markdown, text: '发送失败：$errorText'),
        ],
      );
    }).toList();

    state = state.copyWith(
      isStreaming: false,
      messagesByConversation: {
        ...state.messagesByConversation,
        state.selectedConversationId: messages,
      },
    );
  }

  String _friendlyError(Object error) {
    final text = error.toString();
    if (text.contains('API Key')) {
      return '此端点还没有配置 API Key，请先到端点设置中保存密钥。';
    }
    if (text.contains('SocketException')) {
      return '网络连接失败，请检查设备网络或 API 端点。';
    }
    return text.replaceFirst('Exception: ', '');
  }

  List<Conversation> _touchSelectedConversation(String? title) {
    final now = DateTime.now();
    final updated = state.selectedConversation.copyWith(
      title: title ?? state.selectedConversation.title,
      updatedAt: now,
    );
    final rest = state.conversations.where(
      (conversation) => conversation.id != updated.id,
    );
    return [updated, ...rest];
  }

  String? _titleFromText(String text) {
    if (text.isEmpty || state.currentMessages.isNotEmpty) {
      return null;
    }
    return text.length <= 22 ? text : '${text.substring(0, 22)}...';
  }
}
