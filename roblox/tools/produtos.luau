-- Gera tools/produtos.json (lista de Developer Products) a partir de src/shared/Products.luau.
-- Uso: luau tools/produtos.luau > tools/produtos.json
-- (o teste de fumaça confere se o JSON está em dia com o catálogo)
local P = require("../src/shared/Products")
local function esc(s: string): string
	return (string.gsub(s, '[%c"\\]', function(c)
		return string.format("\\u%04x", string.byte(c))
	end))
end
local lines = {}
for _, p in P.list do
	table.insert(lines, string.format('  {"key": "%s", "robux": %d, "name": "%s", "kind": "%s"}', esc(p.key), p.robux, esc(p.name), esc(p.kind)))
end
print("[\n" .. table.concat(lines, ",\n") .. "\n]")
