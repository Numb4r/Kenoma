/// A galeria do kit (menu de debug, Visual): todas as peças de interface por grupo, com o nome do arquivo, em todos os
/// estados. Em cima de cada grupo, os controles de verdade; embaixo, as peças cruas que o grupo usa. Peça que falta na arte
/// aparece com o nome em laranja: a galeria serve para achar buraco, não só para olhar.
library;

import 'package:flutter/material.dart';

import '../craft/ui_art.dart';
import '../kit.dart';
import '../kit_controls.dart';
import '../menu/bestiary/bestiary_widgets.dart' show KSegment, KTabs;
import '../menu/phone_shell.dart';
import '../menu/screen_frame.dart' show SectionTitle;
import '../tema.dart';

/// Os grupos e os arquivos de cada um (docs/art/estilo-ui.md, "Kit completo"). O teste confere que toda peça tem arte.
const Map<String, List<String>> kKitGroups = {
  'Molduras': ['panel', 'panel_inset', 'sheet', 'dialog', 'stage_frame', 'card', 'card_selected', 'card_locked', 'scrim'],
  'Botões': [
    'button', 'button_pressed', 'button_disabled', 'button_primary', 'button_primary_pressed', 'button_icon', 'button_icon_pressed', //
    'switch_off', 'switch_on', 'check_off', 'check_on', 'slider_knob', 'slider_knob_pressed', 'field', 'field_focus', 'field_error', 'field_caret',
    'key', 'key_pressed', 'key_wide', 'key_back', 'key_ok',
  ],
  'Listas': [
    'list_row', 'list_row_pressed', 'list_row_selected', 'list_row_locked', 'cell', 'cell_selected', 'cell_locked', 'cell_empty', //
    'tab_on', 'tab_off', 'segment_on', 'segment_off', 'bar_frame', 'bar_fill', 'bar_fill_veil', 'bar_fill_warn', 'bar_tick', 'chip', 'chip_cond', 'cond_dot',
    'dot_common', 'dot_good', 'dot_perfect',
  ],
  'Avisos': [
    'notice_info', 'notice_ok', 'notice_warn', 'notice_glyph_info', 'notice_glyph_ok', 'notice_glyph_warn', 'warn_tag', //
    'state_empty', 'state_loading', 'state_error', 'lock', 'lock_open', 'lock_plate', 'badge_dot', 'badge_count',
  ],
  'Celular': [
    'phone_body', 'phone_wall', 'app_tile', 'app_tile_new', 'app_tile_locked', 'folder_tile', 'folder_open', 'page_dot_on', 'page_dot_off', //
    'page_edge_l', 'page_edge_r', 'hud_bar', 'hud_portrait', 'xp_fill', 'shortcut_chip', 'shortcut_chip_pressed', 'phone_button', 'phone_button_pressed',
    'radar_ring', 'compass_dial', 'compass_dial_follow', 'compass_needle', 'edge_mark',
  ],
  'Rota': [
    'node_locked', 'node_open', 'node_current', 'node_done', 'node_boss', 'node_boss_done', 'link_h', 'link_v', 'link_d1', 'link_d2', //
    'link_h_done', 'link_v_done', 'link_d1_done', 'link_d2_done', 'link_h_locked', 'link_v_locked', 'link_d1_locked', 'link_d2_locked', 'route_fork',
  ],
};

/// As tiras animadas do kit e quantos quadros têm.
const Map<String, int> kKitStrips = {'state_loading': 8, 'radar_ring': 9, 'field_caret': 2};

class KitGalleryScreen extends StatefulWidget {
  const KitGalleryScreen({this.group = 0, super.key});

  final int group;

  @override
  State<KitGalleryScreen> createState() => _KitGalleryScreenState();
}

class _KitGalleryScreenState extends State<KitGalleryScreen> {
  late int _group = widget.group;
  bool _switch = true, _check = true;
  double _volume = 0.6;
  int _tab = 0;
  final _name = TextEditingController(text: 'Conjurador'), _wrong = TextEditingController(text: '???');

  @override
  void dispose() {
    _name.dispose();
    _wrong.dispose();
    super.dispose();
  }

  List<Widget> _live() => switch (_group) {
        0 => [
            const UiFrame(name: 'panel', child: Text('Painel com texto por cima.', style: KTexto.corpo)),
            const SizedBox(height: 8),
            KitAlertDialog(title: const Text('SAIR DO RITUAL?'), content: const Text('Os materiais gastos não voltam.'), actions: [
              KitButton(label: 'Ficar', onTap: () {}),
              KitButton(label: 'Sair', primary: true, onTap: () {}),
            ]),
          ],
        1 => [
            KitButton(label: 'Sintonizar', primary: true, expand: true, onTap: () {}),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [KitButton(label: 'Marcar', onTap: () {}), const KitButton(label: 'Sem selo', onTap: null), KitIconButton(icon: 'key_ok', label: 'Confirmar', onTap: () {})]),
            KitSwitchTile(title: const Text('Vibração', style: KTexto.corpo), contentPadding: EdgeInsets.zero, value: _switch, onChanged: (v) => setState(() => _switch = v)),
            KitCheck(label: 'Reduzir movimento', value: _check, onChanged: (v) => setState(() => _check = v)),
            KitSlider(label: 'Música', value: _volume, onChanged: (v) => setState(() => _volume = v)),
            KitField(controller: _name, hint: 'Seu nome'),
            const SizedBox(height: 8),
            KitField(controller: _wrong, error: 'Use letras ou números.'),
            const SizedBox(height: 8),
            KitKeypad(onDigit: (_) {}, onBack: () {}, onOk: () {}),
          ],
        2 => [
            KTabs(labels: const ['Itens', 'Selos', 'Refino'], index: _tab, onTap: (i) => setState(() => _tab = i)),
            const SizedBox(height: 8),
            KSegment(labels: const ['Famílias', 'Grade'], index: _tab.clamp(0, 1), onTap: (i) => setState(() => _tab = i)),
            const SizedBox(height: 8),
            KitRow(title: 'Expedição à Lagoa', subtitle: 'Volta em 40 min', onTap: () {}),
            KitRow(title: 'Escolhida', subtitle: 'A barra violeta à esquerda', selected: true, onTap: () {}),
            const KitRow(title: 'Rito da Maré', subtitle: 'Libera no nível 18', locked: true),
            const SizedBox(height: 8),
            const KitBar(fraction: 0.6),
            const SizedBox(height: 4),
            const KitBar(fraction: 0.4, fill: 'bar_fill_veil'),
            const SizedBox(height: 4),
            const KitBar(fraction: 0.15, fill: 'bar_fill_warn'),
          ],
        3 => [
            KitState(KitStateKind.empty, text: 'Nenhum rastro por perto. Ande um pouco e pulse o Radar de novo.', action: 'Pulsar', onAction: () {}),
            const KitState(KitStateKind.loading, text: 'Abrindo o mapa'),
            const KitState(KitStateKind.error, text: 'O pacote da região não abriu.'),
            const KitState(KitStateKind.locked, text: 'Libera no nível 10.'),
          ],
        4 => [const Center(child: KitPageDots(count: 3, index: 1))],
        _ => [
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in KitNodeState.values) KitNode(state: s, label: s.name),
              const KitNode(state: KitNodeState.open, boss: true, label: 'chefe'),
              const KitNode(state: KitNodeState.done, boss: true, label: 'chefe vencido'),
            ]),
          ],
      };

  Widget _raw(String name) {
    final art = UiArt.instance, has = art?.image(name) != null, slices = art?.insets.containsKey(name) ?? false;
    final frames = kKitStrips[name] ?? 1;
    return SizedBox(
      width: 104,
      child: Column(children: [
        SizedBox(
          height: 72,
          child: Center(
            child: !has
                ? null
                : slices
                    ? SizedBox(width: 88, height: 48, child: UiFrame(name: name, padding: EdgeInsets.zero, child: const SizedBox.expand()))
                    : UiPiece(name, box: const Size(88, 72), frames: frames, frame: frames ~/ 2),
          ),
        ),
        Text(name, textAlign: TextAlign.center, style: KTexto.corpoPequeno.copyWith(fontSize: 12, color: has ? KCores.textoMudo : KCores.brasaLaranja)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final names = kKitGroups.keys.toList();
    return PhoneScreen(
      title: 'Kit de interface',
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (var i = 0; i < names.length; i++) KitButton(key: Key('kit-group-$i'), label: names[i], tone: i == _group ? KCores.veuVioleta : KCores.texto, onTap: () => setState(() => _group = i)),
        ]),
        SectionTitle(names[_group]),
        ..._live(),
        const SectionTitle('Peças'),
        Wrap(spacing: 8, runSpacing: 12, children: [for (final n in kKitGroups[names[_group]]!) _raw(n)]),
      ]),
    );
  }
}
