-- Run in Real with the Background row in view, motion on and the GIF tile in view.
return function(lib)
    local page=lib.Gui:FindFirstChild('ThemeSwatches',true).Parent
    local track=page.Appearance.Background.Rows.Gallery.Choices
    local tile=track.Image
    assert(tile.Caption.Text=='GIF','Add a custom animated GIF first')
    local pos=tile.AbsolutePosition
    local y,x=pos.Y-page.AbsolutePosition.Y,pos.X-track.AbsolutePosition.X
    assert(lib.Gui.Enabled and page.Visible and page.Appearance.Visible and lib:MotionInfo(1).Time>0,'Open Appearance and enable motion')
    assert(y+tile.AbsoluteSize.Y>0 and y<page.AbsoluteWindowSize.Y and x+tile.AbsoluteSize.X>0 and x<track.AbsoluteWindowSize.X,'Scroll to the GIF tile')
    local function sample(label)
        local canvas=assert(label.ImageContent.Object,'Missing preview')
        return crypt.hash(buffer.tostring(canvas:ReadPixelsBuffer(Vector2.zero,canvas.Size)),'sha256')
    end
    local seen,count={},0
    for _=1,10 do
        local frame=sample(tile.Preview)
        if not seen[frame] then count+=1; seen[frame]=true end
        task.wait(.085)
    end
    assert(count>1,'GIF thumbnail stayed on one frame')
    if tile.Checkmark.Visible then
        assert(sample(tile.Preview)==sample(page.Parent.Backdrop.Artwork),'GIF preview and wallpaper are out of sync')
    end
    return count
end
