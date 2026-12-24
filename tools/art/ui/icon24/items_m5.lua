-- Itens do marco M5 (mesma receita de docs/art/icones-24.md). Rodar: tools/art/rodar.sh tools/art/ui/icon24/items_m5.lua
-- Saída: out/icons/<id>.png e out/folha_m5.png. A lib não muda.
local L = dofile(KENOMA_ART .. 'ui/icon24/lib.lua')
local PALETA = dofile(KENOMA_ART .. 'ui/types/palette.lua')
local M = L.M
local R, C, E, P, Ln, U, Mn, I, Rw = L.ret, L.circ, L.elipse, L.poli, L.linha, L.uniao, L.menos, L.inter, L.rows

local function mat(nome, a, b, c, d) return { nome = nome, a, b, c, d } end
local COBRE = mat('cobre', 'ffc89a', 'e08a4a', 'a85a2a', '6a3418')
local ESTANHO = mat('estanho', 'f4f6f8', 'c8d0d6', '8e9aa4', '5a646e')
local CHUMBO = mat('chumbo', 'b4b8c8', '7c8296', '4e546a', '2e3244')
local METAL = { copper = COBRE, tin = ESTANHO, iron = M.ferro, lead = CHUMBO }
local TIPO = {}
for _, p in ipairs(PALETA) do
  local l, m, d = p.l:sub(2):lower(), p.m:sub(2):lower(), p.d:sub(2):lower()
  TIPO[p.id] = mat(p.id, L.mix(l, 'ffffff', 0.5), l, m, d)
end

local itens = {}
local function item(id, f) itens[#itens + 1] = { id, f } end
local function gota(t, x, y, m) t:por(Rw(x, y, { '.#.', '###', '###', '.#.' }), m) t:px1(x + 1, y + 1, m, 1) end

-- ================================================================ gadgets (um grau = uma peça a mais)
local GRAU = { { 'mundane', M.ferro }, { 'enchanted', M.latao }, { 'arcane', M.veu } }
local function graus(nome, f)
  for n, g in ipairs(GRAU) do item('gadget_' .. nome .. '_' .. g[1], function(t) f(t, g[2], n) end) end
end

graus('whisper', function(t, m, n)
  t:por(Mn(C(12, 11, 8), C(12, 11, 6), R(0, 12, 24, 12)), m)
  t:por(R(3, 10, 5, 8, 2), m)
  t:por(R(16, 10, 5, 8, 2), m)
  t:chapa(R(4, 12, 2, 3), M.veu, n == 3 and 1 or 2)
  t:chapa(R(18, 12, 2, 3), M.vidroEscuro, 3)
  t:riscar(5, 18, 5, 19, M.couro, 2) t:riscar(5, 20, 8, 21, M.couro, 3)
  if n >= 2 then -- microfone
    t:por(Ln(18, 18, 15, 21, 2.4), m)
    t:por(R(11, 19, 5, 4, 1), M.vidroEscuro)
  end
  if n == 3 then -- cristal no arco
    t:por(P({ 12, 0, 15, 3, 12, 7, 9, 3 }), M.gelo)
    t:px1(11, 2, M.gelo, 1)
  end
end)

graus('powerbank', function(t, m, n)
  t:por(R(3, 11, 18, 10, 2), m)
  t:por(R(5, 13, 9, 6), M.vidroEscuro)
  t:chapa(R(6, 15, 7, 3), M.ecto, 3) t:riscar(6, 15, 12, 15, M.ecto, 1)
  t:riscar(16, 14, 18, 14, m, 4) t:riscar(16, 17, 18, 17, m, 2)
  t:por(R(21, 14, 2, 4), M.ferro)
  t:por(Mn(C(7, 9, 4.5), C(7, 9, 2.3), R(0, 11, 24, 9)), M.couro) -- cordinha
  if n >= 2 then t:por(Mn(C(16, 9, 5.5), C(16, 9, 2.8), R(0, 11, 24, 9)), m) end
  if n == 3 then -- agulha de Véu
    t:por(P({ 11.5, 0, 15, 5, 11.5, 11, 8, 5 }), M.gelo)
    t:px1(10, 4, M.gelo, 1)
    t:por(P({ 4, 13, 0, 9, 1, 21, 4, 19 }), m)
  end
end)

graus('uv', function(t, m, n)
  t:por(Ln(6, 18, 13, 11, 5.5), m)
  t:por(Ln(12, 12, 16, 8, 9), m)
  t:por(E(17, 7, 3.6, 3.6), M.veu)
  t:px1(15, 5, M.veu, 1)
  t:riscar(7, 15, 10, 18, m, 4) t:riscar(9, 13, 12, 16, m, 4)
  if n >= 2 then t:por(Mn(C(6, 19, 4), C(6, 19, 2)), M.couro) end -- alça de pulso
  if n == 3 then -- garras em volta da lente
    t:por(P({ 10, 6, 10, 1, 14, 4 }), M.latao)
    t:por(P({ 18, 14, 23, 14, 20, 10 }), M.latao)
    t:por(P({ 18, 3, 23, 1, 21, 6 }), M.latao)
  end
end)

graus('steps', function(t, m, n) -- relógio de pulso de frente
  t:por(R(9, 3, 6, 5), M.couro)
  t:por(R(9, 15, 6, 6), M.couro)
  t:riscar(10, 4, 10, 5, M.couro, 1) t:px1(13, 4, M.couro, 4)
  t:por(Mn(R(8, 18, 8, 3), R(10, 19, 4, 1)), M.latao) -- fivela
  t:por(C(12, 11.5, 5.8), m)
  local mostrador = C(12, 11.5, 4.3)
  t:chapa(mostrador, M.giz, 2)
  t:chapa(Mn(mostrador, C(11, 10.5, 5)), M.giz, 3)
  t:riscar(11, 8, 11, 11, M.vidroEscuro, 3) -- ponteiros
  t:riscar(11, 11, 14, 12, M.vidroEscuro, 3)
  t:px1(9, 9, M.giz, 1) t:px1(9, 10, M.giz, 1) t:px1(13, 9, M.giz, 1) t:px1(12, 15, M.giz, 4)
  if n >= 2 then t:por(R(19, 9, 3, 5, 1), m) end -- coroa
  if n == 3 then -- segunda coroa e garras
    t:por(R(2, 9, 3, 5, 1), m)
    t:por(P({ 2, 2, 9, 5, 5, 9 }), M.gelo) t:riscar(4, 4, 6, 6, M.gelo, 1) t:px1(6, 7, M.gelo, 4) t:px1(5, 4, M.gelo, 3)
    t:por(P({ 22, 2, 15, 5, 19, 9 }), M.gelo) t:px1(18, 7, M.gelo, 4) t:px1(18, 4, M.gelo, 2)
  end
end)

item('gadget_scanner_adv', function(t)
  t:por(Ln(16, 9, 19, 3, 2.2), M.ferro)
  t:por(C(19.5, 2.5, 2), M.sinal)
  t:por(R(4, 7, 15, 15, 2), M.ferro)
  t:por(R(6, 9, 11, 8), M.vidroEscuro)
  t:riscar(7, 13, 9, 13, M.sinal, 3) t:riscar(9, 13, 11, 10, M.sinal, 2) t:riscar(11, 10, 13, 15, M.sinal, 2) t:riscar(13, 15, 15, 12, M.sinal, 3)
  t:por(R(7, 18, 3, 3), M.latao) t:por(R(12, 18, 4, 3), M.couro)
end)
item('gadget_echo_lantern', function(t)
  t:por(Mn(C(12, 8, 7.5), C(12, 8, 5.5), R(0, 9, 24, 14)), M.latao)
  t:por(R(9, 8, 6, 3), M.latao)
  t:por(R(8, 10, 8, 9), M.vidro)
  t:por(E(12, 14.5, 2.5, 3.5), M.veu) t:px1(11, 13, M.veu, 1)
  t:por(R(6, 18, 12, 4, 1), M.latao)
  t:por(R(2, 8, 5, 8, 2), M.couro)
  t:por(R(17, 8, 5, 8, 2), M.couro)
end)
item('gadget_veil_eye', function(t)
  t:por(Mn(C(12, 4, 4), C(12, 4, 2)), M.latao)
  t:por(R(1, 6, 5, 11, 2), M.ferro)
  t:por(R(18, 6, 5, 11, 2), M.ferro)
  t:por(Ln(12, 16, 12, 22, 5), M.ferro)
  t:por(E(12, 21.5, 5, 1.8), M.latao)
  t:por(C(12, 12, 6.8), M.latao)
  t:por(C(12, 12, 4.8), M.veu)
  t:chapa(C(13, 13, 2.4), M.veu, 4)
  t:marca(9, 9, { '.rr', 'r', 'r' }, M.veu)
  t:riscar(7, 10, 12, 8, M.latao, 2) t:riscar(12, 8, 17, 10, M.latao, 4)
end)

-- ================================================================ gemas e anéis
-- forma em coordenadas -1..1; a mesma no corte e no anel; raw = seixo próprio.
local GEMAS = {
  { 'ruby', TIPO.fire, forma = (function()
      local q = {}
      for i = 0, 15 do q[#q + 1] = 0.86 * math.cos(i * math.pi / 8) q[#q + 1] = 0.86 * math.sin(i * math.pi / 8) end
      return q
    end)(), raw = { 2, 14, 7, 12, 8, 4, 13, 9, 20, 5, 22, 14, 15, 21, 5, 20 } },
  { 'sapphire', TIPO.water, forma = { 0, -1.45, 0.4, -0.6, 0.75, 0.15, 0.6, 0.75, 0.25, 1, -0.25, 1, -0.6, 0.75, -0.75, 0.15, -0.4, -0.6 },
    raw = { 8, 22, 3, 13, 8, 11, 11, 1, 14, 11, 21, 8, 18, 19 } },
  { 'emerald', TIPO.plant, forma = { -0.3, -1.3, 0.3, -1.3, 0.66, -1.0, 0.66, 1.0, 0.3, 1.3, -0.3, 1.3, -0.66, 1.0, -0.66, -1.0 },
    raw = { 4, 21, 3, 15, 7, 15, 8, 5, 13, 2, 14, 10, 19, 8, 21, 20 } },
  { 'topaz', TIPO.electric, forma = { 0, -1.3, 1.3, 0, 0, 1.3, -1.3, 0 },
    raw = { 12, 3, 16, 11, 22, 15, 14, 17, 12, 22, 8, 16, 2, 14, 9, 11 } },
  { 'onyx', TIPO.shadow, forma = { -1.35, -0.2, -1, -0.55, -0.45, -0.68, 0.45, -0.68, 1, -0.55, 1.35, -0.2, 1.35, 0.2, 1, 0.55, 0.45, 0.68, -0.45, 0.68, -1, 0.55, -1.35, 0.2 },
    raw = { 4, 20, 5, 9, 11, 12, 13, 4, 18, 9, 21, 19, 12, 21 } },
  { 'diamond', TIPO.light, forma = { -0.8, -0.8, 0.8, -0.8, 1.35, -0.3, 0, 1.1, -1.35, -0.3 },
    raw = { 3, 9, 9, 6, 13, 9, 20, 5, 21, 13, 13, 21, 9, 18, 4, 17 } },
  { 'amethyst', TIPO.spectral, forma = { -1.15, -1.15, -0.1, -0.85, 0.8, -0.05, 1.15, 1.15, 0.05, 0.85, -0.85, 0.05 },
    raw = { 3, 20, 4, 12, 7, 7, 10, 13, 13, 3, 16, 12, 20, 9, 21, 20 } },
  { 'amber', TIPO.earth, forma = { -0.2, -1.05, 0.2, -1.05, 1.3, 0.6, 1.1, 0.9, -1.1, 0.9, -1.3, 0.6 },
    raw = { 9, 6, 17, 7, 21, 12, 18, 16, 20, 21, 10, 19, 3, 20, 5, 12 } },
}
local function escala(f, cx, cy, rx, ry)
  local q = {}
  for i = 1, #f, 2 do q[i], q[i + 1] = cx + f[i] * rx, cy + f[i + 1] * ry end
  return P(q)
end
local function lapidar(t, f, m, cx, cy, rx, ry)
  local fora, mesa = escala(f, cx, cy, rx, ry), escala(f, cx, cy, rx * 0.5, ry * 0.5)
  t:por(fora, m)
  for k in pairs(fora) do
    local x, y = k % 64 - 16 + 0.5 - cx, k // 64 - 16 + 0.5 - cy
    local d = -(x / rx + y / ry) / math.max(math.sqrt((x / rx) ^ 2 + (y / ry) ^ 2), 0.01)
    local px, py = math.floor(x + cx), math.floor(y + cy)
    if mesa[k] then
      -- mesa lisa com aresta: clara em cima à esquerda, escura embaixo à direita
      local function fora_da_mesa(dx, dy) return not mesa[k + dy * 64 + dx] end
      local tom = 3
      if fora_da_mesa(-1, 0) or fora_da_mesa(0, -1) then tom = 1
      elseif fora_da_mesa(1, 0) or fora_da_mesa(0, 1) then tom = 4
      elseif (px - py) == math.floor(cx - cy) or (px - py) == math.floor(cx - cy) - 1 then tom = 2 end
      t:px1(px, py, m, tom)
    else
      -- facetas: luz de cima à esquerda, com as quinas cardeais marcando o corte
      local tom = d > 0.6 and 2 or (d < -0.6 and 4 or 3)
      if math.abs(x) < 0.6 or math.abs(y) < 0.6 then tom = math.min(4, tom + 1) end
      t:px1(px, py, m, tom)
    end
  end
  t:riscar(math.floor(cx), math.floor(cy + ry * 0.6), math.floor(cx + rx * 0.3), math.floor(cy + ry * 0.4), m, 2)
  if m.nome == 'earth' then t:riscar(math.floor(cx + rx * 0.2), math.floor(cy + ry * 0.5), math.floor(cx + rx * 0.7), math.floor(cy + ry * 0.5), m, 3) end
  local bx, by = math.floor(cx - rx * 0.3), math.floor(cy - ry * 0.3)
  t:px1(bx, by, m, 1) t:px1(bx + 1, by, m, 1) t:px1(bx, by + 1, m, 1)
end
for _, g in ipairs(GEMAS) do
  local nome, m = g[1], g[2]
  item('gem_' .. nome .. '_raw', function(t)
    local turva = mat(nome .. 'Turvo', L.mix(m[1], 'c9c4d2', 0.5), L.mix(m[3], 'a8a4b4', 0.5), L.mix(m[3], '56526a', 0.5), L.mix(m[4], '2e2844', 0.5))
    if nome == 'topaz' then -- bloco assimétrico de 2 facetas: a clara e a escura
      local bloco_ = P({ 3, 14, 6, 7, 13, 3, 17, 8, 21, 11, 19, 19, 11, 21, 5, 19 })
      t:por(bloco_, turva)
      t:chapa(I(bloco_, P({ 0, 0, 14, 0, 10, 24, 0, 24 })), turva, 2)
      t:chapa(I(bloco_, P({ 14, 0, 24, 0, 24, 24, 10, 24 })), turva, 4)
      t:riscar(13, 4, 10, 20, turva, 1)
      t:marca(6, 12, { '.rc.', 'rccb', '.cbe' }, m)
      t:riscar(8, 9, 11, 7, turva, 1) t:riscar(9, 11, 11, 10, turva, 3)
      t:riscar(8, 17, 11, 16, turva, 4) t:px1(11, 14, turva, 1) t:px1(12, 16, turva, 3)
      t:riscar(13, 17, 17, 15, turva, 3) t:px1(15, 18, turva, 3)
      t:marca(5, 16, { 'b..', '.bb' }, turva) t:marca(15, 11, { 'b.', '.b', '.b' }, turva)
      return
    end
    t:pedra(g.raw, turva)
    local sx, sy = 0, 0
    for i = 1, #g.raw, 2 do sx, sy = sx + g.raw[i] * 2 / #g.raw, sy + g.raw[i + 1] * 2 / #g.raw end
    local x, y = math.floor(sx), math.floor(sy)
    t:marca(x - 1, y - 2, { '.rc.', 'rccb', '.cbe', '..e.' }, m)
    t:riscar(x - 4, y + 3, x - 2, y + 4, turva, 4)
  end)
end
for _, g in ipairs(GEMAS) do
  item('gem_' .. g[1] .. '_cut', function(t)
    local m = g[2]
    if g[1] ~= 'amber' then lapidar(t, g.forma, m, 12, 12, 7.8, 7.8) return end
    -- gota gorda e inclinada, ponta em cima à direita
    local gota_ = U(C(10, 14.5, 6.6), P({ 4, 11, 20, 2, 16, 18 }))
    t:por(gota_, m)
    t:chapa(Mn(gota_, C(8.5, 12, 8.5)), m, 4)
    t:chapa(P({ 7, 11, 18, 4, 14, 11, 9, 15 }), m, 2) -- faceta clara até a ponta
    t:riscar(8, 15, 14, 11, m, 4)
    t:marca(8, 10, { '.rr', 'rr.', 'r..' }, m) -- brilho
    t:riscar(9, 18, 12, 18, m, 2)
  end)
end
-- no anel, estas duas pedras têm corte mais marcado para não se confundirem
local ANEL = {
  emerald = { -0.62, -1.25, 0.62, -1.25, 0.62, 1.25, -0.62, 1.25 },
  topaz = { 0, -0.9, 1.5, 0, 0, 0.9, -1.5, 0 },
}
for _, g in ipairs(GEMAS) do
  item('ring_' .. g[1], function(t)
    t:por(Mn(E(12, 18, 5.5, 3.5), E(12, 18, 3.8, 1.9)), M.ferro)
    t:furo(E(12, 18, 3.8, 1.9))
    -- a pedra cabe numa caixa de 13x11 sem perder a proporção do corte
    local mx, my = 0, 0
    for n = 1, #g.forma, 2 do mx, my = math.max(mx, math.abs(g.forma[n])), math.max(my, math.abs(g.forma[n + 1])) end
    local forma = ANEL[g[1]] or g.forma
    mx, my = 0, 0
    for n = 1, #forma, 2 do mx, my = math.max(mx, math.abs(forma[n])), math.max(my, math.abs(forma[n + 1])) end
    local r = math.min(8 / mx, 6.2 / my)
    lapidar(t, forma, g[2], 12, 7.6, r, r)
    t:por(R(9, 13, 6, 2), M.ferro)
  end)
end

-- ================================================================ oferendas e iscas
item('offering_herbs', function(t)
  for _, p in ipairs({ { 14, 4 }, { 20, 5 }, { 20, 11 } }) do
    t:por(Ln(7, 18, p[1], p[2] + 1, 2), M.folha)
    t:por(P({ p[1] - 4, p[2] + 3, p[1] - 2, p[2] - 2, p[1] + 3, p[2] - 3, p[1] + 2, p[2] + 2 }), M.folha)
    t:riscar(p[1] - 2, p[2] + 1, p[1] + 1, p[2] - 1, M.folha, 4)
  end
  t:por(Ln(4, 21, 9, 16, 3), M.folha)
  t:por(Ln(6, 14, 11, 19, 3), M.couro)
  t:por(Rw(2, 4, { '..#..', '..#..', '.###.', '#####', '#####', '.###.' }), M.agua)
  t:px1(3, 7, M.agua, 1)
end)
item('offering_scrap', function(t)
  t:por(C(12, 5.5, 3.8), M.ferro)
  t:por(P({ 8, 9, 16, 9, 17, 17, 7, 17 }), M.ferro)
  t:por(Ln(8, 10, 3, 14, 2.6), M.ferro) t:por(Ln(16, 10, 21, 7, 2.6), M.ferro)
  t:por(R(8, 16, 3, 6), M.ferro) t:por(R(13, 16, 3, 6), M.ferro)
  t:riscar(10, 11, 13, 14, M.giz, 2) t:riscar(13, 11, 10, 14, M.giz, 3)
  t:riscar(10, 4, 13, 4, M.giz, 3)
  t:marca(13, 15, { 'ee', '.c' }, M.ferrugem)
end)
item('offering_glass', function(t)
  t:por(Rw(10, 2, { '..#..', '..##.', '.###.', '#####', '#####', '.###.' }), M.chama)
  t:por(R(10, 8, 5, 7), M.cera)
  t:por(P({ 2, 9, 6, 13, 9, 12, 12, 16, 15, 12, 18, 14, 22, 8, 20, 18, 15, 21, 8, 21, 4, 17 }), M.folha)
  t:riscar(6, 17, 9, 19, M.folha, 1) t:riscar(15, 18, 18, 16, M.folha, 4)
end)
item('lure_common', function(t)
  t:por(U(E(10, 16, 8, 6), R(6, 9, 8, 3), R(7, 20, 6, 2)), M.barro)
  t:por(R(5, 8, 10, 3, 1), M.barro)
  t:riscar(4, 15, 16, 15, M.barro, 4) t:riscar(6, 13, 6, 14, M.barro, 1)
  t:por(Ln(11, 7, 15, 5, 2.4), M.sinal) t:por(Ln(15, 5, 14, 2, 2.4), M.sinal) t:por(Ln(14, 2, 19, 1, 2.4), M.sinal)
  t:por(C(19.5, 6, 1.8), M.sinal)
end)
item('lure_vigil', function(t)
  t:por(Mn(E(12, 14, 9.5, 5), E(12, 14, 7, 3)), M.barro)
  t:por(U(P({ 7, 11, 17, 11, 18, 17, 15, 22, 9, 22, 6, 17 })), M.barro)
  t:por(Mn(C(5, 15, 4), C(5, 15, 1.8)), M.barro)
  t:por(Mn(C(19, 15, 4), C(19, 15, 1.8)), M.barro)
  t:por(R(5, 10, 14, 3, 1), M.barro)
  t:riscar(7, 16, 16, 16, M.barro, 1) t:riscar(8, 19, 15, 19, M.barro, 4)
  t:por(Rw(8, 1, { '....#...', '...##...', '..###.#.', '.#####..', '.######.', '.######.', '..####..', '..####..' }), M.veu)
  t:marca(10, 5, { '.r.', 'rr.', 'cc.' }, M.veu)
end)

-- ================================================================ ferramentas
item('tool_detector', function(t)
  t:por(Ln(17, 3, 10, 16, 2.4), M.ferro)
  t:por(Ln(14, 3, 19, 4, 3), M.couro)
  t:por(E(10, 18, 8, 3.8), M.ferro)
  t:chapa(E(10, 18, 4.5, 1.6), M.vidroEscuro, 3)
  t:riscar(8, 18, 11, 18, M.sinal, 2) t:px1(9, 17, M.sinal, 1)
  t:por(R(11, 8, 5, 5), M.ferro) t:chapa(R(12, 9, 2, 2), M.sinal, 3)
end)
item('tool_spade_scrap', function(t)
  t:por(Ln(16, 6, 10, 13, 3), M.madeira)
  t:por(Mn(C(17, 5, 4), C(17, 5, 1.8)), M.madeira)
  t:por(P({ 7, 10, 14, 15, 10, 21, 6, 22, 3, 18, 3, 14 }), M.ferrugem)
  t:riscar(5, 15, 7, 19, M.ferrugem, 1) t:riscar(9, 14, 8, 17, M.ferrugem, 4)
  t:marca(9, 17, { 'ee', 'c.' }, M.ferrugem)
end)
local function cabo(t)
  t:por(Ln(5, 20, 15, 8, 3), M.madeira)
  t:riscar(6, 19, 9, 16, M.madeira, 1)
  t:riscar(7, 19, 11, 14, M.madeira, 3)
end
local CABECA = {
  -- crescente fina de duas pontas
  copper = function(t, m)
    t:por(P({ 4, 4, 11, 3, 17, 5, 20, 10, 21, 18, 17, 12, 14, 9, 10, 7 }), m)
  end,
  -- bico de um lado, enxó chata do outro
  tin = function(t, m)
    t:por(P({ 2, 6, 13, 5, 16, 8, 12, 10 }), m)
    t:por(P({ 14, 5, 22, 9, 22, 14, 18, 17, 15, 11 }), m)
  end,
  -- martelo quadrado e espigão comprido
  iron = function(t, m)
    t:por(P({ 7, 3, 12, 1, 16, 6, 11, 9 }), m)
    t:por(P({ 13, 5, 18, 9, 21, 22, 14, 11 }), m)
  end,
  -- bloco grosso e rombudo nas duas pontas
  lead = function(t, m)
    t:por(P({ 7, 1, 12, 1, 22, 10, 22, 16, 17, 17, 6, 7 }), m)
    t:riscar(10, 4, 18, 11, m, 4)
  end,
}
for _, nome in ipairs({ 'copper', 'tin', 'iron', 'lead' }) do
  item('tool_pick_' .. nome, function(t) cabo(t) CABECA[nome](t, METAL[nome]) end)
end
item('tool_brush', function(t)
  t:por(Ln(3, 21, 11, 13, 3), M.madeira)
  t:por(Ln(10, 14, 13, 11, 5), M.latao)
  t:por(P({ 10, 10, 13, 3, 21, 1, 21, 8, 15, 14 }), M.giz)
  t:riscar(13, 11, 20, 3, M.giz, 4)
  t:riscar(14, 8, 14, 5, M.giz, 4) t:riscar(17, 10, 19, 9, M.giz, 4)
  t:furo(P({ 17, 14, 17, 9, 22, 9 }))
end)

-- ================================================================ ossos, minérios, lingotes
item('bone', function(t)
  t:por(U(Ln(7, 17, 17, 7, 4), C(4.5, 16.5, 3), C(7.5, 19.5, 3), C(16.5, 4.5, 3), C(19.5, 7.5, 3)), M.giz)
  t:riscar(9, 16, 16, 9, M.giz, 4)
  t:riscar(11, 12, 12, 13, M.giz, 4)
  t:marca(4, 15, { 'r.', '.r' }, M.giz)
end)
local MINERIOS = {
  copper = { { 3, 16, 5, 9, 12, 10, 16, 4, 21, 7, 19, 12, 22, 19, 14, 21, 6, 21 },
    { { 7, 11, 11, 14 }, { 11, 14, 17, 12 }, { 11, 14, 10, 18 } } },
  tin = { { 2, 19, 4, 11, 8, 14, 10, 6, 14, 12, 18, 6, 22, 16, 20, 21, 5, 21 },
    { { 7, 15, 9, 15 }, { 13, 11, 15, 11 }, { 15, 16, 17, 16 }, { 9, 18, 11, 18 } } },
  iron = { { 5, 20, 3, 12, 8, 9, 9, 3, 15, 6, 17, 11, 21, 13, 19, 21 },
    { { 8, 10, 16, 14 }, { 7, 14, 17, 18 }, { 10, 6, 13, 8 } } },
  lead = { { 4, 9, 10, 7, 19, 8, 21, 11, 20, 20, 8, 21, 3, 17 },
    { { 8, 10, 8, 18 }, { 8, 14, 16, 11 }, { 14, 12, 17, 18 } } },
}
local VEIO = { copper = COBRE, tin = ESTANHO, iron = M.ferrugem, lead = mat('azulado', 'c8d8ff', '8aa0e0', '5a6cb0', '38447a') }
for _, nome in ipairs({ 'copper', 'tin', 'iron', 'lead' }) do
  item('ore_' .. nome, function(t)
    t:pedra(MINERIOS[nome][1], M.pedra)
    for _, v in ipairs(MINERIOS[nome][2]) do
      t:riscar(v[1], v[2], v[3], v[4], VEIO[nome], 2)
      t:riscar(v[1], v[2] + 1, v[3], v[4] + 1, VEIO[nome], 3)
    end
    local v = MINERIOS[nome][2][1]
    t:px1(v[1], v[2], VEIO[nome], 1)
  end)
end
item('ingot_bone', function(t) -- osso calcinado: monte branco com grãos
  t:por(P({ 2, 20, 6, 13, 11, 11, 17, 14, 21, 20 }), M.giz)
  t:por(U(Ln(7, 14, 16, 6, 3), C(15.5, 5, 2.3), C(18, 7.5, 2.3)), M.giz)
  t:riscar(6, 18, 9, 15, M.giz, 4) t:riscar(11, 17, 15, 19, M.giz, 4) t:riscar(14, 15, 17, 17, M.giz, 4)
  for _, p in ipairs({ { 3, 11 }, { 6, 7 }, { 20, 13 } }) do t:por(R(p[1], p[2], 2, 2), M.giz) end
end)
-- barra chanfrada: topo claro, frente base, canto escuro
local function barra(t, x, y, w, h, m)
  local topo = P({ x + 3, y, x + w - 3, y, x + w - 1, y + 3, x + 1, y + 3 })
  local frente = P({ x + 1, y + 3, x + w - 1, y + 3, x + w, y + 3 + h, x, y + 3 + h })
  t:por(U(topo, frente), m)
  t:chapa(topo, m, 2) t:chapa(frente, m, 3)
  t:riscar(x + 3, y, x + w - 4, y, m, 1)
  t:riscar(x + 1, y + 2 + h, x + w - 2, y + 2 + h, m, 4)
  t:riscar(x + w - 2, y + 4, x + w - 2, y + 1 + h, m, 4)
end
item('ingot_copper', function(t)
  barra(t, 2, 11, 20, 6, COBRE)
  t:riscar(7, 15, 12, 15, COBRE, 2) t:riscar(10, 17, 15, 17, COBRE, 4) t:riscar(8, 13, 9, 13, COBRE, 1)
end)
item('ingot_tin', function(t) -- duas barras finas empilhadas em cruz
  barra(t, 2, 14, 20, 4, ESTANHO)
  barra(t, 10, 7, 12, 4, ESTANHO)
  t:riscar(6, 18, 9, 18, ESTANHO, 2) t:riscar(13, 11, 15, 11, ESTANHO, 2)
end)
item('ingot_iron', function(t) -- barra comprida em diagonal
  t:por(P({ 2, 16, 15, 3, 22, 9, 9, 22 }), M.ferro)
  t:chapa(P({ 4, 16, 15, 5, 18, 7, 7, 18 }), M.ferro, 2)
  t:riscar(5, 15, 14, 6, M.ferro, 1)
  t:riscar(10, 20, 20, 10, M.ferro, 4) t:riscar(9, 19, 19, 9, M.ferro, 4)
  t:marca(10, 11, { '.ee', 'ee.' }, M.ferro)
end)
item('ingot_lead', function(t) -- bloco grosso com entalhe aberto no topo
  t:por(Mn(U(P({ 5, 9, 19, 9, 21, 13, 3, 13 }), R(2, 13, 20, 9)), R(9, 8, 6, 7)), CHUMBO)
  t:riscar(5, 9, 8, 9, CHUMBO, 1) t:riscar(15, 9, 18, 9, CHUMBO, 1)
  t:riscar(3, 13, 8, 13, CHUMBO, 4) t:riscar(15, 13, 20, 13, CHUMBO, 4)
  t:riscar(6, 18, 17, 18, CHUMBO, 4) t:riscar(6, 17, 9, 17, CHUMBO, 2)
end)

-- ================================================================ fósseis
-- gomos de 2 px (tom 2) e sulco de 1 px (tom 4) dos dois lados de um eixo claro, em espinha
local function gomos(t, area)
  for k in pairs(area) do
    local x, y = k % 64 - 16, k // 64 - 16
    local d = y < 12 and 12 - y or y - 11
    local tom = (x + d // 2) % 3 == 0 and 4 or 2
    if y == 11 then tom = 1 elseif y == 12 then tom = 3 end
    t:px1(x, y, M.giz, tom)
  end
end
item('fossil_dickinsonia', function(t)
  t:por(E(12, 12, 10.5, 6.5), M.pedra)
  gomos(t, E(12, 12, 9, 5.3))
end)
item('fossil_dickinsonia_chip', function(t)
  local lasca = P({ 2, 8, 9, 3, 17, 5, 14, 10, 19, 14, 14, 20, 4, 18 })
  t:por(lasca, M.pedra)
  gomos(t, I(lasca, E(12, 12, 8.6, 6.2)))
  t:riscar(5, 17, 7, 17, M.pedra, 1) t:riscar(8, 18, 12, 18, M.pedra, 3) t:riscar(9, 19, 13, 19, M.pedra, 4)
end)
local function fronde(t, x, y, n)
  for i = 0, n - 1 do
    local yy = y + i * 3
    t:riscar(x - 1, yy + 2, x - 4 + (i == 0 and 1 or 0), yy, M.giz, 2)
    t:riscar(x + 1, yy + 2, x + 4 - (i == 0 and 1 or 0), yy, M.giz, 3)
    t:riscar(x - 1, yy + 3, x - 4 + (i == 0 and 1 or 0), yy + 1, M.giz, 4)
    t:riscar(x + 1, yy + 3, x + 4 - (i == 0 and 1 or 0), yy + 1, M.giz, 4)
  end
end
item('fossil_charnia', function(t)
  t:pedra({ 7, 4, 12, 1, 17, 5, 16, 14, 18, 22, 7, 22, 6, 12 }, M.pedra)
  fronde(t, 12, 4, 5)
  t:riscar(12, 4, 12, 20, M.giz, 1)
end)
item('fossil_charnia_chip', function(t)
  t:pedra({ 3, 8, 21, 5, 18, 12, 21, 17, 12, 21, 9, 16, 3, 18 }, M.pedra)
  fronde(t, 12, 7, 3)
  t:riscar(12, 7, 12, 17, M.giz, 1)
end)
local function trisquel(t, cx, cy, ate)
  for i = 0, ate - 1 do
    local a = i * 2 * math.pi / 3 - math.pi / 2
    local px, py = cx, cy
    for s = 1, 6 do
      local an, r = a + s * 0.27, s * 0.95
      local x, y = cx + r * math.cos(an), cy + r * math.sin(an)
      t:chapa(Ln(px, py, x, y, 1.9), M.giz, s > 4 and 3 or 2)
      px, py = x, y
    end
  end
  t:px1(math.floor(cx), math.floor(cy), M.giz, 1)
end
item('fossil_tribrachidium', function(t)
  t:por(C(12, 12, 9), M.pedra)
  t:chapa(Mn(C(12, 12, 8), C(12, 12, 7)), M.pedra, 4)
  trisquel(t, 12, 12, 3)
  t:marca(5, 8, { '.c', 'c.' }, M.pedra) t:marca(16, 17, { '.e', 'e.' }, M.pedra)
end)
item('fossil_tribrachidium_chip', function(t)
  t:pedra({ 3, 12, 10, 3, 14, 9, 22, 8, 19, 20, 7, 21 }, M.pedra)
  trisquel(t, 12, 14.5, 1)
  t:riscar(13, 17, 15, 18, M.giz, 4) t:px1(11, 13, M.giz, 1)
  t:chapa(Ln(12, 14.5, 17, 16, 1.9), M.giz, 3) t:chapa(Ln(17, 16, 18, 13, 1.9), M.giz, 3)
  t:riscar(7, 14, 8, 18, M.pedra, 4)
end)

-- ================================================================ núcleos (esfera + marca da estação na silhueta)
local function miolo(t, cx, cy)
  t:por(C(cx, cy, 2.8), M.veu)
  t:px1(math.floor(cx) - 1, math.floor(cy) - 1, M.veu, 1)
end
item('core_bench', function(t)
  t:por(Ln(15, 8, 20, 3, 4), M.madeira)
  t:por(C(20, 3.5, 2.3), M.cera)
  t:esfera(11, 14, 7.5, M.madeira)
  t:riscar(6, 12, 8, 17, M.madeira, 4) t:riscar(14, 9, 17, 14, M.madeira, 4) t:riscar(9, 19, 13, 20, M.madeira, 4)
  miolo(t, 11, 14)
end)
item('core_alembic', function(t)
  t:por(P({ 12, 1, 17, 10, 7, 10 }), M.latao)
  t:esfera(12, 14.5, 7.3, M.latao)
  t:riscar(6, 17, 17, 17, M.latao, 4)
  t:por(Ln(17, 10, 21, 8, 2.4), M.latao) t:por(Ln(21, 8, 21, 17, 2.4), M.latao)
  t:por(Rw(20, 19, { '.#.', '###', '.#.' }), M.agua)
  miolo(t, 12, 14)
end)
item('core_sigil_forge', function(t)
  t:por(Rw(5, 1, { '......#.......', '.....##.....#.', '.#...###...##.', '.##.#####.###.', '.############.', '##############' }), M.chama)
  t:esfera(12, 14, 7.5, M.barro)
  t:riscar(7, 12, 9, 17, M.barro, 4) t:riscar(15, 11, 17, 16, M.barro, 4)
  miolo(t, 12, 14)
end)
item('core_workshop', function(t)
  for _, p in ipairs({ { 10, 2, 4, 4 }, { 10, 19, 4, 4 }, { 2, 10, 4, 4 }, { 19, 10, 4, 4 } }) do t:por(R(table.unpack(p)), M.ferro) end
  t:esfera(12, 12, 7.5, M.ferro)
  t:riscar(7, 8, 9, 8, M.ferro, 4) t:riscar(15, 16, 17, 16, M.ferro, 4)
  miolo(t, 12, 12)
end)
item('core_oratory', function(t)
  t:por(R(9, 4, 6, 7, 1), M.cera)
  t:por(Rw(11, 1, { '.#', '##', '##' }), M.chama)
  t:por(E(12, 20, 10, 2.6), M.cera)
  t:esfera(12, 13.5, 6.5, M.cera)
  t:por(R(6, 8, 3, 6, 1), M.cera)
  miolo(t, 12, 14)
end)

-- ================================================================ sal, cera, seiva
item('salt', function(t)
  for _, p in ipairs({ { 8, 2, 9 }, { 17, 7, 8 }, { 3.5, 11, 6 }, { 12, 9, 10 } }) do
    local x, y, h = p[1], p[2], p[3]
    t:por(P({ x - 3.5, y + h, x - 2.5, y + 3, x, y, x + 2.5, y + 3, x + 3.5, y + h }), M.gelo)
    t:chapa(P({ x, y + 1, x, y + h, x - 2.5, y + h, x - 1.5, y + 3 }), M.gelo, 2)
    t:chapa(P({ x, y + 1, x + 1.5, y + 3, x + 2.5, y + h, x, y + h }), M.gelo, 4)
    t:px1(math.floor(x) - 1, y + 2, M.gelo, 1)
    t:riscar(math.floor(x) - 1, y + h - 3, math.floor(x) + 1, y + h - 2, M.gelo, 3)
  end
  t:por(E(12, 20, 11, 2.6), M.giz)
  t:marca(6, 19, { 'r.e..r.e..r', '.c..e..c..e' }, M.giz)
end)
item('wax', function(t)
  t:por(E(12, 20.5, 9, 2.2), M.cera)
  t:por(U(R(9, 6, 7, 15), E(12.5, 6.5, 3.5, 2), R(7, 7, 3, 9, 1), R(15, 11, 3, 6, 1)), M.cera)
  t:chapa(E(12.5, 6.5, 2.3, 1.2), M.cera, 4)
  t:riscar(12, 2, 12, 6, M.vidroEscuro, 3) t:riscar(13, 2, 13, 6, M.vidroEscuro, 2)
  t:riscar(11, 9, 11, 15, M.cera, 1) t:riscar(14, 10, 14, 18, M.cera, 4)
end)
item('sap', function(t)
  t:por(P({ 2, 6, 9, 2, 21, 4, 18, 9, 22, 11, 12, 12, 4, 11 }), M.madeira)
  t:riscar(5, 6, 15, 5, M.madeira, 4) t:riscar(7, 9, 17, 8, M.madeira, 4) t:riscar(8, 4, 12, 3, M.madeira, 1)
  local ouro = mat('seiva', 'fff3b0', 'ffc04a', 'd8821e', '8a4a10')
  t:por(U(R(10, 10, 4, 6), C(12, 17.5, 4.5), P({ 10, 12, 14, 12, 16.5, 17, 7.5, 17 })), ouro)
  t:marca(9, 15, { '.r', 'r.', 'r.' }, ouro)
end)

-- ================================================================ mesa de fósseis e estações da casa
item('furniture_fossil_table', function(t)
  t:por(R(3, 14, 3, 8), M.madeira) t:por(R(18, 14, 3, 8), M.madeira)
  t:por(R(6, 18, 12, 2), M.madeira)
  t:por(R(1, 12, 22, 4), M.madeira)
  t:riscar(3, 14, 20, 14, M.madeira, 4)
  t:por(P({ 5, 4, 17, 3, 19, 11, 4, 11 }), M.pedra)
  trisquel(t, 11.5, 7.5, 3)
end)
item('station_generator', function(t)
  t:por(R(5, 1, 3, 7), M.latao) t:por(R(12, 1, 3, 7), M.latao)
  t:por(Ln(7, 3, 12, 3, 2), M.couro)
  t:caixa(3, 10, 14, 12, 3, M.ferro)
  t:por(P({ 12, 9, 6, 16, 10, 16, 8, 22, 15, 14, 11, 14, 14, 9 }), TIPO.electric)
end)
item('station_pit', function(t) -- poço: trave com balde sobre a boca redonda
  t:por(R(3, 4, 3, 13), M.madeira) t:por(R(18, 4, 3, 13), M.madeira)
  t:por(R(2, 3, 20, 3), M.madeira)
  t:por(E(12, 17, 10, 4.5), M.pedra)
  t:chapa(E(12, 16.5, 7, 2.6), M.vidroEscuro, 4)
  t:riscar(9, 17, 14, 17, M.vidroEscuro, 3) t:riscar(8, 16, 11, 16, M.vidroEscuro, 2) t:riscar(13, 15, 15, 15, M.vidroEscuro, 1)
  t:riscar(6, 19, 6, 20, M.pedra, 4) t:riscar(12, 20, 12, 21, M.pedra, 4) t:riscar(18, 19, 18, 20, M.pedra, 4)
  t:riscar(11, 6, 11, 8, M.pano, 2)
  t:por(P({ 8, 9, 16, 9, 14, 15, 10, 15 }), M.ferro)
  t:riscar(9, 11, 14, 11, M.ferro, 4)
end)
item('station_lapidary', function(t) -- rebolo de lado sobre mesa baixa e uma gema azul
  t:por(R(3, 19, 3, 3), M.madeira) t:por(R(18, 19, 3, 3), M.madeira)
  t:por(C(9, 9, 7.3), M.pedra)
  t:chapa(Mn(C(9, 9, 5.2), C(9, 9, 4.2)), M.pedra, 4)
  t:por(C(9, 9, 2), M.ferro)
  t:por(R(1, 16, 22, 4), M.madeira)
  t:riscar(3, 18, 20, 18, M.madeira, 4)
  t:por(P({ 19, 8, 23, 12, 19, 17, 15, 12 }), TIPO.water)
  t:riscar(19, 10, 17, 12, TIPO.water, 1)
end)
item('station_relay', function(t)
  t:por(Mn(C(12, 6, 6), C(12, 6, 4), R(0, 6, 24, 12), R(10, 0, 4, 6)), M.sinal)
  t:por(Ln(12, 6, 12, 14, 2), M.ferro)
  t:por(C(12, 5, 2), M.sinal)
  t:caixa(4, 15, 13, 7, 3, M.ferro)
  t:por(R(6, 17, 3, 3), M.sinal) t:riscar(11, 17, 14, 17, M.ferro, 4) t:riscar(11, 19, 14, 19, M.ferro, 4)
end)
item('station_veilgarden', function(t)
  t:por(Ln(7, 17, 7, 9, 2), M.folha) t:por(Ln(16, 17, 16, 12, 2), M.folha)
  for _, p in ipairs({ { 7, 4 }, { 4, 7 }, { 10, 7 }, { 7, 10 } }) do t:por(C(p[1], p[2], 2.6), M.veu) end
  t:por(C(7, 7, 2), M.latao)
  t:por(P({ 16, 7, 19, 11, 16, 14, 13, 11 }), M.veu)
  t:por(Rw(17, 13, { '.###', '###.' }), M.folha)
  t:caixa(2, 17, 17, 5, 3, M.madeira)
  t:riscar(5, 19, 10, 19, M.madeira, 4)
end)
item('station_oldfurnace', function(t)
  t:por(R(4, 2, 5, 9), M.pedra) t:por(R(3, 1, 7, 3), M.pedra)
  t:por(U(C(13, 14, 8.5), R(4, 14, 18, 8)), M.pedra)
  for _, y in ipairs({ 11, 19 }) do t:riscar(5, y, 20, y, M.ferrugem, 3) t:riscar(5, y + 1, 20, y + 1, M.ferrugem, 4) end
  t:por(U(C(13, 16, 4), R(9, 16, 9, 4)), M.vidroEscuro)
  t:por(Rw(11, 14, { '..#..', '.##..', '.###.', '#####', '#####' }), M.chama)
  t:riscar(8, 8, 10, 7, M.pedra, 4) t:riscar(16, 8, 18, 10, M.pedra, 4)
end)

-- ================================================================ kits de obra (mesma base dos work_kit_* atuais)
local function kit(id, f)
  item('work_kit_' .. id, function(t)
    f(t)
    t:por(R(4, 13, 16, 9), M.madeira)
    t:riscar(5, 16, 18, 16, M.madeira, 4)
    t:por(R(7, 13, 3, 9), M.pano)
    t:por(R(14, 13, 3, 9), M.pano)
  end)
end
kit('shrine', function(t)
  t:por(R(9, 6, 6, 8, 1), M.cera)
  t:riscar(10, 8, 10, 11, M.cera, 1)
  t:por(Rw(10, 1, { '..#.', '.##.', '####', '####', '.##.' }), M.chama)
  t:por(R(16, 9, 4, 5, 1), M.cera)
end)
kit('dam', function(t)
  t:por(P({ 2, 13, 3, 7, 8, 7, 9, 13 }), M.pedra)
  t:por(P({ 15, 13, 16, 7, 21, 7, 22, 13 }), M.pedra)
  t:por(Rw(9, 2, { '..##..', '..##..', '.####.', '.####.', '######', '######', '######', '.####.' }), M.agua)
  t:marca(10, 6, { '.r', 'r.', 'r.' }, M.agua)
end)
kit('antenna', function(t)
  t:por(Ln(12, 13, 12, 4, 2), M.ferro)
  t:por(Ln(8, 7, 16, 7, 2), M.ferro) t:por(Ln(6, 11, 18, 11, 2), M.ferro)
  t:por(C(12, 3, 2.3), M.sinal)
  t:por(Ln(6, 10, 6, 5, 2), M.ferro) t:por(Ln(18, 10, 18, 5, 2), M.ferro)
end)
kit('weather', function(t)
  t:por(Ln(12, 13, 12, 6, 2), M.ferro)
  t:por(P({ 2, 5, 7, 2, 7, 4, 17, 4, 22, 1, 22, 10, 17, 7, 7, 7, 7, 9 }), M.latao)
  t:por(C(12, 2.5, 1.8), M.ferro)
  t:por(P({ 14, 9, 21, 10, 14, 13 }), M.barro)
end)

-- ================================================================ saída
local lista = {}
for _, a in ipairs(itens) do
  local t = L.nova(24)
  a[2](t)
  lista[#lista + 1] = { a[1], L.fechar(t, a[1], 'obj') }
end
-- entregar() grava tudo em out/<pasta>/; usa uma pasta de passagem para não tocar na folha.png do conjunto pronto.
L.entregar('_m5', lista, 'cell', 10)
local out = KENOMA_ART .. 'ui/icon24/out/'
for _, a in ipairs(lista) do
  os.remove(out .. 'icons/' .. a[1] .. '.png')
  assert(os.rename(out .. '_m5/' .. a[1] .. '.png', out .. 'icons/' .. a[1] .. '.png'))
end
os.remove(out .. 'folha_m5.png')
assert(os.rename(out .. '_m5/folha.png', out .. 'folha_m5.png'))
os.remove(out .. '_m5')
