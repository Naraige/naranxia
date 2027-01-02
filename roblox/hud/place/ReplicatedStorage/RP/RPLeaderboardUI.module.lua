local Http=game:GetService("HttpService")
local hex=Color3.fromHex
local medals={"ffcf69","D9DCE4","e7a474"}
return function(K,RP,player,p,c,tab,selectTab)
	local boards=require(RP.RPBoards)
	local tabs={"Time","Wealth","Rolls","Crown"}
	tab=math.clamp(tab or 1,1,#tabs)
	local mobile=c.mobile or c.touch
	local pixels=math.max(.5,c.pixels or 1)
	local tabH=mobile and math.clamp(math.ceil(40/pixels)-3,23,45) or 21
	local labels=mobile and require(RP.RPGuideArt)
	local header=mobile and tabH+26 or 45
	local function label(parent,body,x,y,width,height,sc,tone,align,truncate)
		if mobile then
			local al=align=="center" and Enum.TextXAlignment.Center or align=="right" and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left
			local x0=align=="center" and x-width*.5 or align=="right" and x-width or x
			return labels.text(parent,body,x0,y,width,height,sc*14,tone,al)
		end
		return K.T(parent,body,x,y+(height-9)*.5,sc,tone,{w=width,fit=true,al=align,trunc=truncate})
	end
	for i,name in tabs do
		local b=K.bevelBtn(p,c.x+(i-1)*c.w/#tabs,c.y+(mobile and 1 or 0),c.w/#tabs-4,tabH,name,i==tab and "gold" or "dark",function()
			if i~=tab then selectTab(i) end
		end,{sc=mobile and math.min(1,25/tabH) or .82})
		b.Name="RankTab_"..name
	end
	local w=c.w-8
	local labelY=c.y+(mobile and tabH+5 or 29)
	local labelH=mobile and 19 or 9
	label(p,boards.specs[tab][1].."   ·   Top 10",c.x,labelY,w*.56,labelH,.89,K.KC.gold)
	local state=label(p,"",c.x+w,labelY,w*.42,labelH,.74,hex("BABBC1"),"right")
	local sf=Instance.new("ScrollingFrame")
	sf.Name="TopTen"
	sf.Position=K.U2(c.x,c.y+header)
	sf.Size=K.U2(c.w,c.h-header)
	sf.BackgroundTransparency=1 sf.BorderSizePixel=0
	sf.ScrollBarThickness=5 sf.ScrollBarImageColor3=K.KC.gold
	sf.ScrollingDirection=Enum.ScrollingDirection.Y
	sf.Parent=p
	local pitch=mobile and math.clamp(math.ceil(29/pixels),24,35) or math.clamp(math.floor((c.h-header)/10),21,30)
	sf.CanvasSize=K.U2(0,pitch*10)
    local liveKey=(tab==2 or tab==3) and ("RankRows"..tab) or nil
	local cache={}
	local function refresh()
		if not sf.Parent then return end
		local ok,data=pcall(Http.JSONDecode,Http,RP:GetAttribute("RankRows") or "{}")
		if not ok or type(data)~="table" then state.Text="Waiting for scores" return end
		state.Text=data.status or "Loading…"
		local records=(data.rows or {})[tab] or {}
        if liveKey then
            local encoded=RP:GetAttribute(liveKey)
            if encoded then
                local good,latest=pcall(Http.JSONDecode,Http,encoded)
                if good and type(latest)=="table" then records=latest end
            end
        end
		local own=player.UserId
		if tab==boards.CROWN then own=player:GetAttribute("FactionId") end
		for i=1,10 do
			local r=records[i]
			local mine=r~=nil and own~=nil and tostring(r.id)==tostring(own)
            -- A changing clock or purse should not recreate portraits or banners.
            local key=r and Http:JSONEncode({r.id,r.name,mine,r.tag or "",r.c1 or "",r.c2 or "",r.pat or ""}) or "-"
            if cache[i] and cache[i].key==key then
                local score=cache[i].score
                if score and r and score.Text~=r.text then score.Text=r.text end
                continue
            end
			if cache[i] then cache[i].frame:Destroy() end
			local h=pitch-2
			local row=K.R(sf,0,(i-1)*pitch,w,h,hex(mine and "363841" or "1C1D21"))
			row:SetAttribute("Illuminated",true)
			Instance.new("UICorner",row).CornerRadius=UDim.new(0,8)
			row.Name="Rank"..i
			cache[i]={key=key,frame=row}
			local tint=hex(mine and "F7F7F8" or r and medals[i] or "F7F7F8")
			label(row,"#"..i,15,0,24,h,.85,tint,"center")
			if not r then label(row,"—",34,0,24,h,.85,K.KC.dim) continue end
			if tab==boards.CROWN then
				boards.banner(row,r,K.U2(32,1),K.U2((h-2)*.667,h-2))
			else
				local image=Instance.new("ImageLabel")
				image.BackgroundColor3=hex("27292F") image.BorderSizePixel=0
				Instance.new("UICorner",image).CornerRadius=UDim.new(.5,0)
				image.Position=K.U2(29,1) image.Size=K.U2(h-2,h-2)
				image.Image="rbxthumb://type=AvatarHeadShot&id="..r.id.."&w=150&h=150"
				image.Parent=row
			end
			local name=tab==boards.CROWN and ("["..(r.tag or "").."]  "..r.name) or "@"..r.name
			local scoreWidth=tab==2 and math.min(165,w*.45) or math.min(128,w*.36)
			local nameX=mobile and 32+h or 60
			local suffix=mine and (tab==boards.CROWN and "  ·  Your faction" or "  ·  You") or ""
			label(row,name..suffix,nameX,0,w-scoreWidth-nameX-12,h,.9,mine and tint or K.KC.txt,nil,true)
            cache[i].score=label(row,r.text,w-7,0,scoreWidth,h,.84,tint,"right")
		end
	end
	refresh()
	local link=RP:GetAttributeChangedSignal("RankRows"):Connect(refresh)
    local fast=liveKey and RP:GetAttributeChangedSignal(liveKey):Connect(refresh)
	local membership=tab==boards.CROWN and player:GetAttributeChangedSignal("FactionId"):Connect(refresh)
	sf.Destroying:Once(function() link:Disconnect() if fast then fast:Disconnect() end if membership then membership:Disconnect() end end)
end
