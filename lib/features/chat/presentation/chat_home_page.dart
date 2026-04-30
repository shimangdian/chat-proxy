import 'dart:io';

import 'package:chat_proxy/core/services/local_asset_service.dart';
import 'package:chat_proxy/core/services/voice_playback_service.dart';
import 'package:chat_proxy/features/chat/domain/chat_message.dart';
import 'package:chat_proxy/features/chat/presentation/chat_controller.dart';
import 'package:chat_proxy/features/endpoints/domain/endpoint_config.dart';
import 'package:chat_proxy/features/endpoints/presentation/endpoints_controller.dart';
import 'package:chat_proxy/features/voice/presentation/voice_settings_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as speech_to_text;

class ChatHomePage extends ConsumerWidget {
  const ChatHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatState = ref.watch(chatControllerProvider);
    final endpoints = ref.watch(endpointsControllerProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 840;
    ref.listen(chatControllerProvider, (previous, next) {
      final settings = ref.read(voiceSettingsControllerProvider);
      if (!settings.autoSpeakAssistant) {
        return;
      }
      final message = _completedAssistantMessage(previous, next);
      if (message == null) {
        return;
      }
      ref.read(voicePlaybackServiceProvider).speak(message.plainText, settings);
    });

    final conversationList = _ConversationList(
      conversations: chatState.conversations,
      selectedId: chatState.selectedConversationId,
      onSelect: (id) {
        ref.read(chatControllerProvider.notifier).selectConversation(id);
        if (!isWide) {
          Navigator.of(context).maybePop();
        }
      },
      onNewChat: ref.read(chatControllerProvider.notifier).startNewConversation,
    );

    return Scaffold(
      drawer: isWide ? null : Drawer(child: SafeArea(child: conversationList)),
      appBar: AppBar(
        titleSpacing: 0,
        title: _ModelSelector(endpointState: endpoints),
        actions: [
          IconButton(
            tooltip: '端点设置',
            onPressed: () => context.pushNamed('endpoints'),
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      body: SafeArea(
        child: Row(
          children: [
            if (isWide)
              SizedBox(
                width: 304,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    border: Border(
                      right: BorderSide(
                        color: Theme.of(context).colorScheme.outlineVariant,
                      ),
                    ),
                  ),
                  child: conversationList,
                ),
              ),
            Expanded(
              child: _ChatPane(
                messages: chatState.currentMessages,
                attachments: chatState.attachments,
                pendingQuote: chatState.pendingQuote,
                isStreaming: chatState.isStreaming,
                options: chatState.options,
                endpoint: endpoints.activeEndpoint,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

ChatMessage? _completedAssistantMessage(ChatState? previous, ChatState next) {
  if (previous == null) {
    return null;
  }

  final previousMessages = {
    for (final message in previous.currentMessages) message.id: message,
  };
  for (final message in next.currentMessages.reversed) {
    final wasCompleted =
        previousMessages[message.id]?.status == ChatMessageStatus.completed;
    if (message.role == ChatRole.assistant &&
        !message.id.startsWith('welcome') &&
        message.status == ChatMessageStatus.completed &&
        !wasCompleted &&
        message.plainText.trim().isNotEmpty) {
      return message;
    }
  }
  return null;
}

class _ModelSelector extends ConsumerWidget {
  const _ModelSelector({required this.endpointState});

  final EndpointState endpointState;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final endpoint = endpointState.activeEndpoint;
    return MenuAnchor(
      builder: (context, controller, child) {
        return TextButton.icon(
          onPressed: () =>
              controller.isOpen ? controller.close() : controller.open(),
          icon: const Icon(Icons.hub_outlined),
          label: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: Text(
              '${endpoint.defaultModel} · ${endpoint.name}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
      menuChildren: [
        for (final item in endpointState.endpoints)
          MenuItemButton(
            leadingIcon: Icon(
              item.id == endpoint.id ? Icons.check : Icons.hub_outlined,
            ),
            onPressed: () {
              ref
                  .read(endpointsControllerProvider.notifier)
                  .setActiveEndpoint(item.id);
            },
            child: Text('${item.defaultModel} · ${item.name}'),
          ),
      ],
    );
  }
}

class _ConversationList extends StatelessWidget {
  const _ConversationList({
    required this.conversations,
    required this.selectedId,
    required this.onSelect,
    required this.onNewChat,
  });

  final List<Conversation> conversations;
  final String selectedId;
  final ValueChanged<String> onSelect;
  final VoidCallback onNewChat;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Chat Proxy',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton.filled(
                tooltip: '新建会话',
                onPressed: onNewChat,
                icon: const Icon(Icons.add),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: TextField(
            decoration: const InputDecoration(
              labelText: '搜索会话',
              prefixIcon: Icon(Icons.search),
            ),
            minLines: 1,
            maxLines: 1,
          ),
        ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            itemCount: conversations.length,
            separatorBuilder: (context, index) => const SizedBox(height: 4),
            itemBuilder: (context, index) {
              final conversation = conversations[index];
              final selected = conversation.id == selectedId;
              return ListTile(
                selected: selected,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                leading: Icon(
                  conversation.pinned
                      ? Icons.push_pin_outlined
                      : Icons.chat_bubble_outline,
                ),
                title: Text(
                  conversation.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(_formatTime(conversation.updatedAt)),
                onTap: () => onSelect(conversation.id),
              );
            },
          ),
        ),
      ],
    );
  }

  String _formatTime(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class _ChatPane extends ConsumerWidget {
  const _ChatPane({
    required this.messages,
    required this.attachments,
    required this.pendingQuote,
    required this.isStreaming,
    required this.options,
    required this.endpoint,
  });

  final List<ChatMessage> messages;
  final List<ComposerAttachment> attachments;
  final QuotedMessage? pendingQuote;
  final bool isStreaming;
  final ChatOptions options;
  final EndpointConfig endpoint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        Expanded(
          child: messages.isEmpty
              ? const _EmptyChat()
              : ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[messages.length - index - 1];
                    return _MessageBubble(message: message);
                  },
                ),
        ),
        _Composer(
          attachments: attachments,
          pendingQuote: pendingQuote,
          isStreaming: isStreaming,
          options: options,
          endpoint: endpoint,
        ),
      ],
    );
  }
}

class _EmptyChat extends StatelessWidget {
  const _EmptyChat();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.auto_awesome,
                size: 40,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                '开始一个多模型会话',
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '输入问题、添加图片，或切换到不同 API 端点。',
                style: Theme.of(context).textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MessageBubble extends ConsumerWidget {
  const _MessageBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isUser = message.role == ChatRole.user;
    final colorScheme = Theme.of(context).colorScheme;
    final bubbleColor = isUser
        ? colorScheme.primaryContainer
        : colorScheme.surface;
    final alignment = isUser ? Alignment.centerRight : Alignment.centerLeft;

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: FractionallySizedBox(
          widthFactor: MediaQuery.sizeOf(context).width < 700 ? 0.86 : null,
          alignment: alignment,
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 6),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: bubbleColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isUser ? Colors.transparent : colorScheme.outlineVariant,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (message.quotedMessage != null)
                  _QuotedMessagePreview(quote: message.quotedMessage!),
                for (final part in message.parts)
                  _MessagePartView(
                    message: message,
                    part: part,
                    isUser: isUser,
                  ),
                if (message.status == ChatMessageStatus.streaming) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    minHeight: 2,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ],
                if (message.status == ChatMessageStatus.failed)
                  _MessageError(errorText: message.errorText),
                const SizedBox(height: 4),
                _MessageActions(message: message),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuotedMessagePreview extends StatelessWidget {
  const _QuotedMessagePreview({required this.quote});

  final QuotedMessage quote;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(8),
        border: Border(left: BorderSide(color: colorScheme.primary, width: 3)),
      ),
      child: Text(
        quote.previewText,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodySmall,
      ),
    );
  }
}

class _MessageError extends StatelessWidget {
  const _MessageError({this.errorText});

  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(Icons.error_outline, size: 18, color: colorScheme.error),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              errorText ?? '发送失败',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colorScheme.error),
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageActions extends ConsumerWidget {
  const _MessageActions({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        IconButton(
          tooltip: '引用',
          visualDensity: VisualDensity.compact,
          onPressed: () {
            ref.read(chatControllerProvider.notifier).quoteMessage(message);
          },
          icon: const Icon(Icons.reply_outlined, size: 18),
        ),
        IconButton(
          tooltip: '复制文本',
          visualDensity: VisualDensity.compact,
          onPressed: message.plainText.trim().isEmpty
              ? null
              : () => _copyMessageText(context, message),
          icon: const Icon(Icons.copy_outlined, size: 18),
        ),
        if (message.role == ChatRole.assistant)
          IconButton(
            tooltip: '朗读',
            visualDensity: VisualDensity.compact,
            onPressed: message.plainText.trim().isEmpty
                ? null
                : () => _speak(context, ref, message.plainText),
            icon: const Icon(Icons.record_voice_over_outlined, size: 18),
          ),
      ],
    );
  }

  Future<void> _copyMessageText(
    BuildContext context,
    ChatMessage message,
  ) async {
    await Clipboard.setData(ClipboardData(text: message.plainText));
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('消息文本已复制')));
  }

  Future<void> _speak(BuildContext context, WidgetRef ref, String text) async {
    await ref
        .read(voicePlaybackServiceProvider)
        .speak(text, ref.read(voiceSettingsControllerProvider));
  }
}

class _MessagePartView extends ConsumerWidget {
  const _MessagePartView({
    required this.message,
    required this.part,
    required this.isUser,
  });

  final ChatMessage message;
  final MessagePart part;
  final bool isUser;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return switch (part.type) {
      MessagePartType.imageFile => _ImagePart(
        uri: part.uri,
        mimeType: part.mimeType,
        fileName: part.fileName,
      ),
      MessagePartType.imageUrl => _ImagePart(
        uri: part.uri,
        mimeType: part.mimeType,
        fileName: part.fileName,
      ),
      MessagePartType.videoFile => _VideoPart(part: part),
      MessagePartType.location => _LocationPart(part: part),
      MessagePartType.reasoning => _ReasoningPart(text: part.text ?? ''),
      MessagePartType.markdown ||
      MessagePartType.text ||
      MessagePartType.imageBase64 => MarkdownBody(
        data: part.text ?? '',
        selectable: true,
        styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
          p: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: isUser
                ? Theme.of(context).colorScheme.onPrimaryContainer
                : Theme.of(context).colorScheme.onSurface,
          ),
          codeblockDecoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    };
  }
}

class _ReasoningPart extends StatelessWidget {
  const _ReasoningPart({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    if (text.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          leading: Icon(
            Icons.psychology_alt_outlined,
            color: colorScheme.primary,
          ),
          title: Text('思考过程', style: Theme.of(context).textTheme.labelLarge),
          subtitle: const Text('仅展示模型明确返回的可见 reasoning 内容'),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: SelectableText(
                text,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImagePart extends ConsumerWidget {
  const _ImagePart({required this.uri, this.mimeType, this.fileName});

  final Uri? uri;
  final String? mimeType;
  final String? fileName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (uri == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: uri!.scheme == 'file'
                  ? Image.file(
                      File(uri!.toFilePath()),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const _ImageErrorPlaceholder();
                      },
                    )
                  : Image.network(
                      uri.toString(),
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return const _ImageErrorPlaceholder();
                      },
                    ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: IconButton.filledTonal(
              tooltip: '保存图片到本地',
              onPressed: () => _saveImage(context, ref),
              icon: const Icon(Icons.download_outlined),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveImage(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = await ref
          .read(localAssetServiceProvider)
          .saveImageFromUri(uri!, suggestedName: fileName, mimeType: mimeType);
      if (!context.mounted) {
        return;
      }
      messenger.showSnackBar(SnackBar(content: Text('图片已保存：${saved.path}')));
    } on Object catch (error) {
      if (!context.mounted) {
        return;
      }
      messenger.showSnackBar(SnackBar(content: Text('图片保存失败：$error')));
    }
  }
}

class _VideoPart extends StatelessWidget {
  const _VideoPart({required this.part});

  final MessagePart part;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.videocam_outlined),
        title: Text(part.fileName ?? '视频附件'),
        subtitle: Text(part.text ?? part.uri?.path ?? ''),
      ),
    );
  }
}

class _LocationPart extends StatelessWidget {
  const _LocationPart({required this.part});

  final MessagePart part;

  @override
  Widget build(BuildContext context) {
    final coordinate = part.latitude == null || part.longitude == null
        ? part.text ?? '位置'
        : '${part.latitude}, ${part.longitude}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.location_on_outlined),
        title: Text(part.text ?? '共享位置'),
        subtitle: Text(coordinate),
      ),
    );
  }
}

class _ImageErrorPlaceholder extends StatelessWidget {
  const _ImageErrorPlaceholder();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: const Center(child: Icon(Icons.broken_image_outlined)),
    );
  }
}

class _Composer extends ConsumerStatefulWidget {
  const _Composer({
    required this.attachments,
    required this.pendingQuote,
    required this.isStreaming,
    required this.options,
    required this.endpoint,
  });

  final List<ComposerAttachment> attachments;
  final QuotedMessage? pendingQuote;
  final bool isStreaming;
  final ChatOptions options;
  final EndpointConfig endpoint;

  @override
  ConsumerState<_Composer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<_Composer> {
  final _controller = TextEditingController();
  final _imagePicker = ImagePicker();
  final _speech = speech_to_text.SpeechToText();
  bool _isListening = false;

  @override
  void dispose() {
    _controller.dispose();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canSend =
        _controller.text.trim().isNotEmpty || widget.attachments.isNotEmpty;
    final colorScheme = Theme.of(context).colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          12,
          10,
          12,
          12 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _ComposerOptionsBar(
              options: widget.options,
              endpoint: widget.endpoint,
            ),
            if (widget.pendingQuote != null)
              _PendingQuoteBar(quote: widget.pendingQuote!),
            if (widget.attachments.isNotEmpty)
              SizedBox(
                height: 72,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: widget.attachments.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final attachment = widget.attachments[index];
                    return _AttachmentPreview(attachment: attachment);
                  },
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                _AttachmentMenu(
                  onPickImage: _pickImage,
                  onPickVideo: _pickVideo,
                  onShareLocation: _shareLocation,
                  onPasteText: _pasteText,
                ),
                IconButton(
                  tooltip: _isListening ? '停止语音输入' : '语音输入',
                  onPressed: _toggleVoiceInput,
                  icon: Icon(
                    _isListening ? Icons.mic : Icons.mic_none_outlined,
                  ),
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 6,
                    textInputAction: TextInputAction.newline,
                    onChanged: _updateComposer,
                    decoration: const InputDecoration(
                      labelText: '输入消息',
                      hintText: '询问、粘贴 Markdown，或添加图片',
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: widget.isStreaming ? '停止生成' : '发送',
                  onPressed: widget.isStreaming
                      ? ref.read(chatControllerProvider.notifier).stopStreaming
                      : canSend
                      ? () {
                          ref
                              .read(chatControllerProvider.notifier)
                              .sendMessage(widget.endpoint);
                          _controller.clear();
                          setState(() {});
                        }
                      : null,
                  icon: Icon(
                    widget.isStreaming ? Icons.stop : Icons.arrow_upward,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _updateComposer(String value) {
    setState(() {});
    ref.read(chatControllerProvider.notifier).updateComposer(value);
  }

  Future<void> _pickImage() async {
    if (!widget.endpoint.capabilities.contains(ModelCapability.vision)) {
      _showMessage('当前模型不支持图片输入，请切换到带 vision 标签的模型。');
      return;
    }

    final image = await _imagePicker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 2048,
      imageQuality: 88,
    );
    if (image == null) {
      return;
    }

    ref
        .read(chatControllerProvider.notifier)
        .addAttachment(
          ComposerAttachment(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            name: image.name,
            type: ComposerAttachmentType.image,
            path: image.path,
            mimeType: image.mimeType,
          ),
        );
  }

  Future<void> _pickVideo() async {
    if (!widget.endpoint.capabilities.contains(ModelCapability.videoInput)) {
      _showMessage('当前模型不支持视频输入。');
      return;
    }

    final video = await _imagePicker.pickVideo(source: ImageSource.camera);
    if (video == null) {
      return;
    }

    ref
        .read(chatControllerProvider.notifier)
        .addAttachment(
          ComposerAttachment(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            name: video.name,
            type: ComposerAttachmentType.video,
            path: video.path,
            mimeType: video.mimeType,
            summary: '视频附件：${video.name}',
          ),
        );
  }

  Future<void> _shareLocation() async {
    if (!widget.endpoint.capabilities.contains(ModelCapability.location)) {
      _showMessage('当前模型未开启位置能力。');
      return;
    }

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showMessage('定位服务未开启。');
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      _showMessage('未获得定位权限。');
      return;
    }

    final position = await Geolocator.getCurrentPosition();
    final summary =
        '当前位置：${position.latitude.toStringAsFixed(6)}, ${position.longitude.toStringAsFixed(6)}';
    ref
        .read(chatControllerProvider.notifier)
        .addAttachment(
          ComposerAttachment(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            name: '当前位置',
            type: ComposerAttachmentType.location,
            latitude: position.latitude,
            longitude: position.longitude,
            summary: summary,
          ),
        );
  }

  Future<void> _pasteText() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty) {
      _showMessage('剪贴板没有可粘贴的文本。');
      return;
    }

    final nextText = _controller.text.isEmpty
        ? text
        : '${_controller.text}\n$text';
    _controller.text = nextText;
    _controller.selection = TextSelection.collapsed(offset: nextText.length);
    _updateComposer(nextText);
  }

  Future<void> _toggleVoiceInput() async {
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }

    final available = await _speech.initialize();
    if (!available) {
      _showMessage('语音输入初始化失败，请检查麦克风权限。');
      return;
    }

    setState(() => _isListening = true);
    await _speech.listen(
      localeId: ref.read(voiceSettingsControllerProvider).speechLocaleId,
      onResult: (result) {
        _controller.text = result.recognizedWords;
        _controller.selection = TextSelection.collapsed(
          offset: _controller.text.length,
        );
        _updateComposer(_controller.text);
        if (result.finalResult) {
          setState(() => _isListening = false);
        }
      },
    );
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
}

class _AttachmentMenu extends StatelessWidget {
  const _AttachmentMenu({
    required this.onPickImage,
    required this.onPickVideo,
    required this.onShareLocation,
    required this.onPasteText,
  });

  final VoidCallback onPickImage;
  final VoidCallback onPickVideo;
  final VoidCallback onShareLocation;
  final VoidCallback onPasteText;

  @override
  Widget build(BuildContext context) {
    return MenuAnchor(
      builder: (context, controller, child) {
        return IconButton(
          tooltip: '添加内容',
          onPressed: () =>
              controller.isOpen ? controller.close() : controller.open(),
          icon: const Icon(Icons.add_circle_outline),
        );
      },
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(Icons.add_photo_alternate_outlined),
          onPressed: onPickImage,
          child: const Text('图片'),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.videocam_outlined),
          onPressed: onPickVideo,
          child: const Text('视频'),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.location_on_outlined),
          onPressed: onShareLocation,
          child: const Text('位置'),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.content_paste_outlined),
          onPressed: onPasteText,
          child: const Text('粘贴文本'),
        ),
      ],
    );
  }
}

class _ComposerOptionsBar extends ConsumerWidget {
  const _ComposerOptionsBar({required this.options, required this.endpoint});

  final ChatOptions options;
  final EndpointConfig endpoint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final endpointState = ref.watch(endpointsControllerProvider);
    final enabledSkills = [
      for (final skill in endpointState.globalSkills)
        if (skill.enabled) _SkillChipData('global:${skill.id}', skill),
      for (final skill in endpoint.skills)
        if (skill.enabled)
          _SkillChipData('endpoint:${endpoint.id}:${skill.id}', skill),
    ];
    final selectedSkillIds = options.activeSkillIds.isEmpty
        ? enabledSkills.map((item) => item.key).toSet()
        : options.activeSkillIds;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            FilterChip(
              avatar: const Icon(Icons.public, size: 18),
              label: const Text('联网搜索'),
              selected: options.webSearchEnabled,
              onSelected: (value) {
                ref
                    .read(chatControllerProvider.notifier)
                    .setWebSearchEnabled(value);
              },
            ),
            const SizedBox(width: 8),
            MenuAnchor(
              builder: (context, controller, child) {
                return ActionChip(
                  avatar: const Icon(Icons.psychology_outlined, size: 18),
                  label: Text('思考：${options.reasoningEffort.label}'),
                  onPressed: () => controller.isOpen
                      ? controller.close()
                      : controller.open(),
                );
              },
              menuChildren: [
                for (final effort in ReasoningEffort.values)
                  MenuItemButton(
                    leadingIcon: Icon(
                      options.reasoningEffort == effort
                          ? Icons.check
                          : Icons.psychology_outlined,
                    ),
                    onPressed: () {
                      ref
                          .read(chatControllerProvider.notifier)
                          .setReasoningEffort(effort);
                    },
                    child: Text(effort.label),
                  ),
              ],
            ),
            const SizedBox(width: 8),
            FilterChip(
              avatar: const Icon(Icons.visibility_outlined, size: 18),
              label: const Text('显示思考'),
              selected: options.showReasoning,
              onSelected: options.reasoningEnabled
                  ? (value) {
                      ref
                          .read(chatControllerProvider.notifier)
                          .setShowReasoning(value);
                    }
                  : null,
            ),
            const SizedBox(width: 8),
            for (final skill in enabledSkills) ...[
              FilterChip(
                avatar: const Icon(Icons.extension_outlined, size: 18),
                label: Text(skill.skill.name),
                selected:
                    selectedSkillIds.contains(skill.key) ||
                    selectedSkillIds.contains(skill.skill.id),
                onSelected: (_) {
                  ref
                      .read(chatControllerProvider.notifier)
                      .toggleSkill(skill.key, endpoint);
                },
              ),
              const SizedBox(width: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _SkillChipData {
  const _SkillChipData(this.key, this.skill);

  final String key;
  final SkillDefinition skill;
}

class _PendingQuoteBar extends ConsumerWidget {
  const _PendingQuoteBar({required this.quote});

  final QuotedMessage quote;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        tileColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        leading: const Icon(Icons.reply_outlined),
        title: Text(
          quote.previewText,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: IconButton(
          tooltip: '取消引用',
          onPressed: ref
              .read(chatControllerProvider.notifier)
              .clearQuotedMessage,
          icon: const Icon(Icons.close),
        ),
      ),
    );
  }
}

class _AttachmentPreview extends ConsumerWidget {
  const _AttachmentPreview({required this.attachment});

  final ComposerAttachment attachment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Stack(
        children: [
          Positioned.fill(child: _AttachmentThumb(attachment: attachment)),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton.filledTonal(
              tooltip: '移除附件',
              style: IconButton.styleFrom(
                minimumSize: const Size(36, 36),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              onPressed: () {
                ref
                    .read(chatControllerProvider.notifier)
                    .removeAttachment(attachment.id);
              },
              icon: const Icon(Icons.close, size: 18),
            ),
          ),
        ],
      ),
    );
  }
}

class _AttachmentThumb extends StatelessWidget {
  const _AttachmentThumb({required this.attachment});

  final ComposerAttachment attachment;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: switch (attachment.type) {
        ComposerAttachmentType.image =>
          attachment.path == null
              ? const _ImageErrorPlaceholder()
              : Image.file(
                  File(attachment.path!),
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const _ImageErrorPlaceholder(),
                ),
        ComposerAttachmentType.video => _IconThumb(
          icon: Icons.videocam_outlined,
          label: attachment.name,
        ),
        ComposerAttachmentType.location => _IconThumb(
          icon: Icons.location_on_outlined,
          label: attachment.name,
        ),
      },
    );
  }
}

class _IconThumb extends StatelessWidget {
  const _IconThumb({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}
