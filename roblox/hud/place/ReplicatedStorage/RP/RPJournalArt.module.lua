local M={}
local V=require(script.Parent.RPVector)
local hex=Color3.fromHex
function M.round(f,n)
 local u=f:FindFirstChildOfClass("UICorner") or Instance.new("UICorner",f)
 u.CornerRadius=UDim.new(0,n*2)
 return f
end
function M.icon(K,p,key,x,y,unit,color)
 return V.draw(p,key,x,y,unit*7,color)
end
function M.emblem(K,p,id,x,y,unit,on)
 local d=unit*11
 M.round(K.R(p,x,y,d,d,on and hex("363841") or hex("363841")),5)
 V.draw(p,id,x+2*unit,y+2*unit,unit*7,on and hex("BABBC1") or hex("F7F7F8"))
end
function M.sky(K,p,w)
 local f=M.round(K.R(p,0,0,w,72,Color3.new(1,1,1)),8)
 local g=Instance.new("UIGradient",f)
 g.Color=ColorSequence.new(hex("27292F"),hex("363841"))
 g.Rotation=-12
 V.draw(f,"award",w-65,10,50,hex("BABBC1"))
end
return M