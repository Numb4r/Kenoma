/// Os créditos: os dados do mapa (0.23.0), os serviços, as fontes e os pacotes (1.0, com o texto de cada licença). No
/// mapa, o OpenStreetMap e o Overture Maps, com as fontes que a página de atribuição do Overture pede para os temas que os pacotes usam (prédios e places). A lista são as fontes presentes nos recortes de Campinas e
/// de São Paulo da release 2026-10-21.0 (sem Esri nem as outras fontes de prédios, que não aparecem nelas).
library;

import 'package:flutter/foundation.dart' show LicenseEntry, LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../colors.dart';
import '../menu/screen_frame.dart';
import '../kit_controls.dart';
import '../menu/phone_shell.dart';
import '../tema.dart';

typedef Credit = ({String name, String license, String note});

const kMapCredits = <Credit>[
  (
    name: 'OpenStreetMap',
    license: 'ODbL 1.0',
    note: '© OpenStreetMap contributors. Ruas, água, verde, biomas, prédios e pontos de interesse. Disponível sob a Open Database License.',
  ),
  (
    name: 'Overture Maps Foundation',
    license: 'prédios ODbL 1.0, places CDLA Permissive 2.0',
    note: '© OpenStreetMap contributors, Overture Maps Foundation (overturemaps.org), release 2026-10-21.0. Prédios e pontos de interesse que o OSM ainda não tem.',
  ),
  (
    name: 'Microsoft Global ML Building Footprints',
    license: 'ODbL 1.0',
    note: 'Contornos de prédios detectados por imagem de satélite, pelo Overture. Licenciado pela Microsoft sob a Open Database License.',
  ),
  (
    name: 'Google Open Buildings',
    license: 'CC BY 4.0',
    note: 'Contornos de prédios detectados por imagem de satélite, pelo Overture. Disponível sob CC BY 4.0.',
  ),
  (
    name: 'Places do Overture: Meta, Microsoft, Uberall, PinMeTo, OpenTravel Alliance e DAC',
    license: 'CDLA Permissive 2.0',
    note: 'Pontos de interesse (comércio, bares, igrejas, escolas, praças) das fontes do tema places do Overture.',
  ),
  (
    name: 'AllThePlaces',
    license: 'CC0 1.0',
    note: 'Pontos de interesse de lojas e redes, pelo Overture.',
  ),
  (
    name: 'Foursquare',
    license: 'Apache 2.0',
    note: 'Copyright 2024 Foursquare Labs, Inc. All rights reserved. Dados transformados para o esquema do Overture.',
  ),
  (
    name: 'SRTM (NASA)',
    license: 'domínio público',
    note: 'O relevo (SRTMGL1, 1 segundo de arco).',
  ),
];

const kServiceCredits = <Credit>[
  (
    name: 'Open-Meteo',
    license: 'CC BY 4.0',
    note: 'O clima de verdade, quando ligado nos Ajustes. Weather data by Open-Meteo.com.',
  ),
  (
    name: 'Nominatim e Overpass',
    license: 'ODbL 1.0',
    note: 'A busca de lugares do Modo Viagem e o mapa fora das regiões prontas, com dados do OpenStreetMap.',
  ),
  (
    name: 'NASA, Fred Espenak e Jean Meeus',
    license: 'uso livre com crédito',
    note: 'Eclipse Predictions by Fred Espenak and Jean Meeus (NASA GSFC). As datas dos eclipses.',
  ),
];

const kFontCredits = <Credit>[
  (
    name: 'Silkscreen',
    license: 'SIL OFL 1.1',
    note: 'Copyright 2001 The Silkscreen Project Authors. Os títulos.',
  ),
  (
    name: 'Pixelify Sans',
    license: 'SIL OFL 1.1',
    note: 'Copyright 2021 The Pixelify Sans Project Authors. O texto. Os algarismos 2 e 5 foram redesenhados para o Kenoma.',
  ),
];

/// As fontes no registro de licenças do Flutter, que já traz as dos pacotes.
void registerFontLicenses() => LicenseRegistry.addLicense(() async* {
      for (final (name, file) in [('Silkscreen', 'OFL-Silkscreen'), ('Pixelify Sans', 'OFL-PixelifySans')]) {
        yield LicenseEntryWithLineBreaks([name], await rootBundle.loadString('assets/fonts/$file.txt'));
      }
    });

class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenFrame(title: 'Créditos', children: [
      const SectionTitle('Dados do mapa'),
      for (final c in kMapCredits) _credit(c),
      const Text('Os prédios derivados do OpenStreetMap e do Overture continuam sob a ODbL.', style: TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
      const SizedBox(height: 12),
      const SectionTitle('Serviços e tabelas'),
      for (final c in kServiceCredits) _credit(c),
      const SectionTitle('Letras'),
      for (final c in kFontCredits) _credit(c),
      const SectionTitle('Programas'),
      const Text('O jogo é feito em Flutter, com o Flame no mapa e pacotes de código aberto.', style: KTexto.corpoPequeno),
      const SizedBox(height: 8),
      KitRow(key: const Key('licenses'), title: 'Licenças', subtitle: 'O texto de cada pacote', onTap: () => Navigator.of(context).push(phoneRoute<void>(const LicensesScreen()))),
    ]);
  }

  static Widget _credit(Credit c) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.name, style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kText)),
          Text(c.license, style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kSignal)),
          Text(c.note, style: const TextStyle(fontFamily: KFonte.corpo, fontSize: 14, height: 19 / 14, color: kDim)),
        ]),
      );
}

/// Os pacotes do registro de licenças, em ordem; o toque abre o texto.
class LicensesScreen extends StatefulWidget {
  const LicensesScreen({super.key});

  @override
  State<LicensesScreen> createState() => _LicensesScreenState();
}

class _LicensesScreenState extends State<LicensesScreen> {
  late final Future<Map<String, List<LicenseEntry>>> _all = _collect();

  static Future<Map<String, List<LicenseEntry>>> _collect() async {
    final by = <String, List<LicenseEntry>>{};
    await for (final e in LicenseRegistry.licenses) {
      for (final p in e.packages) {
        (by[p] ??= []).add(e);
      }
    }
    return Map.fromEntries(by.entries.toList()..sort((a, b) => a.key.toLowerCase().compareTo(b.key.toLowerCase())));
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _all,
        builder: (context, snap) {
          final by = snap.data ?? const <String, List<LicenseEntry>>{};
          return PhoneScreen(
            title: 'Licenças',
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: by.length,
              itemBuilder: (context, i) {
                final name = by.keys.elementAt(i);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: KitRow(title: name, onTap: () => Navigator.of(context).push(phoneRoute<void>(_LicenseText(name: name, entries: by[name]!)))),
                );
              },
            ),
          );
        },
      );
}

class _LicenseText extends StatelessWidget {
  const _LicenseText({required this.name, required this.entries});

  final String name;
  final List<LicenseEntry> entries;

  @override
  Widget build(BuildContext context) => ScreenFrame(title: name, children: [
        for (final e in entries) ...[
          for (final p in e.paragraphs)
            Padding(
              padding: EdgeInsets.only(bottom: 8, left: p.indent > 0 ? 12.0 * p.indent : 0),
              child: Text(p.text, style: KTexto.corpoPequeno),
            ),
          const SizedBox(height: 16),
        ],
      ]);
}
