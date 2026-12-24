/// Ícones em pixel dos apps do celular: matrizes de 12 × 12 desenhadas por código, sem arquivo de imagem. Cada letra é
/// uma cor da paleta. O app bloqueado aparece com glitch; o app que acaba de ser liberado se forma com a costura violeta.
library;

import 'package:flutter/material.dart';

import '../tema.dart';
import 'phone_apps.dart';

const int phoneIconGrid = 12;
const double phoneIconPixel = 4;
const Duration phoneFormDuration = Duration(milliseconds: 600);

const Map<String, List<String>> phoneIconArt = {
  PhoneAppId.vision: [
    '............', '............', '...llllll...', '..l......l..', '.l..cccc..l.', 'l...cttc...l',
    'l...cttc...l', '.l..cccc..l.', '..l......l..', '...llllll...', '............', '............',
  ],
  PhoneAppId.radar: [
    '....cccc....', '..cc....cc..', '.c.......vc.', '.c......v..c', 'c......v...c', 'c.....v....c',
    'c....vv....c', 'c....vv....c', '.c........c.', '.cc......cc.', '..cc....cc..', '....cccc....',
  ],
  PhoneAppId.bestiary: [
    '..vvvvvvvv..', '.vllllllllv.', '.vl..cc..lv.', '.vl.cccc.lv.', '.vl.c..c.lv.', '.vl.cccc.lv.',
    '.vl..cc..lv.', '.vllllllllv.', '.vl.tttt.lv.', '.vllllllllv.', '..vvvvvvvv..', '............',
  ],
  PhoneAppId.circle: [
    '....vvvv....', '..vv.cc.vv..', '.v...cc...v.', '.v........v.', 'v..........v', 'v..........v',
    'v..........v', 'vcc......ccv', '.vcc....ccv.', '..vv....vv..', '....vvvv....', '............',
  ],
  PhoneAppId.bag: [
    '....vvvv....', '...v....v...', '...v....v...', '.vvvvvvvvvv.', '.vllllllllv.', '.vllllllllv.',
    '.vlllooollv.', '.vlllooollv.', '.vllllllllv.', '.vllllllllv.', '.vvvvvvvvvv.', '............',
  ],
  PhoneAppId.bench: [
    '....tttt....', '.....tt.....', '.....tt.....', '....tttt....', '...t.oo.t...', '..t.oooo.t..',
    '..toooooot..', '.t.oooooo.t.', '.t.oooooo.t.', '.tttttttttt.', '............', '............',
  ],
  // 0.28.0: a casa do app (o mesmo desenho de apps/home.png): o telhado, o óculo do Véu no frontão e a porta.
  PhoneAppId.home: [
    '.....oo.....', '....oooo....', '...oovvoo...', '..ooovvooo..', '.oooooooooo.', 'oooooooooooo',
    '.llllllllll.', '.lmmllllmml.', '.llllttllll.', '.llllttvlll.', '.llllttllll.', '............',
  ],
  // 0.30.0, do criativo: a cúpula sobre o andaime, o chão em ciano (o mesmo desenho de apps/works.png).
  PhoneAppId.works: [
    '............', '....vvvv....', '..vvllllvv..', '.vllllllllv.', '.vllllllllv.', 'tttttttttttt',
    '.t..t..t..t.', '.tttttttttt.', '.t..t..t..t.', '.tttttttttt.', '.t..t..t..t.', 'cccccccccccc',
  ],
  // 1.0: a ocarina com o bico e os furos, a picareta sobre a terra e a trilha até a bandeira.
  PhoneAppId.instrument: [
    '............', '........oo..', '.......ooo..', '..ooooooo...', '.oooooooooo.', 'oottoottoooo',
    'oottoottoooo', 'oooooooooooo', 'ooottooooooo', '.oottooooo..', '..ooooooo...', '............',
  ],
  PhoneAppId.dig: [
    '............', '..llllll....', '.ll...llll..', '.......tlll.', '......tt.ll.', '.....tt...l.',
    '....tt....l.', '...tt.......', '..tt........', 'oooooooooooo', 'oomoooocoooo', 'oooomooooomo',
  ],
  PhoneAppId.expeditions: [
    '.......l....', '.......lvvv.', '.......lvvv.', '.......lvv..', '.......l....', '......cl....',
    '....cc......', '...c........', '....cc......', '......cc....', '.......c....', '..cccc......',
  ],
  // Do criativo (0.24.1): o amuleto no cordão.
  PhoneAppId.loadout: [
    'l..........l', 'l..........l', '.l........l.', '..l......l..', '...vvvvvv...', '..vvoooovv..',
    '..voooooov..', '..voooooov..', '..voooooov..', '..vvoooovv..', '...vvvvvv...', '............',
  ],
  PhoneAppId.chat: [
    '............', '.vvvvvvvvvv.', 'vllllllllllv', 'vl.t..t..tlv', 'vllllllllllv', 'vllllllllllv',
    '.vvvvvvvvvv.', '..vlv.......', '..vv........', '..v.........', '............', '............',
  ],
  PhoneAppId.forum: [
    '............', '.vvvvvvvvvv.', '.vcccccc..v.', '.v........v.', '.vttttttt.v.', '.v........v.',
    '.vtttttt..v.', '.v........v.', '.vttttttt.v.', '.v........v.', '.vvvvvvvvvv.', '............',
  ],
  PhoneAppId.profile: [
    '............', '....llll....', '...llllll...', '...llllll...', '...llllll...', '....llll....',
    '............', '..vvvvvvvv..', '.vvvvvvvvvv.', '.vvvvvvvvvv.', '.vvvvvvvvvv.', '............',
  ],
  PhoneAppId.routes: [
    '.........oo.', '........oooo', '........o..o', '........oooo', '.........oo.', '..cc......o.',
    '.c..c.......', '.c..c..tt...', '..cc..t..t..', '..c..t....t.', '..c.t.......', '..ct........',
  ],
  PhoneAppId.patrol: [
    '..vvvvvvvv..', '.vllllllllv.', '.vl......lv.', '.vl.cccc.lv.', '.vl.c..c.lv.', '.vl.cccc.lv.',
    '.vl......lv.', '..vl....lv..', '..vl.oo.lv..', '...vl..lv...', '....vllv....', '.....vv.....',
  ],
  PhoneAppId.sky: [
    '...tt.......', '..t.........', '.t..........', '.t.......o..', '.t..........', '..t.....o...',
    '...tt.......', '......llll..', '....llllllll', '...lllllllll', '....llllllll', '............',
  ],
  PhoneAppId.settings: [
    '.....tt.....', '..t..tt..t..', '..tttttttt..', '...tt..tt...', '.ttt....ttt.', 'tttt....tttt',
    'tttt....tttt', '.ttt....ttt.', '...tt..tt...', '..tttttttt..', '..t..tt..t..', '.....tt.....',
  ],
};

const Map<String, Color> _palette = {
  'v': KCores.veuVioleta,
  'l': KCores.veuClaro,
  'c': KCores.sinalCiano,
  'o': KCores.brasaLaranja,
  't': KCores.texto,
  'm': KCores.textoMudo,
};

enum PhoneIconMode { normal, locked, forming }

/// O ícone de [appId]. Em `forming`, [t] (0 a 1) é o quanto da costura já correu; as linhas acima dela já assentaram.
class PhoneIconPainter extends CustomPainter {
  const PhoneIconPainter(this.appId, {this.mode = PhoneIconMode.normal, this.t = 1});

  final String appId;
  final PhoneIconMode mode;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final art = phoneIconArt[appId];
    if (art == null) return;
    final p = Paint()..isAntiAlias = false;
    const px = phoneIconPixel;
    for (var r = 0; r < phoneIconGrid; r++) {
      final glitched = switch (mode) {
        PhoneIconMode.normal => false,
        PhoneIconMode.locked => true,
        PhoneIconMode.forming => (r + 1) / phoneIconGrid > t,
      };
      final dx = glitched ? ((r * 7 + 3) % 5 - 2) * px : 0.0;
      for (var c = 0; c < phoneIconGrid; c++) {
        final ch = art[r][c];
        if (ch == '.') continue;
        if (glitched && (r * 3 + c * 5) % 7 == 0) continue; // pixel que falta
        final color = mode == PhoneIconMode.locked ? ((r + c) % 6 == 0 ? KCores.textoMudo : KCores.cidade) : _palette[ch]!;
        canvas.drawRect(Rect.fromLTWH(c * px + dx, r * px, px, px), p..color = color);
      }
    }
    if (mode == PhoneIconMode.forming && t < 1) {
      canvas.drawRect(Rect.fromLTWH(0, t * size.height - 1.5, size.width, kContornoDp), p..color = KCores.veuVioleta);
    }
  }

  @override
  bool shouldRepaint(PhoneIconPainter old) => old.appId != appId || old.mode != mode || old.t != t;
}
