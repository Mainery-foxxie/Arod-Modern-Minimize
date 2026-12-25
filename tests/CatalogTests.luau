local catalog = require("../assets/icons/Catalog")
local serde = require("@lune/serde")

assert(catalog.lucide.house == "98755624629571")
assert(catalog.craft["dumbbell -stroke"][2] == 192)
assert(catalog.geist.accessibility[1] == "133454478968909")
assert(catalog.geist["accessibility-unread"][5] == "accessibility-unread2")

local counts = { lucide = 1715, craft = 998, geist = 465, gravity = 781, solar = 7330, sfsymbols = 6984 }
local sizes = { craft = 96, geist = 128 }
-- From the pinned source: sort tab-separated name, ID, crop and optional layer rows, then join with LF.
local digests = {
	lucide = "a53bf6135784f3c9fc39558c9cb3ab717a01f28ffcc757c12da29560450c4c98",
	craft = "605a3ed647d8ef1431164c0654793e65dd10a181f4901625091c31f212c88e9a",
	geist = "9c70c5e9bb0aaeff2b7afc16440a3072f2dd68758f8ec81cbb9dd50e1b133d3d",
	gravity = "77227b7dbd1ce0b45bb01c7fcb02cd21917bbf53b72e6e30fea01f20b776f732",
	solar = "10acdcf608ff286352a0ea67b31995d128526ba5f7edab5722243c7937c7a437",
	sfsymbols = "27b25c8b21ff9b4310e80a46a80e5de7444c2e86711d64c6c6c8744ad012599a",
}

for pack in catalog do
	assert(counts[pack], `Unexpected pack: {pack}`)
end

local total, layers = 0, 0
for pack, count in counts do
	local icons = catalog[pack]
	assert(type(icons) == "table", `Missing pack: {pack}`)
	local rows = {}
	for name, entry in icons do
		local key = `{pack}.{name}`
		assert(type(name) == "string" and name ~= "", `Invalid name: {key}`)
		local id = entry
		if sizes[pack] then
			assert(type(entry) == "table" and (#entry == 4 or #entry == 5), `Invalid sprite: {key}`)
			id = entry[1]
			local size, layer = entry[4], entry[5]
			assert(size == sizes[pack], `Invalid size: {key}`)
			for i = 2, 3 do
				local offset = entry[i]
				assert(type(offset) == "number" and offset % size == 0, `Invalid offset: {key}`)
				assert(offset >= 0 and offset + size <= 1024, `Crop out of bounds: {key}`)
			end
			if layer ~= nil then
				assert(type(icons[layer]) == "table" and icons[layer][5] == nil, `Invalid layer: {key}`)
				layers += 1
			end
		end
		assert(type(id) == "string" and id:match("^[1-9]%d*$"), `Invalid ID: {key}`)
		local fields = if sizes[pack] then table.concat(entry, "\t") else id
		table.insert(rows, name .. "\t" .. fields)
	end
	assert(#rows == count, `{pack}: expected {count} icons, got {#rows}`)
	table.sort(rows)
	assert(serde.hash("sha256", table.concat(rows, "\n")) == digests[pack], `Source mismatch: {pack}`)
	total += #rows
end
assert(layers == 9, `Expected 9 second layers, got {layers}`)
print(`Catalog passed: {total} icons in 6 packs, {layers} second layers`)
