import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/repository.dart';
import '../../models/misc.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common.dart';

/// Chat with the vet about one scan.
class MessagesScreen extends StatefulWidget {
  final int scanId;
  const MessagesScreen({super.key, required this.scanId});
  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  final _text = TextEditingController();
  late Future<List<ChatMessage>> _future;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _future = context.read<Repository>().messages(widget.scanId);
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _reload() => setState(() { _future = context.read<Repository>().messages(widget.scanId); });

  Future<void> _send() async {
    final body = _text.text.trim();
    if (body.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await context.read<Repository>().sendMessage(widget.scanId, body);
      _text.clear();
      _reload();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myId = context.read<AuthProvider>().user?.id;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Messages with the vet'), actions: [IconButton(onPressed: _reload, icon: const Icon(Icons.refresh))]),
      body: Column(children: [
        Expanded(
          child: FutureBuilder<List<ChatMessage>>(
            future: _future,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done) return const LoadingView();
              if (snap.hasError) return ErrorView(error: snap.error!, onRetry: _reload);
              final msgs = snap.data!;
              if (msgs.isEmpty) {
                return const EmptyView(
                  icon: Icons.chat_bubble_outline,
                  title: 'No messages yet',
                  message: 'Ask the vet a question about this scan. The vet who reviews it will see your message.',
                );
              }
              return ListView.builder(
                reverse: true,
                padding: const EdgeInsets.all(12),
                itemCount: msgs.length,
                itemBuilder: (_, i) {
                  final m = msgs[msgs.length - 1 - i];
                  final mine = m.senderId == myId;
                  return Align(
                    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                      decoration: BoxDecoration(
                        color: mine ? cs.primary : cs.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        if (!mine) Text(m.senderName, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: cs.primary)),
                        Text(m.body, style: TextStyle(color: mine ? cs.onPrimary : null)),
                        const SizedBox(height: 2),
                        Text(fmtDateTime(m.createdAt), style: TextStyle(fontSize: 10, color: mine ? cs.onPrimary.withAlpha(190) : cs.outline)),
                      ]),
                    ),
                  );
                },
              );
            },
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(hintText: 'Write a message...', isDense: true),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                onPressed: _sending ? null : _send,
                icon: _sending ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.send),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
