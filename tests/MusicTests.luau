local fs = require('@lune/fs')
local luau = require('@lune/luau')
local source = fs.readFile('assets/settings/Appearance.luau')
local functions = assert(source:match('(local function matchesTrack.-)local function musicPlayer'), 'missing playlist functions')
local matches, pick = luau.load(functions .. 'return matchesTrack, pickTrack')()
local tracks = {{name='One',id='1'}, {name='Two [Live]',id='2',favorite=true}, {name='Three',id='3'}}
assert(matches(tracks[2], '[li', true) and not matches(tracks[1], '', true))
assert(matches(tracks[1], 'ONE', false) and not matches(tracks[3], 'One', false))
assert(pick({}, '', 1)==nil and pick({tracks[1]}, '1', 0)=='1')
assert(pick(tracks,'1',-1)=='3' and pick(tracks,'3',1)=='1')
assert(pick(tracks,'',1)=='1' and pick(tracks,'',-1)=='3')
for _,track in tracks do
    local id=pick(tracks,track.id,0)
    assert(id~=track.id and tracks[tonumber(id)])
end
print('PASS: search, favorites, wraparound and shuffle')
