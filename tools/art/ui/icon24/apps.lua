-- Os ícones de app (docs/art/icones-24.md, seção 3). Rodar: tools/art/rodar.sh tools/art/ui/icon24/apps.lua
local L = dofile(KENOMA_ART .. 'ui/icon24/lib.lua')
local M = L.M
local R, C, E, P, Ln, U, Mn = L.ret, L.circ, L.elipse, L.poli, L.linha, L.uniao, L.menos

-- Mapa do criativo: maiúscula = material sombreado, minúscula = o mesmo no tom 4, o = vidro escuro no tom 1.
local Rw = L.rows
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
local apps, lista = {}, {}
local function app_(id, f) apps[#apps + 1] = { id, f } end

app_('vision', function(t) -- monóculo de latão com vidro Véu e corrente
  t:riscar(15, 11, 18, 14, M.latao, 2)
  for _, p in ipairs({ { 18, 15 }, { 17, 17 }, { 18, 19 }, { 15, 19 } }) do t:por(R(p[1] - 1, p[2] - 1, 2, 2), M.latao) end
  t:por(C(10, 10, 7.6), M.latao)
  t:por(C(10, 10, 5), M.veu)
  t:marca(7, 7, { '.rr', 'r', 'r' }, M.veu)
  t:marca(11, 12, { '.e', 'ee' }, M.veu)
end)

app_('radar', function(t) -- antena parabólica em base de ferro, arco em sinal
  t:por(P({ 6, 19, 9, 13, 11, 13, 14, 19 }), M.ferro)
  t:por(Mn(C(10, 8, 8), P({ 2, 0, 20, 0, 20, 18 })), M.ferro)
  t:riscar(5, 9, 9, 13, M.ferro, 4)
  t:riscar(9, 11, 13, 7, M.ferro, 3)
  t:por(R(13, 6, 2, 2), M.latao)
  t:chapa(Mn(C(13, 8, 7), C(13, 8, 5.2), R(0, 0, 14, 24), R(0, 8, 24, 16)), M.sinal, 3)
end)

app_('bestiary', function(t) -- livro grosso em 3/4: corte das páginas claro e marcador para fora
  t:por(P({ 3, 6, 8, 2, 21, 2, 16, 6 }), M.giz)
  t:por(P({ 16, 6, 21, 2, 21, 13, 16, 17 }), M.giz)
  t:riscar(18, 5, 18, 14, M.giz, 4) t:riscar(8, 4, 17, 4, M.giz, 3)
  t:por(R(3, 6, 13, 11), M.couro)
  t:riscar(5, 7, 5, 15, M.couro, 4)
  for i = 0, 2 do t:riscar(8 + i * 2, 8 + i, 7 + i * 2, 12 + i, M.couro, 4) t:px1(9 + i * 2, 8 + i, M.couro, 1) end
  t:por(P({ 10, 17, 14, 17, 14, 22, 12, 20, 10, 22 }), M.barro)
end)

app_('circle', function(t) -- um selo grande de pé no anel de giz
  t:por(Mn(E(12, 16, 9, 4.2), E(12, 16, 6.6, 2.4)), M.giz)
  t:furo(U(R(6, 13, 1, 1), R(18, 18, 1, 1)))
  for _, p in ipairs({ { 3, 12 }, { 19, 12 }, { 11, 21 } }) do t:riscar(p[1], p[2], p[1] + 1, p[2], M.giz, 3) end
  t:por(C(12, 9.5, 6), M.veu)
  local face = C(12, 9.5, 4.5)
  t:chapa(face, M.veu, 4)
  t:chapa(Mn(face, C(11.3, 8.8, 4.5)), M.veu, 2)
  t:marca(10, 7, { '..r..', '.r.r.', 'r...r', 'rrrrr' }, M.veu)
  t:marca(15, 11, { '.b', 'bb' }, M.veu)
end)

app_('bag', function(t) -- mochila de frente, boca aberta, alça para cima
  t:por(Mn(C(12, 6, 4.2), C(12, 6, 2), R(0, 7, 24, 9)), M.couro)
  t:por(U(R(5, 7, 14, 13, 3), R(3, 13, 18, 6, 1)), M.pano)
  t:por(R(6, 6, 12, 4, 1), M.couro)
  t:chapa(R(8, 7, 8, 2), M.couro, 4)
  t:por(R(7, 13, 10, 6, 1), M.couro)
  t:por(R(11, 12, 3, 4), M.latao)
  t:riscar(5, 11, 5, 17, M.pano, 4)
end)

app_('loadout', function(t) -- busto de manequim com cinto e amuleto
  t:por(R(10, 3, 4, 4), M.pano)
  t:riscar(10, 3, 13, 3, M.pano, 2)
  t:por(P({ 4, 9, 8, 6, 16, 6, 20, 9, 19, 13, 17, 17, 7, 17, 5, 13 }), M.pano)
  t:riscar(12, 12, 12, 16, M.pano, 4)
  t:por(R(11, 17, 2, 3), M.couro)
  t:por(R(7, 19, 10, 2, 1), M.couro)
  t:por(R(5, 13, 14, 2), M.couro)
  t:por(R(11, 12, 3, 4), M.latao)
  t:px1(12, 13, M.latao, 4)
  t:riscar(10, 6, 12, 9, M.couro, 4)
  t:riscar(14, 6, 12, 9, M.couro, 4)
  t:por(C(12, 10.5, 1.8), M.latao)
  t:px1(11, 10, M.latao, 1)
end)

app_('bench', function(t) -- almofariz e pilão sobre um pedaço de tampo
  t:por(Ln(11, 12, 17.5, 4.5, 3.6), M.madeira)
  t:por(U(P({ 4, 9, 18, 9, 15, 17, 7, 17 }), R(8, 16, 6, 2)), M.pedra)
  t:por(R(3, 8, 16, 3, 1), M.pedra)
  t:chapa(R(5, 9, 12, 1), M.pedra, 4)
  t:por(Ln(13, 8.5, 17.5, 4.2, 3.6), M.madeira)
  t:por(R(3, 18, 17, 2), M.madeira)
  t:marca(6, 19, { 'eee....e' }, M.madeira)
  t:marca(8, 13, { 'c..', '.e' }, M.pedra)
end)

app_('home', function(t) -- casinha de duas águas, chaminé e porta acesa
  t:por(R(15, 4, 3, 7), M.pedra)
  t:por(R(5, 11, 14, 9), M.giz)
  t:por(P({ 3, 12, 11, 4, 13, 4, 21, 12 }), M.barro)
  for _, y in ipairs({ 7, 10 }) do t:riscar(14 - y // 2 * 1, y, 9 + y // 2, y, M.barro, 4) end
  t:por(R(10, 14, 5, 6, 1), M.cera)
  t:px1(13, 17, M.cera, 4)
  t:marca(6, 14, { 'ee', 'ee' }, M.giz)
  t:marca(16, 14, { 'ee', 'ee' }, M.giz)
end)

app_('works', function(t)
  mapa(t, 6, {
    '.......BBBBBB.......',
    '.......BBBBBB.......',
    '...BBBBBBbBBBBBB....',
    '...BBBBBBbBBBBBB.MMM',
    '.FFFFFFFFFFFFFFFMMM.',
    '..FFFFFFFFFFFFFF....',
    '...FFFFFFFFFFFF.....',
    '....FFFFFFFFFF......',
    '.....FFFFFFFF.......',
    '...MMMM....FF.......',
    '..MMMMMM....FF......',
    '..MMLLMM....FF......',
    '..MMLLMM.....FF.....',
    '..MMMMMM.....FF.....',
    '...MMMM......FF.....',
  })
end)

app_('chat', function(t) -- duas latas ligadas por barbante
  local function lata(x, y)
    t:por(U(R(x, y + 1, 7, 8), E(x + 3.5, y + 9, 3.5, 1.5)), M.ferro)
    t:por(E(x + 3.5, y + 1.5, 3.5, 1.8), M.ferro)
    t:chapa(R(x + 2, y + 1, 3, 1), M.ferro, 4)
    t:riscar(x + 1, y + 4, x + 5, y + 4, M.ferro, 4)
    t:riscar(x + 1, y + 7, x + 5, y + 7, M.ferro, 4)
  end
  lata(3, 10)
  lata(14, 3)
  for _, p in ipairs({ { 7, 19, 10, 20 }, { 10, 20, 13, 19 }, { 13, 19, 15, 17 }, { 15, 17, 17, 13 } }) do
    t:riscar(p[1], p[2], p[3], p[4], M.pano, 1)
  end
end)

app_('forum', function(t) -- quadro de cortiça com três papéis e alfinetes
  t:riscar(12, 3, 6, 7, M.pano, 2)
  t:riscar(12, 3, 18, 7, M.pano, 3)
  t:por(R(11, 2, 2, 2), M.ferro)
  t:por(R(3, 8, 18, 11), M.madeira)
  t:por(R(5, 10, 14, 7), M.couro)
  for _, p in ipairs({ { 5, 11, 4, 5 }, { 10, 10, 4, 5 }, { 15, 12, 4, 7 } }) do
    t:por(R(p[1], p[2], p[3], p[4]), M.giz)
    t:riscar(p[1] + 1, p[2] + 2, p[1] + p[3] - 2, p[2] + 2, M.giz, 4)
    t:px1(p[1] + p[3] // 2, p[2], M.chama, 3)
  end
  t:marca(10, 15, { 'e.c', '.e' }, M.couro)
end)

app_('profile', function(t)
  mapa(t, 3, {
    '...........BBB....',
    '..........BBB.....',
    '......FFFFFF......',
    '...GGGFffffFGGG...',
    '...GGGGGGGGGGGG...',
    '...GGGGDDDDGGGG...',
    '...GGGDDDDDDGGG...',
    '...GGGDDddDDGGG...',
    '...GGGDDddDDGGG...',
    '...GGGGDDDDGGGG...',
    '...GGDDDDDDDDGG...',
    '...GDDDDDDDDDDG...',
    '...GGGGGGGGGGGG...',
    '...GggggggGGVVG...',
    '...GGGGGGGGVVVV...',
    '...GggggGGGVVVV...',
    '...GGGGGGGGGVVG...',
    '...GGGGGGGGGGGG...',
  })
end)

app_('routes', function(t) -- mapa dobrado em três, linha tracejada e alfinete
  t:por(P({ 3, 8, 8, 6, 8, 17, 3, 19 }), M.giz)
  t:por(P({ 8, 6, 15, 9, 15, 20, 8, 17 }), M.pano)
  t:por(P({ 15, 9, 20, 7, 20, 17, 15, 20 }), M.giz)
  for _, p in ipairs({ { 4, 17 }, { 5, 15 }, { 7, 14 }, { 9, 14 }, { 11, 15 }, { 13, 16 }, { 15, 15 }, { 16, 13 } }) do t:px1(p[1], p[2], M.barro, 4) end
  t:marca(4, 10, { 'ee', '.e' }, M.giz)
  t:marca(11, 10, { 'eee' }, M.pano)
  t:riscar(17, 8, 17, 12, M.ferro, 4)
  t:por(C(17, 5.5, 3), M.chama)
  t:px1(16, 4, M.chama, 1)
end)

app_('patrol', function(t) -- escudo de ferro com faixa Véu e apito pendurado
  t:por(P({ 3, 3, 16, 3, 16, 11, 13, 16, 9.5, 20, 6, 16, 3, 11 }), M.ferro)
  t:por(P({ 3, 6, 6, 5, 16, 12, 14, 15 }), M.veu)
  t:riscar(5, 7, 13, 13, M.veu, 2)
  t:riscar(5, 8, 13, 14, M.veu, 4)
  t:marca(5, 6, { 'rrbb' }, M.veu)
  t:marca(10, 5, { 'ee', 'ee' }, M.ferro)
  t:marca(5, 6, { '.r', 'r' }, M.veu)
  t:marca(12, 12, { 'ee' }, M.veu)
  t:marca(6, 13, { 'c', '.c' }, M.ferro)
  t:riscar(16, 5, 19, 12, M.couro, 2)
  t:por(U(C(18.5, 16, 3), R(17, 12, 3, 3)), M.latao)
  t:chapa(R(18, 15, 2, 2), M.latao, 4)
end)

app_('sky', function(t) -- cata-vento: haste, seta e crescente no topo
  t:por(R(11, 8, 2, 12), M.ferro)
  t:por(U(R(6, 11, 13, 2), P({ 3, 12, 8, 8, 8, 16 }), P({ 16, 12, 17, 8, 21, 8, 19, 12, 21, 16, 17, 16 })), M.latao)
  t:por(Mn(C(12, 5.5, 4), C(14, 4, 3.2)), M.latao)
  t:por(P({ 7, 20, 10, 16, 14, 16, 17, 20 }), M.ferro)
end)

app_('settings', function(t) -- chave de boca cruzada com chave de fenda
  t:por(Ln(6, 6, 9.5, 9.5, 4), M.madeira)
  t:riscar(5, 7, 7, 5, M.madeira, 4)
  t:riscar(7, 10, 10, 7, M.madeira, 4)
  t:por(Ln(9, 9, 16, 16, 2), M.ferro)
  t:por(Ln(16, 16, 18, 18, 3), M.ferro)
  t:por(Ln(6.5, 17.5, 16, 8, 4), M.ferro)
  t:por(Mn(C(16.8, 7.2, 3.8), Ln(17.3, 6.7, 21, 3, 3)), M.ferro)
  t:por(C(6, 18, 3), M.ferro)
  t:furo(C(6, 18, 1.2))
  t:riscar(7, 16, 14, 9, M.ferro, 1)
end)

app_('collection', function(t) -- vitrine com três selos
  t:por(R(3, 3, 18, 2, 1), M.madeira)
  t:por(R(4, 5, 16, 14), M.madeira)
  t:por(R(6, 6, 12, 11), M.vidroEscuro)
  t:chapa(R(6, 11, 12, 1), M.madeira, 2)
  for _, x in ipairs({ 8, 12, 16 }) do
    t:por(C(x, 8.5, 1.8), M.veu)
    t:px1(x - 1, 7, M.veu, 1) t:px1(x, 8, M.veu, 4)
  end
  t:por(C(9, 14.5, 2), M.veu)
  t:marca(8, 13, { 'rc', '.e' }, M.veu)
  t:por(R(13, 13, 4, 3), M.giz)
  t:riscar(7, 16, 8, 15, M.vidroEscuro, 1)
  t:por(R(5, 19, 2, 2), M.madeira)
  t:por(R(17, 19, 2, 2), M.madeira)
end)

app_('fusion', function(t) -- cadinho recebendo dois bicos
  t:por(P({ 3, 4, 6, 3, 11, 8, 8, 10 }), M.ferro)
  t:por(P({ 21, 4, 18, 3, 13, 8, 16, 10 }), M.ferro)
  t:riscar(9, 9, 10, 12, M.agua, 2)
  t:riscar(14, 9, 13, 12, M.chama, 3)
  t:por(P({ 5, 13, 19, 13, 17, 18, 15, 20, 9, 20, 7, 18 }), M.barro)
  t:por(R(4, 11, 16, 3, 1), M.barro)
  t:chapa(R(7, 12, 10, 1), M.veu, 3)
  t:marca(9, 15, { 'c..', '.e', '..e' }, M.barro)
end)

app_('distill', function(t) -- alambique
  t:por(Ln(9, 7, 16, 9, 2.6), M.latao)
  t:por(Ln(16, 9, 17, 13, 2), M.latao)
  t:por(C(8, 13, 5.2), M.latao)
  t:por(U(R(6, 5, 4, 4), C(8, 5.5, 2.6)), M.latao)
  t:riscar(4, 14, 11, 14, M.latao, 4)
  t:marca(5, 10, { '.rr', 'r' }, M.latao)
  t:por(U(R(16, 12, 3, 3), R(14, 14, 6, 6, 2)), M.vidro)
  t:chapa(R(15, 17, 4, 2), M.agua, 3)
  t:por(R(4, 18, 8, 2), M.ferro)
end)

app_('locked', function(t) -- cadeado em 3/4, corpo 14x11
  t:por(Mn(U(C(11, 9, 6), R(5, 9, 12, 3)), U(C(11, 9, 3.2), R(8, 9, 6, 3))), M.ferro)
  t:por(U(R(4, 10, 14, 10, 1), P({ 18, 10, 20, 8, 20, 18, 18, 20 })), M.latao)
  t:marca(8, 4, { '.rr', 'rcbe', 'cbe' }, M.ferro)
  t:chapa(P({ 18, 10, 20, 8, 20, 18, 18, 20 }), M.latao, 4)
  t:por(U(C(11, 14, 2), R(10, 15, 2, 4)), M.vidroEscuro)
  t:marca(6, 17, { 'cc' }, M.latao)
end)

app_('instrument', function(t) -- ocarina de barro: bocal em pé, bojo, ponta fina com alça
  t:por(Mn(C(20.5, 9.5, 3), C(20.5, 9.5, 1.2)), M.pano)
  t:por(U(E(10.5, 15, 8.5, 6), P({ 13, 10, 23, 12, 16, 19 }), P({ 4, 12, 4, 4, 10, 4, 10, 12 })), M.barro)
  t:chapa(R(5, 5, 4, 1), M.vidroEscuro, 4) -- boca do bocal
  t:riscar(4, 9, 9, 9, M.barro, 4)
  for _, f in ipairs({ { 6, 14 }, { 10, 16 }, { 14, 15 }, { 17, 12 } }) do t:chapa(R(f[1], f[2], 2, 2), M.vidroEscuro, 4) end
  t:marca(5, 12, { '.rr', 'r..', 'r..' }, M.barro) -- luz
end)

app_('companion', function(t) -- guizo fendido com fita em laço
  t:esfera(12, 14.5, 6.5, M.latao)
  t:riscar(6, 13, 17, 13, M.latao, 4)
  t:riscar(6, 14, 17, 14, M.latao, 2)
  t:chapa(R(8, 17, 8, 1), M.vidroEscuro, 4)
  t:chapa(U(R(7, 16, 2, 2), R(15, 16, 2, 2)), M.vidroEscuro, 4)
  t:por(P({ 11, 6, 5, 3, 4, 4, 5, 9 }), M.barro)
  t:por(P({ 13, 6, 19, 3, 20, 4, 19, 9 }), M.barro)
  t:por(R(10, 4, 4, 5, 1), M.barro)
end)

app_('dig', function(t) -- pá de mão cravada num monte de terra, com 1 faísca
  t:por(Ln(14.5, 8, 17, 4.5, 3.5), M.madeira)
  t:por(Ln(12, 11, 15, 7.5, 2), M.ferro)
  t:por(P({ 8, 10, 13, 9, 15, 13, 9, 18, 6, 15 }), M.ferro)
  t:riscar(13, 10, 9, 15, M.ferro, 4)
  t:por(P({ 3, 20, 5, 17, 9, 15, 13, 15, 17, 17, 20, 20 }), M.barro)
  for _, p in ipairs({ { 6, 18 }, { 11, 16 }, { 15, 18 } }) do t:marca(p[1], p[2], { 'ee', '.c' }, M.barro) end
  t:faisca(5, 8)
end)

app_('expeditions', function(t) -- estaca com bandeirola e um rolo de corda ao pé
  t:por(R(6, 3, 3, 18), M.madeira)
  t:por(P({ 9, 4, 21, 7, 9, 12 }), M.agua)
  t:riscar(10, 8, 15, 8, M.agua, 4)
  t:por(Mn(E(13, 17.5, 7, 3.8), E(13, 17, 2.8, 1.2)), M.pano)
  for _, p in ipairs({ { 8, 18 }, { 11, 19 }, { 14, 19 }, { 17, 18 } }) do t:riscar(p[1], p[2], p[1] + 1, p[2] - 1, M.pano, 4) end
  t:por(R(6, 17, 3, 4), M.madeira)
end)

app_('rifts', function(t) -- batente partido: vão até a base, o pilar da direita inclinado
  t:por(P({ 3, 21, 3, 6, 6, 4, 9, 7, 9, 21 }), M.pedra)
  t:por(P({ 2, 3, 11, 2, 10, 6, 7, 5, 3, 6 }), M.pedra)
  t:por(P({ 13, 21, 15, 9, 17, 4, 19, 7, 22, 5, 19, 21 }), M.pedra)
  t:riscar(4, 11, 8, 11, M.pedra, 4) t:riscar(4, 16, 8, 16, M.pedra, 4)
  t:riscar(15, 12, 19, 13, M.pedra, 4) t:riscar(14, 17, 18, 18, M.pedra, 4)
  t:riscar(8, 8, 7, 11, M.veu, 2) t:riscar(7, 11, 8, 14, M.veu, 3) t:px1(8, 8, M.veu, 1)
  t:riscar(16, 10, 16, 13, M.veu, 2)
  t:marca(11, 6, { '.r', 'rc', '.b' }, M.neutro)
end)

app_('spells', function(t) -- pergaminho meio desenrolado com sigilo Véu e dois bastões
  t:por(R(6, 5, 12, 12), M.giz)
  t:por(R(4, 3, 16, 4, 2), M.madeira)
  t:por(E(12, 17, 7, 3), M.giz)
  t:riscar(6, 17, 17, 17, M.giz, 4)
  t:por(R(3, 17, 3, 3), M.madeira)
  t:por(R(18, 17, 3, 3), M.madeira)
  t:marca(9, 8, { '..bb..', '.b..b.', 'bbbbbb', '..bb..', '.e..e.' }, M.veu)
end)

app_('lines', function(t) -- barra de latão com três fitas-insígnia
  local function fita(x, h, m)
    t:por(P({ x, 6, x + 5, 6, x + 5, 6 + h, x + 2.5, 3 + h, x, 6 + h }), m)
    t:riscar(x + 1, 9, x + 3, 9, m, 1)
    t:riscar(x + 1, 10, x + 3, 10, m, 4)
  end
  fita(4, 10, M.barro)
  fita(10, 14, M.folha)
  fita(15, 7, M.agua)
  t:por(R(3, 3, 18, 4, 1), M.latao)
end)

app_('merchant', function(t) -- balança de dois pratos, um mais baixo com uma moeda
  t:por(R(11, 5, 2, 13), M.latao)
  t:por(R(8, 18, 8, 2, 1), M.ferro)
  t:por(Ln(6, 6, 18, 8, 2), M.latao)
  t:por(C(12, 5.5, 2.2), M.latao)
  t:riscar(5, 7, 3, 12, M.ferro, 2)
  t:riscar(5, 7, 8, 12, M.ferro, 3)
  t:riscar(16, 9, 14, 14, M.ferro, 2)
  t:riscar(16, 9, 19, 14, M.ferro, 3)
  t:por(P({ 2, 12, 10, 12, 8, 15, 4, 15 }), M.latao)
  t:por(P({ 13, 16, 20, 16, 18, 19, 15, 19 }), M.latao)
  t:por(E(16.5, 14.5, 2.5, 2), M.giz)
end)

app_('fishing', function(t) -- caniço curvo com linha, boia e anzol
  for _, p in ipairs({ { 4, 19, 6, 13 }, { 6, 13, 11, 7 }, { 11, 7, 17, 4 } }) do t:por(Ln(p[1], p[2], p[3], p[4], 2.2), M.madeira, true) end
  t:por(Ln(4, 19.5, 5.5, 15, 3.4), M.couro)
  t:riscar(17, 5, 16, 11, M.giz, 2)
  t:por(E(15.5, 13, 3.2, 3.5), M.chama)
  t:chapa(R(13, 13, 5, 2), M.giz, 2)
  t:riscar(15, 17, 15, 18, M.ferro, 2)
  t:marca(12, 17, { 'c', 'c', '.cb' }, M.ferro)
  t:por(C(8, 14, 2), M.latao)
end)

app_('codex', function(t) -- três lombadas: duas deitadas e uma em pé, com fecho de latão
  t:por(R(15, 3, 6, 17, 1), M.folha)
  t:riscar(16, 6, 19, 6, M.folha, 1)
  t:riscar(16, 16, 19, 16, M.folha, 4)
  t:por(R(16, 10, 4, 3), M.latao)
  local function deitado(x, y, m)
    t:por(R(x, y, 12, 5, 1), m)
    t:chapa(R(x + 1, y + 1, 2, 3), M.giz, 3)
    t:riscar(x + 1, y + 2, x + 2, y + 2, M.giz, 4)
    t:riscar(x + 5, y + 1, x + 5, y + 3, M.latao, 2)
    t:riscar(x + 9, y + 1, x + 9, y + 3, M.latao, 3)
  end
  deitado(3, 15, M.couro)
  deitado(4, 10, M.barro)
end)

app_('world_rite', function(t) -- braseiro de pedra de três pés com chama Véu
  t:por(L.rows(7, 2, { '....#.....', '...##.....', '...###..#.', '..####.##.', '..#######.', '.#########', '.#########', '##########', '.########.' }), M.veu)
  t:chapa(L.rows(8, 4, { '...#...', '..###..', '.#####.', '#######', '#######', '.#####.' }), M.veu, 2)
  t:chapa(R(11, 6, 2, 4), M.veu, 1)
  t:marca(9, 9, { 'bb....ee', '.bb..ee.' }, M.veu)
  t:por(Ln(7, 15, 4, 19, 2.4), M.pedra)
  t:por(Ln(17, 15, 20, 19, 2.4), M.pedra)
  t:por(R(11, 16, 2, 4), M.pedra)
  t:por(U(R(3, 11, 18, 2, 1), P({ 4, 13, 20, 13, 17, 16, 7, 16 })), M.pedra)
  t:riscar(5, 13, 18, 13, M.pedra, 4)
  t:px1(5, 5, M.veu, 2)
  t:px1(19, 7, M.veu, 2)
end)

for _, a in ipairs(apps) do
  local t = L.nova(24)
  a[2](t)
  lista[#lista + 1] = { a[1], L.fechar(t, a[1], 'obj') }
end
L.entregar('apps', lista, 'app_tile', 8)
