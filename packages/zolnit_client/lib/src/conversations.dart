import 'api.dart';

typedef ZolnitConversation = ({String id, String preview});
typedef ZolnitConversationMessage = ({
  String id,
  String createdAt,
  String text,
  bool fromCustomer,
});
typedef ZolnitConversationList = ({
  List<ZolnitConversation> tickets,
  bool hasMore,
});
typedef ZolnitConversationThread = ({
  List<ZolnitConversationMessage> messages,
  String? after,
});

class ZolnitConversationsClient {
  const ZolnitConversationsClient(this.api);

  static const _prefix = '/api/v1/zolnit/client/telemetry/support';
  static final _id = RegExp(
    r'^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );
  final XboardClient api;

  Future<ZolnitConversationList> tickets({int offset = 0}) async {
    final data = await api.request(
      '$_prefix/tickets',
      query: {'offset': '$offset'},
    );
    if (data is! Json ||
        data['tickets'] is! List ||
        data['has_more'] is! bool) {
      throw const ClientFailure('invalid_response');
    }
    final rows = (data['tickets'] as List).map<ZolnitConversation>((row) {
      if (row is! Json || row['preview'] is! String) {
        throw const ClientFailure('invalid_response');
      }
      return (id: _ticketId(row['id']), preview: row['preview'] as String);
    });
    return (
      tickets: List<ZolnitConversation>.unmodifiable(rows),
      hasMore: data['has_more'] as bool,
    );
  }

  Future<ZolnitConversationThread> thread(
    String ticket, {
    String? after,
  }) async {
    final data = await api.request(
      '$_prefix/tickets/${_ticketId(ticket)}',
      query: after == null ? null : {'after': after},
    );
    if (data is! Json ||
        data['messages'] is! List ||
        (data['after'] != null && data['after'] is! String)) {
      throw const ClientFailure('invalid_response');
    }
    final rows = (data['messages'] as List).map<ZolnitConversationMessage>((
      row,
    ) {
      if (row is! Json ||
          row['created_at'] is! String ||
          row['text'] is! String ||
          !const {'customer', 'support', 'AI'}.contains(row['author'])) {
        throw const ClientFailure('invalid_response');
      }
      return (
        id: _ticketId(row['id']),
        createdAt: row['created_at'] as String,
        text: row['text'] as String,
        fromCustomer: row['author'] == 'customer',
      );
    });
    return (
      messages: List<ZolnitConversationMessage>.unmodifiable(rows),
      after: data['after'] as String?,
    );
  }

  Future<String> send(String message, {String? ticket}) async {
    final text = message.trim();
    if (text.isEmpty || text.runes.length > 4000) {
      throw const ClientFailure('invalid_ticket');
    }
    final data = await api.request(
      '$_prefix/message',
      method: 'POST',
      body: {
        'message': text,
        if (ticket != null) 'ticket_id': _ticketId(ticket),
      },
    );
    if (data is! Json) throw const ClientFailure('invalid_response');
    final receipt = _ticketId(data['ticket_id']);
    if (ticket != null && receipt != ticket) {
      throw const ClientFailure('invalid_response');
    }
    return receipt;
  }

  static String _ticketId(Object? value) {
    if (value is! String || value.length != 36 || !_id.hasMatch(value)) {
      throw const ClientFailure('invalid_response');
    }
    return value;
  }
}
