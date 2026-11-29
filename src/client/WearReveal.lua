-- Beta 49 note 3 (Spencer: "it needs to show the outfit item won from the egg first, by itself, and then put it on the
-- pet; only that outfit item won on the base mesh of the pet and then that shows in the preview etc"): the clock of a
-- wearable's reveal on the hatch stage, pure (no requires, no engine). HatchDisplayItem poses the pet from it; GiftStage
-- holds the stage's words for it (textDelay) and lets a tap skip it (skipUntil).
--   1 alone  the won item by itself, centred and big, slowly turning, no pet (from the hero's appear, `alone` s)
--   2 fly    the item flies and shrinks onto its slot; the pet (its base look: RackShop.wearing) fades in under it
--   3 pop    it lands with a pop (1 -> over -> 1), sparks and the soft pop sound
--   4 on     the pet wearing it; then the name, sticker and keys (text)
-- Reduced Motion: no turn, no fly, no pop: the item alone, then a short cross-fade (out, in) to the pet wearing it.
-- Every age is on the hatch clock (HatchDisplayPose); `shift` is the tier's later burst (the Rare jackpot), 0 otherwise.
local Wear={}
Wear.Timing=table.freeze({appear=1.10,alone=.90,fly=.45,grow=.35,over=1.12,petIn=.25,
	turn=math.rad(40),startYaw=math.rad(-30),fill=.9,maxGrow=8})
Wear.Reduced=table.freeze({swap=.95,cross=.20})
Wear.Order=table.freeze({"alone","fly","pop","on"})

local function smooth(u)u=math.clamp(u,0,1);return u*u*(3-2*u)end
-- Pure: where the reveal is at hatch clock `age`. -> {phase, alone (1: the item's solo pose, 0: on the pet), turn (its
-- extra yaw, radians), scale (the pop's multiplier), pet (the pet's opacity 0..1), item (the item's opacity 0..1)}.
function Wear.phase(age,shift,reduced)
	local t=(tonumber(age)or 0)-(tonumber(shift)or 0)
	if reduced then
		local R=Wear.Reduced;local half=R.cross*.5
		if t<R.swap then return {phase="alone",alone=1,turn=0,scale=1,pet=0,item=1}end
		if t<R.swap+half then return {phase="alone",alone=1,turn=0,scale=1,pet=0,item=1-(t-R.swap)/half}end
		if t<R.swap+R.cross then local f=(t-R.swap-half)/half;return {phase="on",alone=0,turn=0,scale=1,pet=f,item=f}end
		return {phase="on",alone=0,turn=0,scale=1,pet=1,item=1}
	end
	local W=Wear.Timing
	local flyAt=W.appear+W.alone;local popAt=flyAt+W.fly;local onAt=popAt+W.grow
	if t<flyAt then
		return {phase="alone",alone=1,turn=W.startYaw+W.turn*math.max(0,t-W.appear),scale=1,pet=0,item=1}
	end
	if t<popAt then
		local e=smooth((t-flyAt)/W.fly)
		local turn=(W.startYaw+W.turn*W.alone)*(1-e)
		return {phase="fly",alone=1-e,turn=turn,scale=1,pet=smooth((t-flyAt)/W.petIn),item=1}
	end
	if t<onAt then
		local u=(t-popAt)/W.grow
		return {phase="pop",alone=0,turn=0,scale=1+(W.over-1)*math.sin(math.pi*u),pet=1,item=1}
	end
	return {phase="on",alone=0,turn=0,scale=1,pet=1,item=1}
end
-- Pure: the age the pet is fully dressed (the reveal's last moving beat).
function Wear.endAt(shift,reduced)
	if reduced then local R=Wear.Reduced;return R.swap+R.cross+(tonumber(shift)or 0)end
	local W=Wear.Timing
	return W.appear+W.alone+W.fly+W.grow+(tonumber(shift)or 0)
end
-- Pure: how long the words wait after the stage's own ready beat (`ready`), so they land as the item is on.
function Wear.textDelay(ready,shift,reduced)
	return math.max(0,Wear.endAt(shift,reduced)-(tonumber(ready)or 0))
end
-- Pure: the solo pose's size for an item `itemSize` beside the pet `petSize` (both Vector3-like {X,Y,Z}): it fills
-- `fill` of the pet's larger side, never shrinking it and never more than maxGrow times.
function Wear.soloScale(itemSize,petSize)
	local W=Wear.Timing
	local item=math.max(itemSize.X,itemSize.Y,itemSize.Z,1e-3)
	local pet=math.max(petSize.X,petSize.Y)
	if not(pet>0)then return 1 end
	return math.clamp(W.fill*pet/item,1,W.maxGrow)
end
return table.freeze(Wear)
