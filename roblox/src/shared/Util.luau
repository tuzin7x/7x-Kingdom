-- 7x Kingdom — utilidades compartilhadas (formatação, tabelas, RNG com semente)
local U = {}

-- número curto em pt-BR: 1.234 · 12,5K · 3,4M
function U.fmt(n: number): string
	n = math.floor(n or 0)
	local neg = n < 0
	if neg then
		n = -n
	end
	local s
	if n >= 1e6 then
		s = string.format(n >= 1e7 and "%.0fM" or "%.1fM", n / 1e6)
	elseif n >= 1e4 then
		s = string.format(n >= 1e5 and "%.0fK" or "%.1fK", n / 1e3)
	else
		s = tostring(n)
		if n >= 1000 then
			s = string.sub(s, 1, #s - 3) .. "." .. string.sub(s, -3)
		end
	end
	s = string.gsub(s, "%.(%d[KM])", ",%1")
	return (neg and "-" or "") .. s
end

-- duração em segundos → "1h 05m" · "3m 09s" · "12s"
function U.fmtTime(sec: number): string
	sec = math.max(0, math.ceil(sec))
	local h = math.floor(sec / 3600)
	local m = math.floor(sec % 3600 / 60)
	local x = sec % 60
	if h >= 48 then
		return string.format("%dd %02dh", math.floor(h / 24), h % 24)
	elseif h > 0 then
		return string.format("%dh %02dm", h, m)
	elseif m > 0 then
		return string.format("%dm %02ds", m, x)
	end
	return x .. "s"
end

function U.copy(t)
	if type(t) ~= "table" then
		return t
	end
	local o = {}
	for k, v in t do
		o[k] = U.copy(v)
	end
	return o
end

function U.sum(t): number
	local n = 0
	for _, v in t or {} do
		n += v
	end
	return n
end

function U.find(arr, fn)
	for i, v in arr do
		if fn(v) then
			return v, i
		end
	end
	return nil, nil
end

function U.filter(arr, fn)
	local out = {}
	for _, v in arr do
		if fn(v) then
			table.insert(out, v)
		end
	end
	return out
end

-- RNG determinístico (mulberry32) — o terreno do mapa é igual no servidor e no cliente
local band, bor, bxor, rshift, lshift = bit32.band, bit32.bor, bit32.bxor, bit32.rshift, bit32.lshift
local function imul(a: number, b: number): number
	local ah, al = rshift(a, 16), band(a, 0xffff)
	local bh, bl = rshift(b, 16), band(b, 0xffff)
	return band(al * bl + lshift(band(ah * bl + al * bh, 0xffff), 16), 0xffffffff)
end
function U.rng(seed: number)
	local st = seed % 4294967296
	return function(): number
		st = (st + 0x6D2B79F5) % 4294967296
		local t = st
		t = imul(bxor(t, rshift(t, 15)), bor(1, t))
		t = bxor((t + imul(bxor(t, rshift(t, 7)), bor(61, t))) % 4294967296, t)
		return bxor(t, rshift(t, 14)) / 4294967296
	end
end

return U
