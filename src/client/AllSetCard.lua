-- "You're all set!" (onboarding v3 brief section 3, switch Onboard "allset2"; Spencer's beta 37 note 7: "the youre all
-- set should be more fun and exciting too"). Shows only when Pet, Nest and Stars are truly done, in the garden, with no
-- menu open (BearNeeds waits for that). 5 s; any tap, B or Esc closes it once it has settled (beta 60 row 14, below).
--   0.0  the Bear jumps and spins (the server's leadCheer, every screen); 24 Aero bubbles and 16 confetti dots rise
--        from the bottom edge; `charge` at 1.0; a tick buzz
--   0.15 the card pops (0.85 -> 1.05 -> 1.0 over 0.3 s), the pet's headshot poking over its top edge
--   0.3, 0.38, 0.46  three small stamps (44 px: Pet, Nest, Stars) land with a gold tick: 1.4 -> 1.0 in 0.12 s,
--        `charge` 1.12 / 1.26 / 1.5, a tick buzz each (the onboarding fun pass: was 64 px, 0.2 s apart, so the ticks
--        read as done, not as homework)
--   0.6  the title punches (1.45 -> 1): `rarity_common`, a `pop` buzz, one light sweep across the card
--   1.2  "{pet} loves it here." and the gold button: "Hatch one!" (the paw prints to the egg machine) when the Stars
--        cover the cheapest egg, else "What's next?" (opens Things to do). It turns into "Hatch one!" when the gift
--        lands the Stars, never back.
--   the welcome gift, the card's hero (Spencer OK'd it 2026-11-27; ONBOARDING-FUN-PASS section 4): "+5 ★ Welcome
--        gift!", only once the server says Saved (WelcomeGift: once per save, paid in the save). From T.gift (0.9, or
--        when the answer lands, if later) the card grows Gift.grow px over 0.2 s and the gold pill pops; five gold Stars
--        burst from the pet's headshot and fly to it one by one (Gift.gap s apart, Gift.fly s each), each landing counts
--        one with `charge` rising; the last lands with `stars_total`, a `land` buzz and the pill punches 1.3. The sub-line
--        becomes "A welcome gift from {pet}.". A late answer keeps the card up Gift.hold s more (at most T.lifeMax).
--        Refused, slow or never: the card is exactly the one above, never held.
-- Reduced Motion: no confetti, spin or sweep (and the gift's count lands at once); the sound and the buzz stay.
-- Beta 60 row 14 (Spencer: "thing with the 5 extra stars wait at least a second after its animation finishes before it
-- can be clicked closed"): taps, B/Esc and the button do nothing until SettleGap s after the last beat (Card.settled:
-- the button at T.sub with no gift; the last Star's landing and the pill's punch with one; Reduced Motion: the gift's
-- start). Re-read on every tap, so a late gift pushes it back. The card's own 5 to 7 s life always ends later.
-- Beta 60 row 13 (Onboard `order3`, deps.course): "Tutorial complete!", the course's end card: four stamps (Hatch,
-- Play, Nest, Stamp) and the +5 welcome gift as the course-end gift; the rest as above.
-- Beta 61 row 3 (Spencer: "the complete thing should show until the player clicks things to do"): "Tutorial complete!"
-- (deps.course) stays up: no 5 to 7 s life, no tap-anywhere or B/Esc close (B/Esc are swallowed); only its own button
-- closes it ("What's next?": Things to do; A or Enter press it on a pad or keyboard), still SettleGap s after the last
-- beat (Card.closable). The +5 is the server's, asked as the card opens, as before (Card.stays, Card.press).
-- The onboarding cuts (PLAN-ONBOARD-CUTS, FABLE-ONBOARD-CUTS 1 to 3; Onboard `stampcard`, deps.stamp on the course card):
-- today's stamp is pressed here. Due at open: three stamps land, the fourth slot is a dashed ring round a ghost star, the
-- title is "One last stamp!" (no fanfare, the confetti held back) and the gold button (or the slot) stamps. The press claims
-- (again after Stamp.resend s, Stamp.tries in all); once the snapshot has it (clock C) the stamp lands, "+4 Stars" pops,
-- C+swap the title, confetti and "What's next?", C+gift the +5 (asked at C: the server wants the stamp first). Not saved
-- Stamp.giveUp s after the press: the title still celebrates, the slot stays empty, "Your stamp is waiting in Quests.".
-- Not due at open (already stamped): the card above exactly. self.base: where the gift's clock starts on this path.
-- The top half is pure (spec-checked offline); show() builds the card.
--   AllSetCard.show(playerGui, {copy(key, vars), pet (name), petId, appearance, play(cue, speed, gain), haptic(name),
--     reduced(), cheer() (the server's jump-spin), next() (opens Things to do), done(),
--     gift(arrived) (optional: asks the server once; calls arrived(stars) only on Saved),
--     stamp (optional: {view() -> Card.stampView's, claim() (the server's daily claim)}),
--     canHatch() (optional: the Stars cover the cheapest egg now), hatch() (optional: the way to the egg machine)})
--     -> card ({close(), gift(stars)})
local Card={};Card.__index=Card

local function smooth(u)u=math.clamp(u,0,1);return u*u*(3-2*u)end
-- ── Pure ─────────────────────────────────────────────────────────────────────────────────────────────────────────────
Card.T=table.freeze({card=.15,stamps={.3,.38,.46},title=.6,sub=1.2,life=5,lifeMax=7,gift=.9,closeAfter=.4,
	pop=.3,popFrom=.85,popPeak=1.05,stamp=.12,stampFrom=1.4,punch=1.45,punchTime=.12,sweep=.5,cheer=0})
Card.Size=table.freeze({w=320,h=210,maxW=360,maxH=260,corner=22,headshot=72,glass=.08,stamp=44,stampGap=76,pill=34,pillW=220,pillY=134})
Card.Ink=Color3.fromHex("#0E0F12")
Card.Gold=Color3.fromHex("#FFC14D")
Card.Button=Color3.fromHex("#FFC14D")
Card.GiftFill=Color3.fromHex("#FFF1B8");Card.GiftInk=Color3.fromHex("#7A4B00") -- Fable 2026-12-19
Card.Confetti=table.freeze({Color3.fromHex("#22B8F2"),Color3.fromHex("#FFB52A"),Color3.fromHex("#2FCB5A"),Color3.fromHex("#FF6FA8")})
Card.Bubbles=24;Card.Dots=16;Card.Rise=1.8
Card.Stamps=table.freeze({{key="onbAllSet.pet",icon="hand"},{key="onbAllSet.nest",icon="moon"},{key="onbAllSet.stars",icon="deck"}})
-- beta 60 (`order3`): the course's four, each 0.08 s after the one before (the fourth at 0.54, still before the title)
Card.CourseStamps=table.freeze({{key="onbAllSet.hatchStamp",icon="egg"},{key="onbAllSet.play",icon="deck"},{key="onbAllSet.nest",icon="moon"},
	{key="onbAllSet.stamp",glyph="★"}})
Card.CourseStampAt=table.freeze({.3,.38,.46,.54})
Card.CourseGap=70 -- px between the four stamps' centres (the three's is Size.stampGap)
-- The sounds and buzzes, in time (existing cues only): {at, cue, speed} and {at, haptic}.
Card.Cues=table.freeze({{at=0,cue="charge",speed=1},{at=.3,cue="charge",speed=1.12},{at=.38,cue="charge",speed=1.26},
	{at=.46,cue="charge",speed=1.5},{at=.6,cue="rarity_common",speed=1}})
Card.Buzz=table.freeze({{at=0,haptic="settle"},{at=.3,haptic="land"},{at=.38,haptic="land"},{at=.46,haptic="land"},{at=.6,haptic="pop"}})
Card.CourseCues=table.freeze({{at=0,cue="charge",speed=1},{at=.3,cue="charge",speed=1.12},{at=.38,cue="charge",speed=1.26},
	{at=.46,cue="charge",speed=1.4},{at=.54,cue="charge",speed=1.55},{at=.6,cue="rarity_common",speed=1}})
Card.CourseBuzz=table.freeze({{at=0,haptic="settle"},{at=.3,haptic="land"},{at=.38,haptic="land"},{at=.46,haptic="land"},{at=.54,haptic="land"},{at=.6,haptic="pop"}})
-- The onboarding cuts: the stamp pressed on the card. s from the open (slot), the press (resend, giveUp) or the landing C.
Card.Stamp=table.freeze({slot=.54,fade=.15,titleFrom=1.15,swap=.3,gift=.7,resend=1.5,tries=3,giveUp=6,
	pulse=1.2,ink=.6,slotBy=.08,buttonBy=.04,dip=.08,dipTo=.94,dim=.6,buttonPop=1.1,
	pop=.12,popHold=.7,popFade=.2,popRise=4,dashes=12,radius=19})
Card.DueCues=table.freeze({{at=0,cue="charge",speed=1},{at=.3,cue="charge",speed=1.12},{at=.38,cue="charge",speed=1.26},{at=.46,cue="charge",speed=1.4}})
Card.DueBuzz=table.freeze({{at=0,haptic="settle"},{at=.3,haptic="land"},{at=.38,haptic="land"},{at=.46,haptic="land"}})
-- Pure: today's stamp as the card reads it from the owner snapshot: due (the day not claimed, by the save's own days, never
-- `dailyAvailable`, which is also false while a save retries), the count, and what the next one pays.
function Card.stampView(state)
	if type(state)~="table"then return{due=false,stamps=0,reward=0}end
	local claimed,today=tonumber(state.stampDay),tonumber(state.dailyDay)
	return{due=claimed~=nil and today~=nil and claimed<today,stamps=tonumber(state.stamps)or 0,reward=tonumber(state.stampReward)or 0}
end
-- Pure: has the stamp landed in the save since the card opened with `before` (a stampView)?
function Card.stampLanded(before,now)
	return type(before)=="table"and type(now)=="table"and(now.stamps>before.stamps or(before.due==true and now.due~=true and now.stamps>0))
end
-- Pure: what an inking press does now. since: s from the press, sent: s from the last claim. -> "later", "resend" or nil.
function Card.inking(since,sent,tries)
	local S=Card.Stamp
	if since>=S.giveUp then return "later"end
	if tries<S.tries and sent>=S.resend then return "resend"end
	return nil
end
-- Pure: the pulse at t (1 .. 1+by and back every `every` s).
function Card.pulse(t,every,by)return 1+by*(.5-.5*math.cos(t/every*2*math.pi))end
-- Pure: "+4 Stars" in the slot's label place (above it, it lay over the title), `age` s after C: how far it has risen (px) and its transparency; nil before and after.
function Card.stampPop(age,reduced)
	local S=Card.Stamp
	local u=age-S.pop
	if u<0 or u>S.popHold+S.popFade then return nil end
	if reduced then return 0,0 end
	return S.popRise*smooth(u/S.fade),math.clamp((u-S.popHold)/S.popFade,0,1)
end
-- Pure: the stamps, their landing times, cues, buzzes and title for the card (course: the `order3` course's end; due: with
-- today's stamp to press on it).
function Card.layout(course,due)
	if course==true and due==true then
		return{stamps=Card.CourseStamps,at=Card.T.stamps,cues=Card.DueCues,buzz=Card.DueBuzz,title="onbAllSet.stampTitle",gap=Card.CourseGap}
	end
	if course==true then
		return{stamps=Card.CourseStamps,at=Card.CourseStampAt,cues=Card.CourseCues,buzz=Card.CourseBuzz,title="onbAllSet.done",gap=Card.CourseGap}
	end
	return{stamps=Card.Stamps,at=Card.T.stamps,cues=Card.Cues,buzz=Card.Buzz,title="onbAllSet.title",gap=Card.Size.stampGap}
end
-- Pure: the button's words: "Hatch one!" when the Stars cover the cheapest egg, else "What's next?".
function Card.buttonKey(canHatch)return if canHatch==true then "onbAllSet.hatch"else "onbAllSet.next"end
-- Pure: the card's scale at t (nil before it shows).
function Card.cardScale(t)
	local T=Card.T
	local age=t-T.card
	if age<0 then return nil end
	if age>=T.pop then return 1 end
	local u=age/T.pop
	if u<.6 then return T.popFrom+(T.popPeak-T.popFrom)*smooth(u/.6)end
	return T.popPeak+(1-T.popPeak)*smooth((u-.6)/.4)
end
-- Pure: stamp i's scale at t (nil before it lands). times: the landing times (default T.stamps).
function Card.stampScale(i,t,times)
	local T=Card.T
	local at=(times or T.stamps)[i]
	if not at or t<at then return nil end
	local u=math.clamp((t-at)/T.stamp,0,1)
	return T.stampFrom+(1-T.stampFrom)*smooth(u)
end
-- Pure: the title's scale at t (nil before it shows).
function Card.titleScale(t,from)
	local T=Card.T
	if t<T.title then return nil end
	local u=math.clamp((t-T.title)/T.punchTime,0,1)
	from=from or T.punch
	return from+(1-from)*smooth(u)
end
-- Pure: the light sweep's place across the card (0..1) at t, nil when there is none (Reduced Motion, or over).
function Card.sweep(t,reduced)
	local T=Card.T
	if reduced or t<T.title or t>T.title+T.sweep then return nil end
	return(t-T.title)/T.sweep
end
-- Pure: may a tap or B/Esc close it at t? And is it over by itself (life: Card.life's, default T.life)?
-- Beta 60 row 14: settled once the last beat is over (the button at T.sub with no gift; with one, the last flying Star's
-- landing and the pill's punch; Reduced Motion, the gift's start, where its count lands at once); closable SettleGap s
-- after that. A gift too late to show (at or after T.life) is none.
Card.SettleGap=1
function Card.settled(arrived,total,reduced)
	local at=Card.giftAt(arrived)
	if not at or at>=Card.T.life then return Card.T.sub end
	if reduced then return math.max(Card.T.sub,at)end
	local n=Card.giftFlying(total)
	local done=if n>0 then Card.giftLand(n,at)+Card.Gift.punchTime else at+Card.Gift.pop
	return math.max(Card.T.sub,done)
end
function Card.closable(t,arrived,total,reduced)return t>=Card.settled(arrived,total,reduced)+Card.SettleGap end
function Card.over(t,life)return t>=(life or Card.T.life)end
-- Beta 61 row 3: does this card stay up until its button (the course's end card)?
function Card.stays(course)return course==true end
-- Pure: what an input does at t. kind: "tap" (anywhere, or on the card), "back" (B / Esc), "button" (the button, or A /
-- Enter on a card that stays). -> "close" (the card closes), "press" (the button's action: it closes and leads on), or
-- nil (nothing: not settled yet, or a staying card's tap or back).
function Card.input(kind,t,stay,arrived,total,reduced)
	if not Card.closable(t,arrived,total,reduced)then return nil end
	if kind=="button"then return "press"end
	if stay==true then return nil end
	if kind=="tap"or kind=="back"then return "close"end
	return nil
end

-- Pure (the onboarding cuts): the last beat's end on the stamp path, card seconds. swapAt: when the title swapped; base: the
-- gift clock's start; arrived: the gift's, on the card's clock (nil: none).
function Card.stampSettled(swapAt,base,arrived,total,reduced)
	local done=swapAt+Card.T.punchTime
	local at=arrived~=nil and Card.giftAt(arrived-base)or nil
	if at and at<Card.T.life then done=math.max(done,base+Card.settled(arrived-base,total,reduced))end
	return done
end

-- The welcome gift. `arrived`: the card's clock when the server's Saved landed (nil: no gift, the card as before).
-- The fun pass: each Star flies `fly` s from the headshot to the pill, `gap` s after the one before (at most `stars`
-- fly; the last landing shows the whole total); the pill punches to `punch` over `punchTime` s as the last lands.
Card.Gift=table.freeze({grow=34,growTime=.2,hold=2.2,pop=.18,popFrom=.6,fly=.35,gap=.08,stars=10,punch=1.3,punchTime=.25,
	star=26,spread=44,lift=26})
-- Pure: when the gift row starts (never before the stamps are done).
function Card.giftAt(arrived)
	if type(arrived)~="number"then return nil end
	return math.max(arrived,Card.T.gift)
end
-- Pure: the card's life with a gift that landed at `arrived` (a late one stays Gift.hold s, at most T.lifeMax).
function Card.life(arrived)
	local at=Card.giftAt(arrived)
	if not at or at>=Card.T.life then return Card.T.life end -- after the card's own end: too late, no gift shown
	return math.min(Card.T.lifeMax,math.max(Card.T.life,at+Card.Gift.hold))
end
-- Pure: how many Stars fly for a gift of `total` (Gift.stars at most).
function Card.giftFlying(total)return math.clamp(math.floor(tonumber(total)or 0),0,Card.Gift.stars)end
-- Pure: when Star i (1..) lands, the gift starting at `at`.
function Card.giftLand(i,at)return at+(i-1)*Card.Gift.gap+Card.Gift.fly end
-- Pure: the Stars shown on the pill at t (nil before it starts): one more as each flying Star lands, the whole total
-- with the last (Reduced Motion: the total at once).
function Card.giftCount(t,arrived,total,reduced)
	local at=Card.giftAt(arrived)
	if not at or t<at or at>=Card.T.life then return nil end
	total=math.max(0,math.floor(tonumber(total)or 0))
	if reduced then return total end
	local n=Card.giftFlying(total)
	local landed=0
	for i=1,n do if t>=Card.giftLand(i,at)then landed=i end end
	return if landed>=n then total else landed
end
-- Pure: Star i's flight at t: its progress (0 at the headshot .. 1 at the pill), or nil when it is not in the air
-- (not yet launched, landed, Reduced Motion, or past what flies).
function Card.giftStar(i,t,arrived,total,reduced)
	local at=Card.giftAt(arrived)
	if reduced or not at or at>=Card.T.life or i>Card.giftFlying(total)then return nil end
	if t>=Card.giftLand(i,at)then return nil end -- landed (the count's own test, so the two always agree)
	local u=(t-(at+(i-1)*Card.Gift.gap))/Card.Gift.fly
	if u<0 then return nil end
	return u
end
-- Pure: Star i of n's place at u from `from` to `to` (card pixels, y down): a curve bowed up and fanned out.
function Card.giftPath(i,n,u,from,to)
	local G=Card.Gift
	u=math.clamp(u,0,1)
	local side=if n>1 then((i-1)/(n-1)-.5)*2 else 0
	local mid=(from+to)/2+Vector2.new(side*G.spread,-G.lift)
	local e=u*u*(3-2*u)
	local v=1-e
	return from*(v*v)+mid*(2*v*e)+to*(e*e)
end
-- Pure: the pill's scale at t (nil before it starts): it pops in, then punches to Gift.punch as the last Star lands.
function Card.giftScale(t,arrived,reduced,total)
	local at=Card.giftAt(arrived)
	if not at or t<at or at>=Card.T.life then return nil end
	if reduced then return 1 end
	local G=Card.Gift
	local n=Card.giftFlying(total)
	if n>0 then
		local age=t-Card.giftLand(n,at)
		if age>=0 and age<G.punchTime then return 1+(G.punch-1)*math.sin(age/G.punchTime*math.pi)end
	end
	return G.popFrom+(1-G.popFrom)*smooth((t-at)/G.pop)
end
-- Pure: how far the card has grown for the gift row at t (0..Gift.grow px).
function Card.giftGrow(t,arrived)
	local at=Card.giftAt(arrived)
	if not at or t<at or at>=Card.T.life then return 0 end
	return Card.Gift.grow*smooth((t-at)/Card.Gift.growTime)
end
-- Pure: the cues for a count moving from `before` to `count`: `charge` rising a step for each Star landed,
-- stars_total on reaching the total.
function Card.giftCues(before,count,total)
	local out={}
	if type(count)~="number"then return out end
	before=before or -1
	for n=math.max(1,before+1),math.min(count,Card.Gift.stars)do table.insert(out,{cue="charge",speed=1+.08*n})end
	if count>=total and before<total then table.insert(out,{cue="stars_total",speed=1})end
	return out
end
-- Pure: the cues and buzzes due in (from, to].
function Card.due(list,from,to)
	local out={}
	for _,entry in ipairs(list)do if entry.at>from and entry.at<=to or(from<0 and entry.at==0 and to>=0)then table.insert(out,entry)end end
	return out
end
-- Pure: a rising bit (bubble or dot) i of n: its x (0..1 across), its delay and speed (screens a second), from a seed.
function Card.particle(i,n,kind)
	local seed=(i*7919+(if kind=="dot"then 104729 else 0))%1000/1000
	local x=((i-.5)/n+seed*.35)%1
	return x,seed*.35,.45+seed*.35
end

-- ── The card ─────────────────────────────────────────────────────────────────────────────────────────────────────────
local function node(class,parent,props)
	local n=Instance.new(class)
	for k,v in pairs(props or {})do n[k]=v end
	n.Parent=parent;return n
end
local build
-- The card, or nil when building it threw: then nothing is left on screen (no full-screen tap catcher swallowing taps).
function Card.show(parent,deps)
	deps=deps or {}
	local gui=node("ScreenGui",parent,{Name="EggDropAllSet2",ResetOnSpawn=false,DisplayOrder=14,ZIndexBehavior=Enum.ZIndexBehavior.Sibling,
		ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets,IgnoreGuiInset=false})
	local self=setmetatable({gui=gui,open=true,t=0,deps=deps},Card)
	require(script.Parent.WorldInput).mark(gui) -- beta 52 note 2: no world taps while it shows
	local ok,problem=pcall(build,self,gui,deps)
	if not ok then
		warn("[AllSet] build: "..tostring(problem))
		self.open=false
		if self.link then pcall(function()self.link:Disconnect()end)end
		if self.action then pcall(function()game:GetService("ContextActionService"):UnbindAction(self.action)end)end
		if self.pressAction then pcall(function()game:GetService("ContextActionService"):UnbindAction(self.pressAction)end)end
		pcall(function()gui:Destroy()end)
		return nil
	end
	return self
end
build=function(self,gui,deps)
	local RunService=game:GetService("RunService")
	local ContextActionService=game:GetService("ContextActionService")
	local copy=function(key,vars)local ok,t=pcall(deps.copy,key,vars);return if ok and type(t)=="string"then t else ""end
	local reduced=deps.reduced~=nil and deps.reduced()==true
	-- the rising bubbles and confetti
	local rise=node("Frame",gui,{Name="Rise",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=2,Active=false})
	self.bits={}
	if not reduced then
		for i=1,Card.Bubbles do
			local size=14+((i*37)%18)
			local b=node("Frame",rise,{Name="Bubble"..i,AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(size,size),BackgroundColor3=Color3.new(1,1,1),
				BackgroundTransparency=.82,BorderSizePixel=0,ZIndex=2})
			node("UICorner",b,{CornerRadius=UDim.new(.5,0)})
			node("UIStroke",b,{Color=Color3.new(1,1,1),Thickness=1.5,Transparency=.35})
			local x,delay,speed=Card.particle(i,Card.Bubbles,"bubble")
			table.insert(self.bits,{gui=b,x=x,delay=delay,speed=speed,sway=.02})
		end
		for i=1,Card.Dots do
			local d=node("Frame",rise,{Name="Dot"..i,AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(9,9),BackgroundColor3=Card.Confetti[(i-1)%#Card.Confetti+1],
				BorderSizePixel=0,ZIndex=3})
			node("UICorner",d,{CornerRadius=UDim.new(.5,0)})
			local x,delay,speed=Card.particle(i,Card.Dots,"dot")
			table.insert(self.bits,{gui=d,x=x,delay=delay,speed=speed*1.2,sway=.04,dot=true})
		end
	end
	local S=Card.Size
	local card=node("Frame",gui,{Name="Card",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.52),Size=UDim2.fromOffset(S.w,S.h),
		BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=S.glass,BorderSizePixel=0,ZIndex=4,Visible=false,ClipsDescendants=false})
	node("UICorner",card,{CornerRadius=UDim.new(0,S.corner)})
	node("UIStroke",card,{Color=Color3.new(1,1,1),Thickness=2,Transparency=.2})
	node("UISizeConstraint",card,{MaxSize=Vector2.new(S.maxW,S.maxH)})
	self.card,self.cardScale=card,node("UIScale",card,{Scale=Card.T.popFrom})
	-- the light sweep, clipped to the card
	local clip=node("Frame",card,{Name="SweepClip",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ClipsDescendants=true,ZIndex=5})
	node("UICorner",clip,{CornerRadius=UDim.new(0,S.corner)})
	self.sweep=node("Frame",clip,{Name="Sweep",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(-.3,.5),Size=UDim2.new(0,46,1.6,0),Rotation=18,
		BackgroundColor3=Color3.new(1,1,1),BackgroundTransparency=.45,BorderSizePixel=0,Visible=false,ZIndex=5})
	-- the headshot over the top edge
	local shot=node("Frame",card,{Name="Headshot",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,0,0),Size=UDim2.fromOffset(S.headshot,S.headshot),
		BackgroundColor3=Color3.fromHex("#FFF4DC"),BorderSizePixel=0,ZIndex=6})
	node("UICorner",shot,{CornerRadius=UDim.new(.5,0)})
	node("UIStroke",shot,{Color=Color3.new(1,1,1),Thickness=3})
	local paw=node("TextLabel",shot,{Name="Paw",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Text="🐾",TextScaled=true,ZIndex=7})
	self.shot,self.paw=shot,paw
	pcall(function()
		local Headshot=require(script.Parent.PetHeadshot)
		self.shots=Headshot.newCache()
		self.shotCard=function()return Headshot.card(shot,deps.petId,deps.appearance,false,true)end
	end)
	-- the stamps
	self.stamps={}
	local ok,Bubble=pcall(require,script.Parent.NeedBubble)
	-- the fun pass: 44 px stamps (were 64), so the gift below them is the card's hero
	local stampPx=S.stamp
	-- the onboarding cuts: today's stamp still to press on this card?
	local okView,view=pcall(function()return deps.course==true and deps.stamp~=nil and deps.stamp.view()or nil end)
	if okView and type(view)=="table"and view.due==true then self.stampDue={phase="due",before=view,reward=view.reward}end
	local layout=Card.layout(deps.course==true,self.stampDue~=nil)
	self.layout=layout
	for i,entry in ipairs(layout.stamps)do
		local x=(i-(#layout.stamps+1)/2)*layout.gap
		local holder=node("Frame",card,{Name="Stamp"..i,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,x,0,86),Size=UDim2.fromOffset(stampPx,stampPx),
			BackgroundTransparency=1,Visible=false,ZIndex=6})
		local disc=node("Frame",holder,{Name="Disc",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromOffset(stampPx-6,stampPx-6),
			BackgroundColor3=Color3.fromHex("#F3F6FB"),BorderSizePixel=0,ZIndex=6})
		node("UICorner",disc,{CornerRadius=UDim.new(.5,0)})
		node("UIStroke",disc,{Color=Card.Ink,Thickness=2})
		local id=ok and Bubble.IconIds[entry.icon]
		if id then node("ImageLabel",disc,{BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(.66,.66),
			Image="rbxassetid://"..id,ZIndex=7})
		elseif entry.glyph then node("TextLabel",disc,{Name="Glyph",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
			Size=UDim2.fromScale(.7,.7),Text=entry.glyph,TextScaled=true,Font=Enum.Font.BuilderSansExtraBold,TextColor3=Card.Gold,TextStrokeColor3=Card.Ink,
			TextStrokeTransparency=.2,ZIndex=7})end
		local tick=node("TextLabel",holder,{Name="Tick",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(1,-4,0,6),Size=UDim2.fromOffset(18,18),
			BackgroundColor3=Card.Gold,Text="✓",TextColor3=Color3.new(1,1,1),Font=Enum.Font.BuilderSansExtraBold,TextSize=12,BorderSizePixel=0,ZIndex=8})
		node("UICorner",tick,{CornerRadius=UDim.new(.5,0)})
		node("TextLabel",holder,{Name="Label",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,1,1),Size=UDim2.fromOffset(72,16),BackgroundTransparency=1,
			Font=Enum.Font.BuilderSansBold,TextSize=13,TextColor3=Card.Ink,Text=copy(entry.key),ZIndex=6})
		table.insert(self.stamps,{holder=holder,scale=node("UIScale",holder,{Scale=Card.T.stampFrom})})
	end
	if self.stampDue then self:buildSlot(card,layout,copy)end
	-- the title, the sub-line and the button
	self.title=node("TextLabel",card,{Name="Title",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,0,52),Size=UDim2.new(1,-24,0,34),BackgroundTransparency=1,
		Font=Enum.Font.BuilderSansExtraBold,TextSize=28,TextColor3=Card.Ink,Text=copy(layout.title),Visible=false,ZIndex=6,
		-- "Tutorial complete!" is longer: it shrinks to fit rather than run past the glass
		TextScaled=deps.course==true})
	if deps.course==true then node("UITextSizeConstraint",self.title,{MaxTextSize=28,MinTextSize=18})end
	self.titleScale=node("UIScale",self.title,{Scale=1})
	-- the welcome gift's gold pill under the stamps (hidden until the server's Saved)
	-- the fun pass: the gift is the hero, a bigger pill the Stars fly into from the headshot
	self.giftPill=node("Frame",card,{Name="WelcomeGift",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,S.pillY),Size=UDim2.fromOffset(S.pillW,S.pill),
		BackgroundColor3=Card.GiftFill,BorderSizePixel=0,Visible=false,ZIndex=6}) -- a flat label: only the button looks pressable
	node("UICorner",self.giftPill,{CornerRadius=UDim.new(.5,0)})
	self.giftScale=node("UIScale",self.giftPill,{Scale=Card.Gift.popFrom})
	self.giftText=node("TextLabel",self.giftPill,{Name="Text",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Font=Enum.Font.BuilderSansExtraBold,
		TextSize=20,TextColor3=Card.GiftInk,Text="",ZIndex=7})
	self.flyers={}
	for i=1,Card.Gift.stars do
		local star=node("TextLabel",card,{Name="GiftStar"..i,AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(Card.Gift.star,Card.Gift.star),BackgroundTransparency=1,
			Text="★",TextScaled=true,Font=Enum.Font.BuilderSansExtraBold,TextColor3=Card.Gold,TextStrokeColor3=Card.Ink,TextStrokeTransparency=.2,
			Visible=false,ZIndex=9})
		self.flyers[i]=star
	end
	self.copy=copy
	self.petName=deps.pet or "Bear"
	self.sub=node("TextLabel",card,{Name="Sub",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,138),Size=UDim2.new(1,-24,0,20),BackgroundTransparency=1,
		Font=Enum.Font.BuilderSansBold,TextSize=16,TextColor3=Card.Ink,TextTransparency=.15,Text=copy("onbAllSet.sub",{pet=self.petName}),Visible=false,ZIndex=6})
	if self.stampDue then
		self.sub.Text=copy("onbAllSet.stampSub");self.sub.TextScaled=true
		node("UITextSizeConstraint",self.sub,{MaxTextSize=16,MinTextSize=13})
	end
	self.button=node("TextButton",card,{Name="WhatsNext",AnchorPoint=Vector2.new(.5,1),Position=UDim2.new(.5,0,1,-12),Size=UDim2.fromOffset(168,38),
		BackgroundColor3=Card.Button,Text=copy("onbAllSet.next"),TextColor3=Card.Ink,Font=Enum.Font.BuilderSansExtraBold,TextSize=18,AutoButtonColor=true,
		BorderSizePixel=0,Visible=false,Selectable=true,ZIndex=7})
	node("UICorner",self.button,{CornerRadius=UDim.new(0,19)})
	-- beta 61 row 3: the course's end card stays until its button
	self.stay=Card.stays(deps.course==true)
	self.buttonScale=node("UIScale",self.button,{Scale=1})
	local function press()
		if not self.open then return end
		local what=self:act("button")
		if what=="stamp"then self:stampPress();return end
		if what~="press"then return end
		local hatch=self.hatchReady==true
		self:close()
		-- "Hatch one!": the way to the egg machine (its crank and emerge play before any reveal); else Things to do
		if hatch and deps.hatch then pcall(deps.hatch)elseif deps.next then pcall(deps.next)end
	end
	self.button.Activated:Connect(press)
	if self.slot then self.slot.hit.Activated:Connect(function()if self.open and self:act("button")=="stamp"then self:stampPress()end end)end
	local function tryClose()if self:act("tap")=="close"then self:close()end end
	-- the full-screen tap catcher last (under everything: ZIndex 1), once the rest is built
	local hit=node("TextButton",gui,{Name="TapToClose",Text="",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),AutoButtonColor=false,ZIndex=1})
	hit.Activated:Connect(tryClose)
	card.InputBegan:Connect(function(input)
		if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then tryClose()end
	end)
	self.action="EggDropAllSet2Close"
	ContextActionService:BindActionAtPriority(self.action,function(_,state)
		if state~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
		if self:act("back")=="close"then self:close()end
		return Enum.ContextActionResult.Sink
	end,false,Enum.ContextActionPriority.High.Value,Enum.KeyCode.ButtonB,Enum.KeyCode.Escape)
	-- beta 61 row 3: a card that stays is closed by its button only, so a pad or a keyboard presses it with A or Enter
	if self.stay then
		self.pressAction="EggDropAllSet2Press"
		ContextActionService:BindActionAtPriority(self.pressAction,function(_,state)
			if state~=Enum.UserInputState.Begin then return Enum.ContextActionResult.Pass end
			if self.button.Visible then press()end
			return Enum.ContextActionResult.Sink
		end,false,Enum.ContextActionPriority.High.Value,Enum.KeyCode.ButtonA,Enum.KeyCode.Return,Enum.KeyCode.KeypadEnter)
	end
	if deps.cheer then pcall(deps.cheer)end
	-- the welcome gift: asked once; only a Saved answer while the card is up shows it
	-- (the onboarding cuts: with the stamp due the server would refuse it, so it is asked once the stamp is in the save)
	if not self.stampDue then self:askGift()end
	local last=-1
	self.link=RunService.RenderStepped:Connect(function(dt)
		local good,problem=pcall(self.step,self,dt,last,reduced)
		last=self.t
		if not good then warn("[AllSet] "..tostring(problem));self:close()end
	end)
end
-- Beta 60 row 14: may a tap, B/Esc or the button act now? (re-read each time: a late gift pushes it back)
function Card:canClose()
	local reduced=self.deps.reduced~=nil and self.deps.reduced()==true
	if self.stampDue then return self:act("button")=="press"end
	local base=self.base or 0
	return Card.closable(self.t-base,if self.giftArrived then self.giftArrived-base else nil,self.giftStars,reduced)
end
-- Beta 61 row 3: what `kind` of input does now (Card.input).
function Card:act(kind)
	local reduced=self.deps.reduced~=nil and self.deps.reduced()==true
	local due=self.stampDue
	if due then
		if kind~="button"then return nil end -- this card stays
		if due.phase=="due"then return if self.t>=Card.T.sub then "stamp"else nil end
		if not due.swapAt then return nil end
		return if self.t>=Card.stampSettled(due.swapAt,self.base or 0,self.giftArrived,self.giftStars,reduced)+Card.SettleGap then "press"else nil
	end
	local base=self.base or 0
	return Card.input(kind,self.t-base,self.stay,if self.giftArrived then self.giftArrived-base else nil,self.giftStars,reduced)
end
function Card:askGift()
	if self.giftAsked or not self.deps.gift then return end
	self.giftAsked=true
	pcall(self.deps.gift,function(stars)self:gift(stars)end)
end
-- ── Today's stamp, pressed on the card (the onboarding cuts) ──
-- The empty slot: twelve ink dashes on a circle, a ghost of the gold star, the label dimmed; the whole slot is a button.
function Card:buildSlot(card,layout,copy)
	local S=Card.Stamp
	local px=Card.Size.stamp
	local i=#layout.stamps
	local x=(i-(i+1)/2)*layout.gap
	local holder=node("Frame",card,{Name="StampSlot",AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,x,0,86),Size=UDim2.fromOffset(px,px),
		BackgroundTransparency=1,Visible=false,ZIndex=6})
	local dashes={}
	for n=1,S.dashes do
		local a=(n-1)/S.dashes*2*math.pi
		local dash=node("Frame",holder,{Name="Dash"..n,AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(6,3),Rotation=math.deg(a)+90,
			Position=UDim2.new(.5,math.cos(a)*S.radius,.5,math.sin(a)*S.radius),BackgroundColor3=Card.Ink,BorderSizePixel=0,ZIndex=6})
		node("UICorner",dash,{CornerRadius=UDim.new(.5,0)})
		dashes[n]=dash
	end
	local ghost=node("TextLabel",holder,{Name="Ghost",BackgroundTransparency=1,AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),
		Size=UDim2.fromScale(.6,.6),Text=layout.stamps[i].glyph or "★",TextScaled=true,Font=Enum.Font.BuilderSansExtraBold,TextColor3=Card.Gold,ZIndex=7})
	local label=node("TextLabel",card,{Name="StampSlotLabel",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,x,0,86+px/2+1),Size=UDim2.fromOffset(72,16),
		BackgroundTransparency=1,Font=Enum.Font.BuilderSansBold,TextSize=13,TextColor3=Card.Ink,Text=copy(layout.stamps[i].key),Visible=false,ZIndex=6})
	local hit=node("TextButton",card,{Name="StampSlotHit",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,x,0,86-px/2),Size=UDim2.fromOffset(layout.gap,px+18),
		BackgroundTransparency=1,Text="",AutoButtonColor=false,Selectable=false,ZIndex=8})
	local pop=node("TextLabel",card,{Name="StampPop",AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,x,0,86+px/2+1),Size=UDim2.fromOffset(90,16),
		BackgroundTransparency=1,Font=Enum.Font.BuilderSansExtraBold,TextSize=14,TextColor3=Card.Ink,TextStrokeColor3=Color3.new(1,1,1),
		Text=copy("stamp.landed",{reward=self.stampDue.reward}),Visible=false,ZIndex=9})
	self.slot={holder=holder,scale=node("UIScale",holder,{Scale=1}),dashes=dashes,ghost=ghost,label=label,hit=hit,pop=pop,x=x}
end
function Card:claimStamp()
	local due=self.stampDue
	due.sentAt=self.t;due.tries=(due.tries or 0)+1
	if self.deps.stamp and self.deps.stamp.claim then pcall(self.deps.stamp.claim)end
end
function Card:stampPress()
	local due=self.stampDue
	if not due or due.phase~="due"then return false end
	due.phase="inking";due.pressedAt=self.t
	if self.deps.haptic then pcall(self.deps.haptic,"settle")end
	self:claimStamp()
	return true
end
-- The stamp's clock, each step before the drawing: the claim answered, sent again or given up, then the swap's beats once.
function Card:stepStamp()
	local due,d,t=self.stampDue,self.deps,self.t
	if due.phase~="landed"then
		local ok,view=pcall(d.stamp.view)
		if ok and Card.stampLanded(due.before,view)then
			due.phase="landed";due.landedAt=t
			self.base=t+Card.Stamp.gift-Card.T.gift
			due.sub="onbAllSet.stampNext"
			due.swapAt=due.swapAt or t+Card.Stamp.swap
			if d.play then pcall(d.play,"charge",1.55,.5)end
			if d.haptic then pcall(d.haptic,"land")end
			self:askGift()
		elseif due.phase=="inking"then
			if ok and view.due and view.reward>0 then due.reward=view.reward end
			local what=Card.inking(t-due.pressedAt,t-due.sentAt,due.tries)
			if what=="resend"then self:claimStamp()
			elseif what=="later"then due.phase="later";due.sub="onbAllSet.stampLater";due.swapAt=t end
		end
	end
	if due.swapAt and t>=due.swapAt and not due.swapped then
		due.swapped=true
		if d.play then pcall(d.play,"rarity_common",1,.5)end
		if d.haptic then pcall(d.haptic,"pop")end
		self.title.Text=self.copy("onbAllSet.done")
	end
	if due.swapped and due.sub~=due.subShown then due.subShown=due.sub;self.sub.Text=self.copy(due.sub)end
end
function Card:drawStamp(reduced)
	local due,slot,S,t=self.stampDue,self.slot,Card.Stamp,self.t
	local age=if due.landedAt then t-due.landedAt else nil
	-- the landed stamp takes the slot's place
	local scale=if age then Card.stampScale(1,age,{0})else nil
	local stamp=self.stamps[#self.stamps]
	stamp.holder.Visible=scale~=nil
	if scale then stamp.scale.Scale=if reduced then 1 else scale end
	local empty=t>=S.slot and age==nil
	slot.holder.Visible=empty;slot.label.Visible=empty
	slot.hit.Visible=due.phase=="due"and t>=Card.T.sub
	local pulsing=(due.phase=="due"or due.phase=="inking")and not reduced
	if empty then
		local u=math.clamp((t-S.slot)/S.fade,0,1)
		for _,dash in ipairs(slot.dashes)do dash.BackgroundTransparency=1-.55*u end
		slot.ghost.TextTransparency=1-.35*u;slot.label.TextTransparency=1-.5*u
		slot.scale.Scale=if pulsing then Card.pulse(t-S.slot,if due.phase=="inking"then S.ink else S.pulse,S.slotBy)else 1
	end
	local rise,fade=nil,nil
	if age then rise,fade=Card.stampPop(age,reduced)end
	slot.pop.Visible=rise~=nil
	local word=stamp.holder:FindFirstChild("Label")
	if word then word.Visible=rise==nil end -- one line of words under the stamp at a time
	if rise then
		slot.pop.Text=self.copy("stamp.landed",{reward=due.reward})
		slot.pop.Position=UDim2.new(.5,slot.x,0,86+Card.Size.stamp/2+1+(if reduced then 0 else Card.Stamp.popRise)-rise)
		slot.pop.TextTransparency=fade;slot.pop.TextStrokeTransparency=.3+.7*fade
	end
	-- the button: breathing with the slot, dipped and dimmed while it saves, popping back as "What's next?"
	local waiting=due.pressedAt~=nil and not due.swapped
	self.button.BackgroundTransparency=if waiting then S.dim else 0
	self.button.TextTransparency=if waiting then S.dim else 0
	local size=1
	if not reduced then
		if waiting then
			local u=math.clamp((t-due.pressedAt)/S.dip,0,1)
			size=1-(1-S.dipTo)*math.sin(u*math.pi)
		elseif due.swapped then size=S.buttonPop+(1-S.buttonPop)*smooth((t-due.swapAt)/Card.T.punchTime)
		elseif t>=Card.T.sub then size=Card.pulse(t-S.slot,S.pulse,S.buttonBy)end
	end
	self.buttonScale.Scale=size
end
-- The server's Saved landed: show the gift from now (once; nothing after the card's own end or once it closed).
function Card:gift(stars)
	if not self.open or self.giftArrived then return false end
	if self.t-(self.base or 0)>=Card.T.life then
		-- the onboarding cuts (architect review 2): a card that stays shows a late gift too; its clock starts again here
		if not(self.stay and self.deps.stamp)then return false end
		self.base=self.t-Card.T.gift
	end
	self.giftArrived=self.t;self.giftStars=math.max(0,math.floor(tonumber(stars)or 0))
	return true
end
function Card:step(dt,last,reduced)
	self.t+=dt
	local t,d=self.t,self.deps
	local layout=self.layout or Card.layout(false)
	local due=self.stampDue
	if due then self:stepStamp()end
	-- the onboarding cuts: the title's own clock (it swaps with a second punch) and the gift's
	local titleAt=if due and due.swapped then t-due.swapAt+Card.T.title else t
	local g=t-(self.base or 0)
	for _,entry in ipairs(Card.due(layout.cues,last,t))do if d.play then pcall(d.play,entry.cue,entry.speed,.5)end end
	for _,entry in ipairs(Card.due(layout.buzz,last,t))do if d.haptic then pcall(d.haptic,entry.haptic)end end
	for _,bit in ipairs(self.bits)do
		local age=t-bit.delay
		if due and bit.dot then age=if due.swapped then t-due.swapAt-bit.delay else -1 end
		local y=1.05-age*bit.speed
		bit.gui.Visible=age>=0 and y>-.1
		if bit.gui.Visible then bit.gui.Position=UDim2.fromScale(bit.x+math.sin(age*3+bit.x*6)*bit.sway,y)end
	end
	local scale=Card.cardScale(t)
	self.card.Visible=scale~=nil
	if scale then self.cardScale.Scale=if reduced then 1 else scale end
	for i,stamp in ipairs(self.stamps)do
		local s=Card.stampScale(i,t,layout.at)
		stamp.holder.Visible=s~=nil
		if s then stamp.scale.Scale=if reduced then 1 else s end
	end
	if due then self:drawStamp(reduced)end
	local title=Card.titleScale(titleAt,if due and not due.swapped then Card.Stamp.titleFrom else nil)
	self.title.Visible=title~=nil
	if title then self.titleScale.Scale=if reduced then 1 else title end
	local sweep=if due and not due.swapped then nil else Card.sweep(titleAt,reduced)
	self.sweep.Visible=sweep~=nil
	if sweep then self.sweep.Position=UDim2.fromScale(-.3+1.6*sweep,.5)end
	local late=t>=Card.T.sub
	self.sub.Visible=late;self.button.Visible=late
	-- "Hatch one!" once the Stars cover the cheapest egg (never back to "What's next?")
	if late and not self.hatchReady and d.canHatch and d.hatch then
		local okHatch,can=pcall(d.canHatch)
		if okHatch and can==true then self.hatchReady=true end
	end
	local key=if due and not due.swapped then "stamp.button"else Card.buttonKey(self.hatchReady)
	if self.buttonKey~=key then self.buttonKey=key;self.button.Text=self.copy(key,if due then{reward=due.reward}else nil)end
	-- the welcome gift: the card grows, the pill pops, the Stars fly into it from the headshot and count up one by one
	local arrived=if self.giftArrived then self.giftArrived-(self.base or 0)else nil
	local grow=Card.giftGrow(g,arrived)
	self.card.Size=UDim2.fromOffset(Card.Size.w,Card.Size.h+grow)
	self.sub.Position=UDim2.new(.5,0,0,138+grow)
	local count=Card.giftCount(g,arrived,self.giftStars,reduced)
	self.giftPill.Visible=count~=nil
	if count~=nil then
		if not self.giftWords and not due then self.giftWords=true;self.sub.Text=self.copy("onbAllSet.giftSub",{pet=self.petName})end
		self.giftScale.Scale=Card.giftScale(g,arrived,reduced,self.giftStars)or 1
		self.giftText.Text=self.copy("onbAllSet.gift",{count=count})
		-- Reduced Motion: the count lands at once, so one stars_total and no run of charges
		local cues=if reduced then(if self.giftShown==nil then {{cue="stars_total",speed=1}}else {})else Card.giftCues(self.giftShown,count,self.giftStars)
		for _,entry in ipairs(cues)do if d.play then pcall(d.play,entry.cue,entry.speed,.45)end end
		if d.haptic and(if reduced then self.giftShown==nil else(count>=self.giftStars and(self.giftShown or -1)<self.giftStars))then pcall(d.haptic,"land")end
		self.giftShown=count
	end
	-- the flying Stars: from the headshot (the card's top centre) to the pill's centre
	local n=Card.giftFlying(self.giftStars)
	local from=Vector2.new(Card.Size.w/2,0)
	local to=Vector2.new(Card.Size.w/2,Card.Size.pillY+Card.Size.pill/2)
	for i,star in ipairs(self.flyers)do
		local u=if count~=nil then Card.giftStar(i,g,arrived,self.giftStars,reduced)else nil
		star.Visible=u~=nil
		if u then
			local p=Card.giftPath(i,n,u,from,to)
			star.Position=UDim2.fromOffset(math.floor(p.X+.5),math.floor(p.Y+.5))
			star.Rotation=u*200
		end
	end
	if self.shots and self.shotCard then
		self.shots:pump({self.shotCard()},function()self.paw.Visible=false end)
	end
	if not self.stay and Card.over(t,Card.life(arrived))then self:close()end
end
function Card:close()
	if not self.open then return end
	self.open=false
	if self.link then self.link:Disconnect();self.link=nil end
	pcall(function()game:GetService("ContextActionService"):UnbindAction(self.action)end)
	if self.pressAction then pcall(function()game:GetService("ContextActionService"):UnbindAction(self.pressAction)end)end
	if self.shots then pcall(function()self.shots:clear()end)end
	self.gui:Destroy()
	if self.deps.done then pcall(self.deps.done)end
end
return Card
