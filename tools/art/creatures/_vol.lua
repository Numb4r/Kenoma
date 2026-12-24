-- Regras 1 e 3 da direção do lançamento, para os kits Glare e Sprig. ramps: strings do degrau claro ao escuro.
-- Regra 1: núcleo de sombra de r px embaixo à direita e 1 px de luz de recorte em cima à esquerda.
-- Regra 3: o corpo a até r px de uma luz do tipo (lights) desce um degrau.
return function(g, ramps, lights, r)
  local down, up = {}, {}
  for _, s in ipairs(ramps) do
    for i = 1, #s - 1 do
      down[s:sub(i, i)] = down[s:sub(i, i)] or s:sub(i + 1, i + 1)
      up[s:sub(i + 1, i + 1)] = up[s:sub(i + 1, i + 1)] or s:sub(i, i)
    end
  end
  local src = {}
  for y = 0, g.h - 1 do src[y] = {}; for x = 0, g.w - 1 do src[y][x] = g[y][x] end end
  local function empty(x, y) return x < 0 or y < 0 or x >= g.w or y >= g.h or src[y][x] == '.' or src[y][x] == 'A' end
  local near = {}
  for y = 0, g.h - 1 do for x = 0, g.w - 1 do
    if lights:find(src[y][x], 1, true) then
      for j = -r, r do for i = -r, r do
        if i * i + j * j <= r * r + 1 then near[(y + j) * g.w + x + i] = true end
      end end
    end
  end end
  for y = 0, g.h - 1 do for x = 0, g.w - 1 do
    local c = src[y][x]
    local lo, hi = false, empty(x - 1, y - 1) or empty(x, y - 1)
    for d = 1, r do lo = lo or empty(x + d, y + d) or empty(x, y + d) end
    if near[y * g.w + x] then g[y][x] = down[c] or c
    elseif lo and not hi then g[y][x] = down[c] or c
    elseif hi and not lo then g[y][x] = up[c] or c end
  end end
end
