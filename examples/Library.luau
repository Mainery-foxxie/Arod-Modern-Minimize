-- Pinned to a reviewed version of the Arod UI library.
local Library = assert(loadstring(game:HttpGet('https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/dbdfd485a7c4ffba26fd9b8a1df3b486ce4e00f2/Arod.luau')))()
local Window = Library:CreateWindow({Title = 'Arod', Icon = 'orbit', Settings = true})
local Main = Window:CreateFolder('Main', 'house')

Main:Button('Show notification', function()
    Library:Notify({Title = 'Arod', Content = 'Your button works.', Icon = 'check'})
end)

Library:Start()
