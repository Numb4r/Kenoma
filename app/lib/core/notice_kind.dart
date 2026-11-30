/// O tipo de um aviso curto (0.30.3; 0.30.4 em Dart puro, para o mundo e a rede dizerem o tipo do que avisam). A cor de
/// cada um fica na UI (`ui/game_notice.dart`).
library;

enum NoticeKind {
  /// Só informa (Ajustes, debug, mensagem nova): aro violeta.
  info,

  /// Deu certo ("entrou na coleção", plantou, subiu de nível): aro verde-azulado.
  success,

  /// Recusa ou perigo: aro laranja da Essência.
  alert,

  /// Só no mapa: a coleta de recurso ("+1 Fagulha"), no laranja de sempre.
  collect,
}
