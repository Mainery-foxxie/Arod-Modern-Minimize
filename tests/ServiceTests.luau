-- Exercise the client service bindings with and without the optional reference API.
local fs = require('@lune/fs')
local luau = require('@lune/luau')
local roblox = require('@lune/roblox')
local game = roblox.Instance.new('DataModel')
local source = fs.readFile('Arod.luau')
for _, path in {'Arod.luau', 'ArodReal.luau', 'editor/ModernDemo.client.luau', 'tests/StudioTests.luau'} do
    assert(luau.load(fs.readFile(path), {environment = {}, debugName = path}), path .. ' failed to compile')
end
local beforePlayer = assert(source:find('local player: Player', 1, true))
local bindings = source:sub(1, beforePlayer - 1) .. 'return {TweenService, UIS, Players, RunService, TextService, ContentProvider, guiService}'
local services = {'TweenService','UserInputService','Players','RunService','TextService','ContentProvider','GuiService'}
for _, api in {'cloneref', 'clonereference', 'studio'} do
    local calls = {}
    local env = {game = game}
    if api ~= 'studio' then
        env[api] = function(instance)
            assert(typeof(instance) == 'Instance')
            calls[instance.ClassName] = (calls[instance.ClassName] or 0) + 1
            return instance
        end
    end
    local values = luau.load(bindings, {environment = env})()
    for i, name in services do
        assert(values[i] == game:GetService(name), name .. ' binding changed')
        if api ~= 'studio' then assert(calls[name] == 1, api .. ' expected once for ' .. name) end
    end
end
print('PASS: UI service references and ordinary Studio bindings')
