-- Shared by the Studio-only fetcher and the editor. Never send arbitrary URLs to HttpService.
local Gif = {maxBytes=5*1024*1024, bundled='Lanterns.gif'}

function Gif.isLink(url)
    if type(url)~='string' or #url>1024 or url:find('[%c%s\\#]') then return false end
    local host,path=url:lower():match('^https://([%w%.%-]+)(/[^?]*)')
    if not path or not path:match('%.gif$') or path:find('..',1,true) then return false end
    if host=='cdn.discordapp.com' or host=='media.discordapp.net' then
        return path:match('^/attachments/%d+/%d+/[%w_%.%%%-]+%.gif$')~=nil
    end
    return host=='i.imgur.com' or host:match('^media%d*%.giphy%.com$')~=nil or host:match('^media%d*%.tenor%.com$')~=nil
end

-- Current and legacy lantern links both work offline.
local assets='https://raw.githubusercontent.com/Mainery-foxxie/Arod-Modern-Minimize/main/assets/'
local bundledLinks={}
for _,base in {assets,assets..'images/'} do
    bundledLinks[base..Gif.bundled]=true
    bundledLinks[base..'Lanterns-Wallpaper.gif']=true
end
function Gif.source(value)
    if value==Gif.bundled or bundledLinks[value] then return Gif.bundled end
    if not Gif.isLink(value) then return nil end
    return value
end

-- GIF LZW codes use the low bits first and grow to twelve bits between clear codes.
local function indices(compressed,depth,count,checkpoint)
    assert(depth>=2 and depth<=8,'Invalid GIF code depth')
    local input=buffer.fromstring(compressed)
    local out=buffer.create(count)
    local clear=2^depth
    local codes=table.create(4096)
    for i=0,clear-1 do codes[i]=string.char(i) end
    local bits,nextCode,previous=depth+1,clear+2,nil
    local pos,written,steps=0,0,0
    while written<count do
        assert(pos+bits<=#compressed*8,'Truncated GIF codes')
        local code=buffer.readbits(input,pos,bits)
        pos+=bits
        steps+=1
        if checkpoint and steps%8192==0 then checkpoint() end
        if code==clear then
            bits,nextCode,previous=depth+1,clear+2,nil
        else
            assert(code~=clear+1 and code<=nextCode,'Invalid GIF code')
            local sequence=if code==nextCode then previous..previous:sub(1,1) else codes[code]
            assert(sequence and written+#sequence<=count,'Invalid GIF frame')
            buffer.writestring(out,written,sequence)
            written+=#sequence
            if previous and nextCode<4096 then
                codes[nextCode]=previous..sequence:sub(1,1)
                nextCode+=1
                if nextCode==2^bits and bits<12 then bits+=1 end
            end
            previous=sequence
        end
    end
    return out
end

function Gif.decode(bytes,checkpoint,maxSide)
    assert(type(bytes)=='string' and #bytes<=Gif.maxBytes and bytes:match('^GIF8[79]a'),'Invalid GIF header')
    local at=7
    local function take(n)
        assert(at+n-1<=#bytes,'Truncated GIF')
        at+=n
        return bytes:sub(at-n,at-1)
    end
    local function byte() return string.byte(take(1)) end
    local function word() local lo=byte(); return lo+256*byte() end
    local function palette(flags)
        if flags<128 then return nil end
        local colors={}
        for i=0,2^(flags%8+1)-1 do colors[i]=byte()+256*byte()+65536*byte()+0xff000000 end
        return colors
    end
    local function blocks(keep)
        local chunks={}
        repeat
            local n=byte()
            if n==0 then break end
            local data=take(n)
            if keep then table.insert(chunks,data) end
            assert(#chunks<65536,'Too many GIF blocks')
        until false
        return table.concat(chunks)
    end
    local width,height,flags=word(),word(),byte()
    assert(width>0 and height>0 and width*height<=4194304,'GIF resolution too large')
    take(2)
    local global=palette(flags)
    local scale=math.min(1,(maxSide or 96)/math.max(width,height))
    local w,h=math.max(1,math.round(width*scale)),math.max(1,math.round(height*scale))
    local canvas=buffer.create(w*h*4)
    local frames={}
    local area,disposal,delay,transparent=0,0,100,nil
    while true do
        if checkpoint then checkpoint() end
        local tag=byte()
        if tag==0x3b then break end
        if tag==0x21 then
            if byte()==0xf9 then
                assert(byte()==4,'Invalid GIF timing block')
                local control=byte()
                disposal=bit32.extract(control,2,3)
                delay=word()*10
                if delay<20 then delay=100 end
                local index=byte()
                transparent=if control%2==1 then index else nil
                assert(byte()==0,'Invalid GIF timing')
            else blocks(false) end
            continue
        end
        assert(tag==0x2c,'Invalid GIF block')
        local x,y,fw,fh,info=word(),word(),word(),word(),byte()
        area+=fw*fh
        assert(fw>0 and fh>0 and x+fw<=width and y+fh<=height,'Invalid GIF dimensions')
        assert(#frames<240 and area<=32000000 and (#frames+1)*w*h<=6400000,'GIF has too many pixels or frames')
        local colors=assert(palette(info) or global,'GIF palette missing')
        local depth=byte()
        local data=indices(blocks(true),depth,fw*fh,checkpoint)
        local rows={}
        if bit32.btest(info,64) then
            local n=0
            for _,pass in {{0,8},{4,8},{2,4},{1,2}} do
                for j=pass[1],fh-1,pass[2] do rows[j]=n; n+=1 end
            end
        end
        -- Composite only pixels visible at icon size, including partial frames and disposal.
        local pixels=buffer.create(w*h*4)
        buffer.copy(pixels,0,canvas)
        for j=0,h-1 do
            local sy=math.floor((j+.5)*height/h)-y
            if sy<0 or sy>=fh then continue end
            local row=(rows[sy] or sy)*fw
            for i=0,w-1 do
                local sx=math.floor((i+.5)*width/w)-x
                if sx<0 or sx>=fw then continue end
                local pos=4*(j*w+i)
                local index=buffer.readu8(data,row+sx)
                if index~=transparent then buffer.writeu32(pixels,pos,(assert(colors[index],'Missing GIF color'))) end
                if disposal==2 then buffer.writeu32(canvas,pos,0) end
            end
        end
        if disposal~=2 and disposal~=3 then buffer.copy(canvas,0,pixels) end
        table.insert(frames,{pixels=pixels,ms=delay})
        disposal,delay,transparent=0,100,nil
    end
    assert(#frames>0,'GIF has no frames')
    return {width=w,height=h,frames=frames}
end

return Gif
