-- Conjurador (M2.1): 24x24 nativo, camadas corpo/leds/glow, idle 4, andar 6, retrato 96x96 (4 quadros).
-- Olha para a direita (o código espelha). As solas (contorno) ficam na linha 23, como na matriz antiga.
-- Rodar: tools/art/rodar.sh tools/art/creatures/conjurador/build.lua
local ART = assert(KENOMA_ART, 'defina KENOMA_ART')
local DIR = ART .. 'creatures/conjurador/'
local K = dofile(DIR .. '_kit.lua')
local L = K.L
local RT = dofile(ART .. 'creatures/_retrato.lua')({ L = L })

local LEG = {
  A = '#1A1424',
  ['1'] = '#211C34', ['2'] = '#2D2744', ['3'] = '#3F385A', ['4'] = '#575080', ['5'] = '#7A73A6', -- pano
  F = '#141120', G = '#2B5053', H = '#3F7A78',                                                  -- rosto na sombra
  s = '#8E5E50', S = '#C08866', T = '#E2B08C',                                                  -- mao
  k = '#1B2236', K = '#46567A',                                                                 -- celular
  t = '#4E3836', u = '#75564A', U = '#9A7862',                                                  -- couro
  e = '#1D4548', p = '#22545A', q = '#357274', v = '#3A2E5A',                                   -- apagados
  R = '#9B7BFF', E = '#5FD3C6', P = '#5FD3C6', Q = '#A5EFE6', V = '#9B7BFF',                                   -- acesos
}
local LIGHTS = { E = { 'e', 'l' }, P = { 'p', 'l' }, Q = { 'q', 'l' }, V = { 'v', 'w' }, R = { '5', 'w' } }
-- A Máscara sem boca (M7): barro claro dentro do capuz; só cores novas, a silhueta não muda.
LEG.m, LEG.M, LEG.n, LEG.N, LEG.c = '#4A4450', '#7C7480', '#A9A2A4', '#D2CCC4', '#6FA8A2'
local MASK = { -- linhas 6..10 do HOOD, a partir da coluna 15
  'MMMnn',
  'MEnNE',
  'MnnN.',
  'MnnN.',
  'mccm.',
}

-- ---------------------------------------------------------------- mapa (24x24)
local HOOD = { -- linhas 1..11: a ponta do capuz cai para trás; a aba avança sobre o rosto
  '.........RR444..........',
  '.......RR44433322.......',
  '.....RR44323333322......',
  '....R4432133444432......',
  '...R44333321324411114...',
  '..R443323433241FFFFF4...',
  '..443.23433241FFEFFE2...',
  '..33..23433241FFFFF2....',
  '..2....3433241FFFFF1....',
  '.......43332411GHHG.....',
  '.......3432133222.......',
}
local TORSO = { -- linhas 12..19 (as 3 de baixo balançam): ombro estreito, barra aberta
  '......54321333Vt........',
  '.....54332133243t.......',
  '.....543213324332t......',
  '....54321332433212......',
  '....543213324332132.....',
  '...5432133243321332.....',
  '..543213321433213321....',
  '.432121321322132222 1...',
}
TORSO[8] = '.4321213213221322221....'
local ARM = { -- linhas 13..18, a partir da coluna 9 (manga, punho)
  '.554.....',
  '55433....',
  '443332...',
  '.2233344.',
  '..1223332',
  '....11221',
}
local PHONE = { -- o celular, de pe na mao, solto do capuz
  'KKKKK',
  'kPPPk',
  'kPQPk',
  'kPQPk',
  'kPPPk',
  'kPPPk',
  'kkkkk',
}
local HAND = { -- mao por baixo, o polegar na frente da tela
  'T....',
  'TS...',
  'sTSSs',
  '.ssss',
}
-- pernas: linhas 19..22 (a 19 fica por tras da barra)
local LEGS = {
  stand = { '......22....22..........', '......21....21..........', '......tu....tu..........', '.....ttuU...ttuU........' },
  wide = { '.....22......22.........', '....21........21........', '...tu..........tu.......', '..ttu..........ttuU.....' },
  mid = { '......22....22..........', '.....21......21.........', '....tuU......tu.........', '.............ttuU.......' },
  pass = { '........22.22...........', '.......1tu21............', '......ttu.tu............', '..........ttuU..........' },
  wideB = { '.....21......22.........', '....12........21........', '...tu..........tu.......', '..ttu..........ttuU.....' },
  midB = { '......22....22..........', '.....21......21.........', '.....tu......tuU........', '....ttuU................' },
  passB = { '........22.22...........', '........21tu1...........', '.........tuttu..........', '........ttuU............' },
}

local function shift(rows, dx) -- desloca linhas inteiras
  local o = {}
  for i, r in ipairs(rows) do
    local d = dx[i] or 0
    if d > 0 then r = string.rep('.', d) .. r:sub(1, #r - d) elseif d < 0 then r = r:sub(1 - d) .. string.rep('.', -d) end
    o[i] = r
  end
  return o
end

-- o: dy (cabeça e ombros), arm (dy da mão e do celular), hem (dx das 3 linhas de baixo), legs, lean, flick
local function frame(o)
  local g = L.grid(24, 24)
  local dy, hem = o.dy or 0, o.hem or 0
  L.put(g, 0, 19, LEGS[o.legs or 'stand'])
  L.put(g, 0, 12 + dy, shift(TORSO, { [6] = hem > 0 and 0 or hem, [7] = hem, [8] = hem }))
  if dy < 0 then L.put(g, 0, 19, { shift({ TORSO[8] }, { hem })[1] }) end
  L.put(g, 0, 1 + dy + (o.head or 0), HOOD)
  if o.mask then L.put(g, 15, 6 + dy + (o.head or 0), MASK) end
  local ad = o.arm or 0
  L.put(g, 10, 14 + ad, ARM)
  L.put(g, 18, 11 + ad, PHONE)
  L.put(g, 17, 16 + ad, HAND)
  -- reflexo do celular no pano e no queixo
  L.set(g, 16, 17 + ad, 'H', '12345')
  L.set(g, 14, 19 + ad, 'G', '12345')
  if o.flick then -- a tela passa o conteúdo
    L.set(g, 20, 13 + ad, 'P', 'Q'); L.set(g, 20, 14 + ad, 'P', 'Q')
    L.set(g, 20, (o.flick % 4) + 12 + ad, 'Q', 'P'); L.set(g, 21, (o.flick % 4) + 12 + ad, 'Q', 'P')
  end
  L.outline(g, 'A')
  return K.split(g, LIGHTS)
end

local function sets(mask)
  local function f(o) o.mask = mask; return frame(o) end
  local idle = { -- a barra e a mao fora de fase
    f { arm = 0, hem = 0, flick = 0 },
    f { arm = 0, hem = -1, flick = 1 },
    f { arm = 1, hem = -1, flick = 2 },
    f { arm = 1, hem = 0, flick = 3 },
  }
  local walk = {
    f { legs = 'wide', dy = 0, arm = 0, hem = -1 },
    f { legs = 'mid', dy = -1, arm = 0, hem = 0, flick = 1 },
    f { legs = 'pass', dy = -1, arm = -1, hem = 1 },
    f { legs = 'wideB', dy = 0, arm = 0, hem = 0, flick = 2 },
    f { legs = 'midB', dy = -1, arm = 0, hem = -1 },
    f { legs = 'passB', dy = -1, arm = -1, hem = 0, flick = 3 },
  }
  return { { name = 'idle', fps = 6, frames = idle }, { name = 'walk', fps = 10, frames = walk } }
end
K.save(DIR .. 'conjurador', LEG, sets(false))
K.save(DIR .. 'conjurador_mascara', LEG, sets(true))

-- ---------------------------------------------------------------- retrato (96x96)
local function portrait(f, mask)
  local g = L.grid(96, 96)
  local bob = ({ 0, 1, 1, 0 })[f]
  local arm = ({ 0, 0, 1, 1 })[f]
  local function P(pts, c, dy, mask)
    local o = {}
    for i, p in ipairs(pts) do o[i] = { p[1], p[2] + (dy or 0) } end
    K.poly(g, o, c, mask)
  end
  local function S(pts, r0, r1, c, dy)
    local o = {}
    for i, p in ipairs(pts) do o[i] = { p[1], p[2] + (dy or 0) } end
    K.stroke(g, o, r0, r1, c)
  end
  -- ombros e capa (vão até a borda de baixo, com 1 px de folga)
  P({ { 24, 50 }, { 58, 52 }, { 72, 66 }, { 78, 95 }, { 4, 95 }, { 8, 72 }, { 15, 58 } }, '3')
  -- capuz: ponta caída para trás
  P({ { 7, 42 }, { 12, 24 }, { 24, 10 }, { 40, 4 }, { 55, 7 }, { 66, 16 }, { 71, 28 }, { 68, 33 }, { 66, 52 }, { 57, 62 },
    { 40, 66 }, { 22, 62 }, { 13, 55 }, { 5, 57 } }, '3', bob)
  -- degraus do pano: três dobras (luz, meio, sombra) que descem da ponta
  S({ { 39, 7 }, { 22, 18 }, { 15, 34 }, { 14, 48 } }, 3, 1.5, '4', bob)
  S({ { 42, 10 }, { 27, 22 }, { 22, 38 }, { 23, 58 } }, 2, 1, '1', bob)
  S({ { 45, 9 }, { 32, 21 }, { 28, 36 }, { 30, 57 } }, 2.5, 1, '4', bob)
  S({ { 50, 8 }, { 38, 18 }, { 34, 30 } }, 1.5, 0.5, '2', bob)
  S({ { 9, 48 }, { 12, 53 }, { 24, 60 } }, 2, 1, '2', bob)
  -- aba do capuz: a borda dobrada em volta da abertura
  P({ { 36, 30 }, { 45, 17 }, { 58, 15 }, { 68, 22 }, { 71, 32 }, { 67, 33 }, { 66, 50 }, { 58, 60 }, { 46, 62 },
    { 37, 52 } }, '4', bob)
  P({ { 40, 31 }, { 48, 21 }, { 58, 19 }, { 66, 26 }, { 66, 32 }, { 64, 49 }, { 57, 57 }, { 47, 58 }, { 41, 49 } }, '1', bob)
  -- o vazio do rosto
  P({ { 43, 33 }, { 50, 25 }, { 59, 24 }, { 64, 31 }, { 63, 47 }, { 57, 55 }, { 49, 55 }, { 44, 47 } }, 'F', bob)
  if mask then
    -- a máscara: barro claro com 2 px de vão em volta, a sombra embaixo à direita e a quina em cima à esquerda
    P({ { 46, 34 }, { 51, 28 }, { 58, 27 }, { 62, 32 }, { 61, 46 }, { 56, 53 }, { 50, 53 }, { 46, 46 } }, 'n', bob)
    S({ { 61, 33 }, { 60, 45 }, { 55, 51 } }, 1.2, 1.2, 'M', bob)
    S({ { 47, 34 }, { 51, 29 }, { 57, 28 } }, 0.5, 0.5, 'N', bob)
    P({ { 49, 49 }, { 59, 49 }, { 56, 53 }, { 50, 53 } }, 'c', bob)
    for _, x in ipairs({ { 49, 55 }, { 58, 63 } }) do -- cada olho com 1 px de vão em volta
      P({ { x[1], 39 }, { x[2], 39 }, { x[2], 43 }, { x[1], 43 } }, 'F', bob)
    end
    S({ { 46, 40 }, { 43, 40 } }, 0.5, 0.5, 'u', bob)
  else
    -- queixo e nariz pegando a luz de baixo
    P({ { 50, 50 }, { 56, 49 }, { 61, 47 }, { 57, 54 }, { 52, 54 } }, 'G', bob)
    S({ { 53, 52 }, { 57, 52 } }, 0.5, 0.5, 'H', bob)
    S({ { 58, 42 }, { 60, 45 }, { 58, 46 } }, 0.5, 0.5, 'G', bob)
    S({ { 54, 48 }, { 58, 48 } }, 0.5, 0.5, 'G', bob)
  end
  -- olhos: duas fendas pequenas
  for _, x in ipairs({ { 50, 54 }, { 59, 62 } }) do -- pálpebra pesada: em cima apagado, embaixo aceso
    P({ { x[1], 40 }, { x[2], 40 }, { x[2], 41 }, { x[1], 41 } }, 'H', bob)
    P({ { x[1], 41 }, { x[2], 41 }, { x[2], 42 }, { x[1], 42 } }, 'E', bob)
  end
  -- alça de couro cruzando o peito e o fecho do Véu
  S({ { 27, 66 }, { 40, 76 }, { 52, 95 } }, 3, 3, 'u', 0)
  S({ { 25, 68 }, { 38, 78 }, { 48, 95 } }, 0.5, 0.5, 't', 0)
  S({ { 30, 65 }, { 42, 74 }, { 55, 94 } }, 0.5, 0.5, 'U', 0)
  -- dobras da capa
  S({ { 20, 64 }, { 16, 80 }, { 16, 95 } }, 1.5, 2.5, '1', 0)
  S({ { 23, 66 }, { 21, 82 }, { 22, 95 } }, 1, 2, '4', 0)
  S({ { 33, 70 }, { 30, 84 }, { 34, 95 } }, 0.5, 2, '2', 0)
  K.ellipse(g, 35, 63 + bob, 4, 4, 't')
  P({ { 35, 60 }, { 38, 63 }, { 35, 66 }, { 32, 63 } }, 'V', bob)
  -- braço que segura o celular
  S({ { 43, 69 }, { 50, 85 }, { 66, 83 }, }, 7, 6, '2', arm)
  S({ { 45, 65 }, { 52, 79 }, { 68, 77 } }, 4, 3.5, '4', arm)
  S({ { 50, 84 }, { 60, 86 }, { 68, 84 } }, 1, 1, '1', arm)
  S({ { 66, 76 }, { 68, 87 } }, 2, 2, 't', arm)
  S({ { 67, 76 }, { 69, 86 } }, 0.5, 0.5, 'U', arm)
  -- celular (inclinado) e mão
  P({ { 69, 43 }, { 89, 45 }, { 85, 81 }, { 66, 79 } }, 'k', arm)
  P({ { 69, 43 }, { 89, 45 }, { 88.8, 47 }, { 69, 45 } }, 'K', arm)
  P({ { 87, 46 }, { 89, 46 }, { 85, 81 }, { 83, 80 } }, 'K', arm)
  P({ { 70, 47 }, { 87, 48 }, { 83, 77 }, { 67, 76 } }, 'P', arm)
  P({ { 73, 54 }, { 82, 55 }, { 80, 70 }, { 71, 69 } }, 'Q', arm)
  for i = 0, 2 do
    local y = 56 + ((i * 6 + f * 2) % 14)
    S({ { 72, y }, { 80, y + 1 } }, 0.5, 0.5, i == 1 and 'Q' or 'p', arm)
  end
  S({ { 67, 82 }, { 74, 84 }, { 82, 80 } }, 5, 4, 'S', arm)
  S({ { 68, 78 }, { 68, 68 }, { 72, 65 } }, 3, 2, 'S', arm)          -- polegar
  for i = 0, 2 do                                                    -- dedos dobrados na borda de lá
    S({ { 83, 63 + i * 5 }, { 86, 64 + i * 5 } }, 2.2, 1.8, 'S', arm)
    S({ { 82, 66 + i * 5 }, { 87, 66 + i * 5 } }, 0.5, 0.5, 's', arm)
  end
  S({ { 71, 66 }, { 70, 74 }, { 73, 80 } }, 0.5, 0.5, 's', arm)
  S({ { 67, 69 }, { 66, 77 } }, 0.5, 0.5, 'T', arm)
  S({ { 71, 65 }, { 73, 66 } }, 0.5, 0.5, 'T', arm)
  -- volume, pano em fios (não em hachura), couro com poro
  local ramps = { { '12345', RT.tex.fur(0.35, 1, 0.07, 12) }, { 'tuU', RT.tex.pit(0.5, 6) }, { 'sST' } }
  if mask then ramps[#ramps + 1] = { 'mMnN', RT.tex.pit(0.12, 5) } end
  RT.relight(g, { dither = 0.3, lights = 'PQ', lw = 0.12, R = 16, blur = 1, ramps = ramps })
  if mask then S({ { 57, 36 }, { 57, 46 } }, 0.5, 0.5, 'N', bob) end -- a aresta do nariz (depois do relight)
  if mask then -- abaixo dos olhos o barro segue inteiro: nenhum poro na sombra
    for y = 43 + bob, 55 do for x = 0, 95 do if g[y][x] == 'm' then g[y][x] = 'M' end end end
  end
  -- reflexo do celular no pano, na manga e na aba
  for y = 0, 95 do for x = 0, 95 do
    local c = g[y][x]
    local d = math.sqrt((x - 77) ^ 2 + (y - 62 - arm) ^ 2)
    local edge = L.get(g, x + 1, y) == '.' or L.get(g, x + 2, y) == '.' or L.get(g, x + 1, y) == 'k'
    if ('2345'):find(c, 1, true) and edge and d < 38 then g[y][x] = d < 26 and 'H' or 'G' end
  end end
  L.outline(g, 'A')
  return K.split(g, LIGHTS)
end
for name, mask in pairs({ conjurador = false, conjurador_mascara = true }) do
  local frames = { portrait(1, mask), portrait(2, mask), portrait(3, mask), portrait(4, mask) }
  K.save(DIR .. name, LEG, { { name = 'portrait', fps = 6, frames = frames } }, DIR .. name .. '_portrait.aseprite')
end

local f = assert(io.open(DIR .. 'conjurador_anims.json', 'w'))
f:write('{\n  "frame": 24,\n  "anims": { "idle": { "frames": 4, "fps": 6 }, "walk": { "frames": 6, "fps": 10 } },\n'
  .. '  "portrait": { "frame": 96, "frames": 4, "fps": 6 }\n}\n')
f:close()
print('ok conjurador')
