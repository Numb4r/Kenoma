/// O que o jogo guarda, onde, e o que sai do aparelho (1.0), com o aviso de rua. Quem mudar o que se grava ou o que vai pela rede
/// muda este texto junto.
library;

import 'package:flutter/material.dart';

import '../../world/location_access.dart' show kStreetSafety;
import '../menu/screen_frame.dart';
import '../tema.dart';

const kPrivacyText = <(String, String)>[
  ('Na rua', kStreetSafety),
  ('Neste celular', 'O seu jogo mora aqui, sem conta e sem servidor: nível, criaturas, bolsa, Bestiário e Ajustes. O lugar da casa, das obras e a última posição do mapa também ficam aqui, arredondados, e só aqui. Nem o backup, nem a exportação, nem o QR do grupo os levam. O caminho não é gravado: só a lista, sem hora, dos quadrados da cidade (uns 280 m) por onde você já passou, que vai junto no backup.'),
  ('Backup', 'Se o backup do Android estiver ligado, uma cópia do jogo, sem a casa, as obras e a última posição, vai para a sua conta do Google. O arquivo de Exportar backup só vai para onde você mandar.'),
  ('Pela internet', 'O jogo inteiro funciona sem ela. Com ela, estes pedidos saem, sem o seu nome nem o seu código:\n\n· o mapa de uma região nova, do site do Kenoma;\n· o clima de verdade, do Open-Meteo, com a posição arredondada para cerca de 1 km (desliga nos Ajustes);\n· a busca de um destino no Modo Viagem, do Nominatim, com o texto que você digitou e a área aproximada;\n· as ruas fora das regiões prontas, dos servidores Overpass, com o quadrado do mapa em volta.'),
  ('Permissões', 'Localização para jogar, só com o app aberto ou com a Patrulha que você ligou. Câmera só para ler o QR do grupo. Avisos, passos e a leitura das corridas de Uber e 99 só se você ligar. Cada uma é pedida na hora do uso, e o jogo continua sem ela.'),
];

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) => ScreenFrame(title: 'Rua e privacidade', children: [
        for (final (title, text) in kPrivacyText) ...[
          SectionTitle(title),
          Text(text, style: KTexto.corpo),
          const SizedBox(height: 12),
        ],
      ]);
}
