/// O chão do estilo Completo (0.22.0) num bloco do cache: chão do bioma, verdes, água, quintal e muro, calçada (portuguesa
/// no Centro), meio-fio, asfalto (molhado na chuva), faixas, faixa de pedestre, a planta dos prédios, as sombras do sol e a
/// luz da hora; à noite, as poças de luz dos postes e, com chuva, o reflexo deles. É o que gira com o mapa: o bloco é
/// rasterizado já girado, em pixels de arte alinhados à tela (`CityFrame`), e só refeito quando muda o giro, o zoom, a
/// faixa da luz, a chuva ou o nível de detalhe. Só desenho.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../world/city_scene.dart';
import '../../world/lab_block.dart' show shadowOffset;
import '../lab/lab_art.dart';
import '../sprites/map_style.dart';
import '../../data/ground_pack.dart';

/// O quadro de pixels de arte de um giro e de um zoom: `(x, y)` em células z21 vira `R(angle) · (p − o) · kc`, com o eixo
/// y para baixo (o mesmo do `ArtRenderer`). Dois blocos no mesmo quadro encaixam pixel a pixel.
class CityFrame {
  const CityFrame({required this.angle, required this.kc, required this.ox, required this.oy});

  final double angle;

  /// Pixels de arte por célula z21.
  final double kc;

  /// A âncora do quadro (células z21): a origem dos pixels de arte e dos módulos de chão.
  final double ox, oy;

  ui.Offset map(double x, double y) {
    final c = math.cos(angle), s = math.sin(angle), dx = (x - ox) * kc, dy = (y - oy) * kc;
    return ui.Offset(dx * c - dy * s, dx * s + dy * c);
  }

  @override
  bool operator ==(Object other) => other is CityFrame && other.angle == angle && other.kc == kc && other.ox == ox && other.oy == oy;

  @override
  int get hashCode => Object.hash(angle, kc, ox, oy);
}

/// O que muda a cara do chão além do quadro: a faixa da luz (altitude e azimute do sol em degraus), a chuva e o detalhe.
class GroundKey {
  const GroundKey({required this.sunAltBand, required this.sunAzBand, required this.lights, required this.wet, required this.far, this.frost = false});

  final int sunAltBand, sunAzBand;
  /// [frost]: geada no chão (1.0).
  final bool lights, wet, far, frost;

  @override
  bool operator ==(Object other) => other is GroundKey && other.sunAltBand == sunAltBand && other.sunAzBand == sunAzBand && other.lights == lights && other.wet == wet && other.far == far && other.frost == frost;

  @override
  int get hashCode => Object.hash(sunAltBand, sunAzBand, lights, wet, far, frost);
}

/// Degraus da faixa da luz: o sol anda uns 15 graus por hora, então o chão é refeito a cada 15 a 20 minutos.
const double sunAltStepDeg = 3, sunAzStepDeg = 5;

GroundKey groundKeyFor({required double sunAltDeg, required double sunAzDeg, required bool wet, required bool far, bool frost = false}) =>
    GroundKey(sunAltBand: (sunAltDeg / sunAltStepDeg).round(), sunAzBand: (sunAzDeg / sunAzStepDeg).round(), lights: lightsOn(sunAltDeg), wet: wet, far: far, frost: frost);

ui.Paint _fill(int argb) => ui.Paint()
  ..color = ui.Color(argb)
  ..isAntiAlias = false;

/// A escala da poça de luz de poste com [kpm] pixels de arte da cidade por metro.
double lampPoolScale(double kpm) => (kpm * 0.8).clamp(1.0, 1.5);

/// A poça de luz de um poste em [l] (a dos postes e, 0.30.3, a da lanterna da Mina): três anéis de pixels (1.0), o miolo
/// cheio, o do meio com um pixel em quatro faltando e o de fora em xadrez. [z]: a escala; [px]: o lado de um pixel de arte
/// da cidade no canvas (1 no bloco da cidade). [dither] desligado (zoom aberto): sem o anel de fora. [lit]: o poste branco
/// do Iluminado, um pouco maior.
void paintLampPool(ui.Canvas c, ui.Offset l, double z, {double px = 1, bool dither = true, bool lit = false}) {
  final r0 = 3 * z, r1 = 5 * z, r2 = (lit ? 10 : 8) * z, n = (dither ? r2 : r1).ceil();
  final ax = (l.dx / px).floorToDouble(), ay = (l.dy / px).floorToDouble();
  final rings = [<double>[], <double>[], <double>[]];
  for (var y = -n; y <= n; y++) {
    for (var x = -n; x <= n; x++) {
      final d2 = x * x + y * y;
      final ring = d2 <= r0 * r0 ? 0 : (d2 <= r1 * r1 ? ((x + 2 * y) % 4 == 0 ? null : 1) : (dither && d2 <= r2 * r2 && (x + y).isEven ? 2 : null));
      if (ring != null) rings[ring]..add((ax + x + 0.5) * px)..add((ay + y + 0.5) * px);
    }
  }
  const alphas = [0.34, 0.20, 0.10];
  for (final (i, pts) in rings.indexed) {
    c.drawRawPoints(ui.PointMode.points, Float32List.fromList(pts), _dots(labColor(lit ? 'lamp_glow_lit' : 'lamp_glow'), px, alphas[i]));
  }
}

ui.Paint _dots(int argb, double px, [double a = 1]) => ui.Paint()
  ..color = ui.Color(argb).withValues(alpha: a)
  ..strokeWidth = px
  ..strokeCap = ui.StrokeCap.square
  ..isAntiAlias = false;

/// O que uma Fenda faz com o chão em volta (1.0): o centro em células z21 e o estado (`RiftStage.name`).
typedef RiftGround = ({double x, double y, String stage});

/// O raio da marca, em células z21, por estado.
const Map<String, int> riftGroundCells = {'nascent': 0, 'stable': 1, 'growing': 2, 'unstable': 3, 'collapse': 5, 'scar': 1};

const _bayer = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5];

/// A marca da Fenda no chão do bloco: pontilhado em células z21, de dentro para fora, com a borda quebrada, e as costuras.
void _riftGround(ui.Canvas c, RiftGround g, CityFrame f, ui.Offset o, ui.Rect box, LabArt art) {
  final n = riftGroundCells[g.stage] ?? 0;
  if (n == 0) return;
  final scar = g.stage == 'scar';
  final gx = g.x.floor(), gy = g.y.floor();
  final ca = math.cos(f.angle), sa = math.sin(f.angle);
  final mid = f.map(g.x, g.y) - o;
  final area = box.intersect(ui.Rect.fromCircle(center: mid, radius: (n + 1.5) * 1.42 * f.kc));
  if (area.width <= 0 || area.height <= 0) return;
  final pts = <double>[];
  for (var y = area.top.floor(); y < area.bottom; y++) {
    for (var x = area.left.floor(); x < area.right; x++) {
      final ax = x + o.dx.toInt(), ay = y + o.dy.toInt(); // o pixel no quadro: blocos vizinhos continuam o mesmo desenho
      // A borda entre células treme de 2 em 2 pixels.
      final h = cityHash([ax ~/ 2, ay ~/ 2, 0x51f7]);
      final wx = ax + (h % 7) - 3, wy = ay + ((h >>> 5) % 7) - 3;
      final cx = ((wx * ca + wy * sa) / f.kc + f.ox).floor() - gx, cy = ((wy * ca - wx * sa) / f.kc + f.oy).floor() - gy;
      final d = math.sqrt(cx * cx + cy * cy) / (n + 0.5);
      if (d > 1) continue;
      final level = scar ? 2 : (d < 0.34 ? 11 : (d < 0.67 ? 6 : 2));
      if (_bayer[(ay & 3) * 4 + (ax & 3)] < level) pts..add(x + 0.5)..add(y + 0.5);
    }
  }
  c.drawRawPoints(ui.PointMode.points, Float32List.fromList(pts), _dots(scar ? 0xFF6A6678 : 0xFF5A45B0, 1));
  if (scar) return;
  final inner = math.max(1, (n * 0.34).round());
  for (var cy = -inner; cy <= inner; cy++) {
    for (var cx = -inner; cx <= inner; cx++) {
      if ((cx + cy).isOdd || cx * cx + cy * cy > (inner + 0.5) * (inner + 0.5)) continue;
      final h = cityHash([gx + cx, gy + cy, 0x5ea]);
      final img = art.stamp('veil/seam_${'abc'[h % 3]}');
      if (img == null) return;
      final at = f.map(gx + cx + 0.2 + (h >>> 4) % 60 / 100, gy + cy + 0.2 + (h >>> 12) % 60 / 100) - o;
      c.drawImage(img, ui.Offset(at.dx.roundToDouble() - 4, at.dy.roundToDouble() - 1), ui.Paint()..filterQuality = ui.FilterQuality.none);
    }
  }
}

/// O bloco de chão pronto: a imagem e onde ela fica no quadro (o canto em pixels de arte inteiros).
class GroundChunk {
  GroundChunk(this.image, this.left, this.top, this.frame, this.key);

  final ui.Image image;
  final int left, top;
  final CityFrame frame;
  final GroundKey key;
}

/// O bloco gravado e ainda não rasterizado: a gravação, o canto e o tamanho. [toImage] rasteriza no thread de raster.
class RecordedChunk {
  RecordedChunk(this.picture, this.left, this.top, this.width, this.height, this.frame, this.key);

  final ui.Picture picture;
  final int left, top, width, height;
  final CityFrame frame;
  final GroundKey key;

  GroundChunk toImageSync() {
    final img = picture.toImageSync(width, height);
    picture.dispose();
    return GroundChunk(img, left, top, frame, key);
  }

  Future<GroundChunk> toImage() async {
    final img = await picture.toImage(width, height);
    picture.dispose();
    return GroundChunk(img, left, top, frame, key);
  }
}

/// Rasteriza o bloco já no quadro (o que está na tela sem imagem).
GroundChunk rasterGroundChunk({
  required int cx0,
  required int cy0,
  required int size,
  required CityFrame f,
  required GroundKey key,
  required double sunAltDeg,
  required double sunAzDeg,
  required double mpc,
  required LabArt art,
  required List<CityTile> tiles,
  required String Function(int cx, int cy) biomeAt,
  List<RiftGround> rifts = const [],
}) =>
    recordGroundChunk(cx0: cx0, cy0: cy0, size: size, f: f, key: key, sunAltDeg: sunAltDeg, sunAzDeg: sunAzDeg, mpc: mpc, art: art, tiles: tiles, biomeAt: biomeAt, rifts: rifts).toImageSync();

/// Grava o bloco de [size] × [size] células z21 com o canto em `(cx0, cy0)`. [tiles]: os tiles da cena que tocam o
/// retângulo (com folga para as sombras que vêm de fora). [biomeAt]: a chave do bioma da grade numa célula.
RecordedChunk recordGroundChunk({
  required int cx0,
  required int cy0,
  required int size,
  required CityFrame f,
  required GroundKey key,
  required double sunAltDeg,
  required double sunAzDeg,
  required double mpc,
  required LabArt art,
  required List<CityTile> tiles,
  required String Function(int cx, int cy) biomeAt,
  List<RiftGround> rifts = const [],
}) {
  // O bloco cobre 1 pixel de arte a mais de cada lado: vizinhos se sobrepõem com pixels iguais (mesmo quadro, mesmos módulos
  // ancorados), e a emenda nunca fica sem pixel.
  final e = 1 / f.kc;
  final corners = [f.map(cx0 - e, cy0 - e), f.map(cx0 + size + e, cy0 - e), f.map(cx0 + size + e, cy0 + size + e), f.map(cx0 - e, cy0 + size + e)];
  final left = corners.map((p) => p.dx).reduce(math.min).floor(), top = corners.map((p) => p.dy).reduce(math.min).floor();
  final right = corners.map((p) => p.dx).reduce(math.max).ceil(), bottom = corners.map((p) => p.dy).reduce(math.max).ceil();
  final w = math.max(1, right - left), h = math.max(1, bottom - top);
  final o = ui.Offset(left.toDouble(), top.toDouble());
  ui.Offset s(double x, double y) => f.map(x, y) - o;
  ui.Path poly(Float64List xy) {
    final p = ui.Path();
    for (var i = 0; i < xy.length; i += 2) {
      final q = s(xy[i], xy[i + 1]);
      i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
    }
    return p..close();
  }

  ui.Path rings(List<Float64List> rs) {
    final p = ui.Path()..fillType = ui.PathFillType.evenOdd;
    for (final r in rs) {
      p.addPath(poly(r), ui.Offset.zero);
    }
    return p;
  }

  /// A borda dos anéis sem as arestas em que o pacote cortou o polígono (a divisa do tile): ali a água e o verde continuam.
  ui.Path shore(List<Float64List> rs) {
    final p = ui.Path();
    for (final r in rs) {
      var open = false;
      for (var i = 0; i < r.length; i += 2) {
        final j = (i + 2) % r.length;
        if (_onTileEdge(r[i], r[j]) || _onTileEdge(r[i + 1], r[j + 1])) {
          open = false;
          continue;
        }
        final a = s(r[i], r[i + 1]), q = s(r[j], r[j + 1]);
        if (!open) p.moveTo(a.dx, a.dy);
        p.lineTo(q.dx, q.dy);
        open = true;
      }
    }
    return p;
  }

  ui.Paint edge(double width, ui.Paint p) => p..style = ui.PaintingStyle.stroke..strokeWidth = width..isAntiAlias = false;

  ui.Path line(Float64List xy) {
    final p = ui.Path();
    for (var i = 0; i < xy.length; i += 2) {
      final q = s(xy[i], xy[i + 1]);
      i == 0 ? p.moveTo(q.dx, q.dy) : p.lineTo(q.dx, q.dy);
    }
    return p;
  }

  // Os módulos de chão ancorados na origem do quadro e girados com ele (0.22.2): o desenho do chão (remendo, óleo, junta,
  // onda da calçada) gira junto com o chão, nunca fica preso à tela; dois blocos vizinhos continuam o mesmo desenho.
  final ca = math.cos(f.angle), sa = math.sin(f.angle);
  final shaderM = Float64List.fromList([ca, sa, 0, 0, -sa, ca, 0, 0, 0, 0, 1, 0, -left.toDouble(), -top.toDouble(), 0, 1]);
  ui.Paint tiled(ui.Image img) => ui.Paint()
    ..isAntiAlias = false
    ..filterQuality = ui.FilterQuality.none
    ..shader = ui.ImageShader(img, ui.TileMode.repeated, ui.TileMode.repeated, shaderM);
  ui.Paint ground(String k) => tiled(art.pattern(k, far: key.far));

  final kpm = f.kc / mpc; // pixels de arte por metro
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec, ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
  c.clipPath(ui.Path()..addPolygon([for (final p in corners) p - o], true), doAntiAlias: false);

  // 1. O chão de cada célula pelo bioma. O Vazio com casa vira bairro (a grade marca quase todo bairro como Vazio).
  final built = <int>{};
  final buildings = [for (final t in tiles) ...t.buildings];
  for (final b in buildings) {
    final (bl, bt, br, bb) = b.bounds;
    if (br < cx0 - 1 || bl > cx0 + size + 1 || bb < cy0 - 1 || bt > cy0 + size + 1) continue;
    built.add(b.centroid.$1.floor() * 0x100000 + b.centroid.$2.floor());
  }
  // O Vazio cercado de cidade (3 ou mais vizinhos de cidade) pega o chão mais comum deles: terra batida só onde é campo
  // aberto de verdade, não no meio do Centro. Só desenho; a grade lógica não muda.
  const city = {'urban', 'residential', 'lit', 'sacred'};
  String groundOf(int x, int y) {
    final k = biomeAt(x, y);
    if (k != 'void') return groundRecipes.containsKey(k) ? k : 'urban';
    if (built.contains(x * 0x100000 + y)) return 'residential';
    final near = <String, int>{};
    for (var dy = -1; dy <= 1; dy++) {
      for (var dx = -1; dx <= 1; dx++) {
        final n = (dx == 0 && dy == 0) ? 'void' : biomeAt(x + dx, y + dy);
        if (city.contains(n)) near[n] = (near[n] ?? 0) + 1;
      }
    }
    final total = near.values.fold(0, (a, b) => a + b);
    if (total < 3) return 'empty';
    return near.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  for (var y = cy0 - 1; y <= cy0 + size; y++) {
    for (var x = cx0 - 1; x <= cx0 + size; x++) {
      final cell = ui.Path()..addPolygon([s(x + 0.0, y + 0.0), s(x + 1.0, y + 0.0), s(x + 1.0, y + 1.0), s(x + 0.0, y + 1.0)], true);
      c.drawPath(cell, ground(groundOf(x, y)));
    }
  }
  // 1b. 0.23.1: o uso do solo do OSM por cima do chão neutro do bioma (lote residencial, comércio, baldio, estacionamento e
  // piso de pedestre, nessa ordem); a zona do Centro só recorta a calçada portuguesa, mais abaixo.
  final areas = {for (final t in tiles) ...t.areas}.toList()..sort((a, b) => a.kind.index.compareTo(b.kind.index));
  final mosaicZone = ui.Path();
  for (final a in areas) {
    final recipe = groundRecipeOf[a.kind];
    if (recipe == null) {
      mosaicZone.addPath(poly(a.xy), ui.Offset.zero);
      continue;
    }
    c.drawPath(poly(a.xy), ground(recipe));
  }
  // 2. Verdes (com a borda de 1 px) e água.
  for (final t in tiles) {
    for (final g in t.greens) {
      final p = rings(g);
      c.drawPath(p, ground('green'));
      c.drawPath(shore(g), edge(1, _fill(labColor('grass_dark'))));
    }
    // 1.0: a água com margem. Da terra para dentro: 2 px de barro, 1 px de espuma quebrada, 2 px de raso, a água e, a mais
    // de 12 px da margem, o fundo.
    for (final g in t.waters) {
      final p = rings(g), rim = shore(g);
      c.drawPath(rim, edge(4, ui.Paint()..color = ui.Color(labColor('shore')).withValues(alpha: 0.6)));
      c.save();
      c.clipPath(p, doAntiAlias: false);
      c.drawPath(p, ground('water'));
      c.drawPath(p, ui.Paint()..isAntiAlias = false..color = ui.Color(labColor('water_deep')).withValues(alpha: 0.4));
      c.drawPath(rim, edge(24, ground('water')));
      c.drawPath(rim, edge(6, ui.Paint()..color = ui.Color(labColor('water_light')).withValues(alpha: 0.5)));
      c.drawPath(rim, edge(2, ground('water')));
      c.drawPath(rim, edge(2, tiled(art.stamp('foam_edge')!)));
      c.restore();
    }
  }
  // 3. O lote dos prédios: quintal com muro e portão no Residencial, a frente clara da loja no Iluminado.
  for (final b in buildings) {
    final ring = switch (b.look.biome) { 'residential' => 'yard', 'lit' => 'lit', 'sacred' => 'sacred', 'empty' => 'lot', _ => null };
    if (ring == null) continue;
    final wpx = (ring == 'yard' ? 4 + b.hash % 3 : 2) * kpm * 0.9;
    final path = poly(b.xy);
    if (ring == 'yard') {
      c.drawPath(path, ui.Paint()..style = ui.PaintingStyle.stroke..strokeWidth = 2 * wpx + 2..strokeJoin = ui.StrokeJoin.miter..isAntiAlias = false..color = ui.Color(labColor('fence')));
    }
    c.drawPath(path, ground(ring)..style = ui.PaintingStyle.stroke..strokeWidth = 2 * wpx..strokeJoin = ui.StrokeJoin.miter);
    if (ring == 'yard' && !key.far) _gate(c, b, s, wpx);
  }
  // 4. Ruas: calçada (a portuguesa por cima só na zona do Centro), meio-fio, asfalto, faixa central e faixa de pedestre.
  final roads = [for (final t in tiles) ...t.roads];
  final sidewalks = ui.Path();
  for (final r in roads) {
    final sw = sidewalkWidthM(r.cls);
    if (sw <= 0) continue;
    c.drawPath(line(r.xy), ground('sidewalk')..style = ui.PaintingStyle.stroke..strokeWidth = (roadWidthM(r.cls) + 2 * sw) * kpm..strokeCap = ui.StrokeCap.square);
    sidewalks.addPath(line(r.xy), ui.Offset.zero);
  }
  if (!key.far) {
    c.save();
    c.clipPath(mosaicZone, doAntiAlias: false);
    for (final r in roads) {
      final sw = sidewalkWidthM(r.cls);
      if (sw > 0) c.drawPath(line(r.xy), ground('sidewalk_mosaic')..style = ui.PaintingStyle.stroke..strokeWidth = (roadWidthM(r.cls) + 2 * sw) * kpm..strokeCap = ui.StrokeCap.square);
    }
    c.restore();
  }
  // 1.0: a geada em manchas, por célula z21, em tudo o que não é água nem asfalto.
  if (key.frost) {
    if (art.stamp('snow_patch') case final img?) {
      final dry = ui.Path()
        ..fillType = ui.PathFillType.evenOdd
        ..addRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()));
      for (final t in tiles) {
        for (final g in t.waters) {
          dry.addPath(rings(g), ui.Offset.zero);
        }
      }
      final cells = ui.Path();
      for (var y = cy0 - 1; y <= cy0 + size; y++) {
        for (var x = cx0 - 1; x <= cx0 + size; x++) {
          if (cityHash([x, y, 0xf205]) % 10 < 6) cells.addPolygon([s(x + 0.0, y + 0.0), s(x + 1.0, y + 0.0), s(x + 1.0, y + 1.0), s(x + 0.0, y + 1.0)], true);
        }
      }
      c.save();
      c.clipPath(dry, doAntiAlias: false);
      c.drawPath(cells, tiled(img));
      c.restore();
    }
  }
  for (final r in roads) {
    if (r.cls == 'pedestrian') {
      c.drawPath(line(r.xy), edge(math.max(2, roadWidthM(r.cls) * kpm) + 2, _fill(labColor('sidewalk_dark')))); // 1.0: a trilha com borda contra a grama
      c.drawPath(line(r.xy), ground('sidewalk')..style = ui.PaintingStyle.stroke..strokeWidth = math.max(2, roadWidthM(r.cls) * kpm));
      continue;
    }
    c.drawPath(line(r.xy), ui.Paint()..style = ui.PaintingStyle.stroke..strokeWidth = roadWidthM(r.cls) * kpm + 2..isAntiAlias = false..color = ui.Color(labColor('sidewalk_dark')));
  }
  final asphalt = key.wet ? 'road_wet' : 'road';
  for (final r in roads) {
    if (r.cls != 'pedestrian') c.drawPath(line(r.xy), ground(asphalt)..style = ui.PaintingStyle.stroke..strokeWidth = roadWidthM(r.cls) * kpm..strokeCap = ui.StrokeCap.round);
  }
  if (!key.far) {
    for (final (ri, r) in roads.indexed) {
      if (r.cls == 'principal' || r.cls == 'secondary') _lanes(c, [for (var i = 0; i < r.xy.length; i += 2) s(r.xy[i], r.xy[i + 1])], ri + r.xy.length);
    }
  }
  for (final t in tiles) {
    for (final p in t.props) {
      if (p.kind == 'crosswalk') _crosswalk(c, p, s, kpm, f.angle);
    }
  }
  // 5. A planta dos prédios (por baixo das paredes e do telhado, desenhados a cada quadro).
  for (final b in buildings) {
    c.drawPath(poly(b.xy), _fill(wallStyleFor(b.look.styleType, b.look.biome).wallShade));
  }
  // 6. A luz quente da hora sobre o chão iluminado; depois as sombras, frias, num pano só (nunca escurecem duas vezes).
  final split = sceneLightSplit(sunAltDeg);
  c.drawRect(ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), ui.Paint()..color = ui.Color(split.warm).withValues(alpha: split.warmAlpha));
  if (sunAltDeg > 0) {
    final shadowA = ((labColor('shadow') >>> 24) & 0xff) / 255;
    c.saveLayer(null, ui.Paint()..color = ui.Color(0xFF000000).withValues(alpha: shadowA));
    final sp = _fill(mixArgb(0xFF000000 | labColor('shadow'), split.cool, split.coolAlpha)); // 0.23.2: a cor da chave `shadow`, translúcida
    for (final b in buildings) {
      final off = shadowOffset(sunAltDeg, sunAzDeg, b.look.fakeHeightPx * kpm, rotationRad: f.angle);
      if (off == null) continue;
      final base = [for (var i = 0; i < b.xy.length; i += 2) s(b.xy[i], b.xy[i + 1])];
      final d = ui.Offset(off.$1, off.$2);
      c.drawPath(ui.Path()..addPolygon([for (final p in base) p + d], true), sp);
      for (var i = 0; i < base.length; i++) {
        final a = base[i], q = base[(i + 1) % base.length];
        c.drawPath(ui.Path()..addPolygon([a, q, q + d, a + d], true), sp);
      }
    }
    // 0.23.1: a sombra das árvores saiu do chão: vai de pé, com a copa (`CityUpright`).
    c.restore();
  }
  for (final g in rifts) {
    _riftGround(c, g, f, o, ui.Rect.fromLTWH(0, 0, w.toDouble(), h.toDouble()), art);
  }
  // 7. À noite, as poças de luz dos postes no chão (sem o tom da hora por cima) e, com chuva, o reflexo no asfalto molhado.
  if (key.lights) {
    final z = lampPoolScale(kpm);
    for (final t in tiles) {
      for (final p in t.props) {
        if (p.kind != 'lamp') continue;
        final l = s(p.x, p.y);
        paintLampPool(c, l, z, dither: !key.far, lit: biomeAt(p.x.floor(), p.y.floor()) == 'lit');
        if (key.wet) {
          // O reflexo: uma faixa vertical curta e quebrada embaixo do poste (vertical na tela, como a luz refletida).
          final refl = _fill(labColor('lamp_reflect'));
          for (var y = 3; y < 3 + 10.5 * z; y++) {
            if ((y + p.hash) % 3 == 0) continue;
            final wv = y < 8 ? 3.0 : 1.0;
            c.drawRect(ui.Rect.fromLTWH(l.dx.floorToDouble() - (wv > 1 ? 1 : 0), l.dy.floorToDouble() + y, wv, 1), refl..color = ui.Color(labColor('lamp_reflect')).withValues(alpha: (0.55 - y * 0.027).clamp(0.0, 1.0)));
          }
        }
      }
    }
  }
  return RecordedChunk(rec.endRecording(), left, top, w, h, f, key);
}

/// Os dois lados de uma aresta em cima da mesma divisa de tile (a menor grade de tiles do pacote tem 32 células).
bool _onTileEdge(double a, double b) => a == b && a % 32 == 0;

/// O portão no muro da casa: 3 a 4 px no meio da aresta mais longa (quase sempre a da rua nos lotes do bairro).
void _gate(ui.Canvas c, CityBuilding b, ui.Offset Function(double, double) s, double wpx) {
  var best = 0, bestL = -1.0;
  final n = b.length;
  for (var i = 0; i < n; i++) {
    final j = (i + 1) % n, dx = b.xy[2 * j] - b.xy[2 * i], dy = b.xy[2 * j + 1] - b.xy[2 * i + 1], l = dx * dx + dy * dy;
    if (l > bestL) (best, bestL) = (i, l);
  }
  final j = (best + 1) % n;
  final a = s(b.xy[2 * best], b.xy[2 * best + 1]), q = s(b.xy[2 * j], b.xy[2 * j + 1]);
  final mid = (a + q) / 2, dir = q - a, len = dir.distance;
  if (len < 4) return;
  final u = dir / len;
  final cen = (a + q) / 2;
  // A normal para fora do prédio: do centro do prédio para o meio da aresta.
  final cc = s(b.centroid.$1, b.centroid.$2);
  var nrm = ui.Offset(-u.dy, u.dx);
  if ((nrm.dx * (cen.dx - cc.dx) + nrm.dy * (cen.dy - cc.dy)) < 0) nrm = -nrm;
  final at = mid + nrm * (wpx + 0.5);
  final gw = 3 + b.hash % 2;
  for (var k = -gw ~/ 2; k <= gw ~/ 2; k++) {
    final p = at + u * k.toDouble();
    c.drawRect(ui.Rect.fromLTWH(p.dx.floorToDouble(), p.dy.floorToDouble(), 1, 1), _fill(labColor(k.isEven ? 'gate' : 'gate_dark')));
  }
}

/// Faixa central tracejada: 4 px aceso, 6 apagado, um em quatro gasto e um em sete faltando (hash do traço).
void _lanes(ui.Canvas canvas, List<ui.Offset> pts, int road) {
  final lane = _fill(labColor('lane')), worn = _fill(labColor('lane_worn'));
  var d = 0.0, n = 0;
  for (var i = 0; i + 1 < pts.length; i++) {
    final a = pts[i], b = pts[i + 1], len = (b - a).distance;
    if (len < 1) continue;
    final dir = (b - a) / len;
    for (var u = 0.0; u < len; u += 1) {
      final phase = (d + u) % 10;
      if (phase < 1) n++;
      if (phase >= 4) continue;
      final h = cityHash([road, n]);
      if (h % 7 == 0) continue;
      final p = a + dir * u;
      canvas.drawRect(ui.Rect.fromLTWH(p.dx.floorToDouble(), p.dy.floorToDouble(), 1, 1), h % 4 == 0 ? worn : lane);
    }
    d += len;
  }
}

/// A faixa de pedestre: barras de 1 px no sentido da rua, a cada 2 px através do asfalto, com uns 3 m de comprimento.
void _crosswalk(ui.Canvas c, CityProp p, ui.Offset Function(double, double) s, double kpm, double frameAngle) {
  final center = s(p.x, p.y);
  final a = p.angle + frameAngle;
  final along = ui.Offset(math.cos(a), math.sin(a)), across = ui.Offset(-along.dy, along.dx);
  final half = p.widthM / 2 * kpm, depth = 1.5 * kpm;
  final paint = _fill(labColor('crosswalk'));
  for (var v = -half + 1; v <= half - 1; v += 1) {
    if (((v + half).round()).isOdd) continue; // as barras correm ao longo da rua e se repetem através dela
    for (var u = -depth; u <= depth; u += 1) {
      final q = center + along * u + across * v;
      c.drawRect(ui.Rect.fromLTWH(q.dx.floorToDouble(), q.dy.floorToDouble(), 1, 1), paint);
    }
  }
}
