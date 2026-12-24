-- Ícones do M6 (receita de docs/art/icones-24.md): itens, salas, magias, livros e apps.
-- Rodar: tools/art/rodar.sh tools/art/ui/icon24/items_m6.lua
-- Grava em app/assets/art/ui/{icons,spells,grimoires,apps} só o que ainda não existe
-- (M6_SOBRESCREVER=1 regrava os próprios ids desta lista) e as folhas em docs/art/lancamento/m6-icones-*.png.
local L = dofile(KENOMA_ART .. 'ui/icon24/lib.lua')
local PALETA = dofile(KENOMA_ART .. 'ui/types/palette.lua')
local M = L.M
local R, C, E, P, Ln, U, Mn, I, Rw = L.ret, L.circ, L.elipse, L.poli, L.linha, L.uniao, L.menos, L.inter, L.rows

local function mat(nome, a, b, c, d) return { nome = nome, a, b, c, d } end
local TIPO = {}
for _, p in ipairs(PALETA) do
  local l, m, d = p.l:sub(2):lower(), p.m:sub(2):lower(), p.d:sub(2):lower()
  TIPO[p.id] = mat(p.id, L.mix(l, 'ffffff', 0.5), l, m, d)
end
local PRATA = mat('prata', 'ffffff', 'd8e0ea', '9aa6b8', '5c6678')
local TUNG = mat('tungstenio', 'b8c0c8', '7c8690', '4c5560', '2c323c')
local OURO = M.latao
local PLAT = mat('platina', 'f4fbff', 'cfe0e6', '93a8b0', '5a6e78')
local AERO = mat('aerolito', 'cfc4e0', '8e84a8', '554c70', '2e2844')
local ZAX = mat('zax', '6a5a78', '423850', '2a2240', '1e1830')
local OSSO = M.giz
local PAPEL = mat('papel', 'ffffff', 'ece6d8', 'c2b8a4', '8a8072')
local ESSENCIA = mat('essencia', 'fff3b0', 'ffb08a', 'ff7a45', 'b8922e')
local ERVA = M.folha
local OLHO = M.vidroEscuro

local grupos = { icons = {}, spells = {}, grimoires = {}, apps = {} }
local atual = 'icons'
local function item(id, f) local g = grupos[atual] g[#g + 1] = { id, f } end
local function gota(t, x, y, m) t:por(Rw(x, y, { '.#.', '###', '###', '.#.' }), m) t:px1(x + 1, y + 1, m, 1) end
local function olho(t, x, y) t:px1(x, y, OLHO, 4) t:px1(x - 1, y - 1, PAPEL, 1) end

-- ================================================================ materiais de Fenda
local FIO = mat('fio', 'c8b4ff', '9b7bff', '5b4aa6', '32286a')
item('rift_thread', function(t)
  t:por(E(11, 14, 8, 6.5), FIO)
  for i = 0, 2 do t:riscar(6 + i * 3, 17, 12 + i * 3, 11, M.veu, 2) end
  t:por(Ln(15, 9, 18, 6, 2), FIO) t:por(Ln(18, 6, 17, 3, 2), FIO) t:por(Ln(17, 3, 21, 2, 2), FIO)
  t:riscar(7, 10, 10, 9, FIO, 1) t:riscar(6, 18, 12, 19, FIO, 4)
end)
-- recorte de 1 px nas arestas de cima e da esquerda
local function aresta(t, m, mat_)
  for k in pairs(m) do
    if not m[k - 64] or not m[k - 1] then t:px1(k % 64 - 16, k // 64 - 16, mat_, 1) end
  end
end
local VIDRO_FENDA = mat('vidroFenda', '8a80a8', '5e5684', '4a4266', '2e2844')
item('rift_glass', function(t)
  local m = P({ 3, 21, 7, 3, 21, 17 })
  t:por(m, VIDRO_FENDA)
  t:riscar(7, 18, 14, 13, VIDRO_FENDA, 1) t:riscar(10, 19, 16, 15, VIDRO_FENDA, 2)
  t:riscar(6, 20, 18, 17, VIDRO_FENDA, 4)
  aresta(t, m, VIDRO_FENDA)
end)
local ASFALTO = mat('asfalto', '9c98a8', '6a6678', '423e50', '2a2638')
item('rift_seed', function(t)
  t:por(P({ 3, 21, 4, 16, 9, 14, 18, 15, 21, 21 }), ASFALTO)
  t:por(E(11, 13, 5, 4.5), M.couro)
  t:riscar(11, 9, 10, 12, M.couro, 4) t:riscar(10, 12, 12, 15, M.couro, 4)
  t:por(Ln(11, 10, 13, 5, 2), ERVA)
  t:por(P({ 13, 6, 16, 2, 21, 2, 19, 6 }), ERVA) t:riscar(14, 5, 18, 3, ERVA, 1)
  t:riscar(6, 18, 9, 17, ASFALTO, 1) t:riscar(14, 19, 17, 18, ASFALTO, 4)
end)
item('rift_brine', function(t)
  local S = mat('salmoura', 'ffffff', 'ece6d8', 'c2b8a4', '8a8072')
  t:por(U(R(3, 16, 18, 5), R(5, 12, 7, 5), R(7, 7, 4, 6), R(13, 14, 6, 3), R(16, 10, 4, 5)), S)
  for _, q in ipairs({ { 7, 7 }, { 5, 12 }, { 16, 10 }, { 13, 14 } }) do t:riscar(q[1], q[2], q[1] + 2, q[2], M.agua, 2) end
  t:riscar(4, 18, 19, 18, S, 4) t:riscar(9, 16, 9, 20, S, 4) t:riscar(15, 16, 15, 20, S, 4)
end)
item('rift_slag', function(t)
  t:por(U(E(11, 11, 7.5, 7), E(14, 16, 7.5, 4.5), R(4, 14, 4, 7, 2), R(10, 17, 3, 5, 1)), M.ferro)
  t:riscar(6, 9, 11, 12, M.chama, 2) t:riscar(11, 12, 12, 16, M.chama, 3) t:riscar(12, 16, 18, 17, M.chama, 3)
  t:marca(13, 6, { '.cc', 'ccb', '.bb' }, M.ferro) t:riscar(8, 6, 10, 5, M.ferro, 1)
end)
item('rift_static', function(t)
  t:por(E(12, 15, 9.5, 6.5), M.pedra)
  t:por(P({ 13, 1, 7, 13, 11, 13, 9, 21, 18, 9, 13, 9, 17, 2 }), TIPO.electric)
  t:riscar(4, 12, 6, 14, M.pedra, 4) t:riscar(17, 17, 20, 15, M.pedra, 4)
end)
local DRAGAO = mat('escamaFria', 'f797b6', 'de4f84', '8e2852', '5c1a38')
item('rift_scale', function(t)
  t:por(U(C(12, 14, 6.5), P({ 6, 12, 12, 1, 18, 12 })), DRAGAO)
  t:riscar(12, 4, 12, 19, DRAGAO, 1) t:riscar(13, 4, 13, 19, DRAGAO, 4)
  t:riscar(6, 12, 11, 17, DRAGAO, 4) t:riscar(18, 12, 14, 17, DRAGAO, 4)
  t:por(C(12.5, 13, 2), M.chama)
end)
local LUZ = mat('reflexo', 'fffbe6', 'fff0b8', 'cdb468', '8a7a3c')
item('rift_glint', function(t)
  t:por(P({ 14, 1, 14, 9, 22, 11, 15, 14, 9, 22, 9, 14, 2, 13, 9, 9 }), LUZ)
  t:riscar(13, 5, 12, 11, LUZ, 1) t:riscar(5, 13, 10, 12, LUZ, 1) t:riscar(13, 13, 11, 18, LUZ, 4) t:riscar(13, 12, 19, 11, LUZ, 2)
end)
local CALADO = mat('silencio', '8a80a8', '68426e', '4a4266', '2a1e38')
item('rift_silence', function(t)
  local furo = C(15.5, 12, 2.6)
  local m = Mn(E(12, 14, 10, 7.2), furo)
  t:por(m, CALADO)
  t:furo(furo)
  t:riscar(6, 14, 9, 17, CALADO, 2) t:riscar(9, 17, 16, 18, CALADO, 4)
  aresta(t, m, CALADO)
end)
local TERRA = TIPO.earth
item('rift_cobble', function(t)
  t:caixa(3, 10, 14, 11, 4, M.pedra)
  t:riscar(8, 8, 10, 11, TERRA, 1) t:riscar(10, 11, 8, 15, TERRA, 2) t:riscar(8, 15, 11, 20, TERRA, 3)
  t:riscar(5, 14, 6, 14, M.pedra, 4) t:riscar(13, 17, 15, 17, M.pedra, 4) t:riscar(13, 13, 13, 14, M.pedra, 2)
  t:riscar(3, 17, 6, 19, M.pedra, 4) t:riscar(3, 13, 6, 13, M.pedra, 2) t:riscar(14, 19, 16, 19, M.pedra, 4)
end)
item('rift_wax', function(t)
  t:por(U(E(12, 8, 10, 5), R(3, 9, 4, 8, 2), R(10, 9, 4, 13, 2), R(17, 9, 4, 10, 2)), M.cera)
  t:riscar(6, 6, 11, 4, M.cera, 1) t:riscar(7, 10, 16, 10, M.cera, 4)
  t:marca(11, 16, { 'r', 'r' }, M.cera)
end)
local ROSA = TIPO.fae
item('rift_dusk', function(t)
  t:por(U(R(6, 9, 12, 13, 3), R(9, 7, 6, 3)), M.vidro)
  t:por(R(9, 3, 6, 5, 1), M.madeira)
  t:por(P({ 8, 20, 9, 16, 11, 17, 13, 14, 16, 17, 16, 20 }), ROSA)
  t:px1(9, 18, ROSA, 1) t:px1(14, 17, ROSA, 4) t:px1(12, 19, ROSA, 4)
  t:riscar(8, 11, 8, 14, M.vidro, 1)
end)

-- ================================================================ minérios, lingotes, picaretas
local ROCHA = { 5, 20, 3, 12, 8, 9, 9, 3, 15, 6, 17, 11, 21, 13, 19, 21 }
item('ore_silver', function(t)
  t:pedra(ROCHA, M.pedra)
  t:riscar(6, 13, 15, 8, PRATA, 2) t:riscar(8, 18, 18, 13, PRATA, 2)
  t:riscar(6, 14, 15, 9, PRATA, 3) t:riscar(8, 19, 18, 14, PRATA, 3) t:px1(10, 11, PRATA, 1)
end)
item('ore_tungsten', function(t)
  t:pedra(ROCHA, M.pedra)
  for _, q in ipairs({ { 7, 11 }, { 13, 9 }, { 15, 15 }, { 8, 17 }, { 12, 13 } }) do
    t:chapa(R(q[1], q[2], 3, 3), TUNG, 3) t:px1(q[1], q[2], TUNG, 1) t:riscar(q[1] + 1, q[2] + 2, q[1] + 2, q[2] + 2, TUNG, 4)
    t:px1(q[1] + 1, q[2], TUNG, 2)
  end
end)
item('ore_gold', function(t)
  t:pedra(ROCHA, M.pedra)
  for _, q in ipairs({ { 7, 12 }, { 12, 8 }, { 17, 14 }, { 9, 17 }, { 13, 14 } }) do
    t:chapa(R(q[1], q[2], 2, 2), OURO, 2) t:px1(q[1], q[2], OURO, 1) t:px1(q[1] + 1, q[2] + 1, OURO, 3)
  end
end)
item('ore_platinum', function(t)
  t:pedra(ROCHA, M.pedra)
  for _, q in ipairs({ { 6, 17 }, { 8, 19 }, { 10, 17 }, { 12, 19 }, { 14, 17 }, { 16, 19 }, { 11, 15 }, { 17, 16 }, { 8, 15 } }) do
    t:px1(q[1], q[2], PLAT, 1) t:px1(q[1] + 1, q[2], PLAT, 3)
  end
end)
item('ore_aerolite', function(t) -- seixo de crosta escura com uma lasca aberta
  t:por(P({ 2, 16, 4, 9, 9, 7, 13, 10, 17, 6, 22, 12, 20, 18, 14, 21, 7, 20 }), AERO)
  t:por(P({ 13, 11, 17, 8, 20, 12, 17, 16, 12, 15 }), M.veu)
  t:riscar(14, 11, 18, 14, M.veu, 1)
  t:marca(5, 11, { '.ee', 'ee.' }, AERO) t:marca(8, 17, { 'ee.', '.cc' }, AERO) t:riscar(4, 15, 6, 18, AERO, 2)
end)
item('ore_zax', function(t)
  t:pedra({ 2, 21, 5, 13, 16, 3, 20, 6, 22, 21 }, ZAX)
  t:riscar(9, 13, 12, 16, M.chama, 2) t:riscar(15, 8, 17, 10, M.chama, 3) t:riscar(14, 17, 18, 19, M.chama, 3)
end)

local function barra(t, x, y, w, h, m)
  local topo = P({ x + 3, y, x + w - 3, y, x + w - 1, y + 4, x + 1, y + 4 })
  local frente = P({ x + 1, y + 4, x + w - 1, y + 4, x + w, y + 4 + h, x, y + 4 + h })
  t:por(U(topo, frente), m)
  t:chapa(topo, m, 2) t:chapa(frente, m, 3)
  t:riscar(x + 3, y, x + w - 4, y, m, 1)
  t:riscar(x + 1, y + 3 + h, x + w - 2, y + 3 + h, m, 4)
  t:riscar(x + w - 2, y + 5, x + w - 2, y + 2 + h, m, 4)
end
item('ingot_silver', function(t) -- um canto embaçado
  barra(t, 2, 10, 20, 7, PRATA)
  for y = 14, 19 do for x = 14, 20 do if (x + y) % 2 == 0 and x - 14 >= 19 - y then t:px1(x, y, PRATA, 4) end end end
  t:riscar(6, 16, 9, 16, PRATA, 2)
  t:riscar(5, 18, 9, 18, PRATA, 4) t:riscar(10, 17, 12, 17, PRATA, 2)
end)
item('ingot_tungsten', function(t) -- barra curta, deitada (14x9)
  barra(t, 5, 12, 14, 5, TUNG)
  t:riscar(8, 18, 11, 18, TUNG, 2) t:riscar(13, 19, 16, 19, TUNG, 4) t:riscar(10, 14, 13, 14, TUNG, 4)
end)
item('ingot_gold', function(t) -- punção quadrada
  barra(t, 2, 10, 20, 7, OURO)
  t:chapa(R(9, 15, 6, 4), OURO, 4) t:chapa(R(10, 16, 4, 2), OURO, 2) t:riscar(9, 19, 14, 19, OURO, 1)
  t:riscar(4, 17, 7, 17, OURO, 4) t:riscar(16, 17, 19, 17, OURO, 2)
end)
item('ingot_platinum', function(t) -- chanfro duplo
  t:por(P({ 6, 8, 18, 8, 19, 11, 21, 13, 22, 21, 2, 21, 3, 13, 5, 11 }), PLAT)
  t:riscar(6, 11, 18, 11, PLAT, 4) t:riscar(6, 12, 18, 12, PLAT, 1)
  t:riscar(4, 14, 20, 14, PLAT, 4) t:riscar(4, 15, 20, 15, PLAT, 2)
  t:riscar(7, 9, 17, 9, PLAT, 2) t:riscar(5, 19, 19, 19, PLAT, 4)
end)
item('ingot_aerolite', function(t) -- hachura cruzada no topo
  barra(t, 2, 9, 20, 7, AERO)
  for y = 10, 12 do for x = 5, 18 do if (x + y) % 3 == 0 or (x - y) % 3 == 0 then t:px1(x, y, AERO, 4) end end end
  t:riscar(6, 16, 10, 16, M.veu, 2)
  t:riscar(4, 18, 9, 18, AERO, 4) t:riscar(12, 17, 18, 17, AERO, 2) t:riscar(14, 15, 17, 15, AERO, 4)
end)
item('ingot_zax', function(t) -- veio aceso na frente
  barra(t, 2, 10, 20, 8, ZAX)
  t:riscar(4, 18, 8, 16, M.chama, 3) t:riscar(8, 16, 13, 19, M.chama, 2) t:riscar(13, 19, 19, 16, M.chama, 3)
  t:riscar(7, 12, 10, 12, ZAX, 1)
end)

local function cabo(t)
  t:por(Ln(4, 21, 15, 8, 3), M.madeira)
  t:riscar(5, 20, 8, 17, M.madeira, 1)
  t:riscar(7, 19, 11, 14, M.madeira, 3)
end
local PICARETA = {
  silver = function(t) -- fina, duas pontas compridas
    t:por(P({ 2, 5, 9, 3, 16, 5, 20, 10, 22, 19, 18, 13, 14, 9, 9, 6 }), PRATA)
    t:riscar(9, 4, 16, 7, PRATA, 1) t:riscar(17, 11, 20, 16, PRATA, 4) t:px1(10, 6, PRATA, 3) t:px1(11, 7, PRATA, 3) t:px1(12, 7, PRATA, 2)
  end,
  tungsten = function(t) -- ponta de um lado, martelo do outro
    t:por(P({ 2, 8, 12, 4, 16, 8, 12, 10 }), TUNG)
    t:por(P({ 14, 3, 23, 11, 18, 17, 10, 8 }), TUNG)
    t:riscar(15, 5, 20, 10, TUNG, 1)
  end,
  gold = function(t) -- meia-lua
    t:por(Mn(C(12, 11, 9.5), C(8.5, 14.5, 9), R(0, 0, 5, 24), R(0, 18, 24, 6)), OURO)
    t:riscar(9, 3, 15, 4, OURO, 1)
  end,
  platinum = function(t) -- reta, em T
    t:por(P({ 8, 2, 12, 1, 22, 13, 19, 16 }), PLAT)
    t:riscar(11, 3, 20, 13, PLAT, 1) t:riscar(10, 5, 18, 14, PLAT, 4) t:riscar(12, 5, 18, 12, PLAT, 3) t:riscar(13, 5, 19, 11, PLAT, 2)
  end,
  aerolite = function(t) -- uma ponta só e seixo de contrapeso
    t:por(P({ 12, 5, 16, 4, 22, 21, 14, 11 }), AERO)
    t:por(C(10, 6, 4.5), AERO)
    t:marca(8, 4, { '.rr', 'r..' }, AERO) t:px1(11, 7, M.veu, 2) t:px1(12, 8, M.veu, 3)
    t:riscar(16, 8, 20, 17, AERO, 2)
  end,
  zax = function(t) -- ponta em chama
    t:por(P({ 3, 7, 9, 3, 17, 5, 20, 11, 13, 10, 9, 8 }), ZAX)
    t:riscar(9, 5, 16, 7, ZAX, 1)
    -- 3 px de chama colados na ponta, sem contorno entre os dois
    t:px1(18, 9, M.chama, 1) t:px1(19, 10, M.chama, 2) t:px1(19, 11, M.chama, 3)
  end,
}
for _, n in ipairs({ 'silver', 'tungsten', 'gold', 'platinum', 'aerolite', 'zax' }) do
  item('tool_pick_' .. n, function(t) cabo(t) PICARETA[n](t) end)
end

-- ================================================================ varas, iscas, linha, boia
item('rod_reed', function(t)
  t:por(Ln(3, 20, 8, 14, 3), M.madeira) t:por(Ln(8, 14, 11, 8, 2.6), M.madeira) t:por(Ln(11, 8, 19, 3, 2.4), M.madeira)
  t:por(C(9, 12, 2), M.madeira) t:px1(9, 12, M.madeira, 4)
  t:riscar(19, 4, 20, 15, PAPEL, 3)
  t:por(Ln(20, 15, 20, 19, 2), M.ferrugem) t:por(Ln(20, 19, 16, 18, 2), M.ferrugem) t:por(Ln(16, 18, 16, 16, 2), M.ferrugem)
end)
item('rod_cold', function(t)
  t:por(Ln(3, 20, 19, 3, 2.4), M.ferro)
  for _, q in ipairs({ { 12, 10 }, { 17, 5 } }) do t:por(Mn(C(q[1] + 1.5, q[2] + 2, 2.8), C(q[1] + 1.5, q[2] + 2, 1.2)), M.ferro) end
  t:por(C(9, 17, 3.8), M.ferro) t:chapa(C(9, 17, 1.8), M.ferro, 4) t:px1(9, 17, M.ferro, 1)
  t:riscar(20, 4, 21, 18, PAPEL, 3) t:por(R(19, 18, 3, 3), M.ferrugem)
  t:riscar(5, 17, 8, 14, M.gelo, 1) t:riscar(9, 13, 12, 10, M.ferro, 1) t:riscar(11, 13, 14, 10, M.ferro, 4) t:px1(8, 15, M.ferro, 3) t:px1(14, 8, M.ferro, 2) t:px1(7, 17, M.ferro, 2)
end)
item('rod_deep', function(t)
  t:por(Ln(3, 20, 19, 3, 2.6), PRATA)
  t:riscar(4, 18, 10, 12, PRATA, 1)
  t:por(C(10, 17, 4.5), OURO) t:chapa(C(10, 17, 2), OURO, 4) t:riscar(8, 15, 9, 14, OURO, 1)
  t:riscar(20, 4, 19, 13, PAPEL, 3)
  t:por(P({ 19, 11, 23, 18, 19, 22, 15, 18 }), PRATA) t:px1(18, 17, PRATA, 1)
end)
item('bait_dough', function(t)
  for _, q in ipairs({ { 12, 7 }, { 7, 16 }, { 17, 16 } }) do
    t:esfera(q[1], q[2], 4.8, ERVA)
    t:marca(q[1] - 2, q[2], { '.e..c', 'e..c.' }, ERVA)
  end
end)
item('bait_glow', function(t)
  t:por(Ln(12, 2, 12, 9, 2.2), M.ferro)
  t:por(Mn(C(12, 2.5, 2.5), C(12, 2.5, 1)), M.ferro)
  t:por(U(C(12, 14, 6.5), P({ 7, 11, 12, 4, 17, 11 })), M.ecto)
  t:riscar(9, 12, 9, 15, M.ecto, 1) t:marca(12, 14, { '.c.', 'ccb', '.b.' }, M.veu)
  t:por(Ln(14, 20, 19, 20, 2), M.ferro) t:por(Ln(19, 20, 20, 16, 2), M.ferro)
end)
item('bait_fly', function(t)
  t:por(Ln(15, 4, 15, 17, 2.2), M.ferro) t:por(Ln(15, 17, 11, 20, 2.2), M.ferro) t:por(Ln(11, 20, 7, 16, 2.2), M.ferro)
  t:por(Mn(C(15, 3.5, 2.5), C(15, 3.5, 1)), M.ferro)
  t:por(P({ 14, 9, 3, 2, 2, 8, 8, 13 }), M.neutro)
  t:riscar(4, 4, 13, 10, M.neutro, 4) t:riscar(5, 8, 7, 7, M.neutro, 4) t:riscar(8, 11, 10, 9, M.neutro, 4)
  t:por(R(13, 9, 5, 4, 1), M.pano) t:riscar(14, 11, 16, 11, M.pano, 4)
end)
item('bait_call', function(t)
  t:por(U(Ln(5, 18, 18, 5, 3.5), C(3.5, 17, 2.6), C(6, 20, 2.6), C(17.5, 3.5, 2.6), C(20.5, 6.5, 2.6)), OSSO)
  t:por(E(12, 12, 4.5, 4), M.pano) t:riscar(9, 10, 14, 15, M.pano, 4) t:riscar(11, 9, 15, 13, M.pano, 1)
  t:por(Rw(15, 14, { '.##', '###', '##.' }), ESSENCIA)
end)
item('line_ether', function(t)
  t:por(R(5, 7, 11, 10), M.veu)
  for x = 7, 13, 3 do t:riscar(x, 8, x + 1, 15, M.veu, 4) end
  t:riscar(7, 8, 8, 15, M.veu, 1)
  t:por(E(5, 12, 2.8, 7), M.madeira) t:por(E(16, 12, 2.8, 7), M.madeira) t:px1(16, 12, M.madeira, 4)
  t:por(Ln(14, 17, 20, 17, 2), M.veu) t:por(Ln(20, 17, 17, 20, 2), M.veu) t:por(Ln(17, 20, 22, 21, 2), M.veu)
end)
item('float_bell', function(t)
  local base = U(E(11, 11, 6.5, 6), P({ 5, 12, 17, 12, 11, 21 }))
  t:por(base, M.cera)
  t:chapa(I(base, R(0, 0, 24, 11)), M.chama, 3)
  t:chapa(I(E(9, 8, 3, 3), R(0, 0, 24, 11)), M.chama, 2) t:px1(8, 7, M.chama, 1) t:riscar(14, 7, 15, 10, M.chama, 4)
  t:por(P({ 10, 6, 14, 0, 18, 1, 13, 6 }), M.neutro)
  t:riscar(16, 11, 19, 13, M.pano, 2)
  t:por(U(C(19, 16, 3), R(16, 16, 7, 3)), OURO) t:px1(19, 19, OURO, 4)
end)

-- ================================================================ peixes (de perfil, cabeça à esquerda)
local ESCAMA = mat('escama', 'e4f0f8', 'a8c4d4', '6e8ea4', '466074')
local function cauda(t, m, x, y, w, h) t:por(P({ x, y, x + w, y - h, x + w - 2, y, x + w, y + h }), m) end
item('fish_tetra', function(t)
  t:por(P({ 2, 13, 6, 9, 13, 9, 17, 12, 17, 14, 12, 17, 6, 17 }), ESCAMA)
  cauda(t, ESCAMA, 16, 13, 6, 4.5)
  t:por(P({ 8, 9, 11, 5, 13, 9 }), ESCAMA)
  t:riscar(6, 13, 16, 13, PRATA, 1) t:riscar(6, 14, 16, 14, PRATA, 2)
  olho(t, 5, 12)
end)
local VERDE = mat('tilapia', 'd8e0b0', 'a8b47c', '748450', '4a5834')
item('fish_tilapia', function(t)
  cauda(t, VERDE, 16, 14, 6, 5)
  t:por(P({ 2, 14, 5, 9, 9, 7, 14, 8, 18, 13, 18, 15, 13, 20, 7, 20 }), VERDE)
  t:por(P({ 7, 8, 8, 2, 10, 6, 12, 2, 13, 6, 16, 3, 16, 10 }), VERDE)
  t:riscar(9, 10, 9, 18, VERDE, 4) t:riscar(12, 10, 12, 18, VERDE, 4) t:riscar(15, 12, 15, 16, VERDE, 4)
  olho(t, 5, 12)
end)
local CASCA = mat('cascudo', '9c8c80', '6e6058', '4a403c', '2e2826')
item('fish_pleco', function(t)
  cauda(t, CASCA, 16, 16, 7, 4.5)
  t:por(P({ 2, 19, 2, 14, 7, 10, 13, 11, 18, 15, 18, 19 }), CASCA)
  t:por(P({ 8, 10, 11, 3, 16, 8, 15, 13 }), CASCA)
  for x = 7, 15, 4 do t:chapa(R(x, 13, 3, 3), M.pedra, 3) t:px1(x, 13, M.pedra, 1) t:riscar(x, 16, x + 2, 16, M.pedra, 4) end
  t:riscar(10, 6, 13, 10, CASCA, 2) t:riscar(2, 18, 5, 18, CASCA, 1)
  olho(t, 5, 13)
  t:px1(8, 14, M.pedra, 2) t:px1(12, 14, M.pedra, 2)
end)
local TRAIRA = mat('traira', 'c8b488', '948058', '685838', '443824')
item('fish_wolf', function(t)
  cauda(t, TRAIRA, 17, 12, 6, 4)
  t:por(P({ 4, 12, 6, 8, 14, 9, 19, 11, 19, 13, 13, 16, 7, 16 }), TRAIRA)
  t:por(P({ 1, 15, 8, 14, 9, 17, 3, 18 }), TRAIRA)
  t:por(P({ 12, 9, 16, 5, 17, 10 }), TRAIRA)
  t:marca(2, 13, { 'r.r.r' }, PAPEL)
  for x = 9, 16, 3 do t:riscar(x, 11, x + 1, 13, TRAIRA, 4) end
  olho(t, 7, 10)
end)
item('fish_carp', function(t)
  cauda(t, OURO, 16, 12, 7, 7)
  t:por(E(10, 12, 8, 6.5), OURO)
  t:por(P({ 7, 7, 11, 2, 15, 8 }), OURO)
  for _, q in ipairs({ { 9, 10 }, { 12, 12 }, { 9, 14 }, { 13, 8 } }) do t:marca(q[1], q[2], { '.e', 'e.', '.e' }, OURO) end
  t:por(Ln(3, 14, 2, 19, 1.8), OURO) t:por(Ln(6, 16, 7, 21, 1.8), OURO)
  olho(t, 5, 11)
end)
local CINZA1, CINZA2 = mat('chiadoA', 'e4ebf2', 'c4c8d0', '9c98a8', '6a6678'), mat('chiadoB', '8a8694', '6a6678', '423e50', '2a2638')
item('fish_static', function(t)
  local f = U(P({ 2, 13, 6, 7, 16, 7, 17, 11, 17, 15, 16, 18, 6, 18 }), P({ 16, 11, 22, 7, 22, 18, 16, 15 }))
  t:por(f, CINZA1)
  for y = 0, 23, 2 do for x = 0, 23, 2 do if (x // 2 + y // 2) % 2 == 0 then t:chapa(I(f, R(x, y, 2, 2)), CINZA2, 3) end end end
  olho(t, 5, 11)
end)
item('fish_shade_sardine', function(t)
  local corpo = U(P({ 1, 13, 6, 10, 12, 10, 17, 13, 12, 15, 6, 16 }), P({ 8, 10, 12, 6, 13, 10 }))
  local rabo = P({ 15, 13, 23, 6, 20, 13, 23, 20 })
  t:por(corpo, M.vidroEscuro) t:por(rabo, M.vidroEscuro)
  t:riscar(8, 14, 13, 14, M.vidroEscuro, 2)
  local todo = U(corpo, rabo)
  for k in pairs(todo) do -- dorso inteiro
    if not todo[k - 64] then t:px1(k % 64 - 16, k // 64 - 16, M.vidroEscuro, 1) end
  end
  t:chapa(R(4, 12, 2, 2), M.veu, 1)
end)
local FUNDO = mat('lanternaPeixe', '8ab0b8', '56808c', '365660', '203842')
item('fish_lamp', function(t)
  cauda(t, FUNDO, 16, 15, 6, 4.5)
  t:por(C(11, 14.5, 6.8), FUNDO)
  t:por(Ln(9, 8, 7, 3, 1.8), FUNDO) t:por(Ln(7, 3, 3, 5, 1.8), FUNDO)
  t:por(C(3.5, 6.5, 2), M.cera)
  t:por(P({ 4, 15, 10, 17, 5, 19 }), OLHO) t:marca(5, 16, { 'r.r' }, PAPEL)
  t:marca(12, 16, { 'c.c', '.c.' }, FUNDO)
  olho(t, 8, 12)
end)
item('fish_wire_catfish', function(t)
  cauda(t, M.ferro, 16, 13, 7, 4)
  t:por(P({ 3, 14, 4, 10, 9, 9, 18, 12, 18, 14, 9, 17, 5, 17 }), M.ferro)
  t:por(P({ 9, 9, 12, 5, 13, 10 }), M.ferrugem)
  for _, q in ipairs({ { 5, 11, 2, 5 }, { 3, 13, 1, 10 }, { 4, 16, 2, 21 }, { 7, 17, 9, 21 } }) do t:por(Ln(q[1], q[2], q[3], q[4], 1.6), OURO) end
  t:px1(2, 5, M.ferrugem, 2) t:px1(1, 10, M.ferrugem, 2)
  t:riscar(11, 14, 15, 13, M.ferrugem, 3)
  olho(t, 6, 12)
end)
local NEON = TIPO.electric
item('fish_neon_eel', function(t)
  for _, q in ipairs({ { 4, 7, 11, 5 }, { 11, 5, 15, 9 }, { 15, 9, 9, 14 }, { 9, 14, 11, 19 }, { 11, 19, 19, 18 } }) do t:por(Ln(q[1], q[2], q[3], q[4], 4.2), NEON, true) end
  t:por(C(5, 8, 3), NEON)
  t:por(Ln(19, 18, 22, 14, 2.4), NEON)
  t:riscar(8, 5, 12, 5, NEON, 1) t:riscar(12, 12, 10, 14, NEON, 4) t:riscar(13, 19, 17, 18, NEON, 1)
  olho(t, 4, 7)
end)
item('fish_ecto_puffer', function(t)
  cauda(t, M.ecto, 17, 12, 6, 4)
  t:esfera(11, 12, 8, M.ecto)
  for _, q in ipairs({ { 11, 2 }, { 4, 5 }, { 2, 12 }, { 4, 19 }, { 11, 21 }, { 18, 19 }, { 18, 5 } }) do t:por(R(q[1], q[2], 2, 2), M.ecto) end
  t:chapa(C(12.5, 14, 2.6), M.ecto, 4) t:px1(12, 13, M.ecto, 1)
  olho(t, 7, 10)
end)
item('fish_key', function(t)
  t:por(P({ 2, 11, 6, 7, 11, 8, 13, 11, 13, 13, 10, 16, 5, 16 }), PRATA)
  t:por(R(12, 11, 11, 3), OURO)
  t:por(R(16, 13, 3, 6), OURO) t:por(R(20, 13, 3, 4), OURO)
  t:por(P({ 6, 8, 9, 3, 11, 9 }), OURO)
  t:riscar(13, 11, 21, 11, OURO, 1) t:riscar(7, 13, 11, 13, PRATA, 4)
  olho(t, 5, 11)
end)
item('fish_asphalt_ray', function(t)
  t:por(P({ 2, 11, 11, 2, 18, 11, 11, 20 }), ASFALTO)
  t:por(Ln(16, 11, 22, 18, 2.2), ASFALTO)
  t:riscar(8, 6, 12, 17, OSSO, 3) t:riscar(9, 6, 13, 17, OSSO, 2)
  t:riscar(5, 10, 9, 6, ASFALTO, 1) t:riscar(12, 18, 16, 13, ASFALTO, 4)
  olho(t, 5, 9) olho(t, 5, 14)
end)
item('fish_coelacanth', function(t)
  cauda(t, AERO, 17, 12, 6, 5)
  t:por(P({ 2, 12, 5, 7, 12, 6, 18, 10, 18, 14, 12, 17, 6, 17 }), AERO)
  for _, q in ipairs({ { 8, 5 }, { 15, 6 }, { 9, 19 }, { 15, 17 } }) do t:por(E(q[1], q[2], 2.6, 2.4), AERO) end
  for _, q in ipairs({ { 9, 9 }, { 13, 9 }, { 11, 12 }, { 15, 12 }, { 9, 14 } }) do t:marca(q[1], q[2], { 'r.', '.e', 'e.' }, AERO) end
  t:riscar(3, 14, 6, 15, AERO, 4)
  t:px1(5, 10, M.veu, 2) t:px1(4, 9, PAPEL, 1)
end)

-- ================================================================ altares (pano dobrado embaixo)
local function altar(id, f)
  item('altar_' .. id, function(t)
    f(t)
    t:por(P({ 4, 18, 20, 18, 21, 22, 3, 22 }), M.pano)
    t:riscar(5, 20, 18, 20, M.pano, 4) t:riscar(8, 19, 8, 21, M.pano, 1) t:riscar(15, 19, 15, 21, M.pano, 2)
    t:riscar(10, 19, 13, 19, M.pano, 3) t:riscar(16, 19, 18, 19, M.pano, 1) t:px1(12, 21, M.pano, 3) t:px1(6, 19, M.pano, 2)
  end)
end
altar('sacred', function(t)
  for _, q in ipairs({ { 5, 10 }, { 10, 6 }, { 15, 12 } }) do t:por(R(q[1], q[2], 4, 17 - q[2], 1), M.cera) t:riscar(q[1] + 1, q[2] + 1, q[1] + 1, q[2] + 3, M.cera, 1) end
  t:por(Rw(10, 0, { '..#', '.##', '.##', '###', '##.' }), M.chama)
  t:por(E(12, 16.5, 9, 2.2), PAPEL)
end)
altar('dark', function(t)
  t:por(E(12, 14, 8.5, 4), PAPEL) t:chapa(E(12, 14, 4, 1.6), PAPEL, 4)
  for _, q in ipairs({ { 4, 4, 19, 16 }, { 19, 4, 4, 16 } }) do
    t:por(U(Ln(q[1], q[2], q[3], q[4], 2.8), C(q[1], q[2], 2), C(q[3], q[4], 2)), OSSO)
  end
  t:riscar(7, 7, 10, 9, OSSO, 4)
  t:riscar(5, 4, 7, 6, OSSO, 1) t:riscar(16, 13, 19, 16, OSSO, 3) t:px1(9, 15, OSSO, 2)
end)
altar('well', function(t)
  t:por(P({ 3, 9, 21, 9, 19, 15, 15, 18, 9, 18, 5, 15 }), M.barro)
  t:por(E(12, 9, 9, 3.6), M.barro)
  t:por(E(12, 9, 7, 2.4), M.agua)
  t:chapa(Mn(E(12, 9, 4.5, 1.7), E(12, 9, 2.6, 0.9)), M.agua, 1) t:px1(12, 9, M.agua, 4)
  t:riscar(7, 14, 16, 14, M.barro, 4) t:riscar(8, 13, 11, 13, M.barro, 1)
  t:furo(U(R(3, 14, 3, 4), R(19, 14, 3, 4)))
end)
altar('garden', function(t)
  for _, q in ipairs({ { 6, 7 }, { 12, 3 }, { 18, 7 } }) do
    t:por(Ln(q[1], 15, q[1], q[2], 2), ERVA)
    t:por(Rw(q[1] - 3, q[2] - 1, { '##...##', '###.###', '.#####.', '...#...' }), ERVA)
  end
  t:por(P({ 4, 18, 6, 14, 10, 12, 16, 13, 20, 18 }), M.couro)
  t:marca(8, 15, { 'e..c..e', '..e..c.' }, M.couro)
end)
altar('furnace', function(t) -- forno estreito e alto, com chaminé de lado
  t:por(R(14, 2, 4, 8), M.barro)
  t:por(U(C(11, 11, 5.5), R(6, 11, 11, 7)), M.barro)
  for y = 9, 15, 3 do t:riscar(7, y, 15, y, M.barro, 4) end
  t:por(U(C(11, 14, 3), R(8, 14, 7, 4)), M.vidroEscuro)
  t:por(Rw(9, 13, { '..#..', '.###.', '#####', '#####' }), M.chama)
end)
altar('antenna', function(t)
  t:por(Ln(12, 17, 12, 3, 2), M.ferro)
  t:por(Ln(5, 6, 19, 6, 1.8), M.ferro) t:por(Ln(7, 10, 17, 10, 1.8), M.ferro) t:por(Ln(9, 14, 15, 14, 1.8), M.ferro)
  t:por(R(10, 1, 4, 3), M.sinal)
  t:por(P({ 8, 18, 10, 15, 14, 15, 16, 18 }), M.ferro)
end)

-- ================================================================ selo, essência, núcleo, relíquias
item('seal_transcription', function(t)
  t:por(Mn(C(12, 12, 9), P({ 14, 0, 24, 0, 24, 10 })), PAPEL)
  t:chapa(C(12, 12, 6.5), PAPEL, 3) t:chapa(Mn(C(12, 12, 6.5), C(11, 11, 6.5)), PAPEL, 2)
  t:por(U(C(17, 6, 2.6), P({ 13, 3, 18, 3, 21, 8, 18, 9 })), PAPEL) t:chapa(C(17, 6, 1), PAPEL, 4)
  t:por(P({ 7, 17, 11, 9, 19, 4, 17, 11 }), M.neutro)
  t:riscar(5, 20, 17, 7, M.neutro, 4)
  t:por(Ln(3, 21, 7, 17, 1.8), M.couro)
  t:riscar(9, 14, 12, 9, M.neutro, 1) t:riscar(13, 10, 16, 7, M.neutro, 3) t:px1(14, 10, M.neutro, 2)
end)
local LATAO_E = M.latao
item('essence_divine', function(t)
  local anel = Mn(E(12, 13, 10.5, 6), E(12, 13, 8, 3.8), R(12, 13, 12, 12))
  t:por(P({ 12, 1, 18, 9, 18, 13, 12, 22, 6, 13, 6, 9 }), LATAO_E)
  t:chapa(P({ 12, 2, 12, 11, 7, 11, 7, 9 }), LATAO_E, 2)
  t:chapa(P({ 12, 11, 17, 11, 12, 21 }), LATAO_E, 4)
  t:chapa(P({ 12, 2, 17, 9, 17, 11, 12, 11 }), LATAO_E, 3)
  t:riscar(11, 3, 7, 9, LATAO_E, 1)
  t:chapa(C(12, 11, 2.2), LUZ, 1)
  t:por(anel, ESSENCIA)
end)
item('core_major', function(t)
  t:esfera(12, 11, 7.6, M.vidroEscuro)
  t:riscar(9, 7, 12, 11, M.veu, 2) t:riscar(15, 7, 12, 11, M.veu, 3) t:riscar(12, 11, 12, 15, M.veu, 3)
  t:por(Ln(3, 10, 5, 17, 2.4), M.ferro) t:por(Ln(21, 10, 19, 17, 2.4), M.ferro) t:por(Ln(5, 17, 12, 20, 2.4), M.ferro) t:por(Ln(19, 17, 12, 20, 2.4), M.ferro)
  t:por(Ln(12, 16, 12, 20, 2.4), M.ferro)
  t:por(R(8, 20, 8, 2), M.ferro)
end)
item('relic_aethyr_seal', function(t)
  t:por(C(12, 12, 9.5), AERO)
  for i, m in ipairs({ M.chama, M.agua, ERVA, OURO }) do
    local q = ({ { 8, 3, 1, 0 }, { 20, 8, 0, 1 }, { 15, 20, -1, 0 }, { 3, 15, 0, -1 } })[i]
    t:riscar(q[1], q[2], q[1] + q[3] * 2, q[2] + q[4] * 2, m, 2)
  end
  for _, r in ipairs({ 6, 4, 2 }) do
    t:chapa(Mn(C(12, 12, r + 0.5), C(12, 12, r - 0.6), r == 4 and R(0, 12, 24, 12) or R(12, 0, 12, 12)), AERO, 1)
  end
  t:px1(12, 12, M.veu, 2)
end)
local AMETISTA = TIPO.spectral
item('relic_shroud', function(t)
  t:por(Mn(C(12, 4, 3), C(12, 4, 1.4), R(0, 4, 12, 4)), M.ferro)
  t:por(P({ 10, 6, 14, 6, 20, 11, 21, 20, 17, 18, 15, 21, 12, 18, 9, 21, 7, 18, 3, 20, 4, 11 }), M.veu)
  t:riscar(11, 8, 8, 17, M.veu, 4) t:riscar(14, 8, 16, 17, M.veu, 4)
  t:riscar(12, 9, 12, 16, M.veu, 1)
  for _, x in ipairs({ 6, 12, 18 }) do t:por(Rw(x - 1, 15, { '.#.', '###', '.#.' }), AMETISTA) end
end)
item('relic_astrolabe', function(t)
  t:por(Mn(C(12, 3.5, 3), C(12, 3.5, 1.2)), OURO)
  t:por(Mn(E(12, 14, 9.5, 8), E(12, 14, 6, 4.8)), AERO)
  t:furo(E(12, 14, 5.2, 4))
  t:riscar(5, 10, 8, 8, AERO, 1) t:marca(15, 19, { 'e.e' }, AERO)
  t:por(Ln(5, 19, 19, 9, 2.4), ZAX) t:riscar(16, 11, 19, 9, M.chama, 2)
  t:px1(12, 14, OURO, 2)
  t:riscar(4, 16, 7, 19, AERO, 4) t:riscar(17, 9, 19, 11, AERO, 2) t:riscar(8, 20, 11, 20, AERO, 3)
end)

-- ================================================================ salas
item('room_tuning', function(t)
  t:por(C(11, 14, 8), M.ferro)
  t:chapa(C(11, 14, 5.5), M.ferro, 4)
  t:riscar(11, 14, 14, 10, PAPEL, 1) t:riscar(11, 14, 14, 11, PAPEL, 3) t:px1(11, 14, M.veu, 2)
  t:por(Ln(12, 4, 15, 2, 2), M.veu) t:por(Ln(15, 2, 17, 5, 2), M.veu) t:por(Ln(17, 5, 21, 3, 2), M.veu)
end)
item('room_sigils', function(t)
  for _, q in ipairs({ { 3, 14, 13, 14 }, { 13, 14, 5, 20 }, { 5, 20, 19, 20 } }) do t:por(Ln(q[1], q[2], q[3], q[4], 2.4), M.veu, true) end
  t:por(P({ 9, 12, 17, 2, 21, 5, 13, 15 }), PAPEL)
  t:chapa(P({ 17, 2, 21, 5, 19, 7, 15, 4 }), PAPEL, 2) t:riscar(12, 12, 17, 6, PAPEL, 4)
end)
item('room_choice', function(t)
  t:por(R(2, 4, 8, 18), M.madeira)
  t:riscar(4, 7, 7, 7, M.madeira, 4) t:riscar(4, 14, 7, 14, M.madeira, 4) t:px1(7, 12, OURO, 1)
  t:por(R(14, 4, 8, 18), M.vidroEscuro)
  t:chapa(R(15, 5, 2, 16), OURO, 2)
  t:por(P({ 16, 5, 21, 3, 21, 22, 16, 20 }), M.madeira)
  t:riscar(17, 9, 19, 8, M.madeira, 4) t:px1(17, 13, OURO, 1)
end)
item('room_rest', function(t)
  t:por(E(12, 19, 10, 3), M.pedra)
  t:por(R(9, 9, 6, 10, 1), M.cera)
  t:riscar(10, 10, 10, 15, M.cera, 1) t:riscar(13, 12, 13, 17, M.cera, 4)
  t:por(Rw(10, 2, { '..#.', '.##.', '####', '####', '.##.' }), M.chama)
  t:riscar(5, 19, 8, 19, M.pedra, 1)
end)
item('room_treasure', function(t)
  t:por(P({ 7, 3, 11, 7, 13, 7, 17, 3, 15, 10, 9, 10 }), M.pano)
  t:por(U(E(12, 15, 9.5, 6.5), R(8, 8, 8, 5)), M.pano)
  t:riscar(3, 15, 20, 15, M.veu, 2) t:riscar(12, 10, 12, 21, M.veu, 3)
  t:por(R(9, 8, 6, 3), M.veu)
  t:riscar(6, 18, 9, 20, M.pano, 4) t:riscar(16, 11, 18, 13, M.pano, 4) t:riscar(5, 12, 8, 10, M.pano, 1)
end)
local VULTO = mat('vulto', '68426e', '4a3054', '2a1e38', '1e1830')
item('room_guardian', function(t)
  t:por(U(P({ 5, 22, 5, 9, 8, 4, 12, 1, 16, 4, 19, 9, 19, 22 }), R(2, 19, 20, 3)), M.pedra) -- arco em ponta
  t:por(U(R(8, 10, 8, 12), C(12, 10, 4)), VULTO)
  t:chapa(E(12, 13, 3, 3), VULTO, 4)
  t:px1(10, 12, ESSENCIA, 3) t:px1(13, 12, ESSENCIA, 3)
  t:riscar(5, 14, 6, 14, M.pedra, 4) t:riscar(17, 14, 18, 14, M.pedra, 4) t:riscar(4, 20, 6, 20, M.pedra, 4) t:riscar(17, 7, 18, 8, M.pedra, 4)
end)

-- ================================================================ magias
atual = 'spells'
local function soclo(t) t:por(R(5, 20, 14, 2), M.latao) end
item('sustained_note', function(t)
  t:por(U(R(7, 2, 3, 12), R(14, 2, 3, 12), R(7, 11, 10, 3, 1)), M.ferro)
  t:por(R(11, 13, 2, 8), M.ferro) t:por(R(9, 20, 6, 2), M.ferro)
  t:riscar(11, 5, 12, 5, M.veu, 2) t:riscar(11, 8, 12, 8, M.veu, 3)
  t:riscar(8, 4, 8, 9, M.ferro, 1)
end)
item('dead_point', function(t) -- disco raso de latão com furo central
  t:por(U(E(12, 12, 9, 7), R(3, 12, 18, 3), E(12, 15, 9, 6.5)), M.latao)
  local face = E(12, 12, 9, 7)
  t:chapa(face, M.latao, 2)
  t:chapa(Mn(face, E(11, 11, 9, 7)), M.latao, 3)
  t:chapa(Mn(E(12, 12, 6.5, 5), E(12, 12, 5.5, 4)), M.latao, 3)
  t:riscar(7, 8, 11, 6, M.latao, 1)
  t:por(R(10, 10, 4, 4, 1), M.vidroEscuro)
  t:chapa(R(10, 10, 4, 4, 1), M.vidroEscuro, 4)
end)
item('spark_whistle', function(t)
  t:por(Mn(C(17, 6, 4), C(17, 6, 2)), M.latao)
  t:por(U(R(7, 10, 10, 6), C(16, 14, 5.5)), M.latao)
  t:chapa(R(9, 10, 4, 2), M.vidroEscuro, 4)
  t:riscar(8, 13, 12, 13, M.latao, 1) t:px1(16, 15, M.latao, 4) t:px1(17, 15, M.latao, 4)
  t:por(P({ 7, 10, 7, 16, 3, 16, 1, 13, 4, 14, 2, 10, 5, 11 }), M.chama)
end)
item('raking_light', function(t)
  t:por(R(5, 3, 14, 18), PAPEL)
  t:furo(R(9, 7, 6, 6))
  t:chapa(Mn(R(8, 6, 8, 8), R(9, 7, 6, 6)), PAPEL, 4)
  t:riscar(10, 11, 13, 8, M.veu, 2)
  t:riscar(7, 16, 16, 16, PAPEL, 4) t:riscar(7, 18, 13, 18, PAPEL, 4) t:riscar(6, 4, 9, 4, PAPEL, 1)
end)
item('rewind_tape', function(t)
  t:por(C(14, 12, 8.5), M.ferro)
  for _, q in ipairs({ { 14, 7 }, { 18.5, 14.5 }, { 9.5, 14.5 } }) do t:furo(C(q[1], q[2], 1.9)) end
  t:px1(13, 11, M.ferro, 1) t:px1(14, 12, M.ferro, 4)
  t:por(Ln(14, 19.5, 6, 19, 2.6), M.pano) t:por(Ln(6, 19, 3, 16, 2.6), M.pano)
  t:por(R(1, 13, 3, 3), M.veu)
end)
item('slit_lantern', function(t)
  t:por(Mn(C(12, 5, 4.5), C(12, 5, 2.8), R(0, 6, 24, 9)), M.ferro)
  t:por(P({ 10, 4, 14, 4, 18, 10, 6, 10 }), M.ferro)
  t:por(R(7, 9, 10, 12, 1), M.ferro)
  t:por(P({ 13, 11, 19, 12, 19, 18, 13, 19 }), M.ferro)
  t:riscar(12, 12, 12, 17, M.veu, 2) t:px1(12, 12, M.veu, 1)
  t:riscar(8, 11, 8, 18, M.ferro, 1) t:riscar(8, 20, 15, 20, M.ferro, 4) t:marca(15, 14, { 'e', 'e' }, M.ferro)
end)
item('wide_hour', function(t)
  t:por(U(P({ 6, 4, 18, 4, 13, 12, 11, 12 }), P({ 11, 12, 13, 12, 18, 20, 6, 20 })), M.vidro)
  t:chapa(R(11, 10, 2, 4), M.veu, 2)
  t:chapa(P({ 9, 19, 12, 16, 15, 19 }), M.veu, 3)
  t:riscar(8, 6, 9, 8, M.vidro, 1)
  t:por(R(4, 2, 16, 3, 1), M.madeira) t:por(R(4, 19, 16, 3, 1), M.madeira)
end)
item('rend', function(t)
  t:por(Ln(7, 3, 15, 15, 2.8), M.ferro) t:por(Ln(17, 3, 9, 15, 2.8), M.ferro)
  t:por(Mn(C(7, 15, 3.5), C(7, 15, 1.6)), M.ferro) t:por(Mn(C(17, 15, 3.5), C(17, 15, 1.6)), M.ferro)
  t:px1(12, 10, M.ferro, 1)
  t:riscar(2, 9, 6, 10, M.veu, 2) t:riscar(18, 10, 22, 9, M.veu, 2)
  soclo(t)
end)
item('false_choir', function(t)
  for i, h in ipairs({ 16, 14, 12, 10 }) do
    local x = 1 + i * 4
    t:por(R(x, 3, 4, h), OSSO)
    t:riscar(x + 1, 5, x + 1, h, OSSO, 1) t:px1(x + 1, 3, OLHO, 4) t:px1(x + 2, 3, OLHO, 4)
  end
  t:px1(10, 3, M.veu, 2)
  t:por(R(4, 7, 18, 3), M.couro)
  soclo(t)
end)
item('still_water', function(t)
  t:por(E(12, 17, 8, 2.8), M.pedra)
  t:por(E(12, 11.5, 6, 2.6), M.pedra)
  t:por(E(12, 6.5, 4, 2.5), M.pedra)
  t:riscar(9, 14, 14, 14, M.veu, 2)
  t:riscar(7, 16, 9, 16, M.pedra, 1) t:px1(15, 18, M.pedra, 4) t:px1(10, 6, M.pedra, 1) t:px1(14, 11, M.pedra, 4)
  soclo(t)
end)

-- ================================================================ livros
atual = 'grimoires'
item('rumors', function(t)
  t:por(P({ 3, 5, 17, 3, 19, 18, 5, 20 }), M.pano)
  t:por(P({ 6, 4, 20, 6, 18, 21, 4, 18 }), PAPEL)
  t:riscar(7, 8, 16, 9, PAPEL, 4) t:riscar(7, 16, 12, 17, PAPEL, 4)
  t:riscar(4, 12, 19, 13, M.couro, 3) t:riscar(13, 3, 11, 21, M.couro, 2)
  t:por(Rw(10, 10, { '##.##', '.###.', '##.##' }), M.couro)
end)
item('clockmaker', function(t)
  t:por(R(3, 5, 12, 16, 1), M.couro)
  t:riscar(5, 6, 5, 19, M.couro, 4) t:riscar(7, 9, 11, 9, M.couro, 2) t:riscar(7, 16, 12, 16, M.couro, 4)
  t:por(R(14, 11, 4, 3), M.latao)
  t:por(Mn(C(19, 12.5, 4), C(19, 12.5, 1.6)), M.latao)
  t:riscar(8, 19, 12, 19, M.couro, 2) t:marca(8, 12, { 'e..c', '.e..' }, M.couro)
end)
item('white_table', function(t)
  t:por(P({ 2, 7, 12, 11, 22, 7, 22, 17, 12, 21, 2, 17 }), M.couro)
  t:por(P({ 3, 6, 12, 10, 12, 19, 3, 15 }), PAPEL) t:por(P({ 12, 10, 21, 6, 21, 15, 12, 19 }), PAPEL)
  for i = 0, 1 do t:riscar(5, 9 + i * 3, 10, 11 + i * 3, PAPEL, 4) t:riscar(14, 11 + i * 3, 19, 9 + i * 3, PAPEL, 4) end
  t:por(P({ 11, 10, 13, 10, 13, 23, 12, 21, 11, 23 }), M.barro)
end)
item('tower', function(t)
  t:por(R(5, 7, 12, 15), PAPEL)
  for x = 6, 14, 4 do t:por(R(x, 5, 2, 4), M.ferro) end
  t:riscar(7, 12, 14, 12, PAPEL, 4) t:riscar(7, 15, 14, 15, PAPEL, 4) t:riscar(7, 18, 11, 18, PAPEL, 4)
  t:por(Ln(16, 7, 19, 2, 1.8), M.latao) t:por(C(19.5, 2.5, 1.5), M.latao)
end)
item('bottles', function(t)
  for i, y in ipairs({ 6, 11, 16 }) do t:por(R(16, y, 4, 3), ({ M.barro, M.folha, M.agua })[i]) end
  t:por(R(4, 3, 14, 19, 1), M.pano)
  t:riscar(6, 4, 6, 20, M.pano, 4) t:riscar(16, 5, 16, 20, PAPEL, 2)
  t:por(R(8, 7, 6, 4), PAPEL) t:riscar(9, 9, 12, 9, PAPEL, 4)
  t:marca(9, 14, { 'e..c', '.e..', '..e.' }, M.pano)
  t:px1(12, 8, PAPEL, 1) t:px1(9, 8, PAPEL, 2) t:px1(10, 8, PAPEL, 3)
end)
item('salt', function(t)
  t:por(R(7, 3, 10, 13, 1), M.couro)
  t:riscar(9, 4, 9, 14, M.couro, 4) t:riscar(11, 7, 13, 7, M.couro, 2)
  t:por(R(14, 8, 5, 3), M.latao)
  for _, q in ipairs({ { 10, 17 }, { 13, 19 }, { 10, 21 }, { 7, 19 } }) do t:por(C(q[1], q[2], 1.7), OSSO) end
  t:riscar(11, 15, 11, 16, M.pano, 3)
end)
item('still_water', function(t)
  t:caixa(2, 14, 16, 8, 4, M.couro)
  t:chapa(R(4, 16, 14, 4), PAPEL, 3) t:riscar(4, 18, 17, 18, PAPEL, 4) t:riscar(4, 16, 17, 16, PAPEL, 2)
  t:por(E(11, 9, 6, 4), M.pedra)
  t:riscar(8, 7, 10, 6, M.pedra, 1) t:marca(12, 9, { 'ee', '.c' }, M.pedra)
  t:px1(5, 17, PAPEL, 1) t:px1(9, 17, PAPEL, 1)
end)
item('rifts', function(t)
  t:por(P({ 2, 4, 12, 4, 8, 10, 11, 13, 7, 20, 2, 20 }), M.couro)
  t:por(P({ 15, 6, 22, 6, 22, 22, 11, 22, 14, 15, 11, 12 }), M.couro)
  t:riscar(4, 6, 4, 18, M.couro, 4) t:riscar(20, 8, 20, 20, PAPEL, 2)
  t:riscar(12, 8, 10, 11, M.veu, 2) t:riscar(10, 11, 13, 14, M.veu, 3) t:riscar(13, 14, 11, 18, M.veu, 2)
end)

-- ================================================================ apps
atual = 'apps'
item('veil', function(t) -- batente de pedra partido, fenda vertical e fio de fumaça
  t:por(R(3, 6, 5, 16), M.pedra) t:por(R(17, 10, 5, 12), M.pedra)
  t:por(P({ 2, 3, 12, 3, 10, 7, 2, 7 }), M.pedra)
  t:por(P({ 18, 7, 23, 7, 23, 11, 16, 11 }), M.pedra)
  t:riscar(4, 12, 6, 12, M.pedra, 4) t:riscar(4, 17, 6, 17, M.pedra, 4) t:riscar(18, 14, 20, 14, M.pedra, 4) t:riscar(18, 19, 20, 19, M.pedra, 4)
  t:por(R(11, 9, 3, 13), M.veu)
  t:chapa(R(11, 9, 3, 13), M.veu, 3) t:riscar(12, 10, 12, 20, M.veu, 2) t:px1(12, 10, M.veu, 1) t:riscar(13, 17, 13, 21, M.veu, 4)
  t:por(Rw(13, 2, { '..#', '.##', '.#.', '##.', '#..' }), M.neutro)
end)
item('build', function(t) -- losango de três encaixes, um aceso
  local function encaixe(x, y, m)
    t:por(P({ x, y - 5, x + 5, y, x, y + 5, x - 5, y }), M.ferro)
    local dentro = P({ x, y - 2.8, x + 2.8, y, x, y + 2.8, x - 2.8, y })
    t:chapa(dentro, m, m == M.veu and 3 or 4)
    if m == M.veu then t:px1(x - 1, y - 1, m, 1) t:px1(x, y - 1, m, 2) end
  end
  encaixe(12, 7, M.veu) encaixe(7, 15, M.vidroEscuro) encaixe(17, 15, M.vidroEscuro)
end)
item('grimoire', function(t) -- livro fechado de couro com fecho de latão
  t:por(R(6, 5, 14, 17), PAPEL) t:riscar(19, 7, 19, 20, PAPEL, 4)
  t:por(R(3, 3, 15, 17, 1), M.couro)
  t:riscar(6, 4, 6, 18, M.couro, 4) t:riscar(5, 4, 5, 18, M.couro, 2)
  t:por(R(14, 9, 7, 5, 1), M.latao) t:px1(16, 11, M.latao, 4) t:px1(17, 11, M.latao, 4)
  t:marca(9, 7, { 'cccc', '....', 'eeee' }, M.couro)
  t:riscar(8, 15, 12, 15, M.couro, 2) t:riscar(8, 17, 13, 17, M.couro, 4)
end)
item('school', function(t) -- duas ferramentas cruzadas: chave de engrenagem e giz
  t:por(Ln(4, 20, 16, 8, 3), M.ferro)
  t:por(U(C(16.5, 7.5, 3.8), R(15, 2, 3, 11), R(11, 6, 11, 3)), M.ferro)
  t:chapa(C(16.5, 7.5, 1.3), M.vidroEscuro, 4)
  t:riscar(5, 19, 11, 13, M.ferro, 1)
  t:por(P({ 3, 6, 6, 3, 21, 18, 18, 21 }), PAPEL)
  t:chapa(P({ 3, 6, 6, 3, 9, 6, 6, 9 }), M.veu, 3) t:px1(5, 4, M.veu, 1)
  t:riscar(9, 10, 17, 18, PAPEL, 4) t:riscar(8, 6, 12, 10, PAPEL, 2) t:px1(5, 8, PAPEL, 1) t:riscar(14, 17, 16, 18, PAPEL, 3) t:px1(10, 11, PAPEL, 3) t:px1(11, 11, PAPEL, 3) t:riscar(13, 13, 15, 15, PAPEL, 1)
end)

-- ================================================================ saída
local ROOT = KENOMA_ART .. '../../'
local TMP = KENOMA_ART .. 'ui/icon24/out/_m6/'
local FOLHA = { icons = 'itens-salas', spells = 'magias', grimoires = 'livros', apps = 'apps' }
local regravar = os.getenv('M6_SOBRESCREVER') == '1'
app.fs.makeAllDirectories(ROOT .. 'docs/art/lancamento')
for _, g in ipairs({ 'icons', 'spells', 'grimoires', 'apps' }) do
  local lista = {}
  for _, a in ipairs(grupos[g]) do
    local t = L.nova(24)
    a[2](t)
    lista[#lista + 1] = { a[1], L.fechar(t, g .. '/' .. a[1], 'obj') }
  end
  local tmp = '_m6/' .. g
  L.entregar(tmp, lista, g == 'apps' and 'app_tile' or 'cell', g == 'icons' and 10 or 5)
  local destino = ROOT .. 'app/assets/art/ui/' .. g .. '/'
  app.fs.makeAllDirectories(destino)
  local n = 0
  for _, a in ipairs(lista) do
    local nome = g == 'icons' and a[1] or a[1]
    local de, para = TMP .. g .. '/' .. a[1] .. '.png', destino .. nome .. '.png'
    if regravar then os.remove(para) end
    if app.fs.isFile(para) then print('JA EXISTE ' .. g .. '/' .. nome) os.remove(de) else assert(os.rename(de, para)) n = n + 1 end
  end
  local folha = ROOT .. 'docs/art/lancamento/m6-icones-' .. FOLHA[g] .. '.png'
  os.remove(folha)
  assert(os.rename(TMP .. g .. '/folha.png', folha))
  os.remove(TMP .. g)
  print(g .. ': ' .. n .. ' gravados')
end
os.remove(TMP)
