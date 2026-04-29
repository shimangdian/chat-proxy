import 'dart:io';

import 'package:chat_proxy/features/chat/domain/chat_message.dart';
import 'package:chat_proxy/features/chat/presentation/chat_controller.dart';
import 'package:chat_proxy/features/endpoints/domain/endpoint_config.dart';
import 'package:chat_proxy/features/endpoints/presentation/endpoints_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

class ChatHomePage extends ConsumerWidget {
  const ChatHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chatState = ref.watch(chatControllerProvider);
    final endpoints = ref.watch(endpointsControllerProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 840;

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
    required this.isStreaming,
    required this.options,
    required this.endpoint,
  });

  final List<ChatMessage> messages;
  final List<ComposerAttachment> attachments;
  final bool isStreaming;
  final ChatOptions options;
  final EndpointConfig endpoint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        // _CapabilityStrip(endpoint: endpoint),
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
          isStreaming: isStreaming,
          options: options,
          endpoint: endpoint,
        ),
      ],
    );
  }
}

class _CapabilityStrip extends StatelessWidget {
  const _CapabilityStrip({required this.endpoint});

  final EndpointConfig endpoint;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            Text(
              endpoint.providerLabel,
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(width: 8),
            for (final capability in endpoint.capabilities) ...[
              Chip(
                visualDensity: VisualDensity.compact,
                label: Text(capability.label),
              ),
              const SizedBox(width: 6),
            ],
          ],
        ),
      ),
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

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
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
                for (final part in message.parts)
                  _MessagePartView(part: part, isUser: isUser),
                if (message.status == ChatMessageStatus.streaming) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    minHeight: 2,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ],
                if (message.status == ChatMessageStatus.failed) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 18,
                        color: colorScheme.error,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          message.errorText ?? '发送失败',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colorScheme.error),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MessagePartView extends StatelessWidget {
  const _MessagePartView({required this.part, required this.isUser});

  final MessagePart part;
  final bool isUser;

  @override
  Widget build(BuildContext context) {
    return switch (part.type) {
      MessagePartType.imageFile => _ImagePart(path: part.uri?.toFilePath()),
      MessagePartType.imageUrl => _NetworkImagePart(uri: part.uri),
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

class _ImagePart extends StatelessWidget {
  const _ImagePart({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    if (path == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: Image.file(
            File(path!),
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return const _ImageErrorPlaceholder();
            },
          ),
        ),
      ),
    );
  }
}

class _NetworkImagePart extends StatelessWidget {
  const _NetworkImagePart({required this.uri});

  final Uri? uri;

  @override
  Widget build(BuildContext context) {
    if (uri == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: Image.network(
            uri.toString(),
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return const _ImageErrorPlaceholder();
            },
          ),
        ),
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
    required this.isStreaming,
    required this.options,
    required this.endpoint,
  });

  final List<ComposerAttachment> attachments;
  final bool isStreaming;
  final ChatOptions options;
  final EndpointConfig endpoint;

  @override
  ConsumerState<_Composer> createState() => _ComposerState();
}

class _ComposerState extends ConsumerState<_Composer> {
  final _controller = TextEditingController();
  final _imagePicker = ImagePicker();

  @override
  void dispose() {
    _controller.dispose();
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
            _ComposerOptionsBar(options: widget.options),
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
                IconButton(
                  tooltip: '添加图片',
                  onPressed: _pickImage,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    minLines: 1,
                    maxLines: 6,
                    textInputAction: TextInputAction.newline,
                    onChanged: (value) {
                      setState(() {});
                      ref
                          .read(chatControllerProvider.notifier)
                          .updateComposer(value);
                    },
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

  Future<void> _pickImage() async {
    if (!widget.endpoint.capabilities.contains(ModelCapability.vision)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('当前模型不支持图片输入，请切换到带 vision 标签的模型。')),
      );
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
            path: image.path,
            mimeType: image.mimeType,
          ),
        );
  }
}

class _ComposerOptionsBar extends ConsumerWidget {
  const _ComposerOptionsBar({required this.options});

  final ChatOptions options;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          ],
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
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.file(
                File(attachment.path),
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const _ImageErrorPlaceholder(),
              ),
            ),
          ),
          Positioned(
            top: 0,
            right: 0,
            child: IconButton.filledTonal(
              tooltip: '移除图片',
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
