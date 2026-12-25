-- Only the local Studio editor can request media. Never forward a general-purpose URL.
if not game:GetService('RunService'):IsStudio() then return end
local storage=game:GetService('ReplicatedStorage')
local http=game:GetService('HttpService')
local gif=require(storage:WaitForChild('ReopenGif'))
local remote=Instance.new('RemoteFunction')
remote.Name='ArodGifFetch'
local busy,nextRequest=false,0
remote.OnServerInvoke=function(_,url)
    if not gif.isLink(url) then return nil,'Use a direct HTTPS GIF link from a supported site.' end
    if busy or os.clock()<nextRequest then return nil,'Wait a moment and try again.' end
    busy,nextRequest=true,os.clock()+2
    local ok,response=pcall(function()
        return http:RequestAsync({Url=url,Method='GET',Timeout=12,Headers={Accept='image/gif'}})
    end)
    busy=false
    if not ok or not response.Success then return nil,'GIF unavailable. Check the link or its expiry.' end
    local data=response.Body
    if #data>gif.maxBytes then return nil,'Choose a GIF under 5 MB.' end
    if not data:match('^GIF8[79]a') then return nil,'The link must point directly to a GIF file.' end
    return buffer.fromstring(data)
end
remote.Parent=storage
