import 'package:chat_proxy/features/logs/data/request_log_store.dart';
import 'package:chat_proxy/features/logs/domain/request_log_entry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final requestLogsProvider = FutureProvider<List<RequestLogEntry>>((ref) {
  return ref.watch(requestLogStoreProvider).listLogs();
});

class RequestLogsPage extends ConsumerWidget {
  const RequestLogsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logs = ref.watch(requestLogsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('请求日志'),
        actions: [
          IconButton(
            tooltip: '刷新日志',
            onPressed: () => ref.invalidate(requestLogsProvider),
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: '清空日志',
            onPressed: () async {
              await ref.read(requestLogStoreProvider).clear();
              ref.invalidate(requestLogsProvider);
              if (!context.mounted) {
                return;
              }
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('日志已清空')));
            },
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: logs.when(
        data: (entries) {
          if (entries.isEmpty) {
            return const Center(child: Text('还没有请求日志，发送一条消息后再来看。'));
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: entries.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final entry = entries[index];
              return _RequestLogTile(entry: entry);
            },
          );
        },
        error: (error, stackTrace) {
          return Center(child: Text('日志加载失败：$error'));
        },
        loading: () => const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}

class _RequestLogTile extends StatelessWidget {
  const _RequestLogTile({required this.entry});

  final RequestLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final statusText = entry.errorMessage == null
        ? '${entry.responseStatusCode ?? '-'}'
        : '失败';
    final statusColor = entry.errorMessage == null
        ? Theme.of(context).colorScheme.tertiary
        : Theme.of(context).colorScheme.error;

    return Card(
      child: ListTile(
        onTap: () => showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (context) => _RequestLogDetailsSheet(entry: entry),
        ),
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(alpha: 0.12),
          child: Icon(
            entry.errorMessage == null ? Icons.check : Icons.error_outline,
            color: statusColor,
          ),
        ),
        title: Text(
          '${entry.method} ${entry.endpointName}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          '${_formatTimestamp(entry.createdAt)}\n${entry.url}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        isThreeLine: true,
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(statusText, style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: 4),
            Text('${entry.durationMs} ms'),
          ],
        ),
      ),
    );
  }

  String _formatTimestamp(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    final second = value.second.toString().padLeft(2, '0');
    return '$month-$day $hour:$minute:$second';
  }
}

class _RequestLogDetailsSheet extends StatelessWidget {
  const _RequestLogDetailsSheet({required this.entry});

  final RequestLogEntry entry;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.8,
      maxChildSize: 0.95,
      minChildSize: 0.5,
      builder: (context, scrollController) {
        return SafeArea(
          child: ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${entry.method} ${entry.url}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '关闭',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              _LogSection(
                title: '概览',
                content:
                    '端点：${entry.endpointName}\n'
                    '时间：${entry.createdAt}\n'
                    '状态：${entry.errorMessage == null ? (entry.responseStatusCode ?? '-') : '失败'}\n'
                    '耗时：${entry.durationMs} ms\n'
                    '通道：${entry.transport}',
              ),
              _LogSection(title: '请求头', content: entry.requestHeaders),
              _LogSection(title: '请求体', content: entry.requestBody),
              if (entry.responseHeaders != null)
                _LogSection(title: '响应头', content: entry.responseHeaders!),
              if (entry.responseBody != null)
                _LogSection(title: '响应体', content: entry.responseBody!),
              if (entry.errorMessage != null)
                _LogSection(title: '错误', content: entry.errorMessage!),
            ],
          ),
        );
      },
    );
  }
}

class _LogSection extends StatelessWidget {
  const _LogSection({required this.title, required this.content});

  final String title;
  final String content;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          SelectableText(
            content.isEmpty ? '(空)' : content,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
          ),
        ],
      ),
    );
  }
}
