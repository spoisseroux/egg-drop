-- Slice V1, garden guests (artifacts/qa-2026-12-15-beta89/SLICE-V1-PLAN.md rows 4-9), the client parts, fake deps only:
--   GuestClient    nothing drawn while off; at most 2 builds a second, nearest first, up to the budget (11 / 6 / 3); over
--                  budget the extras fade out and go; the deck clears at once; a holding guest leans from a player's pet
--                  only within its spot's clear radius; its entries carry no board (RoomView's merged visitor list)
--   PetIdleBeats   per-visual weights (a guest's habit); none = the shared tables, unchanged
--   PetWalkBeats   a guest's string id names its pause beat; a server number id is read as before
--   slice 13a      (PLAN-RETENTION 13a, Alive `guestmine`) my other pal on one slot of THIS screen: the pin, the pick, no
--                  override off or with one pal, G2's stage on it, a swap by fade and rebuild, other viewers unaffected
-- Offline: DASH_SPECS="GuestsClient" python scripts/run_dash_server_specs.py
return function(client,offline)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Cast=require(Shared.GuestCast)
	local Bake=require(Shared.GuestBake)
	local Activity=require(Shared.GardenActivity)
	local Http=game:GetService("HttpService")
	local Players=game:GetService("Players")
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	local function fakeBake()
		local spots={
			{60,4,40,"arrival",2},{40,4,30,"path",2},{20,4,20,"lawn",3},{0,4,30,"rest",2},{-20,4,20,"lawn",3},
			{-30,4,0,"ball",2},{-20,4,-20,"park",3},{0,4,-30,"park",3},{20,4,-20,"lawn",3},{30,4,0,"rest",2},
			{10,4,0,"lawn",4},{-10,4,0,"ball",2},
		}
		local edges={{1,2},{2,3},{3,4},{4,5},{5,6},{6,7},{7,8},{8,9},{9,10},{10,3},{3,11},{11,12},{12,6},{11,9}}
		local next,_,longest=Bake.routes(spots,edges)
		return {Version=1,WorldHash="test",Longest=longest,Spots=spots,Edges=edges,Next=next}
	end
	-- PetFollow is a stand-in in the client bundle: drive the visual straight from the shared sample.
	local Follow=require(client.PetFollow)
	local savedActivity=Follow.activity
	Follow.activity=function(v,actor,now)
		local sample=Activity.sample(actor,now)
		if sample then
			-- what the real one turns into steps: the way from the origin it finds to the sample
			v.travelled=Vector3.new(v.origin.X-sample.position.X,0,v.origin.Z-sample.position.Z).Magnitude
			v.stood=v.lastActor==actor and actor.spot~=nil and actor.action~="wander"and actor.action~="nookApproach";v.lastActor=actor
			v.origin=sample.position;v.gardenAction=actor.action;v.gardenActionAge=now-actor.startTime end
		return {}
	end
	local savedLocal=Players.LocalPlayer
	local root={Position=Vector3.new(0,4,0),AssemblyLinearVelocity=Vector3.zero}
	Players.LocalPlayer={UserId=1,Character={FindFirstChild=function(_,name)return if name=="HumanoidRootPart"then root else nil end}}
	local built=0
	local function createPet(_,origin,pet,_,_,_,appearance)
		built+=1
		local model=offline.Instance.new("Model")
		local body=offline.Instance.new("BasePart");body.Name="Body";body.Parent=model
		table.insert(rawget(model,"kids"),body)
		return {origin=origin,yaw=0,model=model,pet=pet,appearance=appearance,petId=pet.id,update=function()end,
			destroy=function(self)self.destroyed=true end}
	end
	local function rig(o)
		o=o or {}
		local r={on=true,level=0,attrs={},companions={active={}},hour={on=false,offset=0},mineOn=o.mineOn==true,state=o.state,withMe=o.withMe or {},reduced=o.reduced~=false}
		r.folder={GetAttribute=function(_,name)return r.attrs[name]end}
		local slots={}
		for i=1,o.count or 11 do table.insert(slots,{id=Cast.Rows[i].id,at=0,lane=i-1,n=i})end
		r.attrs.Guests=Http:JSONEncode({v=1,seed=7,slots=slots,off={},cut={}})
		r.g=require(client.GuestClient).new({createPet=createPet,reduce=function()return r.reduced end,companions=r.companions,
			ownPet=function()return nil end,folder=r.folder,level=function()return r.level end,on=function()return r.on end,
			bunnyOn=function()return true end,hour=function()return r.hour end,measured=function()return true end,bake=fakeBake(),
			mineOn=function()return r.mineOn end,snapshot=function()return r.state end,withMe=function()return r.withMe end,
			lookOf=function(id)return {body="original",mainColour="honey",secondaryColour="caramel",grow=r.tokenGrow,toyId="ball",petId=id}end})
		r.now=500
		function r.run(seconds,inRoom)
			for _=1,math.floor(seconds/.1)do r.now+=.1;r.g:step(.1,r.now,inRoom~=false)end
		end
		function r.drawn()local n=0;for _,e in pairs(r.g.entries)do if e.fadeTo==1 then n+=1 end end;return n end
		return r
	end

	test("off: nothing drawn; on: at most 2 builds a second, up to the budget",function()
		local r=rig();r.on=false
		r.run(5);assert(next(r.g.entries)==nil,"off")
		r.on=true;built=0
		r.run(1.05)
		assert(built>=1 and built<=3,"builds in the first second "..built)
		r.run(10)
		assert(r.drawn()==11,"all eleven "..r.drawn())
		for _,entry in ipairs(r.g:entriesList())do assert(entry.board==nil and entry.visual and entry.guest)end
	end)
	test("budget (review 4): level 2 draws the FIRST three of the server's list in the garden; the deck clears at once",function()
		local r=rig()
		r.run(12);assert(r.drawn()==11)
		r.level=2;r.run(3)
		local want={}
		for _,slot in ipairs(r.g.data.slots)do
			if #want<3 and r.g:actor(slot.id,r.now)then table.insert(want,slot.id)end
		end
		local n=0;for id in pairs(r.g.entries)do n+=1;assert(table.find(want,id),"drawn outside the first three: "..id)end
		assert(n==3,"three drawn "..n)
		r.run(1,false);assert(next(r.g.entries)==nil,"the deck: none")
	end)
	test("hour (review 2): a changed garden hour re-plans a cached actor, the same as a fresh client",function()
		local r=rig({count=3})
		r.run(5)
		local id=r.g.data.slots[1].id
		local before=r.g:actor(id,r.now)
		assert(before and r.g:actor(id,r.now)==before,"cached")
		r.hour={on=true,offset=1234}
		local after=r.g:actor(id,r.now)
		local fresh=rig({count=3});fresh.hour=r.hour;fresh.now=r.now;fresh.g:read()
		local other=fresh.g:actor(id,r.now)
		assert(after~=before,"re-planned")
		assert(other and after.actionId==other.actionId and after.startTime==other.startTime,"same as a late joiner")
	end)
	test("AliveBudget (review 7): measured once a window has been read",function()
		local Budget=require(client.AliveBudget)
		local sampler={state={level=0,slow=0},samples={},span=0,quietUntil=0}
		Budget.frame(sampler,1,1,false)
		assert((sampler.windows or 0)==0)
		for i=1,6 do Budget.frame(sampler,1+i,1,false)end
		assert(sampler.windows==1)
	end)
	test("ease: a holding guest leans from a player's pet, never past its spot's clear radius",function()
		local r=rig({count=3})
		r.run(12)
		local moved=false
		for _=1,600 do
			r.now+=.1
			for _,entry in pairs(r.g.entries)do
				local actor=r.g:actor(entry.guest,r.now)
				if actor and actor.spot then
					local spot=r.g.world.spots[actor.spot]
					r.companions.active.x={visual={origin=Vector3.new(spot[1]+.5,spot[2],spot[3])}}
					for _=1,40 do r.g:ease(entry,actor,.1)end
					assert(entry.offset.Magnitude<=math.max(spot[5],1)+1e-6,"clear radius")
					if entry.offset.Magnitude>.5 then moved=true end
				end
			end
			if moved then break end
		end
		assert(moved,"it leans")
	end)
	test("place: no two guests share one; inside the clear circle; a tight spot is split between the ones there",function()
		local G=require(client.GuestClient)
		for a=0,11 do
			assert(G.place(a,3).Magnitude<=3+1e-6)
			for b=a+1,11 do assert((G.place(a,3)-G.place(b,3)).Magnitude>1.9,a.." and "..b)end
		end
		local spots={{0,0,0,"arrival",0},{0,0,0,"lawn",4},{0,0,0,"park",0},{0,0,0,"lawn",2}}
		local g=setmetatable({world={spots=spots,arrival=1},entries={},slotById={},data={slots={}}},G)
		local actors={}
		g.actor=function(_,id)return actors[id]end
		for n=0,3 do local id="g"..n;local slot={id=id,n=n};g.slotById[id]=slot;table.insert(g.data.slots,slot);g.entries[id]={guest=id,fadeTo=1};actors[id]={action="rest",spot=3}end
		local function at(id,spot)return g:placeAt(g.entries[id],spot,0)end
		assert(at("g1",1)==Vector3.zero,"never at the gate")
		for a=0,3 do for b=a+1,3 do for _,spot in ipairs({2,3,4})do
			local gap=(at("g"..a,spot)-at("g"..b,spot)).Magnitude
			assert(gap>1.3,"spot "..spot..": "..gap)
		end end end
		-- a screen that draws fewer guests (a phone) puts the ones it draws at the same places
		local before=at("g2",3);g.entries.g0,g.entries.g1=nil,nil
		assert(at("g2",3)==before,"the same place on every screen")
		actors.g0,actors.g1,actors.g3=nil,{action="rest",spot=2},{action="wander",route={2,3},startTime=-5,endTime=50}
		assert(at("g2",3)==Vector3.zero,"alone at a tight spot: its middle")
	end)
	test("place: a guest standing at its place is not walking (its offset is never read as steps)",function()
		local r=rig({count=6})
		r.run(12)
		local seen=0
		for _=1,600 do
			r.now+=1/30
			r.g:step(1/30,r.now,true)
			for _,entry in pairs(r.g.entries)do
				local v=entry.visual
				if v.stood then
					assert(v.travelled<1e-3,entry.guest.." steps "..tostring(v.travelled).." studs while it stands")
					if entry.offset.Magnitude>1 then seen+=1 end
				end
			end
		end
		assert(seen>50,"some stood at a place: "..seen)
	end)
	test("place: a guest walks to its place over the last steps and leaves it over the first; it never jumps",function()
		local r=rig({count=6})
		r.run(12)
		local placed,widest=false,0
		for _=1,1500 do
			r.now+=.1
			for _,entry in pairs(r.g.entries)do
				local actor=r.g:actor(entry.guest,r.now)
				if actor then
					local was=entry.offset
					r.g:ease(entry,actor,.1,r.now)
					widest=math.max(widest,(entry.offset-was).Magnitude)
					if actor.spot and entry.offset.Magnitude>1 then placed=true end
				end
			end
		end
		assert(placed,"it stands at its place")
		assert(widest<.45,"a step of "..widest.." studs in .1 s")
	end)
	test("idle beats: a guest's own weights; none keeps the shared tables",function()
		local Beats=require(client.PetIdleBeats)
		assert(Beats.weights(1)==Beats.DayWeights and Beats.weights(0)==Beats.NightWeights)
		local custom={day={wave=1},night={yawn=1}}
		assert(Beats.weights(1,custom)==custom.day and Beats.weights(0,custom)==custom.night)
		local random=Random.new(3)
		for _=1,20 do assert(Beats.pick(random,1,nil,true,{day={wave=5}})=="wave")end
	end)
	test("walk beats: a string id's ~kind; a number id as before",function()
		local Walk=require(client.PetWalkBeats)
		assert(Walk.kind("g:teacup:4:p~1")==1 and Walk.kind("g:teacup:4:p~0")==0 and Walk.kind("g:x:1:h")==2)
		assert(Walk.kind(12)==math.floor(12*7919+13)%3 and Walk.kind(nil)==2)
	end)

	-- ── Slice 13a: my other pal as a guest ──────────────────────────────────────────────────────────────────────────
	local Guests=require(client.GuestClient)
	local Eggs=require(Shared.EggCatalog)
	local Pets=require(Shared.PetCatalog)
	assert(Pets.isActive("pip")and Pets.isActive("blip"),"the Bear and the Bunny are active offline")
	local both=Eggs.bit("pip")+Eggs.bit("blip")
	local function snap(o)
		o=o or {}
		return {revision=o.revision or 1,inventoryMask=o.mask or both,grow=o.grow,
			petWearables={blip={equipped={hat="sunhat_peach"}}},petFeatures={blip={horns={visible=2}}}}
	end
	local function mineEntries(r)
		local out={}
		for id,e in pairs(r.g.entries)do if e.mine then out[id]=e end end
		return out
	end
	local function count(t)local n=0;for _ in pairs(t)do n+=1 end;return n end
	-- the drawn list in the server's order (the first `cap` in the garden)
	local function inGarden(r)
		local ids={}
		for _,slot in ipairs(r.g.data.slots)do if r.g:actor(slot.id,r.now)then table.insert(ids,slot.id)end end
		return ids
	end

	test("13a pin: the first in-garden slot inside the cap; held while that guest is drawn, then the next first",function()
		assert(Guests.pin({"a","b","c"},nil)=="a"and Guests.pin({"a","b","c"},"b")=="b")
		assert(Guests.pin({"a","c"},"b")=="a"and Guests.pin({},"a")==nil)
		local r=rig({count=4,mineOn=true,state=snap(),withMe={"pip"}})
		r.run(6)
		local first=inGarden(r)[1]
		local mine=mineEntries(r)
		assert(count(mine)==1 and mine[first],"my pal on the first slot only")
		assert(r.g.pinned==first)
		-- the server's list moves the pinned guest down: the pin holds (no swap)
		local data=Http:JSONDecode(r.attrs.Guests)
		local moved=table.remove(data.slots,1);table.insert(data.slots,3,moved)
		r.attrs.Guests=Http:JSONEncode(data)
		local keep=r.g.entries[first]
		r.run(3)
		assert(r.g.pinned==first and r.g.entries[first]==keep and keep.fadeTo==1,"held")
		-- that guest leaves: the pin moves to the new first, which fades out and is rebuilt in my pal's look
		table.remove(data.slots,3)
		r.attrs.Guests=Http:JSONEncode(data)
		r.run(6)
		local now=inGarden(r)[1]
		assert(now~=first and r.g.pinned==now,"re-pinned")
		mine=mineEntries(r)
		assert(count(mine)==1 and mine[now]and mine[now].fadeTo==1,"rebuilt on the new first")
	end)
	test("13a pick: the newest owned pal not with me (smallest grow day; else the last in collection order)",function()
		assert(Guests.pick(snap(),{"pip"})=="blip")
		assert(Guests.pick(snap(),{"blip"})=="pip")
		assert(Guests.pick(snap(),{})=="blip","no grow: the last in collection order")
		assert(Guests.pick(snap({grow={pets={pip={day=10,stage=3},blip={day=3,stage=2}}}}),{})=="blip")
		assert(Guests.pick(snap({grow={pets={pip={day=2,stage=1},blip={day=3,stage=2}}}}),{})=="pip")
		assert(Guests.pick(snap({grow={pets={pip={day=3,stage=2},blip={day=3,stage=2}}}}),{})=="blip","a tie: collection order")
		assert(Guests.pick(snap({mask=Eggs.bit("pip")}),{"pip"})==nil,"one pal: none")
		assert(Guests.pick(snap(),{"pip","blip"})==nil,"both with me: none")
		assert(Guests.pick(nil,{})==nil and Guests.pick({},{})==nil,"no snapshot: none")
	end)
	test("13a off: the switch off, one pal or no snapshot draws every slot in the cast's look, exactly as before",function()
		local function castOnly(r)
			for id,e in pairs(r.g.entries)do
				assert(e.mine==nil and e.look==Guests.CastLook,"cast look "..id)
				local row=Cast.ById[id]
				assert(e.pet.id==Cast.species(row,true)and e.appearance.mainColour==row.main,"the cast row's look "..id)
			end
		end
		local off=rig({count=4,mineOn=false,state=snap(),withMe={"pip"}});off.run(6);castOnly(off)
		assert(off.g.pinned==nil and off.drawn()==4)
		local one=rig({count=4,mineOn=true,state=snap({mask=Eggs.bit("pip")}),withMe={"pip"}});one.run(6);castOnly(one)
		local none=rig({count=4,mineOn=true,state=nil,withMe={"pip"}});none.run(6);castOnly(none)
		-- the switch turned off mid-session: my pal fades out and the slot is rebuilt in the cast look (never re-skinned)
		local r=rig({count=4,mineOn=true,state=snap(),withMe={"pip"},reduced=false})
		r.run(8)
		local id=r.g.pinned
		local was=r.g.entries[id]
		local look=was.visual.appearance
		r.mineOn=false
		r.run(.3)
		assert(r.g.entries[id]==was and was.fadeTo==0 and was.swap,"fading out, same visual")
		assert(was.visual.appearance==look and look.mainColour=="honey","never re-skinned")
		r.run(6)
		assert(r.g.entries[id]~=was and was.visual.destroyed,"rebuilt")
		castOnly(r)
	end)
	test("13a look: G2's stage from public.grow (else the token's), the outfit and features, no toy",function()
		local state=snap({grow={pets={pip={day=9,stage=3},blip={day=15,stage=4}}}})
		local a=Guests.look({grow=2,mainColour="honey",toyId="ball"},state,"blip")
		assert(a.grow==4 and a.toyId=="none"and a.wearables.hat=="sunhat_peach"and a.featureStages.horns==2)
		assert(Guests.look({grow=2},snap(),"blip").grow==2,"no public.grow: the token's")
		assert(Guests.look({},snap(),"blip").grow==nil,"neither: today's size")
		local r=rig({count=3,mineOn=true,state=state,withMe={"pip"}})
		r.tokenGrow=1
		r.run(6)
		local entry=r.g.entries[r.g.pinned]
		assert(entry and entry.pet.id=="blip"and entry.visual.appearance.grow==4,"built at stage 4")
		-- a new stage is a new look: fade and rebuild at the new size
		r.state=snap({revision=2,grow={pets={pip={day=9,stage=3},blip={day=30,stage=5}}}})
		r.run(6)
		local after=r.g.entries[r.g.pinned]
		assert(after~=entry and after.visual.appearance.grow==5,"rebuilt at stage 5")
		-- an unrelated save change (same look) never rebuilds it
		r.state=snap({revision=3,grow={pets={pip={day=9,stage=3},blip={day=30,stage=5}}}})
		r.run(3)
		assert(r.g.entries[r.g.pinned]==after,"kept")
	end)
	test("13a card: \"Your {pet}\", one line naming the pal with me, Switch pal; inside Fable's caps",function()
		local c=Guests.card({mine={petId="blip"}},"pip")
		assert(c.title=="Your Bunny"and c.line=="Playing in the garden while Bear is with you."and c.button=="Switch pal")
		assert(#c.title<=24 and #c.line<=56 and #c.button<=12)
		assert(Guests.card({row={}},"pip")==nil,"a cast guest has no such card")
		assert(Guests.card({mine={petId="blip"}},nil).line==nil,"no pal with me: no line")
		assert(not string.find(string.lower(c.title..c.line),"guest"),"no guest tag")
	end)
	test("13a other viewers: the same slot, the same walk, their own cast look",function()
		local mine=rig({count=4,mineOn=true,state=snap(),withMe={"pip"}})
		local theirs=rig({count=4,mineOn=true,state=snap({mask=Eggs.bit("pip")}),withMe={"pip"}})
		theirs.attrs.Guests=mine.attrs.Guests
		mine.run(6);theirs.run(6)
		local id=mine.g.pinned
		assert(id and mine.g.entries[id].mine and mine.g.entries[id].pet.id=="blip")
		local other=theirs.g.entries[id]
		assert(other and other.mine==nil and other.pet.id==Cast.species(Cast.ById[id],true),"they see the regular guest")
		local a,b=mine.g:actor(id,mine.now),theirs.g:actor(id,theirs.now)
		assert(a and b and a.actionId==b.actionId and a.startTime==b.startTime,"the same walk")
		assert((mine.g.entries[id].visual.origin-other.visual.origin).Magnitude<1e-3,"the same place")
	end)
	test("13a review 1: I follow the pal the guest wears: that guest goes at once (no fade), then the slot is rebuilt",function()
		local r=rig({count=4,mineOn=true,state=snap(),withMe={"pip"},reduced=false})
		r.run(8)
		local id=r.g.pinned
		local was=r.g.entries[id]
		assert(was and was.mine and was.mine.petId=="blip"and was.fade==1)
		r.withMe={"blip"}
		r.g:step(.01,r.now+.01,true)
		assert(r.g.entries[id]~=was and was.visual.destroyed,"gone the same frame, never two Bunnies")
		r.run(8)
		local now=r.g.entries[r.g.pinned]
		assert(now and now.mine and now.mine.petId=="pip","the Bear takes the slot")
	end)
	test("13a review 2: switching between two pals that are not the guest never rebuilds it",function()
		local r=rig({count=4,mineOn=true,state=snap(),withMe={"pip"}})
		r.run(6)
		local was=r.g.entries[r.g.pinned]
		assert(was and was.mine.petId=="blip")
		r.withMe={"puddle"} -- another pal with me (not drawable as a guest here): the Bunny stays the pick
		r.run(4)
		assert(r.g.entries[r.g.pinned]==was and was.fadeTo==1,"kept")
		assert(r.g:mine().key==was.look and not string.find(was.look,"puddle"),"the key names the pal and its look only")
	end)
	test("13a switch: `guestmine` is off on live with no key, on in the beta place and Studio; a key or override decides",function()
		local Alive=require(Shared.Alive)
		assert(table.find(Alive.Features,"guestmine")and require(Shared.FeatureFlags).AliveGuestMine==true)
		assert(Alive.Defaults.guestmine==false and Alive.BetaDefaults.guestmine==true,"an explicit false default")
		assert(Alive.resolve("guestmine",nil,nil,true,false)==false and Alive.resolve("guestmine",nil,nil,true,true)==true)
		assert(Alive.resolve("guestmine",true,nil,true,false)==true and Alive.resolve("guestmine",false,nil,true,true)==false)
		assert(Alive.resolve("guestmine",nil,true,true,false)==true and Alive.resolve("guestmine",nil,nil,false,true)==false)
	end)
	Follow.activity=savedActivity
	Players.LocalPlayer=savedLocal
	return{passed=#cases,cases=cases}
end
