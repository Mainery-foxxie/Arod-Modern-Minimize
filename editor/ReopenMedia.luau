local Run=game:GetService('RunService')
local Gui=game:GetService('GuiService')
local Storage=game:GetService('ReplicatedStorage')
local Gif=require(Storage:WaitForChild('ReopenGif'))

local function load(value,checkpoint)
    local data
    if value==Gif.bundled then
        data=game:GetService('EncodingService'):Base64Decode(buffer.fromstring(script.Parent.Lanterns.Value))
    else
        local fetch=Run:IsStudio() and Storage:FindFirstChild('ArodGifFetch')
        if not fetch then return nil,'GIF links need Studio' end
        local message
        data,message=fetch:InvokeServer(value)
        if not data then return nil,message end
    end
    return Gif.decode(buffer.tostring(data),checkpoint)
end

-- Use a single small canvas for the preview and the closed window's button.
return function(lib,page,root,preview,launcher,showPreview,status)
    local frame=page.Parent
    local current,canvas,clip,playback
    local generation=0
    local function stop()
        if playback then playback:Disconnect(); playback=nil end
    end
    local function refresh()
        stop()
        if not clip then return end
        if launcher.Visible then
            launcher.ImageContent=Content.fromObject(canvas)
            launcher.ReopenIcon.Visible=false
        else
            local y=preview.AbsolutePosition.Y-page.AbsolutePosition.Y
            if not (frame.Visible and frame.Sidebar.Visible and page.Visible and root.Visible)
                or y+preview.AbsoluteSize.Y<0 or y>page.AbsoluteWindowSize.Y then return end
        end
        local index=1
        local remaining=clip.frames[1].ms
        canvas:WritePixelsBuffer(Vector2.zero,canvas.Size,clip.frames[1].pixels)
        if #clip.frames==1 or lib:MotionInfo(1).Time==0 then return end
        playback=Run.Heartbeat:Connect(function(dt)
            remaining-=dt*1000
            if remaining>0 then return end
            repeat
                index=index%#clip.frames+1
                remaining+=clip.frames[index].ms
            until remaining>0
            canvas:WritePixelsBuffer(Vector2.zero,canvas.Size,clip.frames[index].pixels)
        end)
    end
    local function release()
        generation+=1
        stop()
        clip=nil
        if canvas then
            preview.Image=''
            launcher.Image=''
            canvas:Destroy()
            canvas=nil
        end
    end
    local function set(value)
        if current==value then return end
        release()
        current=value
        local token=generation
        if not Gif.source(value) then
            status(value=='' and 'Title icon' or 'Loading image…')
            lib.UI.IconImage(preview,value~='' and 'rbxassetid://'..value or '',function(loaded)
                if generation~=token then return end
                showPreview(loaded)
                status(value=='' and 'Title icon' or loaded and 'Image ready' or 'Image unavailable',value~='' and not loaded)
            end)
            return
        end
        preview.Image=''
        showPreview(false)
        status('Loading GIF…')
        task.defer(function()
            local start=os.clock()
            local function checkpoint()
                if os.clock()-start>.006 then task.wait(); start=os.clock() end
                assert(token==generation,'Image changed')
            end
            local ok,decoded,message=pcall(load,value,checkpoint)
            if generation~=token then return end
            if not ok or not decoded then
                current=nil
                status(message or 'GIF unavailable',true)
                return
            end
            local made,image=pcall(function()
                return game:GetService('AssetService'):CreateEditableImage({Size=Vector2.new(decoded.width,decoded.height)})
            end)
            if not made or not image then current=nil; status('No image memory',true); return end
            canvas,clip=image,decoded
            preview.ImageContent=Content.fromObject(canvas)
            showPreview(true)
            status('GIF · '..#clip.frames..' frames')
            refresh()
        end)
    end
    for _,obj in {frame,frame.Sidebar,page,root,launcher} do obj:GetPropertyChangedSignal('Visible'):Connect(refresh) end
    page:GetPropertyChangedSignal('CanvasPosition'):Connect(refresh)
    local system=Gui:GetPropertyChangedSignal('ReducedMotionEnabled'):Connect(refresh)
    frame.Destroying:Once(function() system:Disconnect(); release() end)
    return set,refresh
end
