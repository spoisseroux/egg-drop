-- Coach cards (v1 track A onboarding, ONBOARDING-V1-SCOPE-2026-11-13 sections 1 and 2.3).
--
--  * Welcome round: a card over the board says what the first round is for ("Hatch your
--    first friend", the Stars that come with the Bear). State-driven (no pet yet), not saved.
--  * Guided garden step, once, after the Bear: three short beats (machines, the Pocket menu,
--    the first quest). Each beat moves on by itself after a few seconds or on a tap; Skip
--    ends the step. It waits while a menu, the reveal or the greeting shot is up.
--  * One-time cards, each shown once ever (CoachMarks bits in the `coachMask` save field):
--    the fill line, the first visit to each machine, the first item, the first quest done,
--    and the playground.
--
-- Never blocks input: board cards take no input at all, garden cards only take a tap on
-- themselves, nothing binds keys, and every card leaves on its own. Presentation only; the
-- one remote is `send(id)` ("coachMark"), which the server turns into a saved bit.
--
-- QA v2 track R1:
--  * The Welcome card is now a small pill at the top of the board (it covered the aim guide
--    and cut its title on phones): it fades in, stays ~5 s and fades, or fades at the first drop.
--  * Machine first-visit cards wait for the reveal: "Hatch eggs" never shows over the Bear's
--    reveal (the hatch screen hosts it), only on a real visit after it.
--  * The garden step is unmissable: a beat starts only when the player stands still in the
--    free garden with no menu open and the window focused, and its clock pauses while the
--    window is unfocused or the player is away (no input). `replayGarden()` runs it again.
--
-- QA v735 H5:
--  * Every line on the rail can be tapped. A first-visit line ("Tip: Hatch eggs", with a ?)
--    opens that machine's How it works cards; every other line opens its notice card
--    (NoticeCards: what it means, what to do next, one button that goes there).
--  * The garden step is a tour when the client gives one (`options.tour`): the "Your
--    garden" cards open once, by themselves, under the same rules a beat starts by, and
--    say where the machines are, where Quests and dailies are, how to customize and what
--    the Menu does. Closing them ends the step. Without `tour` (specs, or the cards could
--    not open) the three beat lines run as before, each one tappable.
--
-- QA v775 (calm rail): "the tips change randomly". A line used to run out under the card
-- the player had opened from it, and the next line, or the garden tour, took its place.
--  * While a tip or notice card is open (`ctx.cardOpen`, default HowItWorks.isOpen()) the
--    garden side stands still: no clock runs, no line leaves, nothing new starts, and the
--    tour never opens over a card (step returns before it). The rail itself holds too (NotificationRail.held).
--  * A line tapped through ends when its card closes; a beat then moves on.
--  * One line at a time, in a fixed order (first visit, the garden step, a friend arrived,
--    first quest done, the park), and after a line leaves the rail rests Rail.Gap seconds.
--
-- Onboarding v3 slice A (follow the Bear, ONBOARDING-V3-PLAN-2026-11-23, architect review): with `options.follow`
-- saying yes, the garden step is "free" (Cards.stage): no tour cards and no beat lines, ever, this session. It is asked
-- only once the garden step could start (options.follow is Onboard.sessionFollow, captured at its first call), so a
-- switch flip mid-session never starts or cuts the tour half way. BearNeeds marks gardenIntro (finishGarden) instead.
-- "Show tips again" still replays the beats. Without the option, or with it saying no: exactly the tour as before.
--
-- Growth cuts (2026-11-25, GROWTH-CUTS-LOOK sections 1 and 2; live G1, ported to the beta: PORT-TO-BETA.md):
--  * GardenTourCut: a new player gets no cards. Where the tour would have opened (minus the stand-still wait) one
--    rail line says how to say hi ("Tap Bear to say hi", per input), up to SayHiSeconds; it saves gardenIntro the
--    moment it shows and ends when the player says hi (the pet focus view), a menu or the deck opens, or on a tap.
--    "Show tips again" (replayGarden) still opens the four "Your garden" cards. Follow the Bear on wins: the garden
--    step is "free" then, so neither the tour nor the say-hi line runs (the need bubbles say hi instead).
--  * TomorrowStrip: once a session, the lowest-priority line (after the Things to do lines): what tomorrow brings
--    (TomorrowChips.rail), the first free moment after a results screen or TomorrowChips.RailAfter seconds in; a tap
--    opens the "See you tomorrow" card. options.v3Tomorrow() saying yes (the Sleepy Nest on: its Coming up strip and
--    egg ticket) wins: no line.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Coach=require(Shared:WaitForChild("CoachMarks"))
local FeatureFlags=require(Shared:WaitForChild("FeatureFlags"))
local Chips=require(script.Parent.TomorrowChips)
local UICopy=require(Shared:WaitForChild("UICopy"))
local Pets=require(Shared:WaitForChild("PetCatalog"))
local Eggs=require(Shared:WaitForChild("EggCatalog"))
local Kit=require(script.Parent.DeckKit)
local Notices=require(script.Parent.NoticeCards)
local Handoff=require(script.Parent.OnboardHandoff) -- retention slice 5 (Onboard `handoff`): the held Stars toast
-- Slice E (overnight 2026-11-14): the earned-pet gate (lane S). Guarded: without the module
-- the arrival card simply never shows.
local function earnedPets()
 local module=Shared:FindFirstChild("EarnedPets")
 if not module then return nil end
 local ok,value=pcall(require,module)
 return if ok then value else nil
end

local Cards={}
Cards.__index=Cards
Cards.Duration=7      -- a one-time card's time on screen
Cards.BeatSeconds=8   -- a garden beat's time on screen before the next one (clock pauses when away)
Cards.IdleSeconds=1.2 -- the player stands still this long before a garden beat starts
Cards.AwaySeconds=20  -- no input for this long: the beat clock pauses (the card stays)
Cards.WelcomeSeconds=5 -- the Welcome pill's time on screen
Cards.WelcomeFadeIn=.25;Cards.WelcomeFadeOut=.4
Cards.BoardSeconds=6  -- fill-line and item cards on the board
Cards.ArrivalSeconds=20 -- the "a friend arrived" card (it has a button, so it stays longer)
Cards.IntroSeconds=7 -- a Things to do line (it leads somewhere, so it stays a little longer)
Cards.SayHiSeconds=12 -- growth cuts: the say-hi line's time on screen at most
-- A coach built without Cards.new (the older specs) reads every growth switch off: the game before them.
Cards.NoFlags=table.freeze({})
Cards.Width=460
Cards.Machines=table.freeze({"hatch","style","companions","quests","book"})
-- Tint (Kit.Tint key) and icon per card.
Cards.Spec=table.freeze({
 welcome={tint="results",icon="egg"},
 machines={tint="hatch",icon="target"},hub={tint="quests",icon="settings"},quest={tint="quests",icon="quests"},
 fillLine={tint="hatch",icon="target"},item={tint="results",icon="sparkle"},questDone={tint="quests",icon="check"},
 hatch={tint="hatch",icon="egg"},style={tint="style",icon="faceplate"},companions={tint="companions",icon="paw"},
 quests={tint="quests",icon="quests"},book={tint="book",icon="book"},park={tint="companions",icon="paw"},
 petArrived={tint="companions",icon="paw"},
 sayHi={tint="companions",icon="paw"},
})

-- ── Pure rules (spec-checked) ───────────────────────────────────────────────
-- Title and line for a card. vars: {pet, reward, input = "Keyboard"|"Gamepad"|"Touch"}.
function Cards.copy(id,vars)
 vars=vars or {}
 local fill={pet=vars.pet or "Bear",reward=vars.reward or Coach.WelcomeStars}
 if id=="sayHi"then return UICopy.get(Cards.sayHiKey(vars.input),fill),""end
 if id=="hub"then
  local key=if vars.input=="Gamepad"then "coach.hub.pad"elseif vars.input=="Touch"then "coach.hub.touch"else "coach.hub.key"
  return UICopy.get("coach.hub.title"),UICopy.get(key)
 end
 if id=="petArrived"then return UICopy.get("e2.arrived.title",fill),UICopy.get("e2.arrived.line",fill)end
 return UICopy.get("coach."..id..".title",fill),UICopy.get("coach."..id..".line",fill)
end
-- QA v735 H5: what a garden line says on the rail, and what a tap on it opens.
-- kind "once" on a machine with How it works cards: {text="Tip: <title>", icon="?", help=id}.
-- Every other beat or one-time line: {text=<title>, icon="?", notice=<NoticeCards id>}.
-- The arrival line keeps its own wording and action (Say hi).
function Cards.railLine(id,kind,vars,hasHelp)
 local title=Cards.copy(id,vars)
 -- Growth cuts: the say-hi line has no card behind it (a tap just closes it) and the pet's paw in its disc.
 if kind=="sayHi"then return{text=title,kitIcon="paw",kind="info"}end
 if kind=="arrival"then return{text=UICopy.get("qa.coach.sayHi",{pet=type(vars)=="table"and vars.pet or nil})}end
 if kind=="once"and hasHelp then return{text=UICopy.get("notice.pill.tip",{title=title}),icon="?",help=id}end
 return{text=title,icon="?",notice=if Notices.has(id)then id else nil}
end
-- Slice E: "a friend arrived". Which earned pet has arrived and not been greeted yet?
-- ctx: {mask, seen, inventoryMask, earned = the EarnedPets module (default: Shared's)}.
-- Shown once ever (coach bit petArrived), to veterans too (the 7th stamp is never a new
-- player), and never while EarnedPets.enabled(pet) is false. Returns a pet id or nil.
function Cards.arrivalDue(ctx)
 ctx=ctx or {}
 -- Retention slice 6: the night-one pal's crack is playing in the nest (options.nestPalBusy): its arrival hatch follows
 -- the crack, never over it. A player who leaves mid-crack still has petArrived unsaved: the next join plays it.
 if ctx.nestPalBusy==true then return nil end
 local earned=ctx.earned or earnedPets()
 if type(earned)~="table"or type(earned.enabled)~="function"then return nil end
 if Coach.Bits.petArrived==nil or Coach.has(ctx.mask,"petArrived")then return nil end
 if type(ctx.seen)=="table"and ctx.seen.petArrived then return nil end
 local mask=if type(ctx.inventoryMask)=="number"then ctx.inventoryMask else 0
 for _,petId in ipairs(earned.Order or {})do
  if Pets.byId[petId]and earned.enabled(petId)and Eggs.isOwned(mask,petId)then return petId end
 end
 return nil
end
-- Round 3 (Spencer 2026-11-20: "the bunny should have an awesome hatch animation like the bear!"):
-- with a hatch host (options.arrivalHatch, PetArrivalHatch) the arrival is the pet's hatch, played
-- instead of the card and once only (its Meet does what Say hi does), even when the player already
-- made the pet the companion in Companions. Pure: "hatch" | "card" | "mark" (already the
-- companion, no hatch host: just save the bit).
function Cards.arrivalAction(petId,companionId,hasHatch)
 if hasHatch then return "hatch"end
 if companionId~=nil and companionId==petId then return "mark"end
 return "card"
end
-- May the arrival card show now? Only in the free garden, settled, with no reveal open.
function Cards.arrivalReady(ctx,roomFor)
 return ctx.mode=="Room"and Cards.gardenFree(ctx)and not ctx.revealPending and(roomFor or 0)>=Coach.GardenSettle
  and(ctx.awayFor or 0)<Cards.AwaySeconds
end
-- A simpler start (UnlockClient; Onboard `unlocks`): no card introduces a hidden machine. Anything missing or broken is open.
local function unlocked(id)
 local ok,open=pcall(function()return require(script.Parent.UnlockClient).open(id)end)
 return not ok or open~=false
end
-- Which one-time machine card is due? open = {hatch=bool,...}, used = attract.used (station ids).
function Cards.machineDue(open,used,ctx)
 open=open or {};used=used or {}
 -- The reveal (the starter Bear's too) plays on the Hatch eggs screen: no first-visit card
 -- over it; the card waits for a real visit once the reveal is closed (QA v2 R1.5).
 if ctx and ctx.revealPending then return nil end
 for _,id in ipairs(Cards.Machines)do
  if open[id]and Coach.wants(id,ctx)and unlocked(id)then return id end
 end
 for station,id in pairs(Coach.Stations)do
  if id~="park"and used[station]and Coach.wants(id,ctx)and unlocked(id)then return id end
 end
 return nil
end
-- Board card: which one now? ctx: phase, owned, mode, presented, over, merges, pressure, belt, mask, seen, totalWins.
function Cards.boardDue(ctx)
 if ctx.mode~="Board"or not ctx.presented then return nil end
 if(ctx.owned or 0)<=0 then
  return if ctx.phase=="Welcome"and(ctx.merges or 0)==0 then "welcome"else nil
 end
 if Coach.fillWanted(ctx)then return "fillLine"end
 if(ctx.belt or 0)>0 and ctx.over~=true and Coach.wants("item",ctx)then return "item"end
 return nil
end

-- The first-session step as this client runs it: Coach.stage, but "free" where it would be "garden" while follow the
-- Bear is on (the tour and the beats are off; the Bear leads instead).
function Cards.stage(ctx,follow)
 local stage=Coach.stage(ctx)
 return if stage=="garden"and follow==true then "free"else stage
end
-- Any machine screen open (open = {hatch=bool,...}).
function Cards.menuOpen(open)
 for _,on in pairs(open or {})do if on then return true end end
 return false
end
-- The garden is open: roaming, no menu (a shown beat hides otherwise).
function Cards.gardenOpen(ctx)
 return ctx.canRoam==true and not Cards.menuOpen(ctx.open)
end
-- The garden is free for a beat to start: open, and the window focused.
function Cards.gardenFree(ctx)
 return Cards.gardenOpen(ctx)and ctx.windowActive~=false
end
-- May a garden beat start now? ctx as step's (idleFor: seconds the player has stood still,
-- nil = unknown/still; awayFor: seconds since the last input, nil = 0), roomFor: seconds
-- the garden has been free, replay: the player asked to see the tips again.
function Cards.beatMayStart(ctx,roomFor,replay)
 if not Cards.gardenFree(ctx)then return false end
 if ctx.idleFor~=nil and ctx.idleFor<Cards.IdleSeconds then return false end
 if(ctx.awayFor or 0)>=Cards.AwaySeconds then return false end
 if(roomFor or 0)<Coach.GardenSettle then return false end
 if replay then return(ctx.owned or 0)>0 and not ctx.revealPending end
 return Coach.gardenReady({mask=ctx.mask,seen=ctx.seen,totalWins=ctx.totalWins,owned=ctx.owned,revealPending=ctx.revealPending,canRoam=true,roomFor=roomFor})
end
-- Growth cuts: the say-hi line's copy key for an input kind ("Touch" | "Gamepad" | anything else = keyboard).
function Cards.sayHiKey(input)
 return if input=="Touch"then "coach.sayHi.touch"elseif input=="Gamepad"then "coach.sayHi.pad"else "coach.sayHi.key"
end
-- Growth cuts (GardenTourCut): may the say-hi line start? As beatMayStart for a first visit, minus the stand-still
-- wait (the line blocks nothing). Never on a replay (Show tips again opens the cards).
function Cards.sayHiMayStart(ctx,roomFor)
 if not Cards.gardenFree(ctx)then return false end
 if(ctx.awayFor or 0)>=Cards.AwaySeconds then return false end
 if(roomFor or 0)<Coach.GardenSettle then return false end
 return Coach.gardenReady({mask=ctx.mask,seen=ctx.seen,totalWins=ctx.totalWins,owned=ctx.owned,revealPending=ctx.revealPending,canRoam=true,roomFor=roomFor})
end
-- Growth cuts (TomorrowStrip): may the garden's Tomorrow line show now? Free, settled garden with onboarding done,
-- once a session, after a results screen or TomorrowChips.RailAfter seconds in.
function Cards.tomorrowReady(ctx,roomFor,state)
 if ctx.mode~="Room"or not Cards.gardenFree(ctx)or ctx.revealPending then return false end
 if(ctx.awayFor or 0)>=Cards.AwaySeconds or(roomFor or 0)<Coach.GardenSettle then return false end
 if(ctx.owned or 0)<=0 or Coach.stage(ctx)~="free"then return false end
 return Chips.railDue(state)
end
-- Does a shown card's clock run? Paused while the window is unfocused or the player is
-- away; a beat also pauses while the garden is not free (it hides then).
function Cards.clockRuns(ctx,kind)
 if ctx.windowActive==false or(ctx.awayFor or 0)>=Cards.AwaySeconds then return false end
 return(kind~="beat"and kind~="arrival")or Cards.gardenOpen(ctx)
end
-- Welcome pill: the longest line that fits `width` px (Strong 13), then the shorter ones.
function Cards.welcomeText(width)
 local copy=UICopy.section("r1.welcomePill")or {}
 local lines={copy.wide,copy.mid,copy.narrow}
 for _,line in ipairs(lines)do
  if line and Kit.measure(line,"Strong",13).X<=width then return line end
 end
 return lines[#lines]or ""
end
-- Welcome pill transparency at `age` seconds (fade in, hold, fade out); 1 = gone.
function Cards.welcomeFade(age,reduced)
 if age<0 then return 1 end
 if reduced then return if age<Cards.WelcomeSeconds+Cards.WelcomeFadeOut then 0 else 1 end
 if age<Cards.WelcomeFadeIn then return 1-age/Cards.WelcomeFadeIn end
 if age<Cards.WelcomeSeconds then return 0 end
 return math.clamp((age-Cards.WelcomeSeconds)/Cards.WelcomeFadeOut,0,1)
end

-- ── Instances ───────────────────────────────────────────────────────────────
local function card(parent,name,z,interactive)
 local root=Kit.node(if interactive then "TextButton"else "Frame",parent,{Name=name,BorderSizePixel=0,ZIndex=z,Active=interactive==true,
  AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,12),Size=UDim2.fromOffset(Cards.Width,72),Visible=false})
 if interactive then root.Text="";root.AutoButtonColor=false;root.Selectable=false end
 Kit.paint(root,"BackgroundColor3","panel");root.BackgroundTransparency=.04
 Kit.corner(root,Kit.Radius.card)
 local stroke=Kit.stroke(root,"stars",2,0)
 local disc=Kit.frame(root,"Disc",nil,UDim2.fromOffset(14,14),UDim2.fromOffset(40,40),999);disc.BackgroundTransparency=0
 local title=Kit.text(root,"Name","","text",{Name="Title",Position=UDim2.fromOffset(66,10),Size=UDim2.new(1,-120,0,24),TextSize=18,TextScaled=true,TextTruncate=Enum.TextTruncate.AtEnd})
 Kit.node("UITextSizeConstraint",title,{MaxTextSize=18,MinTextSize=13})
 local line=Kit.text(root,"Body","","soft",{Name="Line",Position=UDim2.fromOffset(66,34),Size=UDim2.new(1,-80,0,20),TextSize=15,TextWrapped=true,TextYAlignment=Enum.TextYAlignment.Top})
 -- Time left: a hairline along the bottom that drains.
 local bar=Kit.frame(root,"Time",nil,UDim2.new(0,16,1,-5),UDim2.new(1,-32,0,2),999);bar.BackgroundTransparency=0;bar.BackgroundColor3=Kit.Color.stars
 local scale=Kit.node("UIScale",root,{Scale=1})
 return{root=root,stroke=stroke,disc=disc,title=title,line=line,bar=bar,scale=scale,icon=nil,iconName=nil}
end

-- Retention slice 5 (SLICE5-PLAN cut 2, architect review; Onboard `handoff`): the Welcome round's Stars toast ("First
-- round cleared") is told through tellStars. While options.holdStars() (BearNeeds:hiPending: "Pet me!" owed, or its
-- petting screen open) it is held (starsPending, from starsWantedAt) and stepStars tells it once that ends or after
-- Handoff.StarsHold s. No holdStars, or it says false: told at once, as before.
Cards.starsHeld=Handoff.starsHeld
function Cards:tellStars(now)
 if not self.starterStars or self.toldStars or self.starsPending then return end
 local hold=self.options.holdStars
 if hold then
  local ok,held=pcall(hold)
  if ok and held==true then self.starsPending=true;self.starsWantedAt=self.starsWantedAt or now;return end
 end
 self.toldStars=true;self.toaster.show(UICopy.get("coach.firstStars.toast"),self.starterStars,nil,Notices.detail("firstStars"))
end
function Cards:stepStars(now)
 if not self.starsPending then return end
 if self.toldStars or not self.starterStars then self.starsPending=false;return end
 local hold=self.options.holdStars
 local ok,held=false,false
 if hold then ok,held=pcall(hold)end
 if Cards.starsHeld(self.starsWantedAt,now,ok and held==true)then return end
 self.starsPending=false
 self.toldStars=true;self.toaster.show(UICopy.get("coach.firstStars.toast"),self.starterStars,nil,Notices.detail("firstStars"))
end
-- options: {gui = PlayerGui parent, boardParent = the deck's device root, z = board z,
--   send = function(id) (the coachMark remote), toaster = optional Kit.toaster host,
--   holdStars = optional (slice 5): true while the Stars toast should wait}
function Cards.new(options)
 options=options or {}
 local self=setmetatable({options=options,mask=0,totalWins=0,owned=0,seen={},beat=nil,garden=nil,boardCard=nil,
  questDone=false,questToldPending=false,starterStars=nil,toldStars=false,roomSince=nil,
  -- Growth cuts: the switches (specs pass options.flags), the session clock and the Tomorrow line's state.
  flags=options.flags or FeatureFlags,bornAt=nil,sawResults=false,tomorrowShown=false,snapshot=nil},Cards)
 local gui=Kit.node("ScreenGui",options.gui,{Name="EggDropCoach",ResetOnSpawn=false,DisplayOrder=14,IgnoreGuiInset=false,
  ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
 self.gui=gui
 local host=Kit.node("Frame",gui,{Name="CoachHost",BackgroundTransparency=1,Size=UDim2.fromScale(1,1),ZIndex=1,Active=false})
 self.host=host
 self.gardenView=card(host,"CoachCard",40,true)
 -- Skip (garden beats) / close (one-time cards): a 36 px hit inside the card's top right.
 local close=Kit.node("TextButton",self.gardenView.root,{Name="Skip",Text="",AutoButtonColor=false,BackgroundTransparency=1,Selectable=false,
  AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-6,0,6),Size=UDim2.fromOffset(52,28),ZIndex=self.gardenView.root.ZIndex+3})
 self.skipLabel=Kit.text(close,"Label",UICopy.get("coach.skip"),"dim",{Name="Text",Size=UDim2.fromScale(1,1),TextXAlignment=Enum.TextXAlignment.Center})
 self.skip=close
 close.Activated:Connect(function()self:dismiss("skip")end)
 self.gardenView.root.Activated:Connect(function()self:dismiss("tap")end)
 -- Beat dots (garden step only).
 local dots=Kit.frame(self.gardenView.root,"Beats",nil,UDim2.new(1,-48,1,-16),UDim2.fromOffset(36,6))
 self.dots={}
 for i=1,#Coach.GardenBeats do
  local d=Kit.frame(dots,"Dot"..i,nil,UDim2.fromOffset((i-1)*12,0),UDim2.fromOffset(6,6),999);d.BackgroundTransparency=0
  self.dots[i]=d
 end
 self.dotsRoot=dots
 -- Slice E: the arrival card's "Say hi" (switches the companion). Hidden on every other card.
 local sayHi=Kit.button(self.gardenView.root,"SayHi",{variant="primary",text=UICopy.get("e2.arrived.sayHi"),size=Vector2.new(150,40),textSize=16,selectable=false})
 sayHi.Visible=false;sayHi.ZIndex=self.gardenView.root.ZIndex+3
 sayHi.Activated:Connect(function()self:sayHi()end)
 self.sayHiButton=sayHi
 -- Board cards: their own host over the board rect (like BoardHints), never take input.
 if options.boardParent then
  local boardHost=Kit.node("Frame",options.boardParent,{Name="CoachBoard",BackgroundTransparency=1,ZIndex=options.z or 38,Active=false,Size=UDim2.fromOffset(0,0)})
  self.boardHost=boardHost
  self.boardView=card(boardHost,"CoachBoardCard",(options.z or 38)+1,false)
  self.boardView.root.Position=UDim2.new(.5,0,0,8)
  -- Welcome pill (QA v2 R6.2, moved to R1): small and quiet at the top of the board, so
  -- the aim guide stays clear. A CanvasGroup so one GroupTransparency fades all of it.
  local pill=Kit.node("CanvasGroup",boardHost,{Name="CoachWelcomePill",BackgroundTransparency=.12,BorderSizePixel=0,Active=false,
   AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,6),Size=UDim2.fromOffset(200,28),ZIndex=(options.z or 38)+2,Visible=false,GroupTransparency=1})
  Kit.paint(pill,"BackgroundColor3","panel");Kit.corner(pill,999)
  Kit.stroke(pill,"stars",1,.35)
  local egg=Kit.icon(pill,"egg",14,"stars");egg.AnchorPoint=Vector2.new(0,.5);egg.Position=UDim2.new(0,10,.5,0)
  self.pillText=Kit.text(pill,"Strong","","text",{Name="Line",Position=UDim2.fromOffset(30,0),Size=UDim2.new(1,-30,1,0),TextSize=13,TextXAlignment=Enum.TextXAlignment.Left})
  self.sticker=Kit.text(pill,"Counter","","stars",{Name="Reward",AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-10,0,0),Size=UDim2.fromOffset(40,28),TextSize=13,TextXAlignment=Enum.TextXAlignment.Right})
  self.welcomePill=pill
  -- Board tips (fill line, first item; Spencer QA v2 phone: the card was far too
  -- intrusive): the same quiet pill as the Welcome, one short line, fades on its own.
  local tip=Kit.node("CanvasGroup",boardHost,{Name="CoachBoardPill",BackgroundTransparency=.12,BorderSizePixel=0,Active=false,
   AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,6),Size=UDim2.fromOffset(200,28),ZIndex=(options.z or 38)+2,Visible=false,GroupTransparency=1})
  Kit.paint(tip,"BackgroundColor3","panel");Kit.corner(tip,999)
  self.tipStroke=Kit.stroke(tip,"accent",1,.35)
  self.tipText=Kit.text(tip,"Strong","","text",{Name="Line",Position=UDim2.fromOffset(12,0),Size=UDim2.new(1,-24,1,0),TextSize=13,TextXAlignment=Enum.TextXAlignment.Center,TextTruncate=Enum.TextTruncate.AtEnd})
  self.boardPill=tip
 end
 -- The first-Stars toast sits under the garden card, never on it.
 self.toaster=Kit.toaster(host)
 self.toaster.placement=function()
  local view=self.gardenView.root
  return nil,(if view.Visible then view.Position.Y.Offset+view.Size.Y.Offset+10 else 12),false
 end
 return self
end

-- The board rect (the board viewport's UDim2s), as BoardHints:place.
function Cards:place(position,size)
 if not self.boardHost then return end
 self.boardHost.Position=position;self.boardHost.Size=size
 local W=size.X.Offset
 if W<=0 then W=self.boardHost.AbsoluteSize.X end
 self.boardW=W
end

-- Snapshot (owner): the saved mask, wins, the starter receipt and quest progress.
function Cards:sync(snapshot)
 if type(snapshot)~="table"then return end
 self.snapshot=snapshot -- growth cuts: the Tomorrow line reads the stamp card from it
 self.mask=Coach.merge(self.mask,Coach.mask(snapshot.coachMask))
 -- The lessons remembered (ARCH-REVIEW-TEACH 4): a graduated save gets no teaching card, only with Onboard `teach` on.
 local okTeach,graduated=pcall(function()
  return require(Shared:WaitForChild("TeachMarks")).has(snapshot.teachMask,"done")and require(Shared:WaitForChild("Onboard")).on("teach")
 end)
 self.graduated=okTeach and graduated==true
 self.totalWins=type(snapshot.totalWins)=="number"and snapshot.totalWins or self.totalWins
 if type(snapshot.inventoryMask)=="number"then self.inventoryMask=snapshot.inventoryMask end
 local hatch=snapshot.lastHatch
 self.revealPending=type(hatch)=="table"
 if type(hatch)=="table"and hatch.starter==true then
  self.starterStars=if type(hatch.stars)=="number"then hatch.stars else Coach.WelcomeStars
 end
 -- First quest complete: a quest turning ready while this client watches (a save that
 -- already had one done when it joined sets the baseline and shows nothing).
 local done=Coach.questDone(snapshot.quests)
 if done and not self.questDone then
  self.questDone=true;self.questToldPending=self.synced==true
 end
 self.synced=true
end
function Cards:ctx(extra)
 local ctx={mask=self.mask,seen=self.seen,totalWins=self.totalWins,owned=self.owned,revealPending=self.revealPending,inventoryMask=self.inventoryMask,graduated=self.graduated,
  nestPalBusy=self:nestPalBusy()}
 if extra then for key,value in pairs(extra)do if ctx[key]==nil then ctx[key]=value end end end
 return ctx
end
-- Shown once ever: remember for the session, save the bit (the server ORs it in).
function Cards:mark(id)
 if not Coach.Bits[id]or self.seen[id]then return end
 self.seen[id]=true
 self.mask=Coach.with(self.mask,id)
 if self.options.send then self.options.send(id)end
 if self.options.learned then
  for station,bitId in pairs(Coach.Stations)do if bitId==id then self.options.learned(station)end end
 end
end
function Cards:learned()
 if not self.options.learned then return end
 for station,id in pairs(Coach.Stations)do if Coach.has(self.mask,id)then self.options.learned(station)end end
end

local function paintCard(view,id,title,line,width)
 local spec=Cards.Spec[id]or Cards.Spec.welcome
 local tint=Kit.tintColor(spec.tint)or Kit.Color.stars
 view.stroke.Color=tint;view.disc.BackgroundColor3=tint;view.bar.BackgroundColor3=tint
 if view.iconName~=spec.icon then
  if view.icon then view.icon:Destroy()end
  view.icon=Kit.icon(view.disc,spec.icon,22,"ink");view.icon.AnchorPoint=Vector2.new(.5,.5);view.icon.Position=UDim2.fromScale(.5,.5)
  view.iconName=spec.icon
 end
 view.title.Text=title;view.line.Text=line
 -- Height from the wrapped line (Kit.measure is the cached synchronous measure).
 local lineW=math.max(60,width-80)
 -- Headroom: the cached measure uses a legacy font a little narrower than the drawn face,
 -- and LineHeight spaces the lines (Studio capture showed the second line cut off).
 local h=math.ceil(Kit.measure(line,"Body",15,math.floor(lineW*.88)).Y*(Kit.LineHeight or 1))
 view.line.Size=UDim2.new(1,-80,0,h+2)
 view.root.Size=UDim2.fromOffset(width,math.max(72,34+h+18))
end

function Cards:gardenWidth()
 local W=self.host.AbsoluteSize.X
 if W<=0 then return Cards.Width end
 -- The Menu + Deck dock moved to the bottom right (QA v2 R2), so the top centre only keeps
 -- clear of the Roblox controls: a 24 px gutter on phones, up to the full card width.
 return math.floor(math.clamp(W-2*24,240,Cards.Width))
end

-- Garden card: kind "beat" (the guided step) or "once" (a one-time card). `machine` ties a
-- first-visit card to its screen, so it leaves with it.
function Cards:showGarden(id,kind,vars,now,machine)
 self:hideGarden()
 local Rail=require(script.Parent.NotificationRail)
 local title=Cards.copy(id,vars)
 local current={id=id,kind=kind,shownAt=now,elapsed=0,machine=machine,
  petId=if kind=="arrival"and type(vars)=="table"then vars.petId else nil,duration=if kind=="sayHi"then Cards.SayHiSeconds else 3.86}
 self.garden=current
 local How=require(script.Parent.HowItWorks)
 local line=Cards.railLine(id,kind,vars,How.has(id))
 current.line=line
 current.rail=Rail.enqueue(self.host,"garden:"..id,{text=line.text,icon=line.icon,kitIcon=line.kitIcon,kind=line.kind,priority=-1,active=false,
  duration=if kind=="sayHi"then current.duration else nil,
  activate=function()
   if self.garden~=current then return end
   if kind=="arrival"then self:sayHi();return end
   if kind=="sayHi"then self:hideGarden();return end
   -- The line stays its time on the rail (a beat still moves on by itself); the tap
   -- only opens what explains it.
   if line.help then How.open(line.help)
   elseif line.notice then How.openNotice(line.notice,{vars={pet=type(vars)=="table"and vars.pet or nil}})end
  end,
  onShown=function()
   if self.garden==current then current.presented=true;if kind=="once"then self:mark(id)end end
   -- Growth cuts: the say-hi line is the garden step; it is saved the moment it shows.
   if kind=="sayHi"then self:mark("gardenIntro")end
   -- G2 (PetTrail): the paw prints draw with the say-hi line, from the moment it shows.
   if kind=="sayHi"and self.garden==current then self.trailDue=true end
  end,
  onDone=function()
   if self.garden~=current then return end
   self:hideGarden()
   if kind=="beat"then self:advance(id)elseif kind=="arrival"then self:mark("petArrived")end
  end})
 -- Legacy visual instances stay hidden for old host references and are destroyed
 -- with the owner. Every presented notice belongs to the shared topbar rail.
 self.gardenView.root.Visible=false
end
function Cards:hideGarden()
 local current=self.garden
 self.garden=nil
 -- Growth cuts (code review): a say-hi line cancelled before the rail ever showed it was not the garden step yet;
 -- it may start again this session (gardenIntro is saved only when it shows).
 if current and current.kind=="sayHi"and not current.presented then self.gardenDone=false end
 if current and current.rail then current.rail:cancel()end
 self.gardenView.root.Visible=false
 self.gardenView.root:SetAttribute("CoachCard",nil)
 if self.sayHiButton then self.sayHiButton.Visible=false end
end
-- Slice E: "Say hi" on the arrival card: the new friend becomes the companion (the caller
-- sends the existing `companion` action), then the card's bit is saved.
function Cards:sayHi()
 local current=self.garden
 if not current or current.kind~="arrival"then return false end
 self:hideGarden()
 if self.options.sayHi and current.petId then self.options.sayHi(current.petId)end
 self:mark("petArrived")
 return true
end
-- Round 3: the arrival as a hatch. options.arrivalHatch(petId, done) opens it and returns true;
-- done(meet) runs once when it closes: Meet switches the companion (as Say hi) unless the pet
-- already is, and either way the bit is saved, so no card follows (one celebration). A host that
-- refuses (no gui yet, an error) falls back to the card for the rest of the session.
function Cards:startArrivalHatch(petId)
 local hatch=self.options.arrivalHatch
 if type(hatch)~="function"or self.arrivalHatchFailed or self.arrivalHatch then return false end
 self.arrivalHatch=petId
 local ok,opened=pcall(hatch,petId,function(meet)
  if self.arrivalHatch~=petId then return end
  self.arrivalHatch=nil
  if meet and self.options.sayHi and self.companionId~=petId then self.options.sayHi(petId)end
  self:mark("petArrived")
  -- Retention slice 7 (SLICE7-PLAN 7.2 offer 1): the hatch is closed; InviteClient may ask "Show a friend your new pal?"
  -- (its own rules: Onboard `invite`, once a save, about 2 s later; never over the reveal)
  if self.options.afterArrival then pcall(self.options.afterArrival,petId)end
 end)
 if not ok or opened~=true then
  if not ok then warn("Arrival hatch failed: "..tostring(opened))end
  if self.arrivalHatch==petId then self.arrivalHatch=nil end
  self.arrivalHatchFailed=true;return false
 end
 return true
end
-- A tap moves the garden step on; Skip ends it; a one-time card just closes.
function Cards:dismiss(how)
 local current=self.garden
 if not current then return false end
 -- The arrival card has its own button: a stray tap on the card keeps it; "Got it" closes
 -- it for good without switching the companion.
 if current.kind=="arrival"then
  if how~="skip"then return false end
  self:hideGarden();self:mark("petArrived");return true
 end
 self:hideGarden()
 if current.kind=="beat"then
  if how=="skip"then self:finishGarden()else self:advance(current.id)end
 end
 return true
end
function Cards:advance(id)
 local nextBeat=Coach.nextBeat(id)
 self.beat=nextBeat
 if not nextBeat then self:finishGarden()end
end
-- Follow the Bear for this session? Asked only when the garden step could start (the first answer is kept).
function Cards:following()
 local follow=self.options.follow
 if type(follow)~="function"then return false end
 local ok,on=pcall(follow)
 return ok and on==true
end
-- Growth cuts on the beta: does onboarding v3 own the "tomorrow" moment (the Sleepy Nest on)? Then the live Tomorrow
-- rail line stays off. No option (live, specs): no.
function Cards:v3Tomorrow()
 local own=self.options.v3Tomorrow
 if type(own)~="function"then return false end
 local ok,on=pcall(own)
 return ok and on==true
end
-- Server time for clocks read from the snapshot (options.now; specs inject it).
function Cards:serverNow()
 local own=self.options.now
 if type(own)=="function"then local ok,t=pcall(own);if ok and type(t)=="number"then return t end end
 return workspace:GetServerTimeNow()
end
-- The retention Comeback slice: is it on (options.comeBack, specs; else ComeBack.on())?
function Cards:comeBackOn()
 local own=self.options.comeBack
 if type(own)=="function"then local ok,on=pcall(own);return ok and on==true end
 local ok,on=pcall(function()return require(script.Parent.ComeBack).on()end)
 return ok and on==true
end
-- The Comeback slice's once-a-session line: ComeBack.pick in the "tomorrow" slot (Cards.tomorrowReady's rules: a free,
-- settled garden, onboarding done, after a results screen or 240 s in), ComeBackShown recorded, and the pet's goodbye
-- (DaysClient.goodbye: the wave, the bubble, one soft chime). The picked line is kept for the Days card.
function Cards:stepComeBack(base,roomFor,now)
 local ComeBack=require(script.Parent.ComeBack)
 if type(self.companionId)=="string"then ComeBack.remember(self.companionId)end
 if self.garden or self.tomorrowShown
  or not Cards.tomorrowReady(base,roomFor,{sawResults=self.sawResults,sessionFor=now-self.bornAt,shown=self.tomorrowShown})then return end
 local pick=ComeBack.pick(self.snapshot,self:serverNow(),{petId=self.companionId})
 if not pick then return end
 self.tomorrowShown=true
 ComeBack.remember(self.companionId,pick)
 local Days=require(script.Parent.DaysClient)
 local data=ComeBack.railData(pick,function()return Days.openCard()end,Notices)
 self.tomorrowRail=require(script.Parent.NotificationRail).enqueue(self.host,"tomorrow",data)
 if self.options.event then pcall(self.options.event,"ComeBackShown")end
 pcall(Days.goodbye,pick.text)
end
-- Retention slice 6: is the nest's pal hatch playing (options.nestPalBusy, NestClient:palBusy)? No option: no.
function Cards:nestPalBusy()
 local own=self.options.nestPalBusy
 if type(own)~="function"then return false end
 local ok,on=pcall(own)
 return ok and on==true
end
-- The beta's need bubbles on (options.bubbles, Onboard.on("needs"))? Then the needHi bubble is the one hello prompt (no
-- say-hi line), and with follow the Bear on the paw prints to the pet run with it. No option (live, specs): no.
function Cards:bubbles()
 local own=self.options.bubbles
 if type(own)~="function"then return false end
 local ok,on=pcall(own)
 return ok and on==true
end
function Cards:finishGarden()
 -- G2 (PetTrail): a first visit's garden step (not a replay) ends: the paw prints may draw (init.client reads it).
 -- Follow the Bear on (BearNeeds ends the step): never here; step raises it with the needHi bubble instead.
 if not self.replaying and not self:following()then self.trailDue=true end
 self.beat=nil;self.gardenDone=true;self.replaying=false
 self:mark("gardenIntro")
end
-- QA v735 H5: the garden step as a tour. `options.tour(done)` opens the "Your garden"
-- cards and calls `done` when they close; true when they opened. Once the cards have been
-- refused (no gui yet), or without the option, the beat lines run instead.
function Cards:openTour()
 local tour=self.options.tour
 if type(tour)~="function"or self.tourFailed or self.beat then return false end
 local opened=tour(function()
  if not self.tourOpen then return end
  self.tourOpen=false;self:finishGarden()
 end)==true
 if not opened then self.tourFailed=true;return false end
 self.tourOpen=true
 return true
end
-- Show the garden tips again (a "Show tips again" entry, e.g. R3's How it works, calls
-- this). The beats start over from the first, under the same rules as the first time.
function Cards:replayGarden()
 if self.garden and self.garden.kind=="beat"then self:hideGarden()end
 self.gardenDone=false;self.replaying=true;self.beat=nil;self.roomSince=nil
 return true
end

-- Things to do (options.things, set by init.client where it is built; ThingsTips): one more line, on the last branch.
-- things = {due(ctx) -> id, notice id; blocked(roomFor, started) -> reason or nil; show(id)}. Marked and counted only
-- once it is really on the rail; a line that something interrupts before then is not, and comes back later.
function Cards:showIntro(id,notice,vars)
 local things=self.options.things
 local fill={pet=type(vars)=="table"and vars.pet or nil}
 local current={id=id,kind="intro",elapsed=0,duration=Cards.IntroSeconds,line={text=Notices.title(notice,fill),icon="?",notice=notice}}
 self.garden=current
 current.rail=require(script.Parent.NotificationRail).enqueue(self.host,"things:"..id,{text=current.line.text,icon="?",priority=-1,active=false,
  duration=Cards.IntroSeconds,
  activate=function()
   if self.garden~=current then return end
   require(script.Parent.HowItWorks).openNotice(notice,{vars=fill,run=function()things.show(id)end})
  end,
  onShown=function()
   if self.garden~=current then return end
   current.presented=true
   self.introShown=(self.introShown or 0)+1;self.introAt=self.lastNow
   self:mark(id)
   -- Beta 12 S2: the tip has landed (things.shown rings the tip chime).
   if things and things.shown then pcall(things.shown,id)end
  end,
  onDone=function()if self.garden==current then self:hideGarden()end end})
 self.gardenView.root.Visible=false
end
function Cards:introBlocked(now,current)
 local things=self.options.things
 if not things then return true end
 local ok,why=pcall(things.blocked,if self.roomSince then now-self.roomSince else 0,if current.presented then "shown"else "queued")
 if ok then return why~=nil end
 warn("[Things] tips: "..tostring(why))
 self.options.things=nil
 return true
end
function Cards:stepIntro(now,base,vars,roomFor)
 local things=self.options.things
 if not things then return end
 local ok,id,notice=pcall(things.due,{mask=base.mask,seen=base.seen,totalWins=base.totalWins,owned=base.owned,graduated=base.graduated,
  shown=self.introShown,lastAt=self.introAt,now=now,roomFor=roomFor})
 if not ok then
  warn("[Things] tips: "..tostring(id))
  self.options.things=nil
 elseif id then self:showIntro(id,notice,vars)end
end
-- Per frame. ctx (from the caller): mode ("Board"|"Room"), canRoam, presented (the board
-- is on screen), phase, over, merges, drops, pressure, belt (items on the belt), owned,
-- input, open = {hatch, style, companions, quests, book} (machine screens open), used
-- (attract stations used this session), pet (the companion's name), windowActive,
-- idleFor (seconds the character has stood still), awayFor (seconds since any input).
function Cards:step(now,ctx)
 self.owned=ctx.owned or self.owned
 self.companionId=ctx.companionId
 if self.options.things then self.stepCtx=ctx end
 local base=self:ctx(ctx)
 local dt=math.max(0,now-(self.lastNow or now));self.lastNow=now
 -- A tip or notice card is open (How it works, a notice, the garden tour): the garden
 -- side stands still until the player closes it, then waits for the garden to settle again.
 local cardOpen=ctx.cardOpen
 if cardOpen==nil then cardOpen=require(script.Parent.HowItWorks).isOpen()end
 if cardOpen then
  self.roomSince=nil
  if self.boardView then self:stepBoard(now,ctx,base)end
  return
 end
 -- slice 5: a held "First round cleared" toast, outside the branch chain (gardenDone never strands it)
 self:stepStars(now)
 -- Garden ----------------------------------------------------------------
 local current=self.garden
 if current then
  if current.rail then current.rail:update({active=Cards.clockRuns(ctx,current.kind),paused=not Cards.clockRuns(ctx,current.kind)})end
  if current.rail and current.rail:isVisible()and Cards.clockRuns(ctx,current.kind)then current.elapsed+=dt end
  local elapsed=current.elapsed
  local gone=elapsed>=current.duration
   or(current.kind=="intro"and self:introBlocked(now,current))
   or((current.kind=="beat"or current.kind=="arrival"or current.kind=="sayHi")and not Cards.gardenOpen(ctx))
   or(current.machine and not(ctx.open and ctx.open[current.machine]))
   -- Growth cuts: the say-hi line ends for good once the player says hi (it never comes back).
   or(current.kind=="sayHi"and ctx.focusing==true)
  if gone then
   self:hideGarden()
   -- Growth cuts: the player said hi before (or while) the line showed: the garden step is done.
   if current.kind=="sayHi"and ctx.focusing==true then self.gardenDone=true;self:mark("gardenIntro")end
   -- A beat that ran out moves on; one hidden by a menu shows again when the garden is free.
   if current.kind=="beat"and elapsed>=current.duration then self:advance(current.id)end
   -- The arrival card that ran its full time is done (shown once ever); one hidden by a
   -- menu comes back when the garden is free.
   if current.kind=="arrival"and elapsed>=current.duration then self:mark("petArrived")end
  else
   self.gardenView.bar.Size=UDim2.new(math.clamp(1-elapsed/current.duration,0,1),-32,0,2)
  end
 end
 -- Time free in the garden (no menu, no open reveal): the garden step waits for it.
 if ctx.mode=="Room"and Cards.gardenFree(ctx)and not self.revealPending then self.roomSince=self.roomSince or now else self.roomSince=nil end
 self.bornAt=self.bornAt or now
 if not self.garden then
  local vars={pet=ctx.pet,input=ctx.input,reward=self.starterStars}
  local machine=Cards.machineDue(ctx.open,ctx.used,base)
  local roomFor=if self.roomSince then now-self.roomSince else 0
  if self.arrivalHatch then
   -- Round 3: the arrival hatch is up: nothing else starts until it closes.
  elseif machine then
   self:showGarden(machine,"once",vars,now,if ctx.open and ctx.open[machine]then machine else nil)
  elseif self.tourOpen then
   -- The tour cards are up: nothing else starts until they close.
  elseif (self.flags or Cards.NoFlags).GardenTourCut==true and not self.replaying and not self.gardenDone and Cards.sayHiMayStart(base,roomFor)
   and Cards.stage(base,self:following())=="garden"then
   -- Growth cuts: one say-hi line instead of the tour (it saves gardenIntro when it shows), then the first Stars.
   -- Follow the Bear on: the stage reads "free" and this never runs (the needHi bubble says hi). Follow off with the
   -- need bubbles on (the beta): the needHi bubble is the one hello prompt, so no line; the step is saved here (BearNeeds
   -- saves it only while following) and the paw prints lead to the pet as they would with the line.
   self.gardenDone=true
   if self:bubbles()then
    self:mark("gardenIntro");self.trailDue=true
   else
    self:showGarden("sayHi","sayHi",vars,now)
   end
   self:tellStars(now)
  elseif not self.gardenDone and(self.replaying or (self.flags or Cards.NoFlags).GardenTourCut~=true)and Cards.beatMayStart(base,roomFor,self.replaying)
   and(self.replaying or Cards.stage(base,self:following())=="garden")then
   if not self:openTour()then
    self.beat=self.beat or Coach.nextBeat(nil)
    if self.beat then self:showGarden(self.beat,"beat",vars,now)end
   end
   -- The Welcome round's Stars, said once as the garden step opens (under the card).
   self:tellStars(now)
  elseif (self.flags or Cards.NoFlags).PetTrail==true and not self.followTrailRaised and not self.replaying and not self.gardenDone
   and Cards.sayHiMayStart(base,roomFor)and Coach.stage(base)=="garden"and self:following()and self:bubbles()then
   -- G2 (PetTrail) on the beta: following the Bear with the need bubbles, the prints lead to the pet as the step
   -- would have opened (the needHi bubble asks for the hello). Once a session; the next frame goes on below.
   self.followTrailRaised=true;self.trailDue=true
  elseif self.starterStars and not self.toldStars and not self.starsPending and not self.gardenDone and Cards.beatMayStart(base,roomFor,false)then
   -- Follow the Bear: no tour, but the Welcome round's Stars are still said once, when the garden step would open.
   -- (slice 5: a held toast never takes this branch again: it would fire every frame and block the ones below)
   self:tellStars(now)
  elseif Cards.arrivalDue(base)~=nil and Cards.arrivalReady(base,roomFor)then
   -- Slice E: a friend arrived (the 7th-stamp pet). Already the companion (the player
   -- switched in Companions first): nothing to offer, just save the bit.
   local petId=Cards.arrivalDue(base)
   local action=Cards.arrivalAction(petId,ctx.companionId,type(self.options.arrivalHatch)=="function"and not self.arrivalHatchFailed)
   -- Round 3: the hatch plays instead of the card (a refused hatch shows the card).
   if action=="hatch"and not self:startArrivalHatch(petId)then action=Cards.arrivalAction(petId,ctx.companionId,false)end
   if action=="mark"then self:mark("petArrived")
   elseif action=="card"then self:showGarden("petArrived","arrival",{pet=Pets.byId[petId].name,petId=petId},now)end
  elseif self.questToldPending and(ctx.mode~="Board"or ctx.over==true)and unlocked("quests")then
   self.questToldPending=false
   if Coach.wants("questDone",base)then self:showGarden("questDone","once",vars,now)end
  elseif ctx.canRoam and ctx.used and ctx.used.Park and Coach.wants("park",base)then
   self:showGarden("park","once",vars,now)
  else
   self:stepIntro(now,base,vars,roomFor)
   -- The retention Comeback slice (Onboard `comeback` with `days`; ComeBack.lua): ONE picker owns this once-a-session
   -- slot and stands in for both lines below; the pet waves goodbye with the same words. Off: the two lines as before.
   local comeBackOn=self:comeBackOn()
   if comeBackOn then self:stepComeBack(base,roomFor,now)end
   -- Growth cuts: the lowest line, once a session, only when no Things to do line took the rail; a tap opens
   -- "See you tomorrow" (its button opens Quests). The Sleepy Nest on (options.v3Tomorrow): v3's strip and ticket.
   if not comeBackOn and not self.garden and not self.tomorrowShown and Chips.live({flags=(self.flags or Cards.NoFlags),nest=self:v3Tomorrow()})
    and Cards.tomorrowReady(base,roomFor,{sawResults=self.sawResults,sessionFor=now-self.bornAt,shown=self.tomorrowShown})then
    local text=Chips.rail(self.snapshot)
    if text then
     self.tomorrowShown=true
     self.tomorrowRail=require(script.Parent.NotificationRail).enqueue(self.host,"tomorrow",{text=text,icon="✓",priority=-2,
      duration=Chips.RailSeconds,detail=Notices.detail("tomorrow")})
    end
   end
   -- Retention slice 6 (architect review 7, the come-back card's cut): with the Sleepy Nest owning the moment, the
   -- same once-a-session rail slot says the pal is on its way while the nest egg holds it and is not ready (its real
   -- clock; untucked: the ask to tuck). Never "tomorrow".
   if not comeBackOn and not self.garden and not self.tomorrowShown and self:v3Tomorrow()
    and Cards.tomorrowReady(base,roomFor,{sawResults=self.sawResults,sessionFor=now-self.bornAt,shown=self.tomorrowShown})then
    local text=Chips.palRail(self.snapshot,self:serverNow())
    if text then
     self.tomorrowShown=true
     self.tomorrowRail=require(script.Parent.NotificationRail).enqueue(self.host,"tomorrow",{text=text,icon="♥",priority=-2,
      duration=Chips.RailSeconds})
     if self.options.event then pcall(self.options.event,"ComeBackShown")end
    end
   end
  end
 end
 -- Board ------------------------------------------------------------------
 if self.boardView then self:stepBoard(now,ctx,base)end
end

-- The Welcome pill (QA v2 R6.2): shown once per session in the Welcome round, from the
-- first presented frame until ~5 s pass or the first drop (or merge), then it fades.
function Cards:stepWelcome(now,ctx,wanted)
 if self.welcomePill then self.welcomePill.Visible=false end
 if not wanted or(ctx.drops or 0)>0 or(ctx.merges or 0)>0 then
  if self.welcomeRail then self.welcomeRail:cancel();self.welcomeRail=nil end
  return
 end
 if self.welcomeDone or self.welcomeRail then return end
 self.welcomeRail=require(script.Parent.NotificationRail).enqueue(self.host,"welcome",{
  text=UICopy.get("qa.coach.welcome"),priority=-1,detail=Notices.detail("welcome"),
  onShown=function()self.welcomeDone=true end})
end
function Cards:stepBoard(now,ctx,base)
 if self.boardView then self.boardView.root.Visible=false end
 if self.boardPill then self.boardPill.Visible=false end
 local due=Cards.boardDue(base)
 self:stepWelcome(now,ctx,due=="welcome")
 if self.boardRail then
  local active=ctx.mode=="Board"and ctx.presented==true
  self.boardRail:update({active=active,paused=not active})
  if not active then self.boardRail:cancel();self.boardRail=nil end
 end
 if not due or due=="welcome"or self.boardRail or ctx.mode~="Board"or not ctx.presented then return end
 self.boardRail=require(script.Parent.NotificationRail).enqueue(self.host,"board:"..due,{
  text=UICopy.get("coach."..due..".short"),priority=-1,icon="?",detail=Notices.detail(due),
  onShown=function()self:mark(due)end,
  onDone=function()self.boardRail=nil end})
end

function Cards:destroy()
 self.gui:Destroy()
 if self.boardHost then self.boardHost:Destroy()end
end

return Cards
