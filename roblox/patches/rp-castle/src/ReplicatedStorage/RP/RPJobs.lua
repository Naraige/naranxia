-- RPJobs: the jobs of the castle, kept to the two the game needs (the King's choice): the Blacksmith makes weapons at the Forge, the
-- Armourer armour and shields at the Armoury. A task is three stages played on the real piece at the station (RPWork):
--   Blacksmith: Heat (bellows, read the colour of the steel), Hammer (strike the glowing spots in rhythm), Sharpen (grind the dull edge)
--   Armourer:   Shape (beat the dents out in rhythm), Rivet (set each rivet with two blows), Polish (rub the tarnish off)
local J = {}
J.list = {
	{ id = "blacksmith", key = "forge", gesture = "timing", name = "Blacksmith", room = "Forge", game = "Heat the steel, hammer it in rhythm, then sharpen the edge", makes = "Weapons" },
	{ id = "armourer", key = "armoury", gesture = "order", name = "Armourer", room = "Armoury", game = "Beat out the dents, set the rivets, then polish", makes = "Armour, helmets, shields" },
}
J.byId = {}
for _, j in ipairs(J.list) do J.byId[j.id] = j end
-- the five tiers of a job (doc: Progression d'un métier): crowns and XP for each task done, XP needed for each level of the tier
J.TIERS = {
	{ name = "Apprentice", gold = { 4, 8 }, xp = 10, need = 360 },
	{ name = "Journeyman", gold = { 9, 14 }, xp = 12, need = 1080 },
	{ name = "Artisan", gold = { 15, 22 }, xp = 14, need = 1800 },
	{ name = "Master", gold = { 23, 32 }, xp = 16, need = 2520 },
	{ name = "Grand Master", gold = { 33, 45 }, xp = 18, need = 3240 },
}
J.MAX = 50
-- Shared station centres in the 272 x 272 workshops. The middle aisle stays clear.
J.STATIONS = {}
for _,z in {60,125,190} do
	for _,x in {49,99,173,223} do
		if z~=60 or x==49 or x==223 then
			table.insert(J.STATIONS,{x/272,z/272})
		end
	end
end

J.MODES={
	blacksmith={{"heat","Heat"},{"hammer","Hammer"},{"sharpen","Sharpen"}},
	armourer={{"shape","Shape"},{"rivet","Rivet"},{"polish","Polish"}},
}
-- the colours of hot steel, as a smith reads them (heat bands 1 to 6; 6 burns the steel)
J.HEAT={"Black","Dull red","Cherry","Orange","Yellow","White"}
J.SPOTS={hammer=5,sharpen=6,shape=9,rivet=8,polish=6} -- places on the piece for each stage

-- Both sides replay the same puzzle from the same seed. Only server progress can award a task.
-- A move is a whole number: the place on the piece that was worked, plus the place count when the blow was badly timed.
function J.puzzle(mode,seed,tier)
	local rng=Random.new(seed)
	local p={mode=mode,step=1,errors=0,turns=0,seq={},used={},tier=tier}
	local function shuffle(a)
		for i=#a,2,-1 do local j=rng:NextInteger(1,i) a[i],a[j]=a[j],a[i] end
		return a
	end
	if mode=="heat" then
		p.heat=1
		for i=1,2+math.floor(tier/2) do p.seq[i]=rng:NextInteger(3,5) end -- Cherry, Orange or Yellow
	elseif mode=="hammer" or mode=="shape" then
		local n=J.SPOTS[mode]
		local last=0
		for i=1,(mode=="hammer" and 6 or 5)+2*tier do
			local k=rng:NextInteger(1,n-1)
			if k>=last then k+=1 end -- never the same spot twice in a row
			p.seq[i]=k
			last=k
		end
	elseif mode=="rivet" then
		local holes=shuffle({1,2,3,4,5,6,7,8})
		for i=1,math.min(8,3+tier) do p.seq[i]=holes[i] end
	elseif mode=="sharpen" or mode=="polish" then
		local places=shuffle({1,2,3,4,5,6})
		for i=1,math.min(6,2+tier) do p.seq[i]=places[i] end
		table.sort(p.seq)
		p.todo={}
		for _,k in p.seq do p.todo[k]=true end
	else return nil end
	return p
end
function J.move(p,k)
	if not p or p.done or type(k)~="number" or k%1~=0 or k<1 then return nil end
	local mode,target=p.mode,p.seq[p.step]
	local hit,err=false,false
	if mode=="heat" then
		if k>6 then return nil end
		p.heat=k
		hit=k==target
		err=k>target -- too hot: scale burnt off the steel; too cold only wastes a heat
		if hit then p.step+=1 end
	elseif mode=="hammer" or mode=="shape" or mode=="rivet" then
		local n=J.SPOTS[mode]
		if k>2*n then return nil end
		if (k-1)%n+1~=target then return nil end -- always the place that was shown
		hit=k==target
		err=not hit
		p.step+=1
	else -- sharpen, polish: any place still to do, in any order
		local n=J.SPOTS[mode]
		if k>(mode=="sharpen" and 2*n or n) then return nil end
		local at=(k-1)%n+1
		if not p.todo[at] or p.used[at] then return nil end
		p.used[at]=true
		hit=k<=n
		err=not hit -- ground too long: the edge lost its temper
		p.step+=1
	end
	if err then p.errors+=1 end
	p.turns+=1
	p.done=p.step>#p.seq or p.turns>=64
	if p.done then
		p.score=p.step>#p.seq and math.max(0,1-p.errors/(#p.seq+(mode=="heat" and 2 or 0))) or 0
	end
	return hit
end
function J.an(word) return (word:find("^[AEIOU]") and "an " or "a ") .. word end -- "an Armourer", "a Dyer"
function J.tier(level) return math.clamp(math.ceil(level / 10), 1, #J.TIERS) end
-- the shortest time a task can take, per gesture, in seconds: a faster finish is refused (doc: Modération)
J.MIN_TIME = { timing = 1.5, order = 2 }
return J
