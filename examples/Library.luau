-- Pinned to a reviewed version of the Arod UI library.
local Library = assert(loadstring(game:HttpGet('https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/219728e3a7e2b0a6af3b9c7b47ec7e3d92aac8f5/Arod.luau')))()
local Window = Library:CreateWindow({Title = 'Arod', Icon = 'orbit', Settings = true})
local Main = Window:CreateFolder('Main', 'house')

Main:Button('Show notification', function()
    Library:Notify({Title = 'Arod', Content = 'Your button works.', Icon = 'check'})
end)

Library:Start()
