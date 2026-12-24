-- Ajudas comuns do Conjurador e do Familiar (M2.1): saída nas três camadas. Usa a grade de npc/_lib.lua.
local ART = assert(KENOMA_ART, 'defina KENOMA_ART (tools/art/ do worktree, com a barra no fim)')
local L = dofile(ART .. 'npc/_lib.lua')
local K = { L = L }

function K.hash(x, y, k)
  local v = (x * 73856093) ~ (y * 19349663) ~ (k * 83492791)
  v = v ~ (v >> 13)
  return (v * 1274126177) & 0x7fffffff
end

-- Polígono preenchido (regra par-ímpar no centro do pixel).
function K.poly(g, pts, c, mask)
  for y = 0, g.h - 1 do
    for x = 0, g.w - 1 do
      local px, py, inside = x + 0.5, y + 0.5, false
      local j = #pts
      for i = 1, #pts do
        local a, b = pts[i], pts[j]
        if (a[2] > py) ~= (b[2] > py) and px < (b[1] - a[1]) * (py - a[2]) / (b[2] - a[2]) + a[1] then inside = not inside end
        j = i
      end
      if inside then L.set(g, x, y, c, mask) end
    end
  end
end

function K.ellipse(g, cx, cy, rx, ry, c, mask)
  for y = 0, g.h - 1 do
    for x = 0, g.w - 1 do
      if ((x - cx) / rx) ^ 2 + ((y - cy) / ry) ^ 2 <= 1 then L.set(g, x, y, c, mask) end
    end
  end
end

-- Traço com raio (r pode variar de r0 a r1).
function K.stroke(g, pts, r0, r1, c, mask)
  local total = 0
  for i = 2, #pts do total = total + math.sqrt((pts[i][1] - pts[i - 1][1]) ^ 2 + (pts[i][2] - pts[i - 1][2]) ^ 2) end
  local run = 0
  for i = 2, #pts do
    local a, b = pts[i - 1], pts[i]
    local len = math.sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
    for s = 0, math.ceil(len * 2) do
      local t = s / math.max(1, math.ceil(len * 2))
      local r = r0 + (r1 - r0) * (run + len * t) / total
      local x, y = a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t
      if r <= 0.5 then L.set(g, x, y, c, mask) else L.disc(g, x, y, r, c, mask) end
    end
    run = run + len
  end
end

-- lights[ch] = { par apagado (corpo), camada 'l' | 'w' }.
function K.split(g, lights)
  local b, l, w = L.grid(g.w, g.h), L.grid(g.w, g.h), L.grid(g.w, g.h)
  for y = 0, g.h - 1 do
    for x = 0, g.w - 1 do
      local c = g[y][x]
      local e = lights[c]
      if e then
        b[y][x] = e[1]
        if e[2] == 'l' then l[y][x] = c else w[y][x] = c end
      else b[y][x] = c end
    end
  end
  return { b = b, l = l, w = w }
end

local function image(g, legend)
  local img = Image(g.w, g.h, ColorMode.RGB)
  for y = 0, g.h - 1 do for x = 0, g.w - 1 do
    local c = g[y][x]
    if c ~= '.' then
      local hex = legend[c] or error('sem cor: ' .. c)
      img:putPixel(x, y, app.pixelColor.rgba(tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16), 255))
    end
  end end
  return img
end

local function savePng(img, path)
  local s = Sprite(img.width, img.height, ColorMode.RGB)
  s:newCel(s.layers[1], 1, img, Point(0, 0))
  s:saveCopyAs(path)
  s:close()
end

-- anims: { { name=, fps=, frames = { {b,l,w}, ... } } }; grava as três tiras de cada animação e um .aseprite com tags.
function K.save(base, legend, anims, ase)
  local first = anims[1].frames[1].b
  local spr = Sprite(first.w, first.h, ColorMode.RGB)
  local layers = { spr.layers[1], spr:newLayer(), spr:newLayer() }
  layers[1].name, layers[2].name, layers[3].name = 'corpo', 'leds', 'glow'
  local n, tags = 0, {}
  for _, a in ipairs(anims) do
    local from = n + 1
    local strip = { {}, {}, {} }
    for i, f in ipairs(a.frames) do
      n = n + 1
      if n > 1 then spr:newEmptyFrame() end
      spr.frames[n].duration = 1 / a.fps
      for k, key in ipairs({ 'b', 'l', 'w' }) do
        spr:newCel(layers[k], n, image(f[key], legend), Point(0, 0))
        strip[k][i] = f[key]
      end
    end
    tags[#tags + 1] = { a.name, from, n }
    if a.name ~= 'portrait' then -- o mapa usa uma imagem por quadro: corpo, leds e glow já compostos
      local all = L.grid(first.w * #a.frames, first.h)
      for _, f in ipairs({ 'b', 'l', 'w' }) do
        local sheet = L.sheet(strip[f == 'b' and 1 or f == 'l' and 2 or 3])
        for y = 0, all.h - 1 do for x = 0, all.w - 1 do
          if sheet[y][x] ~= '.' then all[y][x] = sheet[y][x] end
        end end
      end
      savePng(image(all, legend), base .. '_' .. a.name .. '_map.png')
    end
    for k, suffix in ipairs({ '', '_leds', '_glow' }) do
      savePng(image(L.sheet(strip[k]), legend), base .. '_' .. a.name .. suffix .. '.png')
    end
  end
  for _, t in ipairs(tags) do spr:newTag(t[2], t[3]).name = t[1] end
  spr:saveAs(ase or base .. '.aseprite')
  spr:close()
end

return K
