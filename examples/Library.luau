-- Pinned to a reviewed version of the Arod UI library.
local Library = assert(loadstring(game:HttpGet('https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/7bc99abdd4ff4bcd097f2eb209d23c9931f0ca59/Arod.luau')))()
local Window = Library:CreateWindow({Title = 'Arod', Icon = 'orbit', Settings = true})
local Main = Window:CreateFolder('Main', 'house')

Main:Button('Show notification', function()
    Library:Notify({Title = 'Arod', Content = 'Your button works.', Icon = 'check'})
end)

Library:Start()
