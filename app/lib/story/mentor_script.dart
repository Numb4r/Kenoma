/// O roteiro do mentor no chat (docs/GDD.md, "O mentor" e "Tutorial"): as mensagens do tutorial lidas de
/// `assets/data/mentor.json`. O texto é conteúdo, não código; os mesmos textos estão em `docs/textos-mentor.md`
/// para revisão. Dart puro.
library;

import 'weekly.dart';

/// Uma condição de jogo para a mensagem sair: o evento aconteceu ao menos [min] vezes.
class MentorRequirement {
  const MentorRequirement({required this.event, required this.min, this.level = 0});

  factory MentorRequirement.fromJson(Map<String, dynamic> j) => MentorRequirement(event: j['event'] as String, min: j['min'] as int, level: (j['level'] as int?) ?? 0);

  final String event;
  final int min;

  /// O nível do Conjurador abaixo do qual a mensagem espera, mesmo com o acontecimento já feito (os atos).
  final int level;

  /// Já pode sair, pelas contas de [count].
  bool met(int Function(String event) count) => count(event) >= min && (level < 2 || count('level_$level') > 0);
}

class MentorMessage {
  const MentorMessage({required this.id, required this.afterS, required this.text, this.requires, this.from = 'mentor', this.action, this.page});

  factory MentorMessage.fromJson(Map<String, dynamic> j, {String from = 'mentor'}) => MentorMessage(
        id: j['id'] as String,
        from: (j['from'] as String?) ?? from,
        afterS: ((j['after_s'] as num?) ?? 0).toDouble(),
        text: j['text'] as String,
        action: j['action'] as String?,
        page: j['page'] as String?,
        requires: j['requires'] == null
            ? null
            : MentorRequirement.fromJson(j['requires'] as Map<String, dynamic>),
      );

  final String id;

  /// Quem fala: `mentor` ou `familiar` (as falas do Familiar saem sozinhas quando o evento acontece). Uma mensagem pode trazer
  /// `"from"` no JSON; sem ele vale o padrão da lista.
  final String from;

  /// Segundos de jogo com o mapa aberto, desde a mensagem anterior, até esta sair.
  final double afterS;
  final String text;
  final MentorRequirement? requires;

  /// Botão opcional que o Chat mostra embaixo da mensagem (`school_tests`: abre os testes de escola).
  final String? action;

  /// A página de grimório que a mensagem entrega (`page.moon`): a quest do mentor do crafting da fase 1.
  final String? page;
}

/// Uma das duas respostas da pergunta do nível 40: o rótulo do botão, o título que aparece no Perfil e o que cada um responde.
class StoryChoice {
  const StoryChoice({required this.id, required this.label, required this.title});

  factory StoryChoice.fromJson(String id, Map<String, dynamic> j) => StoryChoice(id: id, label: j['label'] as String, title: j['title'] as String);

  final String id, label, title;

  /// O evento gravado quando o jogador responde.
  String get event => 'choice_$id';
}

class MentorScript {
  const MentorScript({required this.contactName, required this.contactNote, required this.tutorial, this.familiar = const [], this.school = const [], this.events = const [], this.acts = const [], this.choices = const [], this.mask = (name: 'Máscara sem boca', about: ''), this.weekly = const [], this.phoneUnlock = const {}, this.radio = const [], this.direct = const [], this.craftTutorialTitle = 'Primeira garrafa', this.craftTutorialSteps = const []});

  factory MentorScript.fromJson(Map<String, dynamic> j) => MentorScript(
        contactName: (j['contact'] as Map<String, dynamic>)['name'] as String,
        contactNote: ((j['contact'] as Map<String, dynamic>)['note'] as String?) ?? '',
        tutorial: [for (final m in j['tutorial'] as List<dynamic>) MentorMessage.fromJson(m as Map<String, dynamic>)],
        familiar: [for (final m in (j['familiar'] as List<dynamic>?) ?? const []) MentorMessage.fromJson(m as Map<String, dynamic>, from: 'familiar')],
        school: [for (final m in (j['school'] as List<dynamic>?) ?? const []) MentorMessage.fromJson(m as Map<String, dynamic>)],
        events: [for (final m in (j['event_messages'] as List<dynamic>?) ?? const []) MentorMessage.fromJson(m as Map<String, dynamic>)],
        acts: [for (final m in (j['acts'] as List<dynamic>?) ?? const []) MentorMessage.fromJson(m as Map<String, dynamic>)],
        choices: [for (final e in ((j['choice'] as Map<String, dynamic>?) ?? const {}).entries) StoryChoice.fromJson(e.key, e.value as Map<String, dynamic>)],
        mask: (name: ((j['mask'] as Map<String, dynamic>?)?['name'] as String?) ?? 'Máscara sem boca', about: ((j['mask'] as Map<String, dynamic>?)?['about'] as String?) ?? ''),
        weekly: [for (final w in (j['weekly'] as List<dynamic>?) ?? const []) WeeklyTemplate.fromJson(w as Map<String, dynamic>)],
        phoneUnlock: {for (final e in ((j['phone_unlock'] as Map<String, dynamic>?) ?? const {}).entries) e.key: e.value as String},
        radio: [for (final m in (j['radio'] as List<dynamic>?) ?? const []) MentorMessage.fromJson(m as Map<String, dynamic>)],
        direct: [for (final m in (j['direct'] as List<dynamic>?) ?? const []) MentorMessage.fromJson(m as Map<String, dynamic>)],
        craftTutorialTitle: ((j['craft_tutorial'] as Map<String, dynamic>?)?['title'] as String?) ?? 'Primeira garrafa',
        craftTutorialSteps: [...(((j['craft_tutorial'] as Map<String, dynamic>?)?['steps'] as List<dynamic>?) ?? const []).cast<String>()],
      );

  final String contactName;
  final String contactNote;
  final List<MentorMessage> tutorial;

  /// As falas do Familiar, cada uma ligada a um acontecimento do jogo.
  final List<MentorMessage> familiar;

  /// As mensagens do mentor sobre a escola (`school_*`): o convite aos testes (sai por nível, ver `GameState.tickChat`) e as que
  /// esperam um evento.
  final List<MentorMessage> school;

  /// Mensagens por acontecimento (`event_messages`), do mentor ou do Familiar conforme o `from`: saem sozinhas, uma vez cada,
  /// sem esperar a fila do tutorial (as do ritual, `ritual_*`).
  final List<MentorMessage> events;

  /// 1.0: os quatro atos (`acts`), do mentor e do Familiar. Saem uma por vez, com um respiro entre elas
  /// ([ChatState.tickActs]), na ordem do JSON entre as que já podem sair.
  final List<MentorMessage> acts;

  /// As respostas da pergunta do nível 40.
  final List<StoryChoice> choices;

  /// O nome e a frase da Máscara sem boca, no Perfil.
  final ({String name, String about}) mask;

  /// Os desafios semanais.
  final List<WeeklyTemplate> weekly;

  /// A fala do Familiar quando um app novo do celular se forma (id do app -> texto). Só os apps de nível 2 em diante.
  final Map<String, String> phoneUnlock;

  /// As falas do Rádio do Véu, em rodízio no Modo Viagem. Não entram no chat.
  final List<MentorMessage> radio;

  /// Mensagens que o código manda quantas vezes precisar, com números no texto (`{sparks}`): o resumo da Patrulha e os
  /// marcos de passos do dia. Não saem sozinhas (`GameState.deliverMessage`).
  final List<MentorMessage> direct;

  /// A quest que ensina o crafting (0.24.1): o título e os rótulos dos quatro passos na lista de tarefas da tela.
  final String craftTutorialTitle;
  final List<String> craftTutorialSteps;

  MentorMessage? byId(String id) {
    for (final m in [...tutorial, ...familiar, ...school, ...events, ...acts, ...direct]) {
      if (m.id == id) return m;
    }
    return null;
  }
}
