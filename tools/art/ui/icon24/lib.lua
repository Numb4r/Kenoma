-- Kenoma 1.0: biblioteca comum dos ícones de 24 px (e do tipo de 12). Spec: docs/art/icones-24.md, seções 1 e 6.
-- Uso: local L = dofile(KENOMA_ART .. 'ui/icon24/lib.lua'); tools/art/rodar.sh tools/art/ui/icon24/<pasta>.lua
local L = {}
local BASE = KENOMA_ART .. 'ui/icon24/'
local pc = app.pixelColor
local problems = {}
local function problem(s) problems[#problems + 1] = s end

local CONTORNO = '1a1424'
local function cor(h)
  return pc.rgba(tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16), 255)
end
function L.mix(a, b, t)
  local out = ''
  for i = 1, 5, 2 do
    local x, y = tonumber(a:sub(i, i + 1), 16), tonumber(b:sub(i, i + 1), 16)
    out = out .. string.format('%02x', math.floor(x + (y - x) * t + 0.5))
  end
  return out
end

-- ---------------------------------------------------------------- materiais: { recorte, claro, base, escuro }
-- Onde app/lib/ui/sprites/material_sprites.dart tem o material, a base é a do mapa (ferro, ferrugem, madeira, pedra,
-- giz, folha, água, gelo, ectoplasma; ferro, madeira, pedra e giz usam os três tons do mapa).
local function R(nome, a, b, c, d) return { nome = nome, a, b, c, d } end
local M = {
  vidro = R('vidro', 'e8f4ff', 'a9c8e6', '6f93b8', '3f5878'),
  vidroEscuro = R('vidroEscuro', '8a80a8', '4a4266', '2e2844', '1e1830'),
  ferro = R('ferro', 'e4ebf2', 'b4c0c8', '7e8a94', '56606c'),
  ferrugem = R('ferrugem', 'f0a070', 'c8704a', 'a8553d', '6e3020'),
  latao = R('latao', 'fff3b0', 'f2d15a', 'b8922e', '7a5c1e'),
  madeira = R('madeira', 'e6c48e', 'c89a62', '9a6a3e', '6a4628'),
  pedra = R('pedra', 'c9c4d2', 'a8a4b4', '7c788c', '56526a'),
  giz = R('giz', 'ffffff', 'f4f0e2', 'd8d2c0', 'a8a090'),
  pano = R('pano', 'e6cf9c', 'c2a46a', '8c7444', '5a4a2e'),
  couro = R('couro', 'd89a62', 'a86a3a', '744424', '482a1a'),
  barro = R('barro', 'e89878', 'c0603c', '8a3c28', '582418'),
  folha = R('folha', 'a2e8a0', '8ad06a', '4e9e48', '2e6e3a'),
  agua = R('agua', 'e6f4ff', 'a4d0ff', '5aa0e6', '3a6eb8'),
  gelo = R('gelo', 'ffffff', 'f0faff', 'b4dcf2', '7aa8d4'),
  ecto = R('ecto', 'e8ffe0', 'e2f6c8', 'a8dc8c', '6aa868'),
  cera = R('cera', 'fff6dc', 'f0dca8', 'c8a868', '8a6c3c'),
  chama = R('chama', 'fffbe6', 'ffd23a', 'f0502e', 'a82e1c'),
  veu = R('veu', 'ece6ff', 'c9b8ff', '9b7bff', '5a45b0'),
  neutro = R('neutro', 'ffffff', 'd6d2de', '9c98a8', '6a6678'),
  sinal = R('sinal', 'e0fbf7', 'a5efe6', '5fd3c6', '2e8f86'),
}
L.M = M

-- ---------------------------------------------------------------- máscaras: conjunto de pixels { [y*64+x] = true }
local function key(x, y) return (y + 16) * 64 + (x + 16) end
local function unkey(k) return k % 64 - 16, k // 64 - 16 end
local function vazia() return {} end
local function onde(f)
  local m = {}
  for y = 0, 23 do for x = 0, 23 do if f(x + 0.5, y + 0.5) then m[key(x, y)] = true end end end
  return m
end
function L.ret(x, y, w, h, c)
  local m = {}
  for yy = 0, h - 1 do for xx = 0, w - 1 do
    if math.min(xx, w - 1 - xx) + math.min(yy, h - 1 - yy) >= (c or 0) then m[key(x + xx, y + yy)] = true end
  end end
  return m
end
function L.elipse(cx, cy, rx, ry) return onde(function(x, y) return ((x - cx) / rx) ^ 2 + ((y - cy) / ry) ^ 2 <= 1.0 end) end
function L.circ(cx, cy, r) return L.elipse(cx, cy, r, r) end
-- Polígono em coordenadas de borda de pixel: { x1, y1, x2, y2, ... }.
function L.poli(p)
  return onde(function(x, y)
    local dentro, n = false, #p // 2
    for i = 0, n - 1 do
      local x1, y1 = p[i * 2 + 1], p[i * 2 + 2]
      local j = (i + 1) % n
      local x2, y2 = p[j * 2 + 1], p[j * 2 + 2]
      if (y1 > y) ~= (y2 > y) and x < x1 + (y - y1) / (y2 - y1) * (x2 - x1) then dentro = not dentro end
    end
    return dentro
  end)
end
function L.linha(x1, y1, x2, y2, esp)
  return onde(function(x, y)
    local dx, dy = x2 - x1, y2 - y1
    local t = math.max(0, math.min(1, ((x - x1) * dx + (y - y1) * dy) / math.max(dx * dx + dy * dy, 1e-9)))
    return (x - x1 - t * dx) ^ 2 + (y - y1 - t * dy) ^ 2 <= (esp / 2) ^ 2
  end)
end
-- Máscara desenhada: qualquer caractere diferente de '.' e ' ' entra.
function L.rows(x, y, rows)
  local m = {}
  for j, row in ipairs(rows) do
    for i = 1, #row do
      local ch = row:sub(i, i)
      if ch ~= '.' and ch ~= ' ' then m[key(x + i - 1, y + j - 1)] = true end
    end
  end
  return m
end
function L.uniao(...)
  local m = {}
  for _, a in ipairs({ ... }) do for k in pairs(a) do m[k] = true end end
  return m
end
function L.menos(a, ...)
  local m = {}
  for k in pairs(a) do m[k] = true end
  for _, b in ipairs({ ... }) do for k in pairs(b) do m[k] = nil end end
  return m
end
function L.inter(a, b)
  local m = {}
  for k in pairs(a) do if b[k] then m[k] = true end end
  return m
end

-- ---------------------------------------------------------------- tela
local Tela = {}
Tela.__index = Tela
function L.nova(lado) return setmetatable({ w = lado, px = {}, faiscas = {} }, Tela) end

-- Pinta um pixel: material e degrau (1 recorte, 2 claro, 3 base, 4 escuro); ou 'O' para o contorno.
function Tela:px1(x, y, mat, tom)
  if mat == 'O' then self.px[key(x, y)] = { h = CONTORNO } return end
  self.px[key(x, y)] = { h = mat[tom or 3], m = mat.nome }
end
function Tela:chapa(m, mat, tom) for k in pairs(m) do local x, y = unkey(k) self:px1(x, y, mat, tom) end end
function Tela:furo(m) for k in pairs(m) do self.px[k] = nil end end
-- Pixel a pixel: string de linhas; letras r c b e = os 4 degraus do material, O = contorno.
local TOM = { r = 1, c = 2, b = 3, e = 4 }
function Tela:marca(x, y, rows, mat)
  for j, row in ipairs(rows) do
    for i = 1, #row do
      local ch = row:sub(i, i)
      if ch == 'O' then self:px1(x + i - 1, y + j - 1, 'O')
      elseif TOM[ch] then self:px1(x + i - 1, y + j - 1, mat, TOM[ch]) end
    end
  end
end
function Tela:riscar(x1, y1, x2, y2, mat, tom)
  local n = math.max(math.abs(x2 - x1), math.abs(y2 - y1))
  for i = 0, n do
    local t = n == 0 and 0 or i / n
    self:px1(math.floor(x1 + (x2 - x1) * t + 0.5), math.floor(y1 + (y2 - y1) * t + 0.5), mat, tom)
  end
end

-- Sombreamento por distância à borda iluminada (luz de cima à esquerda).
function Tela:sombrear(m, mat)
  local x1, y1, x2, y2 = 99, 99, -99, -99
  for k in pairs(m) do
    local x, y = unkey(k)
    x1, y1, x2, y2 = math.min(x1, x), math.min(y1, y), math.max(x2, x), math.max(y2, y)
  end
  local lado = math.min(x2 - x1, y2 - y1) + 1
  local claro = lado >= 10 and 3 or (lado >= 4 and 2 or 1)
  local escuro = lado >= 8 and 2 or 1
  local function dist(x, y, dx, dy)
    local n = 1
    while m[key(x + dx * n, y + dy * n)] do n = n + 1 end
    return n
  end
  local perim, cand, tom = 0, {}, {}
  for k in pairs(m) do
    local x, y = unkey(k)
    local tl = math.min(dist(x, y, -1, 0), dist(x, y, 0, -1))
    local br = math.min(dist(x, y, 1, 0), dist(x, y, 0, 1))
    if tl == 1 or br == 1 then perim = perim + 1 end
    if br <= escuro and br < tl then tom[k] = 4
    elseif br <= escuro and br == tl then tom[k] = (lado <= 3) and 3 or 4
    elseif tl == 1 then cand[#cand + 1] = k tom[k] = 2
    elseif tl <= claro then tom[k] = 2
    else tom[k] = 3 end
  end
  table.sort(cand, function(a, b)
    local ax, ay = unkey(a)
    local bx, by = unkey(b)
    if ax + ay ~= bx + by then return ax + ay < bx + by end
    return a < b
  end)
  for i = 1, math.min(#cand, perim // 3) do tom[cand[i]] = 1 end
  for k, t in pairs(tom) do local x, y = unkey(k) self:px1(x, y, mat, t) end
end
-- Uma peça: contorno em volta (separa do que já está pintado) e sombreado.
function Tela:por(m, mat, semLinha)
  if not semLinha then
    for k in pairs(m) do
      local x, y = unkey(k)
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        local n = key(x + d[1], y + d[2])
        if not m[n] and self.px[n] then self.px[n] = { h = CONTORNO } end
      end
    end
  end
  self:sombrear(m, mat)
end

-- ---------------------------------------------------------------- formas da tabela (seção 1)
function Tela:esfera(cx, cy, r, mat)
  self:por(L.circ(cx, cy, r), mat)
  local arco = L.inter(L.menos(L.circ(cx, cy, r - 1), L.circ(cx + 0.7, cy + 0.7, r - 1)), L.ret(0, 0, math.floor(cx), math.floor(cy)))
  self:chapa(arco, mat, 1)
  self:chapa(L.menos(L.circ(cx, cy, r), L.circ(cx - 1.4, cy - 1.4, r)), mat, 4)
end
-- perfil = { x, y } do canto de cima à esquerda; conteudo = material ou nil; nivel = 0..1 do corpo.
-- Medidas da spec contam o contorno; aqui é só o preenchimento.
local GARRAFA = {
  alta = { w = 8, h = 17, pesc = { 2, 0, 4, 5 }, corpo = { 0, 4, 8, 13, 2 } },
  redonda = { w = 12, h = 15, pesc = { 3, 0, 6, 5 }, bojo = { 6, 9.5, 6, 5.5 } },
  conica = { w = 12, h = 16, pesc = { 3, 0, 6, 6 }, poli = { 4, 5, 8, 5, 12, 16, 0, 16 } },
  tinteiro = { w = 10, h = 9, pesc = { 2, 0, 6, 3 }, corpo = { 0, 2, 10, 7, 2 } },
  ampola = { w = 4, h = 15, pesc = { 0, 0, 4, 4 }, corpo = { 0, 3, 4, 12, 1 } },
}
function Tela:garrafa(perfil, x, y, vidro, conteudo, nivel)
  local p = GARRAFA[perfil]
  local corpo
  if p.corpo then corpo = L.ret(x + p.corpo[1], y + p.corpo[2], p.corpo[3], p.corpo[4], p.corpo[5])
  elseif p.bojo then corpo = L.elipse(x + p.bojo[1], y + p.bojo[2], p.bojo[3], p.bojo[4])
  else
    local q = {}
    for i = 1, #p.poli, 2 do q[i], q[i + 1] = x + p.poli[i], y + p.poli[i + 1] end
    corpo = L.poli(q)
  end
  local boca = L.ret(x + p.pesc[1], y + p.pesc[2], p.pesc[3], p.pesc[4])
  self:por(L.uniao(corpo, boca), vidro)
  if conteudo then
    local topo = y + p.h - math.floor((p.h - p.pesc[4]) * (nivel or 0.6))
    local liquido = L.inter(corpo, L.ret(x - 1, topo, p.w + 2, p.h))
    local dentro = {}
    for k in pairs(liquido) do
      local a, b = unkey(k)
      if corpo[key(a - 1, b)] and corpo[key(a + 1, b)] and corpo[key(a, b + 1)] then dentro[k] = true end
    end
    self:sombrear(dentro, conteudo)
    for k in pairs(dentro) do local a, b = unkey(k) if b == topo then self:px1(a, b, conteudo, 1) end end
  end
  local my = y + p.h - math.min(9, p.h - 2)
  self:riscar(x + 2, my, x + 2, my + 3, vidro, 1)
end
function Tela:lata(x, y, mat)
  self:por(L.uniao(L.ret(x, y + 2, 12, 9), L.elipse(x + 6, y + 2.5, 6, 2.5), L.elipse(x + 6, y + 10.5, 6, 2.5)), mat)
  self:chapa(L.elipse(x + 6, y + 2.5, 5, 1.6), mat, 4)
  self:riscar(x + 2, y + 1, x + 9, y + 1, mat, 1)
  self:riscar(x + 7, y + 5, x + 7, y + 11, mat, 4)
end
-- Selo: aro de 2 px e face rebaixada; o emblema 8x8 entra com tela:emblema em (8, 8).
function Tela:disco(mat, borda)
  self:por(borda or L.circ(12, 12, 9), mat)
  local face = L.circ(12, 12, 7)
  self:chapa(face, mat, 3)
  self:chapa(L.menos(face, L.circ(13, 13, 7)), mat, 4) -- sombra do aro em cima à esquerda
  self:chapa(L.menos(face, L.circ(11, 11, 7)), mat, 2)
end
function Tela:emblema(x, y, rows, mat)
  local m = L.rows(x, y, rows)
  for k in pairs(m) do
    local a, b = unkey(k)
    if not m[key(a + 1, b + 1)] then self:px1(a + 1, b + 1, mat, 2) end
  end
  self:chapa(m, mat, 4)
end
-- Lâmina com nervura: da base (x1,y1) à ponta (x2,y2), largura meio = larg.
function Tela:folha(x1, y1, x2, y2, larg, mat)
  local dx, dy = x2 - x1, y2 - y1
  local n = math.sqrt(dx * dx + dy * dy)
  local nx, ny = -dy / n * larg, dx / n * larg
  local mx, my = x1 + dx * 0.45, y1 + dy * 0.45
  self:por(L.poli({ x1, y1, mx + nx, my + ny, x2, y2, mx - nx, my - ny }), mat)
  self:riscar(math.floor(x1), math.floor(y1) - 1, math.floor(x1 + dx * 0.75), math.floor(y1 + dy * 0.75), mat, 4)
end
function Tela:papel(x, y, w, h, mat)
  self:por(L.menos(L.ret(x, y, w, h), L.poli({ x + w - 3, y, x + w, y, x + w, y + 3 })), mat)
  self:marca(x + w - 3, y, { 'e', 'ee', 'eee' }, mat)
  for i = 0, 2 do
    local yy = y + 4 + i * 3
    if yy < y + h - 1 then self:riscar(x + 2, yy, x + w - 3 - i % 2 * 2, yy, mat, 4) end
  end
end
function Tela:lamina(x1, y1, x2, y2, esp, mat)
  self:por(L.linha(x1, y1, x2, y2, esp), mat)
  self:riscar(math.floor(x1), math.floor(y1) - 1, math.floor(x2) - 1, math.floor(y2), mat, 1)
end
function Tela:pedra(pontos, mat)
  local m = L.poli(pontos)
  self:por(m, mat)
  local sx, sy, n = 0, 0, #pontos // 2
  for i = 1, #pontos, 2 do sx, sy = sx + pontos[i] / n, sy + pontos[i + 1] / n end
  self:riscar(math.floor(sx), math.floor(sy), math.floor(pontos[1]), math.floor(pontos[2]), mat, 2)
  self:riscar(math.floor(sx), math.floor(sy), math.floor(sx) + 3, math.floor(sy) + 3, mat, 4)
end
-- Cada prisma: { base x, base y, ponta x, ponta y, largura }.
function Tela:cristal(prismas, mat)
  for _, p in ipairs(prismas) do
    local x1, y1, x2, y2, w = table.unpack(p)
    local ax = x1 + (x2 - x1) * 0.7
    local ay = y1 + (y2 - y1) * 0.7
    local m = L.poli({ x1 - w / 2, y1, ax - w / 2, ay, x2, y2, ax + w / 2, ay, x1 + w / 2, y1 })
    self:por(m, mat)
    local esq = L.poli({ x1 - w / 2, y1, ax - w / 2, ay, x2, y2, x1, y1 })
    self:chapa(L.inter(m, esq), mat, 2)
    self:chapa(L.menos(m, esq), mat, 4)
    self:px1(math.floor(x2), math.floor(y2), mat, 1)
  end
end
function Tela:monte(x, y, mat)
  self:por(L.poli({ x, y + 9, x + 7, y, x + 9, y, x + 16, y + 9 }), mat)
  for _, g in ipairs({ { x + 4, y + 6 }, { x + 9, y + 3 }, { x + 11, y + 7 } }) do self:px1(g[1], g[2], mat, 1) end
  for _, g in ipairs({ { x - 2, y + 8 }, { x + 17, y + 8 }, { x + 14, y + 2 } }) do self:px1(g[1], g[2], mat, 3) end
end
function Tela:massa(cx, cy, r, mat)
  self:por(L.uniao(L.circ(cx, cy, r), L.circ(cx - r * 0.5, cy + 1, r * 0.7), L.circ(cx + r * 0.6, cy + 2, r * 0.6)), mat)
  self:riscar(math.floor(cx) - 1, math.floor(cy), math.floor(cx) + 2, math.floor(cy) + 1, mat, 4)
  self:riscar(math.floor(cx) - 1, math.floor(cy) + 1, math.floor(cx) + 1, math.floor(cy) + 2, mat, 2)
end
function Tela:pano(x, y, w, h, mat)
  self:por(L.ret(x, y, w, h, 1), mat)
  for _, d in ipairs({ w // 3, w * 2 // 3 }) do
    self:riscar(x + d, y + 1, x + d, y + h - 2, mat, 4)
    self:riscar(x + d + 1, y + 1, x + d + 1, y + h - 2, mat, 2)
  end
  for yy = y + 2, y + h - 3, 2 do for xx = x + 2, x + w - 3, 2 do self:px1(xx, yy, mat, 2) end end
end
function Tela:bastao(x1, y1, x2, y2, mat, esp)
  esp = esp or 4
  self:por(L.linha(x1, y1, x2, y2, esp), mat)
  self:chapa(L.circ(x2, y2, esp / 2 - 0.3), mat, 2)
end
function Tela:cordao(x, y, mat)
  self:riscar(x - 5, y, x, y + 4, mat, 2)
  self:riscar(x + 5, y, x, y + 4, mat, 3)
end
function Tela:engaste(forma, mat) self:por(forma, mat) end
-- Móvel em 3/4: topo claro, frente base, lado escuro. (x, y) = canto de cima à esquerda da frente; d = profundidade.
function Tela:caixa(x, y, w, h, d, mat)
  local frente = L.ret(x, y, w, h)
  local topo = L.poli({ x, y, x + d, y - d, x + w + d, y - d, x + w, y })
  local lado = L.poli({ x + w, y, x + w + d, y - d, x + w + d, y + h - d, x + w, y + h })
  self:por(L.uniao(frente, topo, lado), mat)
  self:chapa(frente, mat, 3)
  self:chapa(topo, mat, 2)
  self:chapa(lado, mat, 4)
  self:riscar(x, y, x + w - 1, y, mat, 1)
end
-- Faísca: 5 px em cruz, sem contorno (entra depois do contorno).
function Tela:faisca(x, y) self.faiscas[#self.faiscas + 1] = { x, y } end

-- ---------------------------------------------------------------- fechamento e conferência
local function caixaDe(px)
  local x1, y1, x2, y2 = 99, 99, -99, -99
  for k in pairs(px) do
    local x, y = unkey(k)
    x1, y1, x2, y2 = math.min(x1, x), math.min(y1, y), math.max(x2, x), math.max(y2, y)
  end
  return x1, y1, x2, y2
end
local function desloca(t, dx, dy)
  local px = {}
  for k, v in pairs(t.px) do local x, y = unkey(k) px[key(x + dx, y + dy)] = v end
  t.px = px
  for _, f in ipairs(t.faiscas) do f[1], f[2] = f[1] + dx, f[2] + dy end
end
local function contorna(t, abertoEmbaixo)
  local novos = {}
  for k in pairs(t.px) do
    if t.px[k].h ~= CONTORNO then
      local x, y = unkey(k)
      for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, -1 }, { 0, 1 } }) do
        if not (abertoEmbaixo and d[2] == 1) then
          local n = key(x + d[1], y + d[2])
          if not t.px[n] then novos[n] = true end
        end
      end
    end
  end
  for n in pairs(novos) do t.px[n] = { h = CONTORNO } end
end

-- Área lisa: qualquer quadrado 5x5 da mesma cor.
local function quebra(t, nome)
  for y = 0, t.w - 5 do for x = 0, t.w - 5 do
    local a = t.px[key(x, y)]
    if a then
      local lisa = true
      for dy = 0, 4 do for dx = 0, 4 do
        local b = t.px[key(x + dx, y + dy)]
        if not b or b.h ~= a.h then lisa = false end
      end end
      if lisa then problem(nome .. ': area lisa maior que 4x4 em ' .. x .. ',' .. y .. ' (' .. (a.m or 'contorno') .. ')') return end
    end
  end end
end
-- Material com 24 px ou mais e algum miolo 3x3 precisa dos 4 degraus (o tom de recorte conta por cor).
local function degraus(t, nome)
  local mats = {}
  for k, v in pairs(t.px) do
    if v.m then
      local e = mats[v.m] or { n = 0, cores = {}, miolo = false }
      mats[v.m] = e
      e.n, e.cores[v.h] = e.n + 1, true
      local x, y = unkey(k)
      local cheio = true
      for dy = -1, 1 do for dx = -1, 1 do
        local b = t.px[key(x + dx, y + dy)]
        if not b or b.m ~= v.m then cheio = false end
      end end
      if cheio then e.miolo = true end
    end
  end
  for m, e in pairs(mats) do
    local n = 0
    for _ in pairs(e.cores) do n = n + 1 end
    if e.n >= 24 and e.miolo and n < 4 then problem(nome .. ': material ' .. m .. ' com ' .. n .. ' degraus') end
  end
end

-- Aperta (ou estica) 1 linha/coluna por vez, sempre a mais parecida com a vizinha, até o desenho caber em 16..20.
local function ajusta(t)
  local function tamanho()
    local c = { px = {} }
    for k, v in pairs(t.px) do c.px[k] = v end
    contorna(c)
    local x1, y1, x2, y2 = caixaDe(c.px)
    return x2 - x1 + 1, y2 - y1 + 1
  end
  local function corta(eixo)
    local x1, y1, x2, y2 = caixaDe(t.px)
    local a, b = eixo == 1 and x1 or y1, eixo == 1 and x2 or y2
    local melhor, nota = nil, 1e9
    for i = a + 1, b - 1 do
      local d = 0
      for j = 0, 23 do
        local p = t.px[eixo == 1 and key(i, j) or key(j, i)]
        local q = t.px[eixo == 1 and key(i + 1, j) or key(j, i + 1)]
        if (p and p.h) ~= (q and q.h) then d = d + ((p and q) and 1 or 2) end
      end
      if d < nota then melhor, nota = i, d end
    end
    local px = {}
    for k, v in pairs(t.px) do
      local x, y = unkey(k)
      local i = eixo == 1 and x or y
      if i ~= melhor then
        if i > melhor then if eixo == 1 then x = x - 1 else y = y - 1 end end
        px[key(x, y)] = v
      end
    end
    t.px = px
    for _, f in ipairs(t.faiscas) do if f[eixo] > melhor then f[eixo] = f[eixo] - 1 end end
  end
  for _ = 1, 12 do
    local w, h = tamanho()
    if w > 20 then corta(1) elseif h > 20 then corta(2) else return end
  end
end

-- modo: 'obj' (base em y=21), 'centro' (24 px centrado), '12' (tipo de 12, contorno aberto embaixo).
function L.fechar(t, nome, modo)
  if t.w == 24 then
    ajusta(t)
    contorna(t)
    local x1, y1, x2, y2 = caixaDe(t.px)
    local w, h = x2 - x1 + 1, y2 - y1 + 1
    if w > 20 or h > 20 then problem(nome .. ': desenho ' .. w .. 'x' .. h .. ' maior que 20') end
    if math.max(w, h) < 16 then problem(nome .. ': desenho ' .. w .. 'x' .. h .. ' menor que 16') end
    local dy = modo == 'centro' and (24 - h) // 2 - y1 or 21 - y2
    desloca(t, (24 - w) // 2 - x1, dy)
    for _, f in ipairs(t.faiscas) do
      local x, y = f[1], f[2]
      for _, d in ipairs({ { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
        t.px[key(x + d[1], y + d[2])] = { h = d[1] == 0 and d[2] == 0 and M.veu[1] or M.veu[2] }
      end
    end
    for k, v in pairs(t.px) do
      local x, y = unkey(k)
      if x < 0 or y < 0 or x > 23 or y > 23 then problem(nome .. ': pixel fora do quadro') break end
      if v.h ~= CONTORNO and v.m and not (t.px[key(x + 1, y)] and t.px[key(x - 1, y)] and t.px[key(x, y + 1)] and t.px[key(x, y - 1)]) then
        problem(nome .. ': contorno aberto em ' .. x .. ',' .. y)
        break
      end
    end
  else
    -- traço de 1 px: pixel de preenchimento que não entra em nenhum bloco 2x2
    for k, v in pairs(t.px) do
      if v.h ~= CONTORNO then
        local x, y = unkey(k)
        local function f(a, b) local p = t.px[key(a, b)] return p and p.h ~= CONTORNO end
        local ok = false
        for _, d in ipairs({ { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } }) do
          if f(x + d[1], y) and f(x, y + d[2]) and f(x + d[1], y + d[2]) then ok = true end
        end
        if not ok then problem(nome .. ': traco de 1 px em ' .. x .. ',' .. y) end
      end
    end
    contorna(t, true)
    local x1, y1, x2, y2 = caixaDe(t.px)
    local w, h = x2 - x1 + 1, y2 - y1 + 1
    if w > 12 or h > 12 then problem(nome .. ': desenho ' .. w .. 'x' .. h .. ' maior que 12') end
    desloca(t, (12 - w) // 2 - x1, (12 - h) // 2 - y1)
  end
  quebra(t, nome)
  degraus(t, nome)
  return t
end

-- ---------------------------------------------------------------- saída e folha de contato
local function imagem(t)
  local img = Image(t.w, t.w)
  img:clear()
  for k, v in pairs(t.px) do
    local x, y = unkey(k)
    if x >= 0 and y >= 0 and x < t.w and y < t.w then img:drawPixel(x, y, cor(v.h)) end
  end
  return img
end
local function gravar(img, caminho)
  local s = Sprite(img.width, img.height)
  s:newCel(s.layers[1], 1, img, Point(0, 0))
  s:saveCopyAs(caminho)
  s:close()
end
local function iou(a, b)
  local i, u = 0, 0
  for k in pairs(a.px) do u = u + 1 if b.px[k] then i = i + 1 end end
  for k in pairs(b.px) do if not a.px[k] then u = u + 1 end end
  return i / u
end
local function mapa(img, f)
  local out = img:clone()
  for y = 0, out.height - 1 do for x = 0, out.width - 1 do
    local p = out:getPixel(x, y)
    if pc.rgbaA(p) > 0 then out:drawPixel(x, y, f(p)) end
  end end
  return out
end
local function fundo(nome, lado) -- nine-slice do kit2 esticado
  local src = Image { fromFile = KENOMA_ART .. 'ui/kit2/out/' .. nome .. '.png' }
  local b = nome == 'cell' and 3 or 4
  local d = Image(lado, lado)
  local function s(v, sn)
    if v < b then return v end
    if v >= lado - b then return sn - (lado - v) end
    return b + (v - b) * (sn - 2 * b) // (lado - 2 * b)
  end
  for y = 0, lado - 1 do for x = 0, lado - 1 do d:drawPixel(x, y, src:getPixel(s(x, src.width), s(y, src.height))) end end
  return d
end

-- Faixa antes/depois a 3x: o PNG de hoje em app/ (o _12 compara com o _8) ao lado do novo.
local function antesDepois(folha, pasta, lista)
  local dir = KENOMA_ART .. '../../app/assets/art/ui/' .. pasta .. '/'
  local pw, ph, gap = 52, 26, 4
  local cols = math.max(1, folha.width // 3 // (pw + gap))
  local bloco = Image(folha.width // 3, ((#lista + cols - 1) // cols) * (ph + gap) + gap)
  bloco:clear(cor('1e1830'))
  for n, a in ipairs(lista) do
    local x = gap + (n - 1) % cols * (pw + gap)
    local y = gap + (n - 1) // cols * (ph + gap)
    local velho = dir .. a[1]:gsub('_12$', '_8') .. '.png'
    for yy = y, y + ph - 1 do for xx = x, x + pw - 1 do bloco:drawPixel(xx, yy, cor('120e1a')) end end
    if app.fs.isFile(velho) then
      local v = Image { fromFile = velho }
      if v.width > v.height then v = Image(v, Rectangle(0, 0, v.height, v.height)) end
      bloco:drawImage(v, Point(x + 1 + (24 - v.width) // 2, y + 1 + (24 - v.height) // 2))
    end
    bloco:drawImage(a[3], Point(x + 27 + (24 - a[3].width) // 2, y + 1 + (24 - a[3].width) // 2))
  end
  local d = Image(folha.width, folha.height + bloco.height * 3)
  d:clear(cor('1e1830'))
  d:drawImage(folha, Point(0, 0))
  for y = 0, bloco.height * 3 - 1 do for x = 0, bloco.width * 3 - 1 do d:drawPixel(x, folha.height + y, bloco:getPixel(x // 3, y // 3)) end end
  return d
end

-- lista = { { nome, tela }, ... } na ordem da spec. Compara silhuetas, grava PNGs e a folha.
function L.entregar(pasta, lista, placa, cols)
  local out = BASE .. 'out/' .. pasta .. '/'
  app.fs.makeAllDirectories(out)
  for i, a in ipairs(lista) do
    for j = i + 1, #lista do
      local b = lista[j]
      if a[2].w == b[2].w then
        local v = iou(a[2], b[2])
        if v > 0.85 then problem(string.format('%s e %s: silhueta igual (IoU %.2f)', a[1], b[1], v)) end
      end
    end
    a[3] = imagem(a[2])
    gravar(a[3], out .. a[1] .. '.png')
  end
  local cel, gap = 28, 2
  local passo = cel + gap
  local linhas = (#lista + cols - 1) // cols
  local bw, bh = cols * passo + gap, linhas * passo + gap
  local logico = Image(bw, bh * 3)
  local tile = fundo(placa, cel)
  logico:clear(cor('1e1830'))
  local cinza = function(p)
    local v = math.floor(pc.rgbaR(p) * 0.299 + pc.rgbaG(p) * 0.587 + pc.rgbaB(p) * 0.114 + 0.5)
    return pc.rgba(v, v, v, 255)
  end
  local tcinza = mapa(tile, cinza)
  for y = bh * 2, bh * 3 - 1 do for x = 0, bw - 1 do logico:drawPixel(x, y, cor('ece6ff')) end end
  for n, a in ipairs(lista) do
    local x = gap + (n - 1) % cols * passo
    local y = gap + (n - 1) // cols * passo
    local o = (cel - a[3].width) // 2
    logico:drawImage(tile, Point(x, y))
    logico:drawImage(a[3], Point(x + o, y + o))
    logico:drawImage(tcinza, Point(x, y + bh))
    logico:drawImage(mapa(a[3], cinza), Point(x + o, y + bh + o))
    logico:drawImage(mapa(a[3], function() return cor(CONTORNO) end), Point(x + o, y + bh * 2 + o))
  end
  local folha = Image(bw * 3, bh * 3 * 3 + bh)
  folha:clear(cor('1e1830'))
  for y = 0, logico.height * 3 - 1 do for x = 0, folha.width - 1 do folha:drawPixel(x, y, logico:getPixel(x // 3, y // 3)) end end
  -- faixa 4: a 1x, três vezes mais icones por linha
  local porLinha = bw * 3 // passo
  for n, a in ipairs(lista) do
    local x = gap + (n - 1) % porLinha * passo
    local y = logico.height * 3 + gap + (n - 1) // porLinha * passo
    folha:drawImage(tile, Point(x, y))
    folha:drawImage(a[3], Point(x + (cel - a[3].width) // 2, y + (cel - a[3].width) // 2))
  end
  folha = antesDepois(folha, pasta, lista)
  gravar(folha, out .. 'folha.png')
  table.sort(problems)
  for _, p in ipairs(problems) do print('PROBLEMA ' .. p) end
  print(pasta .. ': ' .. #lista .. ' PNGs, ' .. #problems .. ' PROBLEMA')
end

return L
