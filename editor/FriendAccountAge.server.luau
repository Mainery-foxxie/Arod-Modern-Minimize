-- AccountAge is server-authoritative. Only answer for a friend currently in this server.
local players = game:GetService("Players")
local lookup = Instance.new("RemoteFunction")
lookup.Name = "ArodFriendAge"
local nextRequest = {}

lookup.OnServerInvoke = function(viewer, peer)
    if typeof(peer) ~= "Instance" or not peer:IsA("Player") or peer.Parent ~= players or peer == viewer then return nil end
    local remaining = (nextRequest[viewer] or 0) - os.clock()
    if remaining > 0 then return nil, remaining end
    nextRequest[viewer] = os.clock() + 0.5
    local ok, friend = pcall(function() return viewer:IsFriendsWithAsync(peer.UserId) end)
    if ok and friend and peer.Parent == players then return peer.AccountAge end
    return nil
end
players.PlayerRemoving:Connect(function(viewer) nextRequest[viewer] = nil end)
lookup.Parent = game:GetService("ReplicatedStorage")
