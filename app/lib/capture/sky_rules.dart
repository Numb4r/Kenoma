/// 1.0 · O céu e o tempo na sintonia (docs/GDD.md, "Lua, astros e sintonia" e "Modificadores do mundo"). Quem o céu aperta
/// resiste mais e rende mais; o clima e a hora fortalecem ou enfraquecem o tipo. Sai do instante e do lugar, igual para o
/// grupo. Números em `balance.json`, `sky`. Dart puro.
library;

import '../core/astro.dart';
import '../core/fnv.dart';
import '../core/zodiac.dart';
import 'eco_type.dart';

class SkyBalance {
  SkyBalance(Map<String, dynamic> j)
      : minLevel = (j['min_level'] as num).toInt(),
        moonIntensity = _d(j, 'moon_intensity'),
        moonXp = _d(j, 'moon_xp'),
        moonEcto = (j['moon_ecto'] as num).toInt(),
        signIntensity = _d(j, 'sign_intensity'),
        signXp = _d(j, 'sign_xp'),
        worldIntensity = _d(j, 'world_intensity'),
        retroChance = _d(j, 'retro_chance'),
        retroS = _d(j, 'retro_s'),
        capIntensity = _d(j, 'cap_intensity');

  static double _d(Map<String, dynamic> j, String k) => (j[k] as num).toDouble();

  /// Abaixo deste nível o céu não aperta ninguém: o começo é sem resistência.
  final int minLevel;
  final int moonEcto;
  final double moonIntensity, moonXp, signIntensity, signXp, worldIntensity, retroChance, retroS;

  /// O teto da soma: o céu muda a noite, não decide a captura.
  final double capIntensity;
}

/// O grupo que cada fase aperta. Na nova, todos; nas fases de transição, nenhum.
Set<EcoType> moonPressed(MoonPhase p) => switch (p) {
      MoonPhase.waxingCrescent => const {EcoType.fire, EcoType.water, EcoType.plant},
      MoonPhase.firstQuarter => const {EcoType.earth, EcoType.metal, EcoType.electric},
      MoonPhase.fullMoon => const {EcoType.light, EcoType.shadow, EcoType.spectral},
      MoonPhase.lastQuarter => const {EcoType.draconic, EcoType.fae, EcoType.digital},
      MoonPhase.newMoon => EcoType.values.toSet(),
      _ => const {},
    };

/// +1 fortalecido, -1 enfraquecido, 0 igual. O clima fala pelos multiplicadores dele ([climateSpawn], por tipo): o que ele
/// chama ele fortalece, o que ele afasta ele enfraquece.
int worldShift(EcoType type, {required int utc, required double sunAltDeg, Map<String, double> climateSpawn = const {}, bool eclipse = false}) {
  final mult = climateSpawn[type.name] ?? 1;
  var n = mult > 1 ? 1 : mult < 1 ? -1 : 0;
  final twilight = sunAltDeg.abs() < 6, night = sunAltDeg <= -6;
  if (night) n += switch (type) { EcoType.shadow || EcoType.spectral => 1, EcoType.light => -1, _ => 0 };
  if (twilight && type == EcoType.fae) n++;
  if (moonPhase(utc) == MoonPhase.fullMoon && (type == EcoType.fae || type == EcoType.spectral)) n++;
  if (eclipse && type == EcoType.draconic) n++;
  return n.clamp(-1, 1);
}

/// O que o céu faz numa sintonia: quanto a resistência sobe, quanto a mais ela rende e se o dial engasga ao contrário.
typedef SkyEffect = ({double intensity, double xpMult, int ecto, double? retroAtS, List<String> notes});

const SkyEffect kNoSky = (intensity: 0, xpMult: 1, ecto: 0, retroAtS: null, notes: <String>[]);

const String _saltRetro = 'MERCURY_';

SkyEffect skyEffect(SkyBalance b, EcoType type, {required int uid, required int utc, required double sunAltDeg, required int playerLevel, Map<String, double> climateSpawn = const {}, bool eclipse = false}) {
  if (playerLevel < b.minLevel) return kNoSky;
  final phase = moonPhase(utc), moon = moonPressed(phase).contains(type), sign = sunSign(utc), signed = sign.type == type.name;
  final shift = worldShift(type, utc: utc, sunAltDeg: sunAltDeg, climateSpawn: climateSpawn, eclipse: eclipse);
  final add = (moon ? b.moonIntensity : 0) + (signed ? b.signIntensity : 0) + shift * b.worldIntensity;
  final h = fnv1a64([uid, salt(_saltRetro)]) >>> 32;
  final retro = mercuryRetrograde(utc) && h % 1000 < b.retroChance * 1000;
  return (
    intensity: add.clamp(-b.capIntensity, b.capIntensity).toDouble(),
    xpMult: 1 + (moon ? b.moonXp : 0) + (signed ? b.signXp : 0),
    ecto: moon ? b.moonEcto : 0,
    retroAtS: retro ? 2 + (h ~/ 1000 % 30) / 10 : null,
    notes: [
      if (moon) '${moonPhaseNames[phase]}: resiste mais e rende mais',
      if (signed) 'Sol em ${sign.label}: resiste mais e rende mais',
      if (shift != 0) shift > 0 ? 'O tempo aqui o fortalece' : 'O tempo aqui o enfraquece',
      if (retro) 'Mercúrio retrógrado: o dial pode girar ao contrário por um instante',
    ],
  );
}
