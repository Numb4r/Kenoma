-- Familiar (M2.1): o mesmo fiapo em gota com olhos, agora feito de fios do Véu enrolados. Quatro formas (neutro,
-- sealer, technomancer, shaman), 24x24 com idle de 4 quadros e retrato de 96 (4 quadros). Olha para a direita.
-- O mapa e o retrato saem do mesmo gerador, em coordenadas de 24 (s = 1 ou 4), sempre no pixel.
-- Rodar: tools/art/rodar.sh tools/art/creatures/familiar/build.lua
local ART = assert(KENOMA_ART, 'defina KENOMA_ART')
local DIR = ART .. 'creatures/familiar/'
local K = dofile(ART .. 'creatures/conjurador/_kit.lua')
local L = K.L

local BASE = { A = '#1A1424', D = '#17122A', d = '#221A3A', T = '#E8E4F4', t = '#8C85A8',
  m = '#565C70', M = '#8A92A8', g = '#2F4C30', G = '#4A7444', h = '#7CA664' }
local FORMS = {
  -- ramp: 8 degraus (o mapa usa 1,2,3,4,6,8); eye = { miolo, borda, apagado }; fil = { aceso, apagado }
  neutro = { ramp = { '#271F42', '#332956', '#41356C', '#534486', '#66549F', '#7C69B8', '#9986D0', '#BFB0E8' },
    eye = { '#A5EFE6', '#5FD3C6', '#1D4548' }, fil = { '#B8A0FF', '#3A2E5A', '#E6DCFF' } },
  sealer = { ramp = { '#261F42', '#322956', '#40356C', '#524486', '#65549F', '#7B69B8', '#9886D0', '#BEB0E8' },
    eye = { '#A5EFE6', '#5FD3C6', '#1D4548' }, fil = { '#F4EEE0', '#4A4458', '#FFFFFF' } },
  technomancer = { ramp = { '#14292F', '#1B383D', '#234A4D', '#2C5F60', '#387672', '#499087', '#6BB0A5', '#A4D8CD' },
    eye = { '#FFFFFF', '#E8E4F4', '#4A5668' }, fil = { '#7EF0E0', '#1D4548', '#D9FFF6' } },
  shaman = { ramp = { '#2A2220', '#3A2C26', '#4D3A30', '#63493B', '#7A5B48', '#927158', '#B09076', '#D6BCA2' },
    eye = { '#A5EFE6', '#5FD3C6', '#1D4548' }, fil = { '#FFA060', '#5A2E1E', '#FFD9B0' } },
}
local ORDER = { 'neutro', 'sealer', 'technomancer', 'shaman' }
local RAMP8, RAMP6 = '12345678', '123468'

local function legend(f)
  local leg = {}
  for k, v in pairs(BASE) do leg[k] = v end
  for i = 1, 8 do leg[tostring(i)] = f.ramp[i] end
  leg.E, leg.F, leg.e = f.eye[1], f.eye[2], f.eye[3]
  leg.W, leg.v = f.fil[1], f.fil[2]
  leg.Y, leg.n = f.fil[3], '#1F1836'
  leg.R = f.fil[1]
  return leg
end
local LIGHTS = { E = { 'e', 'l' }, F = { 'e', 'l' }, W = { 'v', 'w' }, Y = { 'v', 'w' }, R = { '6', 'w' } }

-- o: ph (fase dos fios), dy (cabeça), tail (desvio x da ponta), tend (fio solto), glint
local function draw(form, s, o)
  local n = 24 * s
  local g = L.grid(n, n)
  local portrait = s > 1
  local ramp = portrait and RAMP8 or RAMP6
  local dy, sway, tend = o.dy, o.tail, o.tend
  local function S(x, y) return { x * s, y * s } end
  -- silhueta: cabeça, cauda afinando para a direita, um fio solto atrás
  local mask = L.grid(n, n)
  K.ellipse(mask, 11.6 * s, (9 + dy) * s, 7.6 * s, 7.6 * s, '#')
  K.stroke(mask, { S(11.6, 12 + dy), S(13.2, 16.6 + dy), S(15.6 + sway * 0.5, 19.6), S(18.6 + sway, 21) }, 5.6 * s, 0.5 * s, '#')
  K.stroke(mask, { S(6, 12 + dy), S(4.4 + tend * 0.4, 15.5 + dy), S(5.4 + tend, 18.4) }, 1.5 * s, 0.4 * s, '#')
  if portrait then -- fiapos finos que só cabem em 96
    K.stroke(mask, { S(8, 3.4 + dy), S(5, 2.2 + dy), S(3 + tend * 0.6, 3.6 + dy) }, 1.1 * s, 0.2 * s, '#')
    K.stroke(mask, { S(10, 15 + dy), S(9 + tend * 0.4, 19), S(11 + tend, 21.6) }, 1.0 * s, 0.2 * s, '#')
  end
  -- corpo: volume de esfera (luz de cima à esquerda) com os fios em espiral por cima
  for y = 0, n - 1 do for x = 0, n - 1 do
    if mask[y][x] == '#' then
      local u, v = (x + 0.5) / s, (y + 0.5) / s - dy
      local nx, ny = (u - 11.6) / 8, (v - 9.5) / 9
      local light = -(nx * 0.62 + ny * 0.78)
      local r = math.sqrt(nx * nx + (ny + 0.1) ^ 2)
      local phi = math.atan(v - 8, u - 13)
      local coil = 3 * phi + r * 6.2 - o.ph
      if v > 13 then coil = (u * 0.75 - v * 0.35) * 2.1 - o.ph end -- na cauda os fios correm para a ponta
      local band = math.sin(coil)
      local val = 0.47 + 0.36 * light + 0.2 * band
      if portrait then
        val = val + 0.09 * math.sin(coil * 3 + 1.7) + ((K.hash(math.floor(coil * 9), math.floor(r * 26), 5) % 100) / 100 - 0.5) * 0.12
      end
      local i = math.floor(math.max(0, math.min(0.999, val)) * #ramp) + 1
      g[y][x] = ramp:sub(i, i)
    end
  end end
  -- luz de recorte em cima à esquerda e núcleo de sombra embaixo à direita
  local rim, core = portrait and 2 or 1, portrait and 4 or 1
  local edge = {}
  for y = 0, n - 1 do for x = 0, n - 1 do
    if mask[y][x] == '#' then
      if L.get(mask, x - rim, y - rim) == '.' then edge[#edge + 1] = { x, y, (not portrait and x < 11 and y < 8) and 'R' or ramp:sub(#ramp - 1, #ramp - 1) }
      elseif L.get(mask, x + core, y + core) == '.' then edge[#edge + 1] = { x, y, ramp:sub(1, 1) } end
    end
  end end
  for _, p in ipairs(edge) do g[p[2]][p[1]] = p[3] end
  if portrait then
    for y = 0, n - 1 do for x = 0, n - 1 do
      if mask[y][x] == '#' and L.get(mask, x + 2, y + 2) == '.' then g[y][x] = 'n' end
    end end
  end
  -- a cavidade do rosto (fenda irregular entre os fios) e os olhos (1 x 2 no mapa)
  if portrait then
    local function P(pts, c, mask_) local q = {}; for i, p in ipairs(pts) do q[i] = S(p[1], p[2] + dy) end; K.poly(g, q, c, mask_) end
    P({ { 8.8, 9.6 }, { 11, 7.4 }, { 13.4, 7.8 }, { 15.4, 7 }, { 18.6, 8.6 }, { 17.8, 9.6 }, { 19, 10.8 }, { 16.4, 12.6 },
      { 13.8, 12 }, { 11.6, 13.2 }, { 11, 11.6 } }, 'd', RAMP8)
    P({ { 9.8, 9.8 }, { 11.4, 8.2 }, { 13.6, 8.8 }, { 15.6, 7.9 }, { 17.9, 8.9 }, { 16.8, 9.8 }, { 18, 10.7 }, { 16, 11.9 },
      { 13.6, 11.3 }, { 11.9, 12.3 }, { 11.4, 11 } }, 'D', 'd' .. RAMP8)
    K.stroke(g, { S(9, 7.6 + dy), S(11.2, 8.4 + dy), S(12.6, 9.4 + dy) }, 1.6, 0.5, '6')
    for _, ex in ipairs({ 11.3, 15.6 }) do
      K.ellipse(g, (ex + 0.5) * s, (10.2 + dy) * s, 0.5 * s, 0.95 * s, 'F')
      K.ellipse(g, (ex + 0.4) * s, (9.8 + dy) * s, 0.22 * s, 0.45 * s, 'E')
    end
  else
    L.put(g, 9, 8 + dy, { '..dd..dd..', '.dDDddDDd.', 'dDDDDDDDd.', '..dDDd.d..' })
    for _, ex in ipairs({ 11, 15 }) do L.set(g, ex, 9 + dy, 'E'); L.set(g, ex, 10 + dy, 'F') end
  end
  -- o filamento aceso: um fio que sai do peito e desce pela cauda (um brilho corre por ele)
  local fil = L.grid(n, n)
  local function thread(pts, r0, r1)
    local q = {}
    for i, p in ipairs(pts) do q[i] = S(p[1], p[2]) end
    K.stroke(fil, q, r0, r1, '#')
  end
  thread({ { 7, 13 }, { 8.6, 14.6 }, { 10.6, 15.3 }, { 12.6, 15.8 }, { 13.8, 17.2 }, { 14.8, 18.8 }, { 15.8 + sway * 0.6, 19.8 } },
    portrait and 1.4 or 0.5, portrait and 0.5 or 0.5)
  if portrait then
    thread({ { 10.6, 15.3 }, { 11.2, 17.2 }, { 12.6, 18.8 } }, 0.9, 0.4)
    thread({ { 6.2, 10.6 }, { 5.8, 8 }, { 6.8, 5.8 }, { 9, 4.4 } }, 0.4, 0.9)
    thread({ { 4.6 + tend * 0.4, 14.6 }, { 5 + tend * 0.7, 16.8 } }, 0.8, 0.4)
  end
  for y = 0, n - 1 do for x = 0, n - 1 do
    if fil[y][x] == '#' and mask[y][x] == '#' then
      g[y][x] = (portrait and ((x + y) // 5 + o.i) % 4 == 0) and 'Y' or 'W'
    end
  end end
  local rr = portrait and 3 or 1
  for y = 0, n - 1 do for x = 0, n - 1 do -- o corpo junto da luz desce para o degrau escuro
    local c = g[y][x]
    if ramp:find(c, 1, true) and c ~= '.' then
      local near = false
      for j = -rr, rr do for i = -rr, rr do
        local q = L.get(g, x + i, y + j)
        if math.abs(i) + math.abs(j) <= rr and (q == 'W' or q == 'Y') then near = true end
      end end
      if near then g[y][x] = ramp:sub(math.max(1, ramp:find(c, 1, true) - 3), math.max(1, ramp:find(c, 1, true) - 3)) end
    end
  end end
  -- o acessório da escola
  local function line(pts, r, c) local q = {}; for i, p in ipairs(pts) do q[i] = S(p[1], p[2] + dy) end; K.stroke(g, q, r, r, c) end
  if form == 'technomancer' then
    if portrait then
      line({ { 15.4, 2.8 }, { 17, 1.4 }, { 19.6, 1.2 } }, 1.5, 'm'); line({ { 15.3, 2.5 }, { 16.9, 1.1 }, { 19.4, 0.9 } }, 0.5, 'M')
      K.ellipse(g, 15.4 * s, (3 + dy) * s, 1.1 * s, 0.7 * s, 'm')
      K.ellipse(g, 20.3 * s, (1.3 + dy) * s, 0.9 * s, 0.9 * s, 'W')
    else
      L.set(g, 15, 2 + dy, 'm'); L.set(g, 16, 1 + dy, 'M'); L.set(g, 17, 1 + dy, 'm'); L.set(g, 18, 1 + dy, 'W')
    end
  elseif form == 'shaman' then
    if portrait then
      -- galho seco em forquilha, com um filete de luz e uma folha só
      line({ { 8.6, 3 }, { 8, 1.6 } }, 1.4, '3')
      line({ { 8, 1.6 }, { 6.4, 0.6 }, { 5.2, 0.5 } }, 1.2, '3')
      line({ { 8, 1.6 }, { 9.4, 0.5 } }, 1.2, '3')
      line({ { 8.3, 2.9 }, { 7.7, 1.5 } }, 0.5, '6')
      line({ { 7.7, 1.4 }, { 6.3, 0.35 }, { 5.2, 0.25 } }, 0.5, '6')
      line({ { 7.8, 1.3 }, { 9.2, 0.25 } }, 0.5, '6')
      local leaf = {}
      for i, p in ipairs({ { 5.4, 0.4 }, { 4.4, 0.2 }, { 3.5, 0.8 }, { 3.3, 1.5 }, { 4.4, 1.5 } }) do leaf[i] = S(p[1], p[2] + dy) end
      K.poly(g, leaf, 'G')
      line({ { 3.5, 1.3 }, { 5.2, 0.55 } }, 0.5, 'h')
    else
      L.put(g, 2, 0 + dy, { 'h4...4.', '..4.4..', '...4...', '...2...' })
    end
  elseif form == 'sealer' then
    -- pontos de costura atravessando o alto da cabeça em diagonal, o fio claro com os furos
    if portrait then
      local pts = { { 5.2, 10.4 }, { 7.4, 9.6 }, { 6.8, 7.4 }, { 9.2, 7 }, { 9, 4.8 }, { 11.6, 4.8 }, { 11.8, 2.6 } }
      line(pts, 0.8, 'T')
      for _, p in ipairs(pts) do K.ellipse(g, p[1] * s, (p[2] + dy) * s, 0.45 * s, 0.45 * s, 't') end
      line({ { 5.2, 10.4 }, { 3.4, 11.2 }, { 2.8 + tend * 0.5, 13.2 } }, 0.5, 'T')
      line({ { 4.6, 9.6 }, { 1.2, 6.2 } }, 1.0, 'T'); line({ { 4.8, 9.9 }, { 1.5, 6.6 } }, 0.5, 'M')
    else
      for i, p in ipairs({ { 6, 10 }, { 6, 7 }, { 8, 5 }, { 10, 3 }, { 7, 9 }, { 7, 8 }, { 7, 7 }, { 8, 7 }, { 8, 6 }, { 9, 5 }, { 10, 5 }, { 10, 4 } }) do
        L.set(g, p[1], p[2] + dy, i <= 4 and 't' or 'T')
      end
      -- sombra do fio: sem ela o ponto claro some no alto iluminado da cabeça
      for _, p in ipairs({ { 7, 10 }, { 8, 9 }, { 9, 7 }, { 9, 8 }, { 10, 6 }, { 11, 5 }, { 11, 3 } }) do L.set(g, p[1], p[2] + dy, 'n', RAMP8) end
      -- a agulha saindo da cabeça, puxando a costura
      L.set(g, 1, 6 + dy, 'M')
      for i = 2, 4 do L.set(g, i, 5 + i + dy, 'T') end
    end
  end
  L.outline(g, 'A')
  return K.split(g, LIGHTS)
end

local IDLE = { -- sem subir em bloco: os fios giram, a cauda e o fio solto em tempos diferentes
  { i = 0, ph = 0.0, dy = 0, tail = 0, tend = 0 },
  { i = 1, ph = 0.45, dy = 0, tail = -1, tend = 0 },
  { i = 2, ph = 0.9, dy = 0, tail = -1, tend = 1 },
  { i = 3, ph = 0.45, dy = 0, tail = 0, tend = 1 },
}
for _, form in ipairs(ORDER) do
  local leg = legend(FORMS[form])
  local m, p = {}, {}
  for i, o in ipairs(IDLE) do m[i] = draw(form, 1, o); p[i] = draw(form, 4, o) end
  local base = DIR .. 'familiar_' .. form
  K.save(base, leg, { { name = 'idle', fps = 6, frames = m } })
  K.save(base, leg, { { name = 'portrait', fps = 6, frames = p } }, base .. '_portrait.aseprite')
end
local f = assert(io.open(DIR .. 'familiar_anims.json', 'w'))
f:write('{\n  "frame": 24,\n  "forms": ["neutro", "sealer", "technomancer", "shaman"],\n'
  .. '  "anims": { "idle": { "frames": 4, "fps": 6 } },\n  "portrait": { "frame": 96, "frames": 4, "fps": 6 }\n}\n')
f:close()
print('ok familiar')
