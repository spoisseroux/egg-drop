-- The Pal Egg's reveal (artifacts/pals-2026-12-26/PLAN.md, lane B 4): a new pal's hatch, the biggest moment in the game.
-- It is the Bunny's arrival hatch (PetArrivalHatch on RevealStage: the egg wobbles, cracks and opens, the pal jumps out)
-- on the pal's own tier, in its own gui over everything a gift's card covers. Legendary is the Rare jackpot with the
-- LEGENDARY! stamp. "Meet" makes the pal the companion through the request every other screen sends; "Later" only closes.
-- GiftStage.show hands a {kind = "rackPal", id, item = the pet id, rarity = its tier} record here once the egg is out of the
-- machine (RackShop), so nothing plays over the shot. The pal is already saved: nothing is granted here.
-- closed(how) runs ONCE on every way out (Meet, Later, B, a newer reveal, the gui gone, a frame that fails, a hatch that
-- never settles): it gives the machine's camera back. The hatch releases the movement lock itself, before that.
--   open(playerGui, record, options, gone, env) -> the open entry, or nil (nothing left behind; closed() not called: the
--   caller says what was won and closes). options = RackShop's (itemName, rarity, appearance, audio, reduced, closed).
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local PalEgg=require(Shared:WaitForChild("PalEgg"))
local Copy=require(Shared:WaitForChild("UICopy"))
local Reveal={}
Reveal.DisplayOrder=40        -- GiftStage's
Reveal.LockReason="palReveal"
Reveal.Action="EggDropPalReveal"
Reveal.Shut=.14               -- s after a choice: the leaving stage is dark (CelebrationKit.leaveSample), the camera goes back under it
Reveal.Teardown=1             -- s after a choice: the stage has left, its gui goes
Reveal.Patience=20            -- s with nothing settled (the meshes' own wait is 3.5): close, never hold the player

-- Pure: what the record shows, or nil when it is not a pal's.
function Reveal.pal(record)
	if type(record)~="table"or record.kind~="rackPal"or not PalEgg.isPal(record.item)then return nil end
	local row=PalEgg.byId[record.item]
	return {id=row.id,name=row.name,tier=row.tier}
end
-- The new pal walks with the player: the garden's own companion request (the server checks it is owned).
function Reveal.meet(petId)
	local remotes=game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
	local remote=remotes and remotes:FindFirstChild("BoardRequest")
	if not remote then return false end
	remote:FireServer("companion",petId)
	return true
end
-- What the reveal is built on (a spec gives its own).
local function live()
	return {
		hatch=function(playerGui,audio)
			return require(script.Parent:WaitForChild("PetArrivalHatch")).new(playerGui,audio,
				{displayOrder=Reveal.DisplayOrder,lockReason=Reveal.LockReason,action=Reveal.Action})
		end,
		frame=function(fn)
			local connection=game:GetService("RunService").RenderStepped:Connect(fn)
			return function()connection:Disconnect()end
		end,
		delay=task.delay,meet=Reveal.meet,
	}
end
function Reveal.open(playerGui,record,options,gone,env)
	local pal=Reveal.pal(record)
	if not pal then return nil end
	options,env=options or {},env or live()
	local entry={rarity=record.rarity,recordId=record.id}
	local hatch,unwatch=nil,nil
	local chosen,finished,waited=false,false,0
	local function teardown(after)
		if unwatch then pcall(unwatch);unwatch=nil end
		local h=hatch;hatch=nil
		if not h then return end
		if after then env.delay(after,function()pcall(h.destroy,h)end)else pcall(h.destroy,h)end
	end
	local function finish(how)
		if finished then return end
		finished=true
		if gone then pcall(gone,entry)end
		if options.closed then pcall(options.closed,how)end
	end
	-- A choice (or an end that counts as Later): the stage is leaving; the camera goes back once it is dark.
	local function leave(meet)
		if chosen or finished then return end
		chosen=true
		if meet then pcall(env.meet,pal.id)end
		env.delay(Reveal.Shut,function()finish(nil)end)
		teardown(Reveal.Teardown)
	end
	-- A newer reveal, or the gui gone: at once.
	function entry.lose(why)
		local h=hatch
		if h then pcall(h.close,h)end
		teardown()
		finish(why)
	end
	local function settled()
		local ok,yes=pcall(function()return hatch~=nil and hatch.stage~=nil and hatch.stage:isSettled()==true end)
		return ok and yes
	end
	entry.settled=settled
	function entry.up()return hatch~=nil and not finished end
	entry.flow={choose=function(primary)
		if hatch then pcall(hatch.finish,hatch,primary==true)end
		leave(primary==true)
	end}
	local ok,opened=pcall(function()
		hatch=env.hatch(playerGui,options.audio)
		return hatch:play(pal.id,{appearance=options.appearance,name=options.itemName or pal.name,palTier=pal.tier,
			later=Copy.get("rack.reveal.later"),onDone=leave})
	end)
	if not ok or opened~=true then
		warn("[PalReveal] not opened: "..tostring(opened))
		if hatch then pcall(hatch.close,hatch)end
		teardown()
		return nil
	end
	unwatch=env.frame(function(dt)
		if chosen or finished or not hatch then return end
		if hatch.destroyed or hatch.gui==nil or hatch.gui.Parent==nil then entry.lose("lost");return end
		if not hatch:isOpen()then leave(false);return end
		if settled()then waited=0;return end
		waited+=math.clamp(tonumber(dt)or 0,0,.1)
		if waited>=Reveal.Patience then
			warn("[PalReveal] the hatch never settled: closed")
			pcall(hatch.finish,hatch,false)
			leave(false)
		end
	end)
	return entry
end
return Reveal
