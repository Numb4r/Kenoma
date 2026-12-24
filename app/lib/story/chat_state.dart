/// O chat com o mentor: o que já foi entregue, o que já foi lido e o relógio do tutorial. As mensagens saem
/// uma de cada vez, depois de [MentorMessage.afterS] segundos de jogo com o mapa aberto e, se a mensagem pede,
/// depois de um evento (a primeira captura, por exemplo). Dart puro.
library;

import 'mentor_script.dart';

class ChatEntry {
  const ChatEntry({required this.id, required this.utc, this.vars = const {}});

  factory ChatEntry.fromJson(Map<String, dynamic> j) => ChatEntry(
        id: j['id'] as String,
        utc: j['utc'] as int,
        vars: {for (final e in ((j['vars'] as Map<String, dynamic>?) ?? const {}).entries) e.key: '${e.value}'},
      );

  final String id;

  /// Quando a mensagem chegou, em segundos UTC.
  final int utc;

  /// Os números da mensagem (`{sparks}` no texto vira o valor de `sparks`): o resumo da Patrulha. Campo opcional: versões
  /// antigas leem a entrada sem ele.
  final Map<String, String> vars;

  /// [text] com os `{nome}` trocados por [vars].
  String fill(String text) => text.replaceAllMapped(RegExp(r'\{(\w+)\}'), (x) => vars[x[1]] ?? x[0]!);

  Map<String, dynamic> toJson() => {'id': id, 'utc': utc, if (vars.isNotEmpty) 'vars': vars};
}

class ChatState {
  ChatState({List<ChatEntry>? delivered, this.readCount = 0, this.waitS = 0}) : delivered = [...?delivered];

  factory ChatState.fromJson(Map<String, dynamic>? j) => ChatState(
        delivered: [for (final e in (j?['delivered'] as List<dynamic>?) ?? const []) ChatEntry.fromJson(e as Map<String, dynamic>)],
        readCount: (j?['read'] as int?) ?? 0,
        waitS: ((j?['wait_s'] as num?) ?? 0).toDouble(),
      );

  final List<ChatEntry> delivered;

  /// Quantas das entregues o jogador já viu.
  int readCount;

  /// Segundos de jogo desde a última entrega.
  double waitS;

  int get unread => delivered.length - readCount;

  /// Quantas mensagens do tutorial do mentor já saíram (as do Familiar não contam).
  int mentorDelivered(MentorScript script) {
    final ids = {for (final m in script.tutorial) m.id};
    return delivered.where((e) => ids.contains(e.id)).length;
  }

  bool tutorialDone(MentorScript script) => mentorDelivered(script) >= script.tutorial.length;

  void markAllRead() => readCount = delivered.length;

  /// Avança [dt] segundos de jogo. Entrega no máximo uma mensagem por chamada; devolve a entregue, ou `null`.
  /// [eventCount] diz quantas vezes um evento do jogo aconteceu.
  MentorMessage? tick(double dt, int nowUtc, MentorScript script, int Function(String event) eventCount) {
    if (tutorialDone(script)) return null;
    final next = script.tutorial[mentorDelivered(script)];
    waitS += dt;
    final req = next.requires;
    if (waitS < next.afterS || (req != null && !req.met(eventCount))) return null;
    delivered.add(ChatEntry(id: next.id, utc: nowUtc));
    waitS = 0;
    return next;
  }

  /// Segundos entre duas mensagens dos atos: quem chega de um save adiantado lê a história em fila, não de uma vez.
  static const double actGapS = 45;
  double _actWaitS = actGapS;

  /// Avança [dt] segundos e entrega no máximo uma mensagem dos atos (`MentorScript.acts`). O tutorial vem antes.
  MentorMessage? tickActs(double dt, int nowUtc, MentorScript script, int Function(String event) eventCount) {
    _actWaitS += dt;
    if (_actWaitS < actGapS || script.acts.isEmpty) return null;
    final seen = {for (final e in delivered) e.id};
    for (final m in script.acts) {
      final req = m.requires;
      if (seen.contains(m.id) || (req != null && !req.met(eventCount))) continue;
      delivered.add(ChatEntry(id: m.id, utc: nowUtc));
      _actWaitS = 0;
      return m;
    }
    return null;
  }

  /// As falas do Familiar cujo acontecimento já houve e que ainda não saíram. Saem na hora, todas de uma vez, e só uma
  /// vez cada. Devolve as entregues agora.
  List<MentorMessage> deliverFamiliar(int nowUtc, MentorScript script, int Function(String event) eventCount) =>
      _deliverOnEvent([...script.familiar, ...script.school.where((m) => m.requires != null)], nowUtc, eventCount);

  /// Igual a [deliverFamiliar], para as mensagens por acontecimento do JSON (`event_messages`, as do ritual).
  List<MentorMessage> deliverEvents(int nowUtc, MentorScript script, int Function(String event) eventCount) =>
      _deliverOnEvent(script.events, nowUtc, eventCount);

  List<MentorMessage> _deliverOnEvent(List<MentorMessage> list, int nowUtc, int Function(String event) eventCount) {
    final out = <MentorMessage>[];
    for (final m in list) {
      final req = m.requires;
      if (delivered.any((e) => e.id == m.id) || (req != null && !req.met(eventCount))) continue;
      delivered.add(ChatEntry(id: m.id, utc: nowUtc));
      out.add(m);
    }
    return out;
  }

  Map<String, dynamic> toJson() => {'delivered': [for (final e in delivered) e.toJson()], 'read': readCount, 'wait_s': waitS};
}
