/// O resultado do simulador em texto: uma linha para o terminal e uma linha da tabela de `docs/balanceamento.md`.
library;

import 'progressao.dart';

/// O nível e o dia em que o perfil de 35 minutos deve chegar a ele (GDD), com folga de 20%.
const kAlvos = {5: 2, 12: 14, 20: 25, 30: 50, 40: 90};

String linha(Resultado r) => [for (final l in kAlvos.keys) 'nv $l dia ${r.dayOfLevel(l) ?? '-'}', 'fim ${r.levels.last}'].join(', ');

/// `| min | escola | casa | dia do 5 | 12 | 20 | 30 | 40 | nível no fim | XP por dia | sintonias | acerto | rituais | Fendas | Incursões |`
String linhaTabela(Resultado r) {
  int n(String k) => r.count[k] ?? 0;
  final ok = n('sintonias boas'), all = ok + n('sintonias perdidas');
  return '| ${[
    r.perfil.minutes,
    r.perfil.school.label,
    r.perfil.home ? 'com' : 'sem',
    for (final l in kAlvos.keys) r.dayOfLevel(l) ?? '-',
    r.levels.last,
    r.daily.fold(0, (a, b) => a + b) ~/ r.daily.length,
    ok,
    '${(100 * ok / all).round()}%',
    n('rituais'),
    n('Fendas'),
    n('Incursões vencidas'),
  ].join(' | ')} |';
}
