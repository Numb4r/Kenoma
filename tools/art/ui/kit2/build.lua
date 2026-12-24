-- Kenoma 1.0: o "Kit completo" da interface na escala nova (1 px de arte = 2 dp). Spec: docs/art/estilo-ui.md,
-- "Direção do lançamento". Grade, moldura, conferência e folha vêm de ../kit/build.lua; o kit de 3 dp não muda.
-- Rodar: tools/art/rodar.sh tools/art/ui/kit2/build.lua
local BASE = '/home/yuri/Documentos/kenoma/tools/art/ui/kit2/'
local OUT = BASE .. 'out/'
app.fs.makeAllDirectories(OUT)
local pc = app.pixelColor
local problems = {}
local function problem(s) problems[#problems + 1] = s end

local function hex(h)
  return pc.rgba(tonumber(h:sub(1, 2), 16), tonumber(h:sub(3, 4), 16), tonumber(h:sub(5, 6), 16), 255)
end
-- C é o ciano do sinal; 1/3 Essência; 7/8/9 neutros; F/G a face e a lateral do botão principal.
local UI = {
  O = '1a1424', D = '120e1a', P = '1e1830', B = '2a2240', L = '3d3357', H = '56507a',
  V = '9b7bff', T = 'a5efe6', U = 'c9b8ff', C = '5fd3c6', t = '2e8f86', Z = 'ff7a45', W = 'ece6ff',
  ['1'] = 'ffb08a', ['3'] = 'c2542a', ['7'] = 'ffffff', ['8'] = 'd6d2de', ['9'] = '9c98a8', F = '45378a', G = '32286a',
}
local allowed = {}
for _, h in pairs(UI) do allowed[hex(h)] = true end
-- As cores de qualidade dos pontos (build_ui.lua), aceitas só em dot_*.
local DOTS = { dot_common = { 'd4d2dc', 'a3a7b3', '6a707f' }, dot_good = { 'a5efe6', '5fd3c6', '2e8f86' }, dot_perfect = { 'fff3b0', 'f2d15a', 'b8922e' } }

-- ---------------------------------------------------------------- grade
local function new(w, h) return { w = w, h = h, px = {} } end
local function set(s, x, y, ch)
  if x >= 0 and x < s.w and y >= 0 and y < s.h then s.px[y * s.w + x] = ch and ch ~= '.' and hex(UI[ch] or ch) or nil end
end
local function rect(s, x, y, w, h, ch) for yy = y, y + h - 1 do for xx = x, x + w - 1 do set(s, xx, yy, ch) end end end
local function blit(d, s, ox, oy)
  for i, c in pairs(s.px) do
    local x, y = ox + i % s.w, oy + i // s.w
    if x >= 0 and x < d.w and y >= 0 and y < d.h then d.px[y * d.w + x] = c end
  end
  return d
end
local function grid(rows, name, map)
  local s = new(#rows[1], #rows)
  for y, row in ipairs(rows) do
    if #row ~= s.w then problem(name .. ': linha ' .. y .. ' com ' .. #row .. ' px, esperado ' .. s.w) end
    for x = 1, math.min(#row, s.w) do
      local ch = row:sub(x, x)
      if ch ~= '.' then
        local k = map and map[ch] or ch
        if #k < 6 and not UI[k] then problem(name .. ': sem cor para ' .. ch) else set(s, x - 1, y - 1, k) end
      end
    end
  end
  return s
end
local function toImage(s, scale)
  scale = scale or 1
  local img = Image(s.w * scale, s.h * scale)
  img:clear()
  for i, c in pairs(s.px) do
    local x, y = i % s.w, i // s.w
    for dy = 0, scale - 1 do for dx = 0, scale - 1 do img:drawPixel(x * scale + dx, y * scale + dy, c) end end
  end
  return img
end
local function save(s, name, scale)
  local spr = Sprite(s.w, s.h)
  spr:newCel(spr.layers[1], 1, toImage(s), Point(0, 0))
  if not scale then spr:saveAs(BASE .. name .. '.aseprite') spr:saveCopyAs(OUT .. name .. '.png') spr:close() return end
  spr:close()
  local big = Sprite(s.w * scale, s.h * scale)
  big:newCel(big.layers[1], 1, toImage(s, scale), Point(0, 0))
  big:saveCopyAs(OUT .. name .. '.png')
  big:close()
end

-- ---------------------------------------------------------------- máscaras e as três receitas
-- Retângulo de canto chanfrado em c px.
local function box(w, h, c)
  return { w = w, h = h, has = function(x, y)
    return x >= 0 and y >= 0 and x < w and y < h and math.min(x, w - 1 - x) + math.min(y, h - 1 - y) >= (c or 0)
  end }
end
-- Pinta a máscara de fora para dentro: cada item de `rings` é uma camada de 1 px (uma cor, ou {t, b, l, r} por lado);
-- o resto é `face` (nil = vazio).
local function paint(m, rings, face)
  local s, dist = new(m.w, m.h), {}
  local function at(x, y) return x >= 0 and y >= 0 and x < m.w and y < m.h and dist[y * m.w + x] or nil end
  for y = 0, m.h - 1 do for x = 0, m.w - 1 do if m.has(x, y) then dist[y * m.w + x] = 99 end end end
  for n, ring in ipairs(rings) do
    local hit = {}
    for y = 0, m.h - 1 do for x = 0, m.w - 1 do
      if at(x, y) == 99 then
        local function out(a, b) local d = at(a, b) return not d or d < n end
        local t, b, l, r = out(x, y - 1), out(x, y + 1), out(x - 1, y), out(x + 1, y)
        if t or b or l or r then
          hit[#hit + 1] = { x, y, type(ring) == 'string' and ring or (t and ring.t) or (b and ring.b) or (l and ring.l) or ring.r }
        end
      end
    end end
    for _, p in ipairs(hit) do dist[p[2] * m.w + p[1]] = n set(s, p[1], p[2], p[3]) end
  end
  if face then
    for y = 0, m.h - 1 do for x = 0, m.w - 1 do if at(x, y) == 99 then set(s, x, y, face) end end end
  end
  return s
end
local RL = { t = 'H', l = 'L', b = 'D', r = 'D' }
local RB = { t = 'D', l = 'D', b = 'L', r = 'L' }
local function RELEVO(m, face) return paint(m, { 'O', RL }, face) end
local function REBAIXO(m, face) return paint(m, { 'O', RB }, face) end
local function ARO(m, cor, face, n)
  local rings = {}
  for i = 1, n or 1 do rings[i] = cor end
  rings[#rings + 1] = 'O'
  return paint(m, rings, face)
end

-- ---------------------------------------------------------------- tamanhos da spec e registro
local SIZE = {}
for name, w, h in ([[
panel 12x12 panel_inset 10x10 sheet 12x8 dialog 12x18 stage_frame 16x16
button 12x16 button_pressed 12x16 button_disabled 12x16 button_primary 12x16 button_primary_pressed 12x16
button_icon 24x24 button_icon_pressed 24x24 tab_on 12x14 tab_off 12x14 segment_on 10x12 segment_off 10x12
list_row 12x12 list_row_pressed 12x12 list_row_selected 12x12 list_row_locked 12x12
card 12x12 card_selected 12x12 card_locked 12x12 cell 10x10 cell_selected 10x10 cell_locked 10x10 cell_empty 10x10
bar_frame 10x8 bar_fill 3x4 bar_fill_veil 3x4 bar_fill_warn 3x4 bar_tick 1x4 slider_knob 10x12 slider_knob_pressed 10x12
switch_off 22x12 switch_on 22x12 check_off 12x12 check_on 12x12 field 10x12 field_focus 10x12 field_error 10x12
field_caret 4x16 key 12x14 key_pressed 12x14 key_wide 12x14 key_back 12x12 key_ok 12x12
notice_info 14x12 notice_ok 14x12 notice_warn 14x12 notice_glyph_info 8x8 notice_glyph_ok 8x8 notice_glyph_warn 8x8
scrim 4x4 state_empty 32x32 state_loading 192x24 state_error 32x32 lock 12x12 lock_open 12x12 lock_plate 12x12
badge_dot 6x6 badge_count 12x10 phone_body 16x16 phone_wall 8x8 app_tile 14x14 app_tile_new 14x14 app_tile_locked 14x14
folder_tile 28x28 folder_open 12x18 page_dot_on 6x6 page_dot_off 6x6 page_edge_l 8x24 page_edge_r 8x24
node_locked 20x20 node_open 20x20 node_current 20x20 node_done 20x20 node_boss 28x28 node_boss_done 28x28
link_h 4x4 link_v 4x4 link_d1 4x4 link_d2 4x4 link_h_done 4x4 link_v_done 4x4 link_d1_done 4x4 link_d2_done 4x4
link_h_locked 4x4 link_v_locked 4x4 link_d1_locked 4x4 link_d2_locked 4x4 route_fork 12x12
chip 12x11 chip_cond 12x11 cond_dot 5x5 warn_tag 18x12 hud_bar 12x12 shortcut_chip 18x17 shortcut_chip_pressed 18x17
hud_portrait 30x40 xp_fill 2x3 phone_button 27x29 phone_button_pressed 27x29 radar_ring 243x27 compass_dial 27x27
compass_dial_follow 27x27 compass_needle 9x18 edge_mark 15x15 dot_common 5x5 dot_good 5x5 dot_perfect 5x5
]]):gmatch('([%a_%d]+) (%d+)x(%d+)') do SIZE[name] = { tonumber(w), tonumber(h) } end

local pieces, frames, order, frameOrder = {}, {}, {}, {}
local function piece(name, s)
  local want = SIZE[name]
  if not want or s.w ~= want[1] or s.h ~= want[2] then problem(name .. ': tamanho ' .. s.w .. 'x' .. s.h .. ' fora da spec') end
  local ok = {}
  for _, h in ipairs(DOTS[name] or {}) do ok[hex(h)] = true end
  for _, c in pairs(s.px) do if not allowed[c] and not ok[c] then problem(name .. ': cor fora da paleta') break end end
  pieces[name] = s
  order[#order + 1] = name
  save(s, name)
end
-- Teto de 16 x 16; acima: os diálogos (12 x 18) e as peças do HUD que a spec manda em 1,5x.
local TALL = { dialog = true, folder_open = true, shortcut_chip = true, shortcut_chip_pressed = true, warn_tag = true }
-- fixedH: só estica na horizontal.
local function frame(name, slice, s, fixedH)
  local l, t, r, b = table.unpack(slice)
  if not TALL[name] and (s.w > 16 or s.h > 16) then problem(name .. ': maior que 16 x 16') end
  -- bar_fill: 3 x 4 com bordas de 1 px é o que a spec pede; o miolo dele é 1 x 2.
  if not name:match('^bar_fill') and (s.w - l - r < 2 or s.h - t - b < 2) then problem(name .. ': miolo menor que 2 x 2') end
  if not fixedH then
    for y = t, s.h - b - 1 do
      for x = 0, s.w - 1 do
        if s.px[y * s.w + x] ~= s.px[t * s.w + x] then problem(name .. ': linha ' .. y .. ' estica e não é lisa') break end
      end
    end
  end
  for x = l, s.w - r - 1 do
    for y = 0, s.h - 1 do
      if s.px[y * s.w + x] ~= s.px[y * s.w + l] then problem(name .. ': coluna ' .. x .. ' estica e não é lisa') break end
    end
  end
  frames[name] = slice
  frameOrder[#frameOrder + 1] = name
  piece(name, s)
end

-- ---------------------------------------------------------------- molduras
frame('panel', { 4, 4, 4, 4 }, RELEVO(box(12, 12, 2), 'P'))
frame('panel_inset', { 3, 3, 3, 3 }, REBAIXO(box(10, 10, 1), 'D'))
do -- Folha de baixo: só a borda de cima.
  local s = new(12, 8)
  rect(s, 0, 2, 12, 6, 'P')
  rect(s, 2, 0, 8, 1, 'O') set(s, 1, 1, 'O') set(s, 10, 1, 'O') rect(s, 2, 1, 8, 1, 'V')
  set(s, 0, 2, 'O') set(s, 11, 2, 'O') rect(s, 1, 2, 10, 1, 'H')
  frame('sheet', { 4, 4, 4, 2 }, s)
end
local function dialog(body)
  local s = RELEVO(box(12, 18, 2), body)
  rect(s, 2, 2, 8, 9, 'B') rect(s, 1, 2, 1, 9, 'L') rect(s, 2, 2, 8, 9, 'B')
  rect(s, 1, 11, 10, 1, 'O')
  return s
end
frame('dialog', { 3, 12, 3, 3 }, dialog('P'))
do -- Palco: relevo de 2 px (realce e face), rebaixo por dentro e rebites de 2 x 2.
  local s = paint(box(16, 16, 2), { 'O', RL, 'B', 'O', RB }, 'D')
  for _, p in ipairs({ { 2, 2 }, { 12, 2 }, { 2, 12 }, { 12, 12 } }) do rect(s, p[1], p[2], 2, 2, 'H') end
  frame('stage_frame', { 5, 5, 5, 5 }, s)
end

-- Botão: face, realce em cima e à esquerda, lateral embaixo. Apertado: a face desce `lat` px, com 1 px D em cima.
local function button(w, h, lat, face, hi, side, pressed)
  local off = pressed and lat or 0
  local m = box(w, h - off, 2)
  local s = paint(m, { 'O' }, pressed and side or face)
  local function fill(y, ch) for x = 1, w - 2 do if s.px[y * w + x] ~= hex(UI.O) and m.has(x, y) then set(s, x, y, ch) end end end
  if pressed then
    fill(1, 'D')
  else
    for y = h - 1 - lat, h - 2 do fill(y, side) end
    if hi then
      fill(1, hi)
      for y = 2, h - 2 - lat do set(s, 1, y, hi) end
    end
  end
  return blit(new(w, h), s, 0, off)
end
frame('button', { 3, 3, 3, 5 }, button(12, 16, 3, 'L', 'H', 'B'))
frame('button_pressed', { 3, 6, 3, 2 }, button(12, 16, 3, 'L', 'H', 'B', true))
do -- Desativado: face B, lateral P, sem realce.
  frame('button_disabled', { 3, 3, 3, 5 }, button(12, 16, 3, 'B', nil, 'P'))
end
frame('button_primary', { 3, 3, 3, 5 }, button(12, 16, 3, 'F', 'V', 'G'))
frame('button_primary_pressed', { 3, 6, 3, 2 }, button(12, 16, 3, 'F', 'V', 'G', true))
piece('button_icon', button(24, 24, 3, 'L', 'H', 'B'))
piece('button_icon_pressed', button(24, 24, 3, 'L', 'H', 'B', true))

do -- Abas. Ativa: 2 px V em cima, aberta embaixo. Apagada: 2 px mais baixa, rebaixada.
  local m = box(12, 20, 2) -- mais alta que a aba: o pé fica de fora, aberto
  local s = blit(new(12, 14), paint(m, { 'O', RL }, 'P'), 0, 0)
  rect(s, 2, 1, 8, 1, 'V') rect(s, 1, 2, 10, 1, 'V') rect(s, 2, 3, 8, 1, 'H')
  frame('tab_on', { 3, 5, 3, 2 }, s)
  frame('tab_off', { 3, 5, 3, 2 }, blit(new(12, 14), REBAIXO(box(12, 12, 1), 'D'), 0, 2))
end
frame('segment_on', { 3, 3, 3, 3 }, ARO(box(10, 12, 1), 'V', 'B'))
frame('segment_off', { 3, 3, 3, 3 }, REBAIXO(box(10, 12, 1), 'D'))

local function row(face, bar)
  local s = new(12, 12)
  rect(s, 0, 0, 12, 10, face) rect(s, 0, 10, 12, 1, 'L') rect(s, 0, 11, 12, 1, 'O')
  if bar then rect(s, 0, 0, 2, 10, 'V') end
  return s
end
frame('list_row', { 2, 2, 2, 3 }, row('P'))
frame('list_row_pressed', { 2, 2, 2, 3 }, row('B'))
frame('list_row_selected', { 2, 2, 2, 3 }, row('B', true))
frame('list_row_locked', { 2, 2, 2, 3 }, row('D'))

frame('card', { 3, 3, 3, 3 }, RELEVO(box(12, 12, 2), 'B'))
frame('card_selected', { 3, 3, 3, 3 }, ARO(box(12, 12, 2), 'V', 'B'))
-- Marcas espelhadas nos quatro cantos.
local function mirror(s, list, ch)
  for _, p in ipairs(list) do
    local x, y = p[1], p[2]
    set(s, x, y, ch) set(s, s.w - 1 - x, y, ch) set(s, x, s.h - 1 - y, ch) set(s, s.w - 1 - x, s.h - 1 - y, ch)
  end
  return s
end
-- Anel L por dentro do contorno e cantoneira em H: sobre o papel de parede (D) a face D some, quem desenha é o anel.
local cl = paint(box(12, 12, 2), { 'O', 'L' }, 'D')
mirror(cl, { { 2, 2 }, { 2, 3 }, { 3, 2 } }, 'L')
mirror(cl, { { 2, 4 }, { 3, 3 }, { 4, 2 } }, 'H')
frame('card_locked', { 5, 5, 5, 5 }, cl)
frame('cell', { 3, 3, 3, 3 }, REBAIXO(box(10, 10, 1), 'D'))
frame('cell_selected', { 3, 3, 3, 3 }, ARO(box(10, 10, 1), 'V', 'B'))
frame('cell_locked', { 3, 3, 3, 3 }, REBAIXO(box(10, 10, 1), 'P'))
-- Tracejado que estica: os traços moram nos cantos (2 acesos) e o meio fica apagado.
local function corners(s, inset, ch)
  local a, z = inset, s.w - 1 - inset
  for _, c in ipairs({ { a, a, 1, 1 }, { z, a, -1, 1 }, { a, z, 1, -1 }, { z, z, -1, -1 } }) do
    for i = 1, 2 do
      set(s, c[3] > 0 and i or s.w - 1 - i, c[2], ch) set(s, c[1], c[4] > 0 and i or s.h - 1 - i, ch)
    end
  end
  return s
end
frame('cell_empty', { 3, 3, 3, 3 }, corners(new(10, 10), 0, 'L'))

frame('bar_frame', { 3, 3, 3, 3 }, REBAIXO(box(10, 8, 1), 'D'))
local function fill(top, base, low) return grid({ top:rep(3), base:rep(3), base:rep(3), low:rep(3) }, 'bar_fill') end
frame('bar_fill', { 1, 1, 1, 1 }, fill('T', 'C', 't'))
frame('bar_fill_veil', { 1, 1, 1, 1 }, fill('U', 'V', 'F'))
frame('bar_fill_warn', { 1, 1, 1, 1 }, fill('1', 'Z', '3'))
piece('bar_tick', grid({ 'O', 'O', 'O', 'O' }, 'bar_tick'))
for name, s in pairs({ slider_knob = RELEVO(box(10, 12, 2), 'L'), slider_knob_pressed = REBAIXO(box(10, 12, 2), 'B') }) do
  rect(s, 3, 4, 1, 4, 'O') rect(s, 6, 4, 1, 4, 'O')
  SIZE[name .. '_art'] = s
end
piece('slider_knob', SIZE.slider_knob_art)
piece('slider_knob_pressed', SIZE.slider_knob_pressed_art)

local knob = RELEVO(box(10, 10, 2), 'L')
do
  local s = paint(box(22, 12, 2), { 'O' }, 'D')
  rect(s, 1, 1, 10, 10, 'O')
  piece('switch_off', blit(s, knob, 1, 1))
end
do
  local s = paint(box(22, 12, 2), { 'O' }, 'V')
  rect(s, 11, 1, 10, 10, 'O')
  piece('switch_on', blit(s, knob, 11, 1))
end

local CHECK = { '......x', '.....xx', 'x...xx.', 'xx.xx..', '.xxx...', '..x....' }
local function glyph(rows, ch) return grid(rows, 'glyph', { x = ch }) end
piece('check_off', REBAIXO(box(12, 12, 2), 'D'))
piece('check_on', blit(REBAIXO(box(12, 12, 2), 'D'), glyph(CHECK, 'U'), 3, 3))

frame('field', { 3, 3, 3, 3 }, REBAIXO(box(10, 12, 1), 'D'))
frame('field_focus', { 3, 3, 3, 3 }, ARO(box(10, 12, 1), 'V', 'D'))
do -- Erro: o entalhe inteiro cabe no canto de 3 x 3, que não estica.
  local s = ARO(box(10, 12, 1), 'Z', 'D')
  rect(s, 8, 0, 2, 2, nil)
  rect(s, 7, 0, 1, 3, 'Z') rect(s, 7, 2, 3, 1, 'Z')
  frame('field_error', { 3, 3, 3, 3 }, s)
end
do
  local s = new(4, 16)
  rect(s, 0, 0, 2, 16, 'U') -- quadro 2 vazio: pisca
  piece('field_caret', s)
end

frame('key', { 3, 3, 3, 4 }, button(12, 14, 2, 'L', 'H', 'B'))
-- Apertado desce 2 px: as bordas mudam como no button_pressed (mesma soma de 7).
frame('key_pressed', { 3, 5, 3, 2 }, button(12, 14, 2, 'L', 'H', 'B', true))
frame('key_wide', { 3, 3, 3, 4 }, button(12, 14, 2, 'F', 'V', 'G'))
piece('key_back', grid({
  '............', '....OO......', '...OWO......', '..OWWOOOOOO.', '.OWWWWWWWWWO', 'OWWWWWWWWWWO',
  '.OWWWWWWWWWO', '..OWWOOOOOO.', '...OWO......', '....OO......', '............', '............',
}, 'key_back'))
piece('key_ok', grid({
  '............', '.........OO.', '........OWWO', '.......OWWWO', '.OO...OWWWO.', 'OWWO.OWWWO..',
  'OWWWOWWWO...', '.OWWWWWO....', '..OWWWO.....', '...OWO......', '....O.......', '............',
}, 'key_ok'))

for _, n in ipairs({ { 'info', 'V' }, { 'ok', 'C' }, { 'warn', 'Z' } }) do
  local s = RELEVO(box(14, 12, 2), 'P')
  rect(s, 2, 2, 3, 8, n[2]) rect(s, 1, 2, 1, 8, n[2]) rect(s, 4, 2, 1, 8, 'P') rect(s, 4, 2, 1, 8, 'O')
  frame('notice_' .. n[1], { 6, 3, 3, 3 }, s)
end
piece('notice_glyph_info', glyph({ '...xx...', '..xxxx..', '.xxxxxx.', 'xxxxxxxx', 'xxxxxxxx', '.xxxxxx.', '..xxxx..', '...xx...' }, 'V'))
piece('notice_glyph_ok', blit(new(8, 8), glyph(CHECK, 'C'), 0, 1))
piece('notice_glyph_warn', glyph({ '........', '...xx...', '...xx...', '..xxxx..', '..xxxx..', '.xxxxxx.', 'xxxxxxxx', '........' }, 'Z'))

piece('scrim', grid({ 'D.D.', '.D.D', 'D.D.', '.D.D' }, 'scrim'))

-- O dial da marca: anel de 2 px com a falha no alto e 30 marcas por fora. Ângulo 0 = para cima, horário.
local GAP = math.rad(24)
local function polar(x, y, c)
  local a = math.atan(x - c, c - y)
  return math.sqrt((x - c) ^ 2 + (y - c) ^ 2), a < 0 and a + 2 * math.pi or a
end
local function mark(i) return GAP + (i + 0.5) * (2 * math.pi - 2 * GAP) / 30 end
local function dialRing(side, r, lit)
  local s, c = new(side, side), (side - 1) / 2
  for y = 0, side - 1 do for x = 0, side - 1 do
    local d, a = polar(x, y, c)
    if d > r - 2 and d <= r and a > GAP and a < 2 * math.pi - GAP then set(s, x, y, 'L') end
  end end
  for i = 0, 29 do
    local a = mark(i)
    set(s, math.floor(c + (r + 1.6) * math.sin(a) + 0.5), math.floor(c - (r + 1.6) * math.cos(a) + 0.5), i == lit and 'V' or 'H')
  end
  return s
end
piece('state_empty', dialRing(32, 13.6, nil))
do
  local strip = new(192, 24)
  for k = 0, 7 do
    local behind, best, lit = ((k + 7) % 8) * math.pi / 4, 99, 0
    for i = 0, 29 do
      local d = math.abs((mark(i) - behind + math.pi) % (2 * math.pi) - math.pi)
      if d < best then best, lit = d, i end
    end
    local f = dialRing(24, 10, lit)
    -- agulha de 2 px do centro até dentro do anel
    local a = k * math.pi / 4
    for d = 0, 70 do
      local x, y = 11.5 + d / 10 * math.sin(a), 11.5 - d / 10 * math.cos(a)
      set(f, math.floor(x), math.floor(y), 'U') -- meio pixel para cada lado dá os 2 px
      set(f, math.floor(x + 0.5), math.floor(y + 0.5), 'U')
    end
    blit(strip, f, k * 24, 0)
  end
  piece('state_loading', strip)
end
do
  local r, s = dialRing(32, 13.6, nil), new(32, 32)
  local ZIG = { 16, 17, 18, 17, 16, 15, 14, 15 }
  for y = 0, 31 do
    local cut = ZIG[(y // 2) % #ZIG + 1]
    for x = 0, 31 do
      local c = r.px[y * 32 + x]
      if c then
        if x < cut then s.px[y * 32 + x] = c elseif x > cut and y < 31 then s.px[(y + 1) * 32 + x] = c end
      end
    end
  end
  local prev
  for y = 0, 31 do
    local cut = ZIG[(y // 2) % #ZIG + 1]
    set(s, cut, y, 'Z')
    if prev then set(s, prev, y, 'Z') end
    prev = cut
  end
  piece('state_error', s)
end

piece('lock', grid({
  '...OOOOOO...', '..OHHHHHHO..', '..OHOOOOHO..', '..OHO..OHO..', '.OOHOOOOHOO.', '.OHHHHHHHHO.',
  '.OHLLLLLLLO.', '.OHLLDDLLLO.', '.OHLLDDLLLO.', '.OHLLLDLLLO.', '.OHLLLLLLLO.', '.OOOOOOOOOO.',
}, 'lock'))
piece('lock_open', grid({
  '.OOOOOO.....', 'OHHHHHHO....', 'OHOOOOHO....', 'OHO..OOO....', 'OHOOOOOOOOO.', '.OHHHHHHHHO.',
  '.OHLLLLLLLO.', '.OHLLDDLLLO.', '.OHLLDDLLLO.', '.OHLLLDLLLO.', '.OHLLLLLLLO.', '.OOOOOOOOOO.',
}, 'lock_open'))
frame('lock_plate', { 5, 5, 5, 5 }, mirror(REBAIXO(box(12, 12, 1), 'D'), { { 3, 3 }, { 4, 3 }, { 3, 4 } }, 'L'))

piece('badge_dot', grid({ '.OOOO.', 'O11ZZO', 'O1ZZZO', 'OZZZ3O', 'OZZ33O', '.OOOO.' }, 'badge_dot'))
frame('badge_count', { 4, 3, 4, 3 }, paint(box(12, 10, 2), { 'O', { t = '1', l = '1', b = '3', r = '3' } }, 'Z'))

frame('phone_body', { 6, 6, 6, 6 }, paint(box(16, 16, 3), { 'O', RL, 'B', 'B', 'O', RB }, 'D'))
do
  local s = new(8, 8)
  rect(s, 0, 0, 8, 8, 'D') set(s, 2, 2, 'P')
  piece('phone_wall', s)
end
frame('app_tile', { 4, 4, 4, 4 }, REBAIXO(box(14, 14, 2), 'P'))
frame('app_tile_new', { 4, 4, 4, 4 }, ARO(box(14, 14, 2), 'Z', 'P', 2))
do -- A rachadura do aparelho: diagonal nos cantos, que não esticam.
  local s = REBAIXO(box(14, 14, 2), 'P')
  for _, p in ipairs({ { 12, 1 }, { 11, 2 }, { 11, 3 }, { 10, 3 }, { 3, 10 }, { 3, 11 }, { 2, 11 }, { 1, 12 } }) do set(s, p[1], p[2], 'V') end
  frame('app_tile_locked', { 4, 4, 4, 4 }, s)
end
do
  local s, niche = REBAIXO(box(28, 28, 2), 'P'), REBAIXO(box(10, 10, 1), 'D')
  for _, p in ipairs({ { 3, 3 }, { 15, 3 }, { 3, 15 }, { 15, 15 } }) do blit(s, niche, p[1], p[2]) end
  piece('folder_tile', s)
end
frame('folder_open', { 3, 12, 3, 3 }, dialog('D'))
piece('page_dot_on', grid({ '..VV..', '.VUUV.', 'VUUUUV', 'VUUUUV', '.VUUV.', '..VV..' }, 'page_dot_on'))
piece('page_dot_off', grid({ '..LL..', '.LLLL.', 'LLLLLL', 'LLLLLL', '.LLLL.', '..LL..' }, 'page_dot_off'))
local ARROW = {
  '.....OO.', '....OHO.', '...OHHO.', '..OHHHO.', '.OHHHHO.', '..OHHHO.', '...OHHO.', '....OHO.', '.....OO.',
}
for _, side in ipairs({ 'l', 'r' }) do
  local a, s = grid(ARROW, 'page_edge'), new(8, 24)
  -- ponta e base fechadas pelo contorno (11 linhas)
  set(a, 5, 0, 'O')
  blit(s, a, 0, 7)
  set(s, 6, 6, 'O') set(s, 6, 16, 'O')
  if side == 'r' then
    local m = new(8, 24)
    for i, c in pairs(s.px) do m.px[(i // 8) * 8 + 7 - i % 8] = c end
    s = m
  end
  piece('page_edge_' .. side, s)
end

-- ---------------------------------------------------------------- nós da rota
local oct = box(20, 20, 5)
local tick = glyph(CHECK, 'H')
piece('node_locked', REBAIXO(oct, 'D'))
piece('node_open', RELEVO(oct, 'L'))
piece('node_current', ARO(oct, 'V', 'B', 2))
piece('node_done', blit(RELEVO(oct, 'B'), tick, 6, 7))
-- Chefe: octógono de 22 com quatro pontas de 3 px e ARO(H) de 2 px (neutro; em O o aro sumia no painel).
local body = box(22, 22, 5)
local boss = { w = 28, h = 28, has = function(x, y)
  if body.has(x - 3, y - 3) then return true end
  local function spike(u, v) return v >= 0 and v < 3 and math.abs(u - 13.5) <= v + 0.5 end
  return spike(x, y) or spike(x, 27 - y) or spike(y, x) or spike(y, 27 - x)
end }
piece('node_boss', ARO(boss, 'H', 'L', 2))
piece('node_boss_done', blit(ARO(boss, 'H', 'B', 2), tick, 10, 11))

-- ---------------------------------------------------------------- ligações
for _, v in ipairs({ { '', 'L' }, { '_done', 'V' }, { '_locked', 'L', true } }) do
  local suffix, ch, dashed = v[1], v[2], v[3]
  local h, vert, d1, d2 = new(4, 4), new(4, 4), new(4, 4), new(4, 4)
  for y = 0, 3 do for x = 0, 3 do
    if not dashed or x < 2 then set(h, x, y, (y == 1 or y == 2) and ch or 'O') end
    if not dashed or y < 2 then set(vert, x, y, (x == 1 or x == 2) and ch or 'O') end
    local d = x - y
    if d >= -1 and d <= 2 and (not dashed or y < 2) then
      local c = (d == 0 or d == 1) and ch or 'O'
      set(d2, x, y, c) set(d1, 3 - x, y, c)
    end
  end end
  piece('link_h' .. suffix, h) piece('link_v' .. suffix, vert) piece('link_d1' .. suffix, d1) piece('link_d2' .. suffix, d2)
end
do
  local s, on = new(12, 12), {}
  for y = 0, 11 do
    local xs = y < 6 and { y, y + 1, 10 - y, 11 - y } or { 5, 6 }
    for _, x in ipairs(xs) do on[y * 12 + x] = true end
  end
  for i in pairs(on) do
    local x, y = i % 12, i // 12
    if x > 0 and not on[i - 1] then set(s, x - 1, y, 'O') end
    if x < 11 and not on[i + 1] then set(s, x + 1, y, 'O') end
  end
  for i in pairs(on) do set(s, i % 12, i // 12, 'L') end
  piece('route_fork', s)
end

-- ---------------------------------------------------------------- HUD (1,5x, desenho novo)
frame('chip', { 3, 3, 3, 3 }, ARO(box(12, 11, 2), 't', 'D'))
frame('chip_cond', { 3, 3, 3, 3 }, RELEVO(box(12, 11, 2), 'D'))
piece('cond_dot', grid({ '.OOO.', 'O778O', 'O789O', 'O899O', '.OOO.' }, 'cond_dot'))
do -- Aviso: faixas diagonais de 3 px nas pontas, miolo liso.
  local s = paint(box(18, 12, 2), { 'O' }, 'B')
  for y = 1, 10 do for x = 1, 16 do
    if s.px[y * 18 + x] == hex(UI.B) then
      if x <= 6 or x >= 11 then set(s, x, y, (x + y) % 6 < 3 and 'Z' or 'B')
      elseif x == 7 or x == 10 then set(s, x, y, 'O')
      elseif y == 1 then set(s, x, y, 'H')
      elseif y == 10 then set(s, x, y, 'D') end
    end
  end end
  frame('warn_tag', { 8, 3, 8, 3 }, s, true)
end
frame('hud_bar', { 3, 3, 3, 3 }, RELEVO(box(12, 12, 2), 'D'))
do
  local function chipBtn(pressed)
    local off = pressed and 3 or 0
    local m = box(18, 17 - off, 2) -- chanfro 3 não cabe na borda de 3
    local s = paint(m, { 'O', { t = pressed and 'D' or 'H', l = pressed and 'B' or 'H', b = 'B', r = pressed and 'B' or 'L' } }, pressed and 'B' or 'L')
    if not pressed then
      for y = 13, 15 do for x = 1, 16 do if m.has(x, y) and s.px[y * 18 + x] ~= hex(UI.O) then set(s, x, y, 'B') end end end
    end
    return blit(new(18, 17), s, 0, off)
  end
  frame('shortcut_chip', { 3, 3, 3, 5 }, chipBtn(false))
  frame('shortcut_chip_pressed', { 3, 6, 3, 2 }, chipBtn(true))
end
do -- Retrato: janela 24 x 24 em (3, 3), placa do nível 24 x 6 em (3, 29), trilho do XP 27 x 3 em (1, 36).
  local s = RELEVO(box(30, 40, 2), 'L')
  rect(s, 2, 2, 26, 26, 'O') rect(s, 3, 3, 24, 24, 'D')
  rect(s, 1, 28, 28, 1, 'O') rect(s, 2, 29, 26, 6, 'P') rect(s, 3, 29, 24, 1, 'D')
  rect(s, 1, 35, 28, 1, 'O') rect(s, 1, 36, 27, 3, 'D') rect(s, 28, 36, 1, 3, 'O')
  piece('hud_portrait', s)
end
piece('xp_fill', grid({ 'UU', 'VV', 'VV' }, 'xp_fill'))
local PHONE = grid({
  '.OOOOOOOOOOO.', 'OHHHHHHHHHHHO', 'OHPPPPPPPPPDO', 'OHOOOOOOOOODO', 'OHODDDDDDDODO', 'OHODDHDDDDODO', 'OHODHDDDDDODO',
  'OHODDDDDDDODO', 'OHODDDDDDDODO', 'OHODDDDDDDODO', 'OHODDDDDDDODO', 'OHODDDDDHDODO', 'OHODDDDHDDODO', 'OHODDDDDDDODO',
  'OHOOOOOOOOODO', 'OHPPPHHHPPPDO', 'OHPPPHHHPPPDO', 'ODDDDDDDDDDDO', '.OOOOOOOOOOO.',
}, 'phone')
piece('phone_button', blit(button(27, 29, 3, 'L', 'H', 'B'), PHONE, 7, 3))
piece('phone_button_pressed', blit(button(27, 29, 3, 'L', 'H', 'B', true), PHONE, 7, 6))

local function circle(side)
  local c = (side - 1) / 2
  return { w = side, h = side, has = function(x, y) return (x - c) ^ 2 + (y - c) ^ 2 <= (c + 0.35) ^ 2 end }, c
end
do -- Anel de recarga: 9 quadros de 0/8 a 8/8; no cheio o miolo acende.
  local m, c = circle(27)
  local layers = paint(m, { 'O', '7', '7', '8', 'O' }, '9') -- camadas marcadas, recoloridas por quadro
  local strip = new(243, 27)
  for k = 0, 8 do
    local f = new(27, 27)
    for i, col in pairs(layers.px) do
      local x, y = i % 27, i // 27
      local ch = 'O'
      if col == hex(UI['9']) then ch = k == 8 and 'L' or 'B'
      elseif col ~= hex(UI.O) then
        local _, a = polar(x, y, c)
        ch = a >= k / 8 * 2 * math.pi and 'D' or (col == hex(UI['7']) and 'C' or 't')
      end
      set(f, x, y, ch)
    end
    blit(strip, f, k * 27, 0)
  end
  piece('radar_ring', strip)
end
local function dial(follow)
  local m = circle(27)
  local s
  if follow then
    s = paint(m, { 'O', 'C', 'C', 't', 'O' }, 'D')
  else
    s = paint(m, { 'O', '7', '7', 'O' }, 'D')
    for i, col in pairs(s.px) do
      if col == hex(UI['7']) then s.px[i] = hex(UI[(i % 27 + i // 27) < 26 and 'H' or 'B']) end
    end
  end
  rect(s, 13, 5, 1, 3, 'L') rect(s, 13, 19, 1, 3, 'L') rect(s, 5, 13, 3, 1, 'L') rect(s, 19, 13, 3, 1, 'L')
  return s
end
piece('compass_dial', dial(false))
piece('compass_dial_follow', dial(true))
do
  local HALF = { 0, 1, 1, 2, 2, 3, 3, 4, 4, 4, 4, 3, 3, 2, 2, 1, 1, 0 }
  local m = { w = 9, h = 18, has = function(x, y) return y >= 0 and y < 18 and math.abs(x - 4) <= HALF[y + 1] end }
  local s = paint(m, { 'O' }, 'W')
  for y = 9, 17 do for x = 0, 8 do if s.px[y * 9 + x] == hex(UI.W) then set(s, x, y, 'H') end end end
  piece('compass_needle', s)
end
do
  local m = { w = 15, h = 15, has = function(x, y)
    if y < 0 or y > 14 then return false end
    if y <= 7 then return math.abs(x - 7) <= y end
    return math.abs(x - 7) <= 4
  end }
  piece('edge_mark', paint(m, { 'O' }, 'C'))
end
for _, name in ipairs({ 'dot_common', 'dot_good', 'dot_perfect' }) do
  local c = DOTS[name]
  piece(name, grid({ '.OOO.', 'OllbO', 'OlbdO', 'ObddO', '.OOO.' }, name, { l = c[1], b = c[2], d = c[3] }))
end

-- ---------------------------------------------------------------- conferência final e slices
for name in pairs(SIZE) do if not name:match('_art$') and not pieces[name] then problem(name .. ': falta') end end
do
  local f = assert(io.open(OUT .. 'slices.json', 'w'))
  f:write('{\n')
  for i, name in ipairs(frameOrder) do
    f:write('  "' .. name .. '": [' .. table.concat(frames[name], ', ') .. ']' .. (i < #frameOrder and ',' or '') .. '\n')
  end
  f:write('}\n')
  f:close()
end

-- ---------------------------------------------------------------- folha (out/folha.png, a 3x)
-- A moldura esticada para w x h, como o centerSlice do Flutter.
local function nine(name, w, h)
  local s, l, t, r, b = pieces[name], table.unpack(frames[name])
  local d = new(w, h)
  local function src(v, n, sn, a, z)
    if v < a then return v end
    if v >= n - z then return sn - (n - v) end
    return a + (v - a) * (sn - a - z) // (n - a - z)
  end
  for y = 0, h - 1 do for x = 0, w - 1 do d.px[y * w + x] = s.px[src(y, h, s.h, t, b) * s.w + src(x, w, s.w, l, r)] end end
  return d
end
-- Tamanhos de uso: os dois esticados de cada moldura.
local USE = {}
local function use(names, a, b, c, d) for n in names:gmatch('%S+') do USE[n] = { { a, b }, { c, d } } end end
use('panel panel_inset', 160, 60, 48, 32)
use('sheet', 160, 40, 60, 16)
use('dialog folder_open', 150, 80, 72, 48)
use('stage_frame', 150, 70, 48, 48)
use('button button_pressed button_disabled button_primary button_primary_pressed', 60, 24, 32, 24)
use('tab_on tab_off', 48, 20, 28, 20)
use('segment_on segment_off', 40, 18, 22, 18)
use('list_row list_row_pressed list_row_selected list_row_locked', 120, 24, 60, 18)
use('card card_selected card_locked', 60, 48, 32, 32)
use('cell cell_selected cell_locked cell_empty', 28, 28, 18, 18)
use('bar_frame', 90, 8, 40, 8)
use('bar_fill bar_fill_veil bar_fill_warn', 60, 4, 24, 4)
use('field field_focus field_error', 80, 20, 40, 20)
use('key key_pressed', 16, 18, 24, 20)
use('key_wide', 50, 18, 24, 20)
use('notice_info notice_ok notice_warn', 120, 24, 60, 16)
use('lock_plate', 60, 40, 28, 28)
use('badge_count', 18, 10, 12, 10)
use('phone_body', 70, 90, 32, 32)
use('app_tile app_tile_new app_tile_locked', 28, 28, 20, 20)
use('chip chip_cond', 40, 11, 20, 11)
use('warn_tag', 50, 12, 24, 12)
use('hud_bar', 160, 24, 60, 18)
use('shortcut_chip shortcut_chip_pressed', 64, 17, 30, 17)

local HUD = {}
for n in ([[chip chip_cond cond_dot warn_tag hud_bar shortcut_chip shortcut_chip_pressed hud_portrait xp_fill phone_button
phone_button_pressed radar_ring compass_dial compass_dial_follow compass_needle edge_mark dot_common dot_good dot_perfect]]):gmatch('%S+') do HUD[n] = true end

local SW, PAD = 420, 4
local blocks = {}
local function flow(hud, ground)
  local x, y, lineH, placed = PAD, PAD, 0, {}
  for _, name in ipairs(order) do
    if (HUD[name] or false) == hud then
      local group = { pieces[name] }
      for _, sz in ipairs(USE[name] or {}) do group[#group + 1] = nine(name, sz[1], sz[2]) end
      local gw, gh = -2, 0
      for _, s in ipairs(group) do gw = gw + s.w + 2 gh = math.max(gh, s.h) end
      if x + gw + PAD > SW then x, y, lineH = PAD, y + lineH + PAD, 0 end
      for _, s in ipairs(group) do placed[#placed + 1] = { s, x, y } x = x + s.w + 2 end
      x, lineH = x + 6, math.max(lineH, gh)
    end
  end
  blocks[#blocks + 1] = { h = y + lineH + PAD, placed = placed, ground = ground }
end
flow(true, '429658')
flow(false) -- ladrilhado com o phone_wall

-- Composições: os bloqueados com o cadeado, a barra cheia a 60% e um trecho de rota.
local function locked(name, w, h) return blit(nine(name, w, h), pieces.lock, (w - 12) // 2, (h - 12) // 2) end
local comps = { { locked('cell_locked', 28, 28), locked('card_locked', 60, 48), locked('card_locked', 32, 32),
  locked('lock_plate', 60, 40), locked('app_tile_locked', 28, 28) }, {} }
do -- o cartão bloqueado também sobre um painel P
  local f = new(110, 56)
  rect(f, 0, 0, 110, 56, 'P')
  blit(f, locked('card_locked', 60, 48), 4, 4) blit(f, locked('card_locked', 32, 32), 70, 12)
  table.insert(comps[1], f)
end
for _, name in ipairs({ 'bar_fill', 'bar_fill_veil', 'bar_fill_warn' }) do
  local bar = nine('bar_frame', 90, 8)
  blit(bar, nine(name, 52, 4), 2, 2) -- 60% dos 86 px de dentro
  for x = 15, 75, 15 do blit(bar, pieces.bar_tick, x, 2) end
  table.insert(comps[2], bar)
end
do
  local r, x = new(232, 48), 0
  local function node(name) local s = pieces[name] blit(r, s, x, 34 - s.h // 2) x = x + s.w end
  local function link(name) for i = 0, 3 do blit(r, pieces[name], x + i * 4, 32) end x = x + 16 end
  node('node_done') link('link_h_done') node('node_current') link('link_h') node('node_open') link('link_h_locked') node('node_locked')
  for i = 0, 3 do blit(r, pieces.link_d1, x + i * 4, 30 - i * 4) end
  x = x + 12
  blit(r, pieces.node_boss, x, 0)
  comps[3] = { r }
end
do
  local b, y = blocks[2], blocks[2].h
  for _, line in ipairs(comps) do
    local x, h = PAD, 0
    for _, s in ipairs(line) do b.placed[#b.placed + 1] = { s, x, y } x, h = x + s.w + 6, math.max(h, s.h) end
    y = y + h + PAD
  end
  b.h = y
end
local sheet, top = new(SW, blocks[1].h + blocks[2].h), 0
for _, b in ipairs(blocks) do
  if b.ground then rect(sheet, 0, top, SW, b.h, b.ground)
  else for y = 0, b.h - 1, 8 do for x = 0, SW - 1, 8 do blit(sheet, pieces.phone_wall, x, top + y) end end end
  for _, p in ipairs(b.placed) do blit(sheet, p[1], p[2], top + p[3]) end
  top = top + b.h
end
save(sheet, 'folha', 3)

print(#order .. ' pecas, ' .. #frameOrder .. ' molduras, folha ' .. SW * 3 .. 'x' .. sheet.h * 3 .. ', ' .. #problems .. ' PROBLEMA')
for _, p in ipairs(problems) do print('PROBLEMA ' .. p) end
