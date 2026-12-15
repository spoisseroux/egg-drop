-- Slice V1, garden guests (artifacts/qa-2026-12-15-beta89/SLICE-V1-PLAN.md rows 4-9), the client parts, fake deps only:
--   GuestClient    nothing drawn while off; at most 2 builds a second, nearest first, up to the budget (11 / 6 / 3); over
--                  budget the extras fade out and go; the deck clears at once; a holding guest leans from a player's pet
--                  only within its spot's clear radius; its entries carry no board (RoomView's merged visitor list)
--   PetIdleBeats   per-visual weights (a guest's habit); none = the shared tables, unchanged
--   PetWalkBeats   a guest's string id names its pause beat; a server number id is read as before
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
		if sample then v.origin=sample.position;v.gardenAction=actor.action;v.gardenActionAge=now-actor.startTime end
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
		local r={on=true,level=0,attrs={},companions={active={}},hour={on=false,offset=0}}
		r.folder={GetAttribute=function(_,name)return r.attrs[name]end}
		local slots={}
		for i=1,o.count or 11 do table.insert(slots,{id=Cast.Rows[i].id,at=0,lane=i-1,n=i})end
		r.attrs.Guests=Http:JSONEncode({v=1,seed=7,slots=slots,off={},cut={}})
		r.g=require(client.GuestClient).new({createPet=createPet,reduce=function()return true end,companions=r.companions,
			ownPet=function()return nil end,folder=r.folder,level=function()return r.level end,on=function()return r.on end,
			bunnyOn=function()return true end,hour=function()return r.hour end,measured=function()return true end,bake=fakeBake()})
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
					assert(entry.offset.Magnitude<=spot[5]+1e-6,"clear radius")
					if entry.offset.Magnitude>.5 then moved=true end
				end
			end
			if moved then break end
		end
		assert(moved,"it leans")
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
	Follow.activity=savedActivity
	Players.LocalPlayer=savedLocal
	return{passed=#cases,cases=cases}
end
