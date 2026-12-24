-- Os itens (docs/art/icones-24.md, seção 2). Rodar: tools/art/rodar.sh tools/art/ui/icon24/items.lua
local L = dofile(KENOMA_ART .. 'ui/icon24/lib.lua')
local PALETA = dofile(KENOMA_ART .. 'ui/types/palette.lua')
local M = L.M
local R, C, E, P, Ln, U, Mn, I, Rw = L.ret, L.circ, L.elipse, L.poli, L.linha, L.uniao, L.menos, L.inter, L.rows

local TIPO = {}
for _, p in ipairs(PALETA) do
  local l, m, d = p.l:sub(2):lower(), p.m:sub(2):lower(), p.d:sub(2):lower()
  TIPO[p.id] = { nome = p.id, L.mix(l, 'ffffff', 0.5), l, m, d }
end

-- Mapa do criativo: maiúscula = material sombreado, minúscula = o mesmo no tom 4, o = vidro escuro no tom 1.
local LETRA = { B = M.barro, M = M.madeira, F = M.ferro, L = M.latao, G = M.giz, P = M.pano, C = M.couro, V = M.veu,
  D = M.vidroEscuro, K = M.vidro, W = M.cera, S = M.pedra, N = M.gelo, H = M.chama, A = M.agua }
local function mapa(t, y0, rows)
  for _, ch in ipairs({ 'B', 'M', 'F', 'L', 'G', 'P', 'C', 'V', 'D', 'K', 'W', 'S', 'N', 'H', 'A' }) do
    local todo, baixo = {}, {}
    for j, r in ipairs(rows) do
      todo[j] = r:gsub('.', function(c) return (c:upper() == ch or (ch == 'D' and c == 'o')) and '#' or '.' end)
      baixo[j] = r:gsub('.', function(c) return c == ch:lower() and '#' or '.' end)
    end
    local m = Rw(2, y0, todo)
    if next(m) then t:por(m, LETRA[ch], true) t:chapa(Rw(2, y0, baixo), LETRA[ch], 4) end
  end
  for j, r in ipairs(rows) do
    for i = 1, #r do if r:sub(i, i) == 'o' then t:px1(1 + i, y0 + j - 1, M.vidroEscuro, 1) end end
  end
end
local itens = {}
local function item(id, f) itens[#itens + 1] = { id, f } end
local function gota(t, x, y, m) t:por(Rw(x, y, { '.#.', '###', '###', '.#.' }), m) t:px1(x + 1, y + 1, m, 1) end
local function rolha(t, x, y, w) t:por(R(x, y, w or 4, 3, 1), M.madeira) t:px1(x + 1, y + 1, M.madeira, 1) end
local function floco(t, x, y) t:marca(x - 1, y - 1, { '.r.', 'rrr', '.r.' }, M.gelo) end
local function fumaca(t, pontos) for _, p in ipairs(pontos) do t:por(C(p[1], p[2], p[3]), M.veu) end end

-- ================================================================ selos
-- borda(t, mat) desenha a silhueta e devolve o centro e o raio da face.
local function face(t, m, cx, cy, r)
  local f = C(cx, cy, r)
  t:chapa(f, m, 3)
  t:chapa(Mn(f, C(cx + 1, cy + 1, r)), m, 4)
  t:chapa(Mn(f, C(cx - 1, cy - 1, r)), m, 2)
end
local function selo(id, mat, borda, emb)
  item('seal_' .. id, function(t)
    local cx, cy, r = borda(t, mat)
    face(t, mat, cx, cy, r)
    t:emblema(math.floor(cx) - 4, math.floor(cy) - 4, emb, mat)
  end)
end
local function disco(t, m, cx, cy, r) t:por(C(cx, cy, r), m) end

selo('simple', M.veu, function(t, m)
  disco(t, m, 12, 12, 7.5) return 12, 12, 5.8
end,
  { '...##...', '...##...', '..####..', '..#..#..', '.##..##.', '.#....#.', '########', '########' })
selo('reinforced', M.veu, function(t, m)
  disco(t, m, 12, 12, 7.5)
  for _, p in ipairs({ { 3, 3 }, { 17, 3 }, { 3, 17 }, { 17, 17 } }) do t:por(R(p[1], p[2], 4, 4, 1), M.ferro) t:px1(p[1] + 1, p[2] + 1, M.ferro, 1) end
  return 12, 12, 6
end, { '...##...', '..####..', '..#..#..', '.##..##.', '.#.##.#.', '##....##', '########', '........' })
selo('sigil', M.veu, function(t, m)
  t:por(U(C(10, 10, 7.2), Ln(13, 13, 18, 16, 4), Ln(18, 16, 18, 19, 3), C(18, 20, 2.3)), m)
  return 10, 10, 5.5
end, { '...##...', '..#..#..', '..#..#..', '.#....#.', '.#.##.#.', '########', '........', '..####..' })
selo('fire', TIPO.fire, function(t, m)
  t:por(U(C(12, 14, 7), P({ 5, 12, 5, 4, 10, 9 }), P({ 9, 9, 12, 2, 15, 9 }), P({ 14, 9, 19, 4, 19, 12 })), m)
  return 12, 14, 5.5
end, { '...#....', '...#..#.', '..##..#.', '..##.##.', '.######.', '.###.##.', '.##..##.', '..####..' })
selo('water', TIPO.water, function(t, m)
  t:por(U(C(12, 8.5, 6.3), R(11, 13, 2, 5), P({ 12, 15, 15.5, 19, 14, 22, 10, 22, 8.5, 19 })), m)
  t:px1(10, 19, m, 1)
  return 12, 8.5, 5
end, { '........', '.##...#.', '#..#.#.#', '....#...', '.##...#.', '#..#.#.#', '....#...', '........' })
selo('plant', TIPO.plant, function(t, m)
  t:por(C(10, 13.5, 7.5), m)
  t:por(P({ 13, 8, 13, 3, 18, 2, 17, 7 }), TIPO.plant)
  t:por(P({ 15, 10, 17, 6, 21, 7, 19, 11 }), TIPO.plant)
  t:riscar(14, 6, 16, 4, TIPO.plant, 1)
  return 10, 14, 5.5
end, { '##....##', '###..###', '.##..##.', '...##...', '...##...', '...##...', '..####..', '........' })
selo('earth', TIPO.earth, function(t, m)
  t:por(P({ 7, 6, 15, 6, 16.5, 10, 19, 10, 22, 12.5, 17, 18, 7, 18, 2, 12 }), m)
  t:riscar(17, 9, 14, 8, m, 4)
  return 11, 12, 5.8
end, { '...##...', '..####..', '..####..', '........', '.###.###', '########', '.###.###', '........' })
selo('electric', TIPO.electric, function(t, m)
  t:por(Mn(C(12, 12, 9), P({ 10, 0, 19, 0, 12, 9, 18, 9, 13, 16, 23, 8, 19, 6, 23, 1 }), P({ 17, 0, 23, 0, 23, 9 })), m)
  return 10, 13, 6
end, { '...####.', '..###...', '.###....', '.######.', '...###..', '..###...', '.##.....', '.#......' })
selo('metal', TIPO.metal, function(t, m)
  t:por(P({ 8, 5, 16, 5, 19, 8, 19, 16, 16, 19, 8, 19, 5, 16, 5, 8 }), m)
  for _, p in ipairs({ { 10, 2 }, { 10, 19 }, { 2, 10 }, { 19, 10 } }) do
    local v = p[2] == 10
    t:por(R(p[1], p[2], v and 3 or 4, v and 4 or 3), m)
    t:marca(p[1] + 1, p[2] + 1, { 'e' }, m)
  end
  return 12, 12, 5.8
end, { '........', '########', '.#######', '...####.', '...##...', '..####..', '.######.', '........' })
selo('light', TIPO.light, function(t, m)
  t:por(U(R(11, 3, 2, 3), R(11, 18, 2, 3), R(3, 11, 3, 2), R(18, 11, 3, 2)), m)
  for _, p in ipairs({ { 5, 5 }, { 18, 5 }, { 5, 18 }, { 18, 18 } }) do t:por(R(p[1], p[2], 2, 2), m) end
  t:por(C(12, 12, 6.5), m)
  return 12, 12, 5.5
end, { '...##...', '..####..', '.##..##.', '###..###', '.##..##.', '..####..', '...##...', '........' })
selo('shadow', TIPO.shadow, function(t, m) t:por(Mn(C(12, 12, 8), C(17.6, 6.4, 2.5)), m) return 12, 12, 6 end,
  { '..###...', '.###....', '###.....', '###.....', '###.....', '.###..#.', '..####..', '........' })
selo('spectral', TIPO.spectral, function(t, m)
  t:por(U(C(12, 9, 6.8), R(6, 9, 13, 6), P({ 6, 14, 10, 14, 6, 22 }), P({ 10, 14, 15, 14, 12.5, 22 }), P({ 15, 14, 19, 14, 20, 22 })), m)
  return 12, 10, 5.5
end, { '.######.', '#......#', '#.####.#', '#.#..#.#', '#.#.##.#', '#.#....#', '#..####.', '.#......' })
selo('digital', TIPO.digital, function(t, m)
  t:por(U(R(3, 8, 14, 12), R(5, 6, 10, 16), R(7, 4, 6, 2)), m)
  t:por(R(16, 3, 2, 2), m)
  t:por(R(19, 6, 2, 2), m)
  return 10, 13, 6
end, { '###..###', '###..###', '###..###', '........', '........', '###..###', '###..###', '###..###' })
selo('fae', TIPO.fae, function(t, m)
  t:por(Rw(2, 5, { '##...', '####.', '#####', '#####', '.####', '..###', '.####', '####.', '###..' }), m)
  t:por(Rw(17, 5, { '...##', '.####', '#####', '#####', '####.', '###..', '####.', '.####', '..###' }), m)
  t:por(C(12, 12, 6.5), m)
  return 12, 12, 5.5
end, { '..####..', '.######.', '##.##.##', '########', '...##...', '...##...', '..####..', '........' })
selo('draconic', TIPO.draconic, function(t, m)
  t:por(P({ 4, 3, 20, 3, 20, 12, 17, 17, 12, 22, 7, 17, 4, 12 }), m)
  t:riscar(11, 18, 11, 19, m, 2)
  return 12, 11, 6.5
end, { '........', '###..###', '#.#..#.#', '.#....#.', '...##...', '..#..#..', '...##...', '........' })
selo('umbral', TIPO.shadow, function(t, m)
  local tras, frente = C(17.5, 12, 5.8), C(8.5, 12, 6.5)
  t:por(tras, m)
  t:chapa(tras, { nome = m.nome, '5a45b0', '5a45b0', '5a45b0', '5a45b0' }, 4)
  t:por(frente, m)
  t:chapa(I(Mn(frente, C(7.5, 12, 6.5)), tras), m, 1)
  return 8.5, 12, 5
end, { '........', '........', '#......#', '##....##', '.######.', '..#..#..', '........', '........' })
selo('moonlit', TIPO.fae, function(t, m)
  t:por(Mn(C(9, 9, 7), C(12, 12, 6)), M.latao)
  t:por(C(13, 13, 7.5), m)
  return 13, 13, 5.5
end, { '...###..', '.###....', '.##.....', '###..##.', '###..##.', '.##.....', '.###....', '...###..' })
selo('haunt', TIPO.spectral, function(t, m)
  t:por(Mn(E(12, 17, 6.5, 5), E(12, 17.5, 4, 2.6)), M.ferro)
  t:furo(E(12, 18, 3.4, 2.2))
  t:por(C(12, 8.5, 6.5), m)
  t:por(R(10, 13, 4, 3), M.ferro)
  return 12, 8.5, 5
end, { '..####..', '.######.', '.######.', '..####..', '...##...', '...##...', '..####..', '..####..' })

-- ================================================================ recipientes
item('vessel_glass', function(t)
  t:garrafa('alta', 8, 4, M.vidro)
  t:por(U(R(7, 2, 10, 3, 1), R(10, 4, 4, 3)), M.vidro)
  t:chapa(R(10, 3, 4, 1), M.vidro, 4)
  t:marca(13, 13, { '.c', '.c', '.c', 'c.' }, M.vidro)
end)
item('rain_water', function(t)
  t:garrafa('alta', 6, 4, M.vidro, M.agua, 0.66)
  rolha(t, 8, 3)
  gota(t, 16, 9, M.agua)
end)
item('snow', function(t)
  t:garrafa('alta', 8, 5, M.vidro)
  t:por(U(E(12, 5.5, 5.5, 2.5), E(12, 4, 3.5, 2.5)), M.gelo)
  floco(t, 11, 12) floco(t, 14, 16) floco(t, 10, 18)
end)
item('snow_water', function(t)
  t:garrafa('alta', 7, 4, M.vidro, M.agua, 0.33)
  t:por(P({ 9, 4, 17, 1, 19, 5, 12, 8 }), M.madeira)
  t:riscar(12, 4, 17, 3, M.madeira, 1)
  floco(t, 11, 12)
  t:marca(9, 14, { 'r...r', '..c..' }, M.gelo)
  t:por(E(12, 21, 8, 1.6), M.agua)
end)
item('vessel_thermal', function(t)
  t:por(Mn(C(16, 13, 4.5), C(16, 13, 2.4)), M.couro)
  t:garrafa('alta', 6, 4, M.vidro)
  rolha(t, 8, 3)
  t:por(R(5, 9, 10, 11, 2), M.pano)
  for y = 11, 17, 3 do t:riscar(6, y, 13, y, M.pano, 4) end
  for x = 7, 13, 3 do t:riscar(x, 10, x, 18, M.pano, 2) end
end)

item('vessel_dark', function(t)
  t:garrafa('redonda', 6, 5, M.vidroEscuro)
  t:por(R(6, 3, 12, 3, 1), M.vidroEscuro)
  t:chapa(R(8, 4, 8, 1), M.vidroEscuro, 4)
  t:marca(9, 12, { '.rr', 'r..', 'r..' }, M.vidroEscuro)
  t:marca(14, 15, { '..c', '.c.' }, M.vidroEscuro)
end)
local function lua_(t, x, y) t:garrafa('redonda', x, y, M.vidroEscuro) end
item('moonlight_new', function(t)
  mapa(t, 4, {
    '.......WWWWWW.......',
    '......WWWWWWWW......',
    '......WWWWWWWW......',
    '.......DDDDDDW......',
    '.....DDDDDDDDDD.....',
    '...DDDDDDDDDDDDDD...',
    '..DDDDDDooooDDDDDD..',
    '.DDDDDDoDDDDoDDDDDD.',
    '.DDDDDoDDDDDDoDDDDD.',
    '.DDDDDoDDDDDDoDDDDD.',
    '.DDDDDoDDDDDDoDDDDD.',
    '.DDDDDDoDDDDoDDDDDD.',
    '..DDDDDDooooDDDDDD..',
    '.....DDDDDDDDDD.....',
    '....................',
  })
  t:riscar(4, 12, 4, 15, M.vidroEscuro, 1)
end)
item('moonlight_waxing', function(t)
  t:por(R(12, 6, 5, 9), M.vidroEscuro)
  t:por(C(14, 15.5, 6), M.vidroEscuro)
  t:por(R(12, 2, 5, 5, 1), M.madeira)
  t:por(Mn(C(14, 15.5, 4), C(16.5, 14.5, 3.6)), M.latao)
  t:faisca(5, 5) t:faisca(5, 11)
end)
item('moonlight_full', function(t)
  lua_(t, 6, 7)
  rolha(t, 10, 6)
  t:por(C(12, 16.5, 4.3), M.latao)
  t:marca(10, 15, { 'r..', '...', '..e', '.e.' }, M.latao)
  t:faisca(7, 5) t:faisca(12, 3) t:faisca(17, 5)
end)
item('moonlight_waning', function(t)
  t:por(Ln(10, 13, 16, 7, 5.5), M.vidroEscuro)
  t:por(C(9, 14, 6.8), M.vidroEscuro)
  t:por(Ln(17, 6, 20, 3, 4.5), M.madeira)
  t:por(Mn(C(9, 14, 4.2), C(6.5, 13, 3.8)), M.latao)
  t:marca(6, 9, { '.r', 'r.' }, M.vidroEscuro)
  t:faisca(19, 14) t:faisca(16, 20)
end)

local function cone(t, x, y, liq, nivel) t:garrafa('conica', x, y, M.vidro, liq, nivel) end
item('tonic_focus', function(t)
  cone(t, 4, 5, M.veu, 0.55)
  rolha(t, 8, 3)
  gota(t, 15, 2, M.vidroEscuro) gota(t, 17, 7, M.vidroEscuro) gota(t, 16, 13, M.vidroEscuro)
end)
item('tonic_vigil', function(t)
  t:por(Ln(12, 11, 9, 8, 3), M.vidro)
  t:por(Ln(9, 8, 14, 5, 3), M.vidro)
  t:por(Ln(14, 5, 12, 3, 3), M.vidro)
  t:por(P({ 10, 10, 14, 10, 19, 21, 5, 21 }), M.vidro)
  t:chapa(P({ 9, 15, 15, 15, 17, 19, 7, 19 }), M.ferrugem, 3)
  t:riscar(9, 15, 14, 15, M.ferrugem, 1)
  t:riscar(10, 18, 15, 18, M.ferrugem, 4)
  rolha(t, 10, 2)
  t:marca(9, 16, { 'rc', 'c.' }, M.ferrugem)
end)
item('tonic_rift', function(t)
  cone(t, 3, 5, M.veu, 0.45)
  t:por(R(5, 4, 8, 2), M.vidro)
  fumaca(t, { { 11, 3.5, 2 }, { 15, 4.5, 2.5 }, { 18, 8, 2.5 } })
  t:px1(17, 7, M.veu, 1)
end)
item('tonic_waxing', function(t)
  t:por(Mn(C(16, 8, 5), C(13.5, 8, 4.8)), M.latao)
  cone(t, 4, 5, M.folha, 0.5)
  rolha(t, 8, 3)
  t:marca(18, 5, { 'rc', '.b', '.e' }, M.latao)
end)
item('ref_green_infusion', function(t)
  t:por(Mn(C(18, 13, 4), C(18, 13, 2)), M.barro)
  t:por(U(E(11, 15, 8, 6), R(6, 7, 10, 6)), M.barro)
  t:por(U(R(5, 4, 12, 4, 1), P({ 5, 7, 8, 7, 6, 11 }), P({ 14, 7, 17, 7, 17, 12 })), M.pano)
  t:riscar(5, 8, 16, 8, M.couro, 2)
  t:por(Rw(7, 12, { '....###', '..#####', '.#####.', '####...' }), M.folha)
  t:riscar(8, 15, 12, 13, M.folha, 4)
end)
item('comp_sigil_ink', function(t)
  t:por(Ln(13, 11, 19, 4, 2), M.madeira)
  t:por(P({ 4, 13, 7, 11, 16, 11, 19, 13, 19, 18, 16, 21, 7, 21, 4, 18 }), M.vidro)
  t:por(R(7, 9, 9, 3, 1), M.vidro)
  t:chapa(R(9, 10, 5, 1), M.veu, 3)
  t:chapa(P({ 6, 15, 17, 15, 17, 18, 15, 19, 8, 19, 6, 18 }), M.veu, 3)
  t:riscar(7, 15, 15, 15, M.veu, 1)
  t:riscar(8, 19, 15, 19, M.veu, 4)
  t:riscar(8, 16, 9, 16, M.veu, 2)
  t:por(Rw(17, 2, { '.##', '###', '##.' }), M.veu)
  t:marca(12, 16, { 'ccbb', '.ee.' }, M.veu)
end)
item('comp_hidden_ink', function(t)
  t:por(P({ 4, 11, 20, 11, 20, 19, 18, 21, 6, 21, 4, 19 }), M.vidroEscuro)
  t:por(R(8, 8, 8, 4), M.vidroEscuro)
  t:por(P({ 12, 1, 16, 9, 8, 9 }), M.vidroEscuro)
  t:chapa(P({ 12, 2, 15, 8, 12, 8 }), M.vidroEscuro, 3)
  t:marca(6, 14, { 'rr', 'r.', 'r.' }, M.vidroEscuro)
  t:por(R(9, 14, 7, 5), M.pano)
  t:riscar(10, 16, 13, 16, M.pano, 4)
end)
item('comp_focus_extract', function(t)
  t:por(R(9, 7, 4, 7), M.vidro)
  t:por(U(C(11, 5, 3.5), R(8, 6, 6, 3)), M.barro)
  t:garrafa('tinteiro', 6, 12, M.vidro, M.veu, 0.9)
  t:riscar(11, 11, 11, 16, M.vidro, 1)
  gota(t, 17, 8, M.veu)
end)
item('pure_water', function(t)
  t:garrafa('ampola', 10, 5, M.vidro, M.agua, 0.8)
  rolha(t, 10, 3)
  t:por(R(9, 20, 6, 2), M.ferro)
end)

item('vessel_candle', function(t)
  t:lata(6, 8, M.ferro)
  t:chapa(E(12, 10.5, 5, 1.6), M.cera, 2)
  t:riscar(9, 10, 11, 10, M.cera, 1)
  t:por(R(11, 4, 2, 6), M.vidroEscuro)
end)
item('rift_smoke', function(t)
  t:lata(4, 9, M.ferro)
  t:por(P({ 4, 10, 13, 5, 15, 8, 6, 12 }), M.ferro)
  t:riscar(6, 10, 12, 7, M.ferro, 1)
  fumaca(t, { { 15, 8, 2 }, { 17, 6, 2.5 }, { 19, 4, 2 } })
end)
item('ref_lustral_water', function(t)
  t:por(P({ 3, 11, 21, 11, 19, 16, 15, 19, 9, 19, 5, 16 }), M.pedra)
  t:por(E(12, 11, 9, 3), M.pedra)
  t:por(E(12, 11, 7, 2), M.agua)
  t:riscar(9, 10, 14, 10, M.agua, 1)
  t:riscar(10, 12, 13, 12, M.agua, 4)
  t:por(R(8, 19, 8, 2), M.pedra)
  gota(t, 11, 2, M.agua)
  t:marca(7, 15, { 'c..', '.e.', '..e' }, M.pedra)
end)

-- ================================================================ brutos e refinados
item('scrap', function(t)
  local g = U(C(10, 11, 6), R(8, 3, 4, 3), R(8, 16, 4, 3), R(2, 9, 3, 4), R(4, 4, 3, 3), R(13, 4, 3, 3), R(4, 15, 3, 3), R(15, 9, 3, 4))
  t:por(Mn(g, C(10, 11, 2.6), R(14, 8, 2, 2)), M.ferro)
  t:furo(C(10, 11, 1.6))
  t:marca(6, 13, { 'ee', '.ee' }, M.ferrugem)
  t:por(U(R(14, 16, 7, 3), Ln(18, 18, 21, 21, 2)), M.ferrugem)
  t:por(C(15, 17, 2.4), M.latao)
  t:riscar(14, 17, 16, 17, M.latao, 4)
end)
item('feather', function(t)
  local pena = P({ 5, 17, 5, 11, 9, 6, 15, 3, 21, 3, 19, 9, 15, 14, 9, 18 })
  t:por(Mn(pena, P({ 3, 12, 10, 12, 3, 15 }), P({ 22, 7, 14, 10, 22, 11 })), M.neutro)
  t:riscar(5, 18, 18, 5, M.neutro, 4)
  for _, v in ipairs({ { 9, 14, 8, 10 }, { 12, 11, 11, 7 }, { 15, 8, 14, 5 }, { 10, 14, 14, 13 } }) do t:riscar(v[1], v[2], v[3], v[4], M.neutro, 4) end
  t:por(Ln(3, 21, 6, 17, 1.8), M.giz)
end)
item('ipe_flower', function(t)
  for _, p in ipairs({ { 12, 5.5 }, { 18.5, 10.3 }, { 16, 18 }, { 8, 18 }, { 5.5, 10.3 } }) do
    t:por(C(p[1], p[2], 3.5), M.latao)
    t:por(Ln(12, 12.5, (p[1] + 12) / 2, (p[2] + 12.5) / 2, 3), M.latao, true)
    t:riscar(math.floor((p[1] * 2 + 12) / 3), math.floor((p[2] * 2 + 12) / 3), 12, 12, M.latao, 4)
  end
  t:por(C(12, 12.5, 2.6), M.ferrugem)
  t:px1(11, 11, M.ferrugem, 1)
end)
item('herbs', function(t)
  t:por(Ln(12, 20, 7, 9, 2), M.folha) t:por(Ln(12, 20, 12, 6, 2), M.folha) t:por(Ln(12, 20, 17, 9, 2), M.folha)
  for _, p in ipairs({ { 5, 7 }, { 12, 4 }, { 19, 7 }, { 8, 13 }, { 16, 13 } }) do
    t:por(E(p[1], p[2], 2.8, 2.8), M.folha)
    t:riscar(p[1] - 1, p[2] + 1, p[1] + 1, p[2] - 1, M.folha, 4)
  end
  t:por(R(9, 16, 7, 3), M.couro)
  t:riscar(10, 17, 14, 17, M.couro, 2)
end)
item('ref_dried_herbs', function(t)
  t:riscar(3, 3, 21, 3, M.couro, 2)
  t:riscar(3, 4, 21, 4, M.couro, 4)
  t:por(R(11, 4, 2, 5), M.pano)
  t:por(P({ 10, 9, 14, 9, 20, 18, 17, 17, 16, 21, 13, 18, 11, 22, 9, 18, 6, 20, 6, 17, 4, 18 }), M.pano)
  t:riscar(11, 10, 7, 17, M.pano, 4)
  t:riscar(12, 10, 11, 19, M.pano, 4)
  t:riscar(13, 10, 17, 17, M.pano, 4)
  t:por(R(9, 8, 6, 3), M.couro)
end)
item('dry_leaf', function(t)
  local f = U(C(12, 7.5, 4.5), C(7.5, 13.5, 4.5), C(16.5, 13.5, 4.5), C(12, 13, 4))
  t:por(Mn(f, C(16, 13, 1.6), C(12, 2, 1.5)), M.couro)
  t:furo(C(16, 13, 1.2))
  t:por(Rw(17, 6, { '.###', '####', '#..#' }), M.couro)
  t:riscar(11, 6, 11, 17, M.couro, 4)
  t:riscar(11, 12, 7, 14, M.couro, 4)
  t:riscar(11, 10, 14, 8, M.couro, 4)
  t:por(Ln(11.5, 17, 9, 21, 1.8), M.madeira)
end)
item('chalk', function(t)
  t:por(P({ 5, 14, 15, 3, 19, 6, 19, 8, 10, 18, 7, 18 }), M.giz)
  t:chapa(P({ 15, 3, 19, 6, 17, 8, 13, 5 }), M.giz, 2)
  t:riscar(9, 14, 15, 8, M.giz, 4)
  t:riscar(7, 14, 9, 16, M.giz, 4)
  t:por(R(3, 18, 3, 3), M.giz)
  t:por(R(13, 18, 4, 2), M.giz)
end)
item('ref_consecrated_chalk', function(t)
  t:por(U(R(9, 8, 7, 12), E(12.5, 8, 3.5, 2), E(12.5, 20, 3.5, 1.5)), M.giz)
  t:chapa(E(12.5, 8, 2.5, 1.2), M.giz, 1)
  t:riscar(14, 10, 14, 19, M.giz, 4)
  t:por(R(8, 13, 9, 4), M.veu)
  t:marca(11, 14, { 'r.r', '.r.' }, M.veu)
  t:faisca(12, 4)
end)
item('wood', function(t)
  t:por(Ln(11, 20, 11, 12, 5), M.madeira)
  t:por(Ln(11, 13, 5, 5, 4), M.madeira)
  t:por(Ln(11, 13, 18, 6, 4), M.madeira)
  t:riscar(3, 5, 8, 11, M.gelo, 3)
  t:riscar(8, 13, 8, 19, M.gelo, 2)
  t:riscar(16, 5, 12, 10, M.gelo, 1)
  t:chapa(C(5, 5, 1.6), M.madeira, 1)
  t:chapa(C(18, 6, 1.6), M.madeira, 1)
  t:riscar(11, 14, 11, 19, M.madeira, 4)
end)
item('comp_white_wax', function(t)
  mapa(t, 4, {
    '.WWPPPWWWWWWWWW.....',
    '.WWPPPWWWWWWWWWWW...',
    '.WWPPPWWWWWWWWWWWW..',
    '.WWPPPWWWWWWWWWWWW..',
    '..............WWWW..',
    '...............WW...',
    '....................',
    '...............WW...',
    '..............WWWW..',
    '...............WW...',
    '....................',
    '.........WWWWWWWW...',
    '.......WWWWwwwwWWWW.',
    '......WWWWwWWWWwWWWW',
    '......WWWWwWWWWwWWWW',
    '.......WWWWwwwwWWWW.',
    '.........WWWWWWWW...',
  })
end)
item('meteorite', function(t)
  t:pedra({ 2, 14, 6, 11, 5, 6, 10, 8, 15, 3, 16, 8, 22, 10, 18, 14, 20, 19, 13, 18, 10, 22, 7, 18 }, M.vidroEscuro)
  for _, c in ipairs({ { 6, 10 }, { 15, 9 }, { 8, 16 } }) do t:marca(c[1], c[2], { 'eee', 'e.c', '.cc' }, M.vidroEscuro) end
  t:marca(10, 11, { 'b....', '.bc..', '..cb.', '...bc', '...e.' }, M.chama)
end)
item('rune', function(t)
  mapa(t, 6, {
    '......SSSSSSS.......',
    '....SSSSSSSSSSS.....',
    '..SSSSSSSSSSSSSSSS..',
    '..SSSSSSSSSSSSSSSSS.',
    '.SSSSSSSSSSSSSSSSSS.',
    '.SSSSSSSSSSSSSSSSSS.',
    '.SSSSSSSSSSSSSSSSSS.',
    '.SSSSSSSSSSSSSSSSS..',
    '..SSSSSSSSSSSSSSSS..',
    '..SSSSSSSSSSSSSSS...',
    '...SSSSSSSSSSSS.....',
    '.....SSSSSSSS.......',
  })
  local v = Rw(2, 6, {
    '....................',
    '....................',
    '....................',
    '.........##.........',
    '........#..#........',
    '.......#....#.......',
    '........#..#........',
    '.........##.........',
    '........#..#........',
    '.......#....#.......',
    '....................',
    '....................',
    '....................',
  })
  local sombra = {}
  for k in pairs(v) do sombra[k + 65] = not v[k + 65] or nil end -- 1 px abaixo e à direita
  t:chapa(sombra, M.pedra, 4)
  t:chapa(v, M.veu, 2)
end)
item('ref_quicklime', function(t)
  t:pedra({ 3, 17, 6, 11, 11, 10, 18, 12, 21, 18, 17, 21, 6, 21 }, M.giz)
  t:riscar(11, 11, 13, 15, M.giz, 4) t:riscar(13, 15, 11, 18, M.giz, 4) t:riscar(12, 18, 13, 20, M.giz, 4)
  for _, x in ipairs({ 7, 15 }) do
    t:por(Rw(x, 3, { '.##', '.##', '##.', '##.', '.##', '.##' }), M.neutro)
  end
end)
item('ref_cold_iron', function(t)
  t:por(U(R(5, 3, 4, 13), R(15, 3, 4, 13), Mn(C(12, 14, 7), C(12, 14, 3), R(0, 0, 24, 14))), M.ferro)
  t:marca(5, 3, { 'rrrr', 'r.r.' }, M.gelo)
  t:marca(15, 3, { 'rrrr', '.r.r' }, M.gelo)
  t:marca(8, 19, { 'r.r.r' }, M.gelo)
  t:riscar(6, 8, 6, 13, M.ferro, 1)
end)
item('ice_crystal', function(t)
  t:cristal({ { 8, 19, 4, 7, 5 }, { 16, 19, 20, 8, 5 }, { 12, 20, 12, 3, 7 } }, M.gelo)
  t:por(R(5, 19, 14, 2, 1), M.gelo)
end)
item('prism_shard', function(t)
  t:por(Rw(14, 12, { '##.....', '####...', '######.', '#######' }), M.agua)
  t:por(Rw(14, 16, { '#####..', '######.' }), M.folha)
  t:por(Rw(12, 18, { '######.', '.#####.', '..###..' }), M.chama)
  t:por(P({ 3, 4, 8, 3, 17, 16, 14, 20 }), M.gelo)
  t:riscar(4, 4, 14, 18, M.gelo, 1)
  t:riscar(8, 6, 15, 16, M.gelo, 4)
end)
item('dew_prism', function(t)
  t:por(P({ 12, 6, 21, 18, 12, 21, 3, 18 }), M.gelo)
  t:chapa(P({ 12, 7, 12, 20, 4, 18 }), M.gelo, 2)
  t:chapa(P({ 12, 7, 20, 18, 12, 20 }), M.gelo, 4)
  t:riscar(11, 8, 11, 19, M.gelo, 1)
  t:riscar(6, 17, 10, 18, M.gelo, 3)
  gota(t, 11, 2, M.agua)
  t:marca(13, 13, { 'b..', 'bb.', '.bb' }, M.gelo)
end)
item('glass_shard', function(t)
  t:por(Mn(C(12, 11, 9), C(14, 6, 8.5)), M.folha)
  t:por(P({ 3, 11, 7, 4, 8, 11, 10, 10, 11, 15, 14, 11, 16, 15, 18, 9, 21, 9, 19, 17, 8, 18 }), M.folha)
  t:riscar(6, 15, 13, 18, M.folha, 1)
  t:por(E(12, 19, 6, 2), M.folha)
  t:riscar(9, 19, 14, 19, M.folha, 4)
end)

local LOSANGO = { 12, 2, 18, 9, 18, 13, 12, 21, 6, 13, 6, 9 }
local function losango(t, m)
  t:por(P(LOSANGO), m)
  t:chapa(P({ 12, 3, 12, 11, 7, 11, 7, 9 }), m, 2)
  t:chapa(P({ 12, 11, 17, 11, 12, 20 }), m, 4)
  t:chapa(P({ 7, 11, 12, 11, 12, 20 }), m, 3)
  t:chapa(P({ 12, 3, 17, 9, 17, 11, 12, 11 }), m, 3)
  t:riscar(11, 4, 7, 9, m, 1)
  t:riscar(7, 11, 16, 11, m, 2)
end
item('essence', function(t) losango(t, M.neutro) end)
item('essence_trait', function(t)
  losango(t, M.neutro)
  local anel = Mn(E(12, 12, 10, 4), E(12, 12, 8, 2.2))
  t:por(Mn(anel, R(8, 0, 8, 11)), M.neutro)
  t:chapa(Mn(anel, R(0, 0, 24, 12), R(0, 0, 0, 0)), M.neutro, 2)
end)
item('essence_prismatic', function(t)
  local corpo = P({ 9, 3, 15, 9, 15, 13, 9, 21, 3, 13, 3, 9 })
  t:por(corpo, M.gelo)
  for i, m in ipairs({ M.chama, M.folha, M.agua }) do
    local f = I(corpo, R(0, 3 + (i - 1) * 6, 24, 6))
    t:chapa(f, m, 3)
    t:chapa(I(f, R(3, 0, 5, 24)), m, 2)
    t:chapa(I(f, R(12, 0, 6, 24)), m, 4)
  end
  t:riscar(8, 4, 4, 9, M.gelo, 1)
  t:por(P({ 19, 5, 21, 8, 19, 13, 17, 8 }), M.veu)
  t:marca(8, 5, { 'rc' }, M.chama) t:marca(5, 10, { 'r', 'e' }, M.folha) t:marca(9, 16, { 'r', 'e' }, M.agua)
  t:marca(11, 6, { 'b', 'e' }, M.chama) t:marca(11, 11, { 'b', 'e' }, M.folha) t:marca(10, 17, { 'b', 'e' }, M.agua)
end)
item('essence_crimson', function(t)
  t:por(P({ 11, 2, 17, 8, 17, 11, 11, 18, 5, 11, 5, 8 }), M.chama)
  t:chapa(P({ 11, 3, 11, 10, 6, 10, 6, 8 }), M.barro, 1)
  t:chapa(P({ 11, 3, 16, 8, 16, 10, 11, 10 }), M.chama, 3)
  t:chapa(P({ 6, 10, 11, 10, 11, 17 }), M.chama, 3)
  t:chapa(P({ 11, 10, 16, 10, 11, 17 }), M.chama, 4)
  t:riscar(10, 4, 7, 8, M.chama, 1)
  t:riscar(6, 10, 15, 10, M.chama, 2)
  gota(t, 13, 18, M.chama)
end)

item('dust', function(t)
  t:monte(4, 9, M.neutro)
  t:riscar(8, 15, 11, 12, M.neutro, 2) t:riscar(13, 13, 16, 16, M.neutro, 4)
  t:riscar(5, 17, 18, 17, M.neutro, 4)
end)
item('ref_essence_salt', function(t)
  local function cubo(x, y) t:caixa(x, y + 2, 6, 6, 2, M.gelo) t:px1(x + 1, y + 3, M.gelo, 1) end
  cubo(3, 13) cubo(12, 13) cubo(8, 5)
end)
item('comp_waning_salt', function(t)
  t:por(P({ 2, 20, 6, 11, 9, 9, 12, 13, 15, 18, 16, 21, 3, 21 }), M.giz)
  t:riscar(6, 17, 9, 13, M.giz, 2) t:riscar(10, 17, 13, 19, M.giz, 4) t:riscar(5, 19, 12, 19, M.giz, 4)
  for _, p in ipairs({ { 12, 7 }, { 16, 8 }, { 19, 12 }, { 20, 18 } }) do t:por(R(p[1], p[2], 2, 2), M.giz) end
end)

item('ectoplasm', function(t)
  t:por(U(C(12, 10, 7.5), R(5, 10, 14, 5, 1), R(5, 13, 3, 6, 1), R(10, 14, 3, 8, 1), R(16, 13, 3, 4, 1)), M.ecto)
  for _, b in ipairs({ { 14.5, 8, 2 }, { 9, 12, 1.6 } }) do
    t:chapa(C(b[1], b[2], b[3]), M.ecto, 4)
    t:px1(math.floor(b[1]) - 1, math.floor(b[2]) - 1, M.ecto, 1)
  end
  t:riscar(8, 6, 7, 9, M.ecto, 1)
  t:marca(11, 9, { 'c.', '.c', '.c' }, M.ecto)
end)
item('ref_still_ectoplasm', function(t)
  t:por(E(12, 18, 10.5, 3.8), M.ferro)
  t:chapa(E(12, 17.5, 7, 2), M.ferro, 4)
  t:esfera(12, 10, 6.3, M.ecto)
  t:marca(9, 7, { '.rr', 'r', 'r' }, M.ecto)
  t:marca(9, 9, { 'ccc..', '.bbb.', '..bbe', '...ee' }, M.ecto)
  t:marca(13, 11, { '..b', '.bb', 'bb' }, M.ecto)
end)
item('ref_white_clay', function(t)
  t:por(U(E(12, 15, 10, 6), E(7, 9, 4, 4), E(15.5, 12, 4.5, 4)), M.giz)
  t:marca(9, 10, { '.eeee.', 'eeeeee', 'ebbbbe', '.cccc.' }, M.giz)
  t:riscar(6, 17, 9, 19, M.giz, 4) t:riscar(16, 16, 18, 15, M.giz, 4)
  t:riscar(5, 14, 7, 13, M.giz, 1)
  t:marca(10, 15, { 'r.c', '.c.' }, M.giz)
end)
item('comp_seal_core', function(t)
  t:por(U(R(3, 11, 18, 6), E(12, 17, 9, 3.6), E(12, 11, 9, 3.8)), M.barro)
  t:chapa(E(12, 11, 8, 2.9), M.barro, 2)
  t:chapa(E(12, 11, 3, 1.4), M.vidroEscuro, 4)
  t:riscar(7, 14, 16, 14, M.barro, 1)
  t:riscar(6, 16, 6, 18, M.barro, 4) t:riscar(12, 17, 12, 19, M.barro, 2) t:riscar(17, 16, 17, 18, M.barro, 4)
  t:por(E(12, 6, 2.5, 2), M.barro)
end)

item('ref_living_rust', function(t)
  t:por(P({ 3, 9, 8, 7, 19, 8, 21, 13, 18, 16, 20, 20, 5, 21, 4, 16, 6, 14 }), M.ferrugem)
  t:furo(C(9, 13, 2))
  t:furo(C(15.5, 17, 1.8))
  t:por(Ln(14, 9, 14, 4, 2), M.ferrugem)
  t:por(C(12, 4, 2), M.ferrugem) t:por(C(16.5, 3.5, 2), M.ferrugem)
  t:marca(14, 11, { 'r..', '.ee' }, M.ferrugem)
  t:marca(6, 17, { 'ee', '.cc' }, M.ferrugem)
end)
item('ref_tin_mirror', function(t)
  local function oval(rx, ry, dente)
    local q = {}
    for i = 0, 31 do
      local a = i * math.pi / 16
      local k = (i % 2 == 0) and 1 or dente
      local u, v = rx * k * math.cos(a), ry * k * math.sin(a)
      q[#q + 1] = 12 + (u + v) * 0.707
      q[#q + 1] = 12 + (v - u) * 0.707
    end
    return P(q)
  end
  t:por(oval(11.5, 7, 0.86), M.ferro)
  t:por(oval(7.5, 4.3, 1), M.vidro)
  t:riscar(9, 14, 13, 9, M.vidro, 1) t:riscar(10, 15, 15, 9, M.vidro, 1)
  t:riscar(13, 14, 16, 11, M.vidro, 2)
end)
item('comp_cold_setting', function(t)
  t:por(Ln(12, 14, 5, 10, 3), M.ferro) t:por(Ln(5, 11, 6, 3, 3), M.ferro)
  t:por(Ln(12, 14, 19, 10, 3), M.ferro) t:por(Ln(19, 11, 18, 3, 3), M.ferro)
  t:por(Ln(9.5, 13, 9, 7, 2), M.ferro) t:por(Ln(14.5, 13, 15, 7, 2), M.ferro)
  t:por(E(12, 15, 5, 2.5), M.ferro)
  t:por(R(10, 16, 4, 4), M.ferro)
  t:por(R(8, 19, 8, 3, 1), M.ferro)
  t:px1(6, 3, M.gelo, 1) t:px1(17, 3, M.gelo, 1)
end)
item('comp_sun_lens', function(t)
  t:por(E(13, 12, 7.5, 9), M.latao)
  t:por(E(11.5, 12, 7, 9), M.latao)
  t:por(E(11.5, 12, 4.8, 6.8), M.vidro)
  t:marca(8, 8, { '.rr', 'r', 'r' }, M.vidro)
  t:riscar(3, 4, 8, 9, M.chama, 2) t:riscar(4, 4, 9, 9, M.chama, 2)
  t:riscar(9, 10, 14, 15, M.chama, 1)
  t:riscar(15, 16, 20, 21, M.chama, 2) t:riscar(14, 16, 19, 21, M.chama, 2)
end)

item('comp_veil_weave', function(t)
  mapa(t, 5, {
    'MMMMMMMMMMMMMMMMMM',
    'MMMMMMMMMMMMMMMMMM',
    '.PPPPpPPPPPpPPPPP.',
    '.PPPPpPPPPPpPPPPP.',
    '.PPPPpPPPPPpPPPPP.',
    '.PPPPpPPPPPpPPPPP.',
    '.PPPPpPPPPPpPPPPP.',
    '.PPPPpPPPPPpPPPPV.',
    '.PPPPpPPPPPpPPPVV.',
    '.PPPPpPPPPPpPPVVV.',
    '.PPPPpPPPPPpPVVVV.',
    '.PPPPpPPPPPpVVVVV.',
    '.PPPPpPPPPP.......',
    '.PPPP.............',
  })
  for y = 7, 17 do
    for _, x in ipairs({ 8, 14 }) do t:px1(x, y, M.pano, 2) end
    if y % 2 == 1 then t:px1(10, y, M.pano, 4) t:px1(12, y, M.pano, 4) end
  end
end)
item('ref_braided_fiber', function(t)
  t:por(Mn(C(12, 11, 9), C(12, 11, 4)), M.pano)
  for i = 0, 11 do
    local a = i * math.pi / 6
    local x1, y1 = 12 + 4.5 * math.cos(a), 11 + 4.5 * math.sin(a)
    local x2, y2 = 12 + 8 * math.cos(a + 0.5), 11 + 8 * math.sin(a + 0.5)
    t:riscar(math.floor(x1), math.floor(y1), math.floor(x2), math.floor(y2), M.pano, 4)
  end
  t:por(Ln(14, 17, 19, 21, 3), M.pano)
  t:por(R(12, 17, 4, 4), M.couro)
end)
item('comp_ether_filament', function(t)
  t:por(R(8, 6, 8, 13), M.veu)
  for y = 8, 16, 2 do t:riscar(8, y + 1, 15, y - 1, M.veu, 4) end
  t:por(R(5, 3, 14, 4, 1), M.madeira)
  t:por(R(5, 18, 14, 4, 1), M.madeira)
  t:riscar(16, 12, 19, 11, M.veu, 2) t:riscar(19, 11, 20, 8, M.veu, 2) t:riscar(20, 8, 21, 5, M.veu, 1)
end)

-- ================================================================ equipamento
local function cordao(t, y) t:cordao(12, y or 2, M.couro) end
local function emb(t, x, y, rows, m) t:emblema(x, y, rows, m) end

item('amulet_summer_downpour', function(t)
  cordao(t)
  t:engaste(C(12, 11, 6), M.latao)
  t:por(C(12, 11, 4), M.agua)
  t:marca(9, 9, { '..rr..', '.rrrr.', 'rrrrrr', '.cccc.' }, M.giz)
  gota(t, 5, 16, M.agua) gota(t, 11, 18, M.agua) gota(t, 17, 16, M.agua)
end)
item('amulet_summer_thunder', function(t)
  cordao(t)
  t:engaste(P({ 12, 6, 20, 13, 12, 20, 4, 13 }), M.latao)
  t:por(P({ 12, 9, 17, 13, 12, 17, 7, 13 }), M.vidroEscuro)
  t:por(P({ 15, 3, 9, 13, 12, 13, 8, 22, 17, 11, 13, 11, 19, 3 }), TIPO.electric)
end)
item('amulet_spring_sprout', function(t)
  cordao(t)
  t:por(Rw(5, 5, { '##.......##', '####...####', '.####.####.', '..#######..', '....###....', '....###....' }), M.folha)
  t:engaste(E(11, 15.5, 6, 6), M.latao)
  t:por(E(11, 15.5, 4, 4), M.madeira)
  t:marca(9, 14, { 'c...c', '.c.c.', '..c..', '..c..' }, M.folha)
end)
item('amulet_spring_bloom', function(t)
  cordao(t)
  t:engaste(C(12, 13, 6.5), M.latao)
  t:por(C(12, 13, 4.8), M.vidro)
  for _, p in ipairs({ { 12, 7.5 }, { 17.5, 11.5 }, { 15.5, 18 }, { 8.5, 18 }, { 6.5, 11.5 } }) do t:por(C(p[1], p[2], 2.7), TIPO.fae) end
  t:por(C(12, 13, 2.4), M.latao)
end)
item('amulet_autumn_harvest', function(t)
  cordao(t, 3)
  t:por(Rw(7, 6, { '##.....##', '.#######.' }), M.pano)
  t:por(U(E(12, 16, 8, 6), P({ 9, 8, 15, 8, 18, 14, 6, 14 })), M.pano)
  t:por(R(8, 9, 8, 3, 1), M.couro)
  t:por(E(12, 16.5, 2.5, 3.5), M.latao)
  t:riscar(12, 15, 12, 18, M.latao, 4)
  t:riscar(6, 17, 8, 19, M.pano, 4) t:riscar(17, 14, 17, 18, M.pano, 4)
end)
item('amulet_autumn_leaf', function(t)
  cordao(t)
  t:engaste(Mn(C(12, 13, 8), C(12, 13, 5.5), P({ 7, 22, 12, 14, 17, 22 })), M.latao)
  t:riscar(12, 6, 12, 9, M.pano, 3)
  t:por(Rw(8, 9, { '....#....', '...###...', '.#.###.#.', '.#######.', '#########', '..#####..', '....#....', '....#....' }), M.ferrugem)
  t:riscar(12, 11, 12, 16, M.ferrugem, 4)
  t:marca(10, 11, { 'rc.', 'cc.' }, M.ferrugem)
  t:marca(4, 11, { 'rr', 'rc', 'be', 'ee' }, M.latao)
end)
item('amulet_winter_snow', function(t)
  cordao(t)
  t:engaste(R(5, 7, 14, 14, 1), M.ferro)
  t:por(R(7, 9, 10, 10), M.vidroEscuro)
  t:marca(8, 10, { 'r..rc..c', '.r.rc.c.', '..rrcc..', 'rrrccccc', 'cccbbbbb', '..bbee..', '.b.be.e.', 'b..be..e' }, M.gelo)
end)
item('amulet_winter_mist', function(t)
  mapa(t, 4, {
    '...C............C...',
    '....C..........C....',
    '.....C........C.....',
    '......C......C......',
    '.......CFFFFC.......',
    '.....FFFNNNNFFF.....',
    '....FFNNNNNNNNFF....',
    '...FFNNNNNNNNNNFF...',
    'GGGGGGGGGGGGGGNFF...',
    '...FFNNNNNNNNNNFF...',
    '...FFNGGGGGGGGGGGGGG',
    '...FFNNNNNNNNNNFF...',
    '.GGGGGGGGGGGGNNFF...',
    '....FFNNNNNNNNFF....',
    '.....FFFNNNNFFF.....',
    '.......FFFFFF.......',
  })
  t:marca(9, 10, { 'rr.', 'cbe', '.ee' }, M.gelo)
end)
item('jewel_meteor', function(t)
  t:por(Mn(E(12, 15, 8.5, 6.5), E(12, 13.5, 5, 3.2)), M.ferro)
  t:furo(E(12, 13.5, 4, 2.2))
  t:riscar(6, 18, 11, 20, M.ferro, 1)
  t:pedra({ 8, 9, 10, 4, 14, 3, 17, 7, 14, 11, 10, 11 }, M.vidroEscuro)
  t:marca(12, 6, { 'b', 'c' }, M.chama)
end)
item('jewel_rune', function(t)
  t:riscar(12, 2, 6, 7, M.couro, 2) t:riscar(12, 2, 18, 7, M.couro, 3)
  t:por(Ln(3, 9, 21, 8, 3.6), M.madeira)
  t:riscar(11, 11, 11, 12, M.couro, 3)
  t:por(P({ 6, 12, 18, 12, 17, 22, 7, 22 }), M.pedra)
  t:chapa(U(R(8, 13, 2, 7), R(14, 13, 2, 7), R(9, 18, 6, 2)), M.vidroEscuro, 4)
  t:riscar(10, 20, 14, 20, M.pedra, 1)
end)
item('bag_satchel', function(t)
  t:riscar(5, 10, 9, 2, M.couro, 2) t:riscar(6, 10, 10, 3, M.couro, 4)
  t:riscar(9, 2, 15, 2, M.couro, 2) t:riscar(10, 3, 14, 3, M.couro, 4)
  t:riscar(15, 2, 19, 10, M.couro, 2) t:riscar(14, 3, 18, 10, M.couro, 4)
  t:por(R(3, 10, 18, 11, 3), M.couro)
  t:por(P({ 3, 9, 21, 9, 21, 13, 16, 17, 8, 17, 3, 13 }), M.couro)
  t:chapa(P({ 4, 10, 20, 10, 20, 13, 16, 16, 8, 16, 4, 13 }), M.couro, 2)
  t:riscar(5, 13, 8, 15, M.couro, 4) t:riscar(8, 15, 16, 15, M.couro, 4) t:riscar(16, 15, 19, 13, M.couro, 4)
  t:por(R(10, 14, 4, 5), M.latao)
  t:px1(11, 16, M.couro, 4)
end)
item('bag_deep', function(t)
  t:por(Ln(3, 7, 21, 7, 3), M.couro)
  for _, x in ipairs({ 3, 13 }) do
    t:por(R(x, 9, 8, 12, 3), M.couro)
    t:por(E(x + 4, 10, 3.6, 2), M.veu)
    t:por(R(x + 2, 15, 4, 2), M.latao)
  end
  t:por(R(10, 4, 4, 5), M.pano)
end)
item('belt_bandolier', function(t)
  mapa(t, 5, {
    '..................',
    '......CC..CC...CC.',
    '......KK..KK...KK.',
    'LLLL..KK..KK...KK.',
    'LLLLCCCCCCCCCCCCCC',
    'LllLCcCCcCCCcCcCCc',
    'LllLCcCCcCCCcCcCCc',
    'LLLLCCCCCCCCCCCCCC',
    'LLLL.KKKK.KKK.KKKK',
    '.....KAAK.AAK.KAAK',
    '.....KAAK.AAK.KAAK',
    '.....KAAK.AAK.KAAK',
    '.....KKKK.KKK.KKKK',
    '......KK..KK...KK.',
  })
  t:chapa(U(R(8, 14, 2, 1), R(13, 14, 2, 1), R(17, 14, 2, 1)), M.agua, 1)
end)
item('grimoire_field', function(t)
  t:por(R(7, 5, 12, 16), M.giz)
  t:riscar(17, 7, 17, 19, M.giz, 4)
  t:por(R(4, 3, 13, 16, 1), M.pano)
  t:riscar(6, 4, 6, 17, M.pano, 4)
  t:riscar(5, 4, 5, 17, M.pano, 2)
  t:por(R(9, 7, 6, 4), M.giz)
  t:riscar(10, 8, 13, 8, M.giz, 4)
  t:por(P({ 11, 18, 14, 18, 14, 23, 12.5, 21, 11, 23 }), M.barro)
  t:por(Ln(20, 4, 20, 15, 2.6), M.latao)
  t:por(Rw(19, 16, { '###', '.#.' }), M.madeira)
  t:riscar(3, 13, 16, 13, M.couro, 3) t:riscar(16, 13, 19, 12, M.couro, 3)
end)

local function roda(t, x, y, r, m)
  t:por(Mn(C(x, y, r), C(x, y, r - 1.3)), m)
  t:furo(C(x, y, r - 2.4))
  t:px1(math.floor(x), math.floor(y), M.latao, 2)
end
item('vehicle_bike', function(t)
  roda(t, 6.5, 16, 4.5, M.ferro)
  roda(t, 17.5, 16, 4.5, M.ferro)
  for _, l in ipairs({ { 6, 16, 10, 9 }, { 10, 9, 16, 9 }, { 16, 9, 12, 16 }, { 12, 16, 10, 9 }, { 12, 16, 6, 16 }, { 16, 9, 17, 16 }, { 16, 9, 15, 5 } }) do
    t:riscar(l[1], l[2], l[3], l[4], M.ferro, 2)
  end
  t:por(R(7, 6, 5, 2), M.couro)
  t:por(R(13, 4, 5, 2), M.couro)
end)
item('vehicle_skate', function(t)
  mapa(t, 9, {
    'M................M',
    'MM..............MM',
    '.MMMMMMMMMMMMMMMM.',
    '.MMMMMMVVVVMMMMMM.',
    '...MMMMMMMMMMMM...',
    '...FFFF....FFFF...',
    '..FFLLFF..FFLLFF..',
    '.HFFLLFF.HFFLLFF..',
    '...FFFF....FFFF...',
  })
  t:chapa(R(9, 12, 4, 1), M.veu, 2)
  t:riscar(4, 11, 6, 11, M.madeira, 1) t:riscar(14, 11, 16, 11, M.madeira, 4) t:px1(8, 11, M.madeira, 3)
end)
item('vehicle_cart', function(t)
  mapa(t, 6, {
    '..LL..............',
    '.LHHL.............',
    '.LHHL.............',
    '..LL.MMMMMMMMMMMMM',
    '..F..MMMMMMMMMMMMM',
    '..F..MMmMMMMMMmMMM',
    '..F..MMmMMMMMMmMMM',
    '..F..MMmMMMMMMmMMM',
    'MMMMMMMMMMMMMMMMMM',
    '......FFFF...FFFF.',
    '.....FFffFF.FFffFF',
    '.....FfLLfF.FfLLfF',
    '.....FfLLfF.FfLLfF',
    '.....FFffFF.FFffFF',
    '......FFFF...FFFF.',
  })
end)

-- ================================================================ lote, estações e kits
item('lot_floor_plank', function(t)
  for _, p in ipairs({ { 3, 15, 16 }, { 6, 10, 15 }, { 2, 5, 15 } }) do
    t:caixa(p[1], p[2] + 1, p[3], 3, 2, M.madeira)
    t:riscar(p[1] + 3, p[2] + 2, p[1] + 9, p[2] + 2, M.madeira, 4)
    t:px1(p[1] + p[3] - 3, p[2] + 2, M.ferro, 2)
  end
end)
item('lot_floor_tile', function(t)
  t:por(P({ 12, 5, 22, 11, 12, 17, 2, 11 }), M.barro)
  t:por(P({ 2, 11, 12, 17, 22, 11, 22, 14, 12, 20, 2, 14 }), M.barro)
  t:chapa(P({ 2, 12, 12, 18, 12, 20, 2, 14 }), M.barro, 3)
  t:chapa(P({ 12, 18, 22, 12, 22, 14, 12, 20 }), M.barro, 4)
  t:riscar(7, 8, 17, 14, M.barro, 4) t:riscar(17, 8, 7, 14, M.barro, 4)
  t:riscar(5, 10, 11, 7, M.barro, 1)
  t:por(P({ 2, 17, 7, 18, 4, 21 }), M.barro)
  t:por(P({ 17, 19, 21, 17, 22, 21 }), M.barro)
end)
item('lot_wall', function(t)
  mapa(t, 5, {
    '.GGGGGGGGGGGGGGG....',
    '.GGGGGGGGGGGBBBbB...',
    '.GGGGGGGGGGbbbbbbbb.',
    '.GGGGGGGGGBBbBBBbBB.',
    '.GGGGGGGGGbbbbbbbbb.',
    '.GGGGGGGGGGBBBbBBBb.',
    '.GGGGGGGGGGGbbbbbbb.',
    '.GGGGGGGGGGGGGBbBBB.',
    '.GGGGGGGGGGGGGGGbbb.',
    '.GGGGGGGGGGGGGGGGGG.',
    '.GGGgGGGGGGGGGGGGGG.',
    '.GGGGgGGGGGGGGGGGGG.',
    '.GGGGGGGGGGGGGGGGGG.',
    '.gggggggggggggggggg.',
  })
  t:marca(6, 8, { 'cc.', '..c' }, M.giz) t:marca(9, 13, { 'cc' }, M.giz)
end)
item('lot_rug', function(t)
  t:por(P({ 3, 15, 15, 5, 21, 9, 10, 20 }), M.agua)
  t:riscar(7, 15, 17, 7, M.agua, 2) t:riscar(10, 18, 19, 10, M.agua, 4)
  t:por(Ln(3, 17, 10, 21, 2), M.pano)
  t:por(C(6.5, 14, 4.5), M.agua)
  t:chapa(C(6.5, 14, 2.8), M.agua, 2)
  t:chapa(C(6.5, 14, 1.4), M.agua, 4)
end)
item('lot_door', function(t)
  mapa(t, 2, {
    '...SSSSSSSSSSSSS...',
    '...SSSSSSSSSSSSS...',
    '...SMMDDDDDDDDSS...',
    '...SMMMMDDDDDDSS...',
    '...SMMMMMMDDDDSS...',
    '...SMMMMMMMMDDSS...',
    '...SMMMMMMMMDDSS...',
    '...SMMMMMMMMDDSS...',
    '...SMMMMMMMMDDSS...',
    '...SMMMMMMMMDDSS...',
    '...SMMMMMMMMDDSS...',
    '...SMMMMMLLMDDSS...',
    '...SMMMMMLLMDDSS...',
    '...SMMMMMMMMDDSS...',
    '...SMMMMMMMMDDSS...',
    '...SMMMMMMMMDDSS...',
    '...SMMMMMMMMDDSS...',
    '...SMMMMMMMMDDSS...',
    '......MMMMMM.......',
    '........MMMM.......',
  })
  t:chapa(U(R(7, 6, 4, 4), R(7, 15, 4, 3)), M.madeira, 4)
  t:chapa(U(R(6, 5, 1, 2), R(6, 17, 1, 2)), M.ferro, 2)
  t:px1(12, 4, M.vidroEscuro, 1) t:px1(13, 4, M.vidroEscuro, 3)
end)
item('lot_window', function(t)
  t:por(R(3, 3, 18, 17), M.ferro)
  t:chapa(R(5, 5, 14, 13), M.vidroEscuro, 4)
  for _, p in ipairs({ { 8.5, 8 }, { 15.5, 8 }, { 8.5, 15 }, { 15.5, 15 } }) do
    t:por(C(p[1], p[2], 3.2), M.folha)
    t:chapa(C(p[1], p[2], 1.2), M.folha, 4)
    t:px1(math.floor(p[1]) - 1, p[2] - 1, M.folha, 1)
  end
  t:por(R(1, 19, 22, 3), M.madeira)
  t:furo(R(1, 3, 2, 2)) t:furo(R(21, 3, 2, 2))
end)
item('lot_picture', function(t)
  t:riscar(12, 2, 7, 6, M.pano, 3) t:riscar(12, 2, 16, 5, M.pano, 3)
  t:por(P({ 3, 7, 20, 4, 22, 18, 5, 21 }), M.madeira)
  t:por(P({ 6, 9, 18, 7, 19, 16, 7, 18 }), M.agua)
  t:por(P({ 7, 13, 9, 11, 11, 13, 11, 17, 7, 17 }), M.barro)
  t:por(P({ 11, 12, 13, 9, 15, 12, 15, 16, 11, 17 }), M.barro)
  t:por(P({ 15, 12, 17, 10, 18, 12, 18, 15, 15, 16 }), M.barro)
end)
item('lot_lamp', function(t)
  t:por(Mn(C(12, 8, 7), C(12, 8, 5.2), R(0, 9, 24, 9)), M.ferro)
  t:por(P({ 10, 7, 14, 7, 16, 10, 8, 10 }), M.ferro)
  t:por(R(8, 10, 8, 8), M.vidro)
  t:por(Rw(10, 11, { '.#..', '.##.', '###.', '####', '####', '.##.' }), M.chama)
  t:px1(11, 14, M.chama, 1) t:px1(12, 14, M.chama, 1)
  t:por(R(4, 18, 16, 3, 1), M.ferro)
end)
item('lot_candle', function(t)
  t:por(E(12, 19, 10, 3), M.giz)
  for _, p in ipairs({ { 4, 13, 5 }, { 9, 7, 6 }, { 15, 10, 5 } }) do
    t:por(R(p[1], p[2], p[3], 19 - p[2], 1), M.cera)
    t:riscar(p[1] + 1, p[2] + 2, p[1] + 1, p[2] + 4, M.cera, 1)
    t:por(Rw(p[1] + p[3] // 2 - 1, p[2] - 4, { '.#', '##', '##' }), M.chama)
  end
end)
item('lot_vase', function(t)
  t:por(Ln(12, 10, 12, 5, 2), M.folha)
  t:por(Rw(5, 3, { '###....', '#####..', '.######', '...####' }), M.folha)
  t:por(Rw(12, 2, { '....###', '..#####', '######.', '####...' }), M.folha)
  t:por(U(E(12, 16, 7, 5.5), R(9, 10, 6, 4), R(7, 9, 10, 2), R(9, 20, 6, 2)), M.giz)
  t:riscar(6, 16, 17, 16, M.barro, 3)
  t:riscar(7, 18, 16, 18, M.giz, 4)
end)
item('lot_table', function(t)
  for _, x in ipairs({ 3, 15 }) do
    t:por(R(x, 12, 6, 9), M.madeira)
    t:riscar(x, 16, x + 5, 16, M.madeira, 4)
    t:riscar(x + 1, 20, x + 4, 13, M.madeira, 2)
  end
  t:furo(R(10, 13, 4, 9))
  t:por(R(1, 8, 22, 4), M.madeira)
  t:riscar(2, 9, 21, 9, M.madeira, 2)
  t:riscar(5, 10, 9, 10, M.madeira, 4) t:riscar(14, 10, 18, 10, M.madeira, 4)
end)
item('lot_chest', function(t)
  t:por(R(3, 12, 18, 9), M.madeira)
  t:por(U(E(12, 11, 10.5, 5), R(2, 11, 20, 1)), M.madeira)
  t:riscar(5, 8, 18, 8, M.madeira, 4)
  t:riscar(4, 16, 19, 16, M.madeira, 4)
  for _, x in ipairs({ 6, 17 }) do t:riscar(x, 7, x, 11, M.ferro, 2) t:riscar(x, 13, x, 20, M.ferro, 3) end
  t:por(R(10, 10, 4, 5), M.latao)
  t:px1(11, 12, M.vidroEscuro, 4)
  t:por(R(2, 20, 4, 2), M.ferro) t:por(R(18, 20, 4, 2), M.ferro)
end)
item('furniture_shelf', function(t)
  mapa(t, 4, {
    '.MMMMMMMMMMMMMMMMMM.',
    '.MMMMMMMMMMMMMMMM..',
    '.MmmmmmmmmmmmmmmM..',
    '.MmmKmmmmCCmCCmmM..',
    '.MmKKKmmmCCmCCmmM..',
    '.MmKKKmmmCCmCCmmM..',
    '.MmKKKmmmCCmCCmmM..',
    '.MmKKKmmmCCmCCmmM..',
    '.MMMMMMMMMMMMMMMM..',
    '.MMMMMMMMMMMMMMMM..',
    '.MmmmmmmmmmmmmmmM..',
    '.MmmCCCCmmmmKmmmM..',
    '.MmCCCCCCmmKKKmmM..',
    '.MmCCCCCCmmKKKmmM..',
    '.MmmCCCCmmmKKKmmM..',
    '.MMMMMMMMMMMMMMMM..',
    '.MMMMMMMMMMMMMMMM..',
    '...MM..........MM...',
  })
  t:marca(7, 16, { 'rc', 'be' }, M.couro)
end)
item('furniture_sanctum', function(t)
  t:por(P({ 2, 9, 12, 2, 22, 9 }), M.pedra)
  t:por(R(4, 9, 16, 11), M.pedra)
  t:por(U(C(12, 14, 4.5), R(8, 13, 9, 7)), M.vidroEscuro)
  t:por(C(12, 15.5, 3.5), M.veu)
  t:marca(10, 14, { '.eee', 'e...', '.ee.' }, M.veu)
  t:por(R(2, 19, 20, 3), M.pedra)
  t:marca(11, 5, { 'ee', 'cc' }, M.pedra)
end)

item('lot_workbench', function(t)
  t:por(R(4, 13, 3, 9), M.madeira) t:por(R(17, 13, 3, 9), M.madeira)
  t:por(P({ 2, 11, 5, 8, 19, 8, 22, 11 }), M.madeira)
  t:por(R(2, 11, 20, 3), M.madeira)
  t:riscar(6, 9, 10, 10, M.giz, 2) t:riscar(8, 10, 12, 9, M.giz, 2)
  t:por(Ln(15, 6, 18, 2, 2.4), M.pedra)
  t:por(P({ 11, 4, 19, 4, 17, 10, 13, 10 }), M.pedra)
  t:por(R(8, 17, 8, 2), M.madeira)
end)
item('station_forge', function(t)
  t:por(R(8, 2, 6, 7), M.barro)
  t:por(U(C(11, 12, 8), R(3, 12, 16, 10)), M.barro)
  for y = 9, 19, 4 do t:riscar(4, y, 17, y, M.barro, 4) end
  for _, p in ipairs({ { 7, 10 }, { 14, 14 }, { 5, 18 } }) do t:riscar(p[1], p[2], p[1], p[2] + 2, M.barro, 4) end
  t:por(U(C(10, 17, 4), R(6, 17, 9, 4)), M.vidroEscuro)
  t:por(Rw(8, 16, { '..#..', '.###.', '#####', '#####' }), M.chama)
  t:por(P({ 17, 15, 23, 12, 23, 19 }), M.couro)
  t:riscar(19, 15, 21, 15, M.couro, 4)
end)
item('station_garden', function(t)
  t:por(Ln(19, 17, 19, 4, 2.4), M.madeira)
  t:por(R(17, 6, 5, 4), M.giz)
  for _, x in ipairs({ 5, 10, 15 }) do
    t:por(Rw(x - 3, 8, { '##...##', '###.###', '.#####.', '...#...', '...#...', '...#...' }), M.folha)
  end
  t:caixa(2, 16, 18, 6, 2, M.madeira)
  t:chapa(R(3, 14, 17, 2), M.couro, 4)
  t:riscar(4, 18, 9, 18, M.madeira, 4) t:riscar(12, 20, 17, 20, M.madeira, 4)
end)
item('station_still', function(t)
  t:por(Ln(10, 7, 17, 5, 2.4), M.latao)
  t:por(Ln(17, 5, 20, 12, 2.4), M.latao)
  t:por(U(E(10, 13, 7, 6), R(7, 5, 6, 4), C(10, 5, 2.5)), M.latao)
  t:riscar(4, 14, 16, 14, M.latao, 4)
  t:marca(6, 10, { '.rr', 'r', 'r' }, M.latao)
  gota(t, 19, 15, M.agua)
  t:por(R(4, 18, 12, 4), M.barro)
  t:por(Rw(8, 18, { '.##.', '####' }), M.chama)
end)
item('station_cellar', function(t)
  mapa(t, 5, {
    '....MMMMMMMMMM....',
    '...MMMMMMMMMMMM...',
    '..FFFFFFFFFFFFFF..',
    '..FFFFFFFFFFFFFF..',
    '..MMMmMMMMmMMMMM..',
    '..MMMmMMMMmMMMMM..',
    '.MMMMmMMMMmMMMMMM.',
    '.MMMMmMMMMmMMMMMM.',
    '.MMMMmMMLLmMMMMMM.',
    '.MMMMmMMLLmMMMMMM.',
    '.MMMMmMMMLmMMMMMM.',
    '.MMMMmMMMMmMMMMMM.',
    '..MMMmMMMMmMMMMM..',
    '..FFFFFFFFFFFFFF..',
    '..FFFFFFFFFFFFFF..',
    '...MMMMMMMMMMMM...',
    '....MMMMMMMMMM....',
  })
  t:px1(11, 16, M.agua, 2)
end)
item('station_archive', function(t)
  t:por(R(3, 4, 15, 18), M.madeira)
  for _, y in ipairs({ 6, 16 }) do
    t:por(R(5, y, 11, 4), M.madeira)
    t:por(R(9, y + 1, 3, 2), M.latao)
  end
  t:por(R(7, 8, 14, 3), M.giz)
  t:riscar(9, 8, 9, 10, M.barro, 3) t:riscar(13, 8, 13, 10, M.agua, 3) t:riscar(17, 8, 17, 10, M.folha, 3)
  t:por(R(7, 11, 14, 5), M.madeira)
  t:por(R(12, 12, 4, 2), M.latao)
  t:por(R(5, 1, 3, 4), M.giz)
  t:por(R(10, 2, 3, 3), M.giz)
  t:por(R(4, 21, 2, 2), M.madeira)
  t:por(R(15, 21, 2, 2), M.madeira)
end)
item('station_sealworks', function(t)
  t:por(Ln(12, 4, 20, 2, 2), M.ferro)
  t:por(C(21, 3, 2), M.madeira)
  t:por(R(3, 4, 3, 16), M.ferro) t:por(R(16, 4, 3, 16), M.ferro)
  t:por(R(3, 4, 16, 4), M.ferro)
  t:por(R(9, 8, 4, 5), M.ferro)
  t:por(R(7, 12, 8, 3), M.ferro)
  t:por(E(11, 17.5, 4, 2), M.veu)
  t:por(R(2, 19, 18, 3), M.ferro)
end)

local function kit(id, f)
  item('work_kit_' .. id, function(t)
    f(t)
    t:por(R(4, 13, 16, 9), M.madeira)
    t:riscar(5, 16, 18, 16, M.madeira, 4)
    t:por(R(7, 13, 3, 9), M.pano)
    t:por(R(14, 13, 3, 9), M.pano)
  end)
end
kit('garden', function(t)
  t:por(Ln(9, 13, 6, 6, 2), M.madeira)
  t:por(P({ 3, 2, 7, 2, 9, 7, 4, 8 }), M.ferro)
  for _, x in ipairs({ 13, 17 }) do t:por(P({ x, 13, x, 5, x + 1.5, 3, x + 3, 5, x + 3, 13 }), M.madeira) end
  t:riscar(12, 8, 20, 8, M.madeira, 2)
end)
kit('mine', function(t)
  t:por(Ln(6, 13, 11, 6, 2), M.madeira)
  t:por(P({ 3, 8, 8, 3, 15, 3, 19, 8, 14, 6, 9, 6 }), M.ferro)
  t:por(U(R(17, 5, 3, 8), R(15, 3, 7, 3)), M.ferrugem)
  t:marca(8, 4, { '.rr', 'rcb', 'be' }, M.ferro)
end)
kit('forge', function(t)
  t:por(R(6, 4, 7, 10), M.barro)
  t:por(R(5, 2, 9, 3), M.barro)
  for y = 7, 11, 3 do t:riscar(7, y, 11, y, M.barro, 4) end
  fumaca(t, { { 17, 5, 2.5 }, { 19, 9, 2 } })
end)
kit('observatory', function(t)
  t:por(Mn(C(16, 13, 6.5), R(0, 13, 24, 10)), M.ferro)
  t:riscar(16, 8, 16, 12, M.vidroEscuro, 4)
  t:por(Ln(4, 4, 12, 11, 3.6), M.latao)
  t:por(Ln(3, 3, 5, 5, 4.5), M.latao)
  t:px1(2, 2, M.vidro, 1)
end)

local lista = {}
for _, a in ipairs(itens) do
  local t = L.nova(24)
  a[2](t)
  lista[#lista + 1] = { a[1], L.fechar(t, a[1], 'obj') }
end
L.entregar('icons', lista, 'cell', 10)
