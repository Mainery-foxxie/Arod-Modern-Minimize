-- Pinned to a reviewed version of the Arod UI library.
local Library = assert(loadstring(game:HttpGet('https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/7331e957813aa2bb48f1f481c32f648fc0de21cc/Arod.luau')))()
local Window = Library:CreateWindow({Title = 'Arod', Icon = 'orbit', Settings = true})
local Main = Window:CreateFolder('Main', 'house')

Main:Button('Show notification', function()
    Library:Notify({Title = 'Arod', Content = 'Your button works.', Icon = 'check'})
end)

Library:Start()
