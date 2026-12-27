local fs = require('@lune/fs')
local luau = require('@lune/luau')
local source = fs.readFile('editor/ModernDemo.client.luau')
local body = assert(source:match('(local function profileScene.-)local function addProfile'), 'missing profile scene selector')
local scene = luau.load(body .. 'return profileScene')()
for _,case in {
    {0, 4, 'Good night', 3}, {5, 11, 'Good morning', 0}, {12, 16, 'Good afternoon', 1},
    {17, 20, 'Good evening', 2}, {21, 23, 'Good night', 3},
} do
    for hour = case[1], case[2] do
        local greeting, row = scene(hour)
        assert(greeting == case[3] and row == case[4], 'wrong greeting or mountain scene at hour '..hour)
    end
end
print('PASS: greeting and matching profile banner for all 24 local hours')
