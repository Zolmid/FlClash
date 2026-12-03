import 'dart:async';

import 'package:fl_clash/common/context.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zolnit_client/zolnit_client.dart';

import 'kit.dart';
import 'glass.dart';

class ZolnitConversationsPage extends StatefulWidget {
  const ZolnitConversationsPage({
    super.key,
    required this.session,
    required this.initialTickets,
    required this.generation,
    required this.openWebSupport,
  });

  final ZolnitSessionController session;
  final ZolnitConversationList initialTickets;
  final int generation;
  final Future<bool> Function() openWebSupport;

  @override
  State<ZolnitConversationsPage> createState() =>
      _ZolnitConversationsPageState();
}

class _ZolnitConversationsPageState extends State<ZolnitConversationsPage> {
  late final _client = ZolnitConversationsClient(widget.session.api);
  late List<ZolnitConversation> _tickets = widget.initialTickets.tickets;
  late bool _hasMore = widget.initialTickets.hasMore;
  bool _loading = false;
  bool _failed = false;
  late int _nextOffset = widget.initialTickets.tickets.length;

  bool get _current =>
      mounted &&
      widget.session.authenticated &&
      widget.session.api.generation == widget.generation;

  Future<void> _load({bool append = false}) async {
    if (!_current || _loading) return;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final offset = append ? _nextOffset : 0;
      final page = await _client.tickets(offset: offset);
      if (!_current) return;
      _nextOffset = offset + page.tickets.length;
      if (append) {
        final known = _tickets.map((ticket) => ticket.id).toSet();
        _tickets = [
          ..._tickets,
          ...page.tickets.where((ticket) => known.add(ticket.id)),
        ];
      } else {
        _tickets = page.tickets;
      }
      _hasMore = page.hasMore;
    } catch (_) {
      if (_current) _failed = true;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _open(String? ticket) async {
    if (!_current || _loading) return;
    await openZolnitPage<void>(
      context,
      _ConversationPage(
        session: widget.session,
        generation: widget.generation,
        ticket: ticket,
        openWebSupport: widget.openWebSupport,
      ),
    );
    if (_current) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.appLocalizations;
    return Scaffold(
      appBar: ZolnitAppBar(title: Text(text.zolnitSupportTickets)),
      body: ListenableBuilder(
        listenable: widget.session,
        builder: (context, _) {
          if (!_current) return Center(child: Text(text.zolnitSessionExpired));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              FilledButton(
                onPressed: _loading ? null : () => unawaited(_open(null)),
                child: Text(text.zolnitNewTicket),
              ),
              if (_loading) const LinearProgressIndicator(),
              if (_failed)
                TextButton(
                  onPressed: () => unawaited(_load()),
                  child: Text(text.retry),
                ),
              if (_tickets.isEmpty && !_loading && !_failed) Text(text.noData),
              for (final ticket in _tickets)
                ListTile(
                  title: Text(
                    ticket.preview.isEmpty
                        ? text.zolnitSupportTickets
                        : ticket.preview,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => unawaited(_open(ticket.id)),
                ),
              if (_hasMore)
                TextButton(
                  onPressed: _loading
                      ? null
                      : () => unawaited(_load(append: true)),
                  child: Text(text.more),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ConversationPage extends StatefulWidget {
  const _ConversationPage({
    required this.session,
    required this.generation,
    required this.ticket,
    required this.openWebSupport,
  });

  final ZolnitSessionController session;
  final String? ticket;
  final int generation;
  final Future<bool> Function() openWebSupport;

  @override
  State<_ConversationPage> createState() => _ConversationPageState();
}

class _ConversationPageState extends State<_ConversationPage> {
  late final _client = ZolnitConversationsClient(widget.session.api);
  late String? _ticket = widget.ticket;
  final _draft = TextEditingController();
  final _messages = <String, ZolnitConversationMessage>{};
  String? _after;
  bool _loading = false;
  bool _sending = false;
  bool _readFailed = false;
  bool _sendFailed = false;

  bool get _current =>
      mounted &&
      widget.session.authenticated &&
      widget.session.api.generation == widget.generation;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final ticket = _ticket;
    if (!_current || _loading || ticket == null) return;
    setState(() {
      _loading = true;
      _readFailed = false;
    });
    try {
      final thread = await _client.thread(
        ticket,
        after: _after ?? _messages.values.lastOrNull?.createdAt,
      );
      if (!_current) return;
      for (final message in thread.messages) {
        _messages[message.id] = message;
      }
      _after = thread.after;
    } catch (_) {
      if (_current) _readFailed = true;
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final draft = _draft.text.trim();
    if (!_current || _sending || _loading || draft.isEmpty) return;
    setState(() {
      _sending = true;
      _sendFailed = false;
    });
    try {
      final ticket = await _client.send(draft, ticket: _ticket);
      if (!_current) return;
      _ticket = ticket;
      _draft.clear();
      await _load();
    } catch (_) {
      if (_current) _sendFailed = true;
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = context.appLocalizations;
    return Scaffold(
      appBar: ZolnitAppBar(
        title: Text(
          _ticket == null ? text.zolnitNewTicket : text.zolnitSupportTickets,
        ),
        actions: [
          if (_ticket != null)
            TextButton(
              onPressed: _loading || _sending ? null : () => unawaited(_load()),
              child: Text(text.zolnitRefresh),
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.session,
        builder: (context, _) {
          if (!_current) return Center(child: Text(text.zolnitSessionExpired));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (_loading) const LinearProgressIndicator(),
              if (_readFailed) Text(text.zolnitHelpLoadFailed),
              for (final message in _messages.values)
                Align(
                  alignment: message.fromCustomer
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ZolnitCard(child: SelectableText(message.text)),
                  ),
                ),
              if (_after != null)
                TextButton(
                  onPressed: _loading || _sending
                      ? null
                      : () => unawaited(_load()),
                  child: Text(text.more),
                ),
              TextField(
                controller: _draft,
                enabled: !_sending,
                minLines: 3,
                maxLines: 6,
                maxLength: 4000,
                decoration: InputDecoration(
                  labelText: text.zolnitTicketMessage,
                ),
              ),
              if (_sendFailed) Text(text.zolnitConversationSendUnconfirmed),
              if (_readFailed || _sendFailed)
                TextButton(
                  onPressed: () => unawaited(widget.openWebSupport()),
                  child: Text(text.zolnitLoginWebsite),
                ),
              FilledButton(
                onPressed: _sending || _loading
                    ? null
                    : () => unawaited(_send()),
                child: Text(text.zolnitSendRequest),
              ),
            ],
          );
        },
      ),
    );
  }
}
