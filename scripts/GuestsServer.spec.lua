-- Slice V1, garden guests (artifacts/qa-2026-12-15-beta89/SLICE-V1-PLAN.md, "Revised" rows win; FABLE-CALLS.md Job 2):
--   GuestCast      the 24 regulars: every id in WearableCatalog, ColourCatalog (the PaintRack worn row) and NameCatalog;
--                  nothing rare, gated, weekly, legendary, held or earned; Fable's counts, pairs and mains
--   GuestSchedule  determinism (same seed and time, same actor), legs only over baked edges, at most 4 walking, never a
--                  lead* action, `previous` on every actor, string ids, the night split
--   GuestDirector  the stage (12 minus players), rotation timing (240 s, 480 at night), never the last three out, join and
--                  leave, at / leave stamped ahead, the disabled-spot mask, quiet, the switch, the empty and stale bake
--   Alive          `guests` missing resolves on in the beta place and Studio, off on live; a key or override still decides
--   GuestBake      the shipped bake's world hash is current (skipped while the bake is empty), routes, keep-outs
-- Offline: DASH_SPECS="GuestsServer" python scripts/run_dash_server_specs.py
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Cast=require(Shared.GuestCast)
	local Schedule=require(Shared.GuestSchedule)
	local Bake=require(Shared.GuestBake)
	local Spots=require(Shared.GuestSpots)
	local Alive=require(Shared.Alive)
	local Places=require(Shared.Places)
	local Director=require(server.GuestDirector)
	local Activity=require(Shared.GardenActivity)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	-- A small synthetic bake: an arrival spot and a ring of every kind, a chord or two, routes from Bake.routes.
	local function fakeBake()
		local spots={
			{60,4,40,"arrival",2},{40,4,30,"path",2},{20,4,20,"lawn",3},{0,4,30,"rest",2},{-20,4,20,"lawn",3},
			{-30,4,0,"ball",2},{-20,4,-20,"park",3},{0,4,-30,"park",3},{20,4,-20,"lawn",3},{30,4,0,"rest",2},
			{10,4,0,"lawn",4},{-10,4,0,"ball",2},
		}
		local edges={{1,2},{2,3},{3,4},{4,5},{5,6},{6,7},{7,8},{8,9},{9,10},{10,3},{3,11},{11,12},{12,6},{11,9}}
		local next,_,longest=Bake.routes(spots,edges)
		local rows={}
		for a=1,#spots do rows[a]=next[a]end
		return {Version=1,WorldHash="test",Longest=longest,Spots=spots,Edges=edges,Next=rows}
	end
	local edgeSet={}
	for _,e in ipairs(fakeBake().Edges)do edgeSet[e[1]..":"..e[2]]=true;edgeSet[e[2]..":"..e[1]]=true end

	-- ── GuestCast ───────────────────────────────────────────────────────────────────────────────────────────────────
	test("cast: Fable's 24 (13 Bears, 11 Bunnies; 4 rest, 2 ball, 6 park, 4 social, 8 wander), pairs both ways, unique mains",function()
		assert(#Cast.Rows==24,#Cast.Rows)
		local species,roles,mains={},{},{}
		for _,r in ipairs(Cast.Rows)do
			species[r.species]=(species[r.species]or 0)+1;roles[r.role]=(roles[r.role]or 0)+1
			if r.main~="original"then assert(not mains[r.main],"main twice: "..r.main);mains[r.main]=true end
			if r.pair then assert(Cast.ById[r.pair]and Cast.ById[r.pair].pair==r.id,"pair "..r.id)end
			if r.follows then assert(Cast.ById[r.follows],"follows "..r.id)end
			assert(Bake.Kinds[r.home]and r.home~="arrival","home "..r.id)
			assert(r.pose=="nap"or r.pose=="sit"or r.pose=="stand","pose "..r.id)
			assert(type(r.stay)=="number"and r.stay>=0 and r.stay<1,"stay "..r.id)
		end
		assert(species.pip==13 and species.blip==11)
		assert(roles.rest==4 and roles.ball==2 and roles.park==6 and roles.social==4 and roles.wander==8)
		assert(Cast.ById.lantern.night=="awake")
	end)
	test("cast: every outfit id is a Bear wearable; no gated, weekly, legendary, Angel Wings or retired item",function()
		local Wear=require(Shared.WearableCatalog)
		local byId=Wear.forPet("pip",math.huge).byId
		for _,r in ipairs(Cast.Rows)do
			local slots={}
			for _,id in ipairs(r.outfit)do
				local item=byId[id]
				assert(item,"no wearable "..id.." ("..r.id..")")
				assert(item.gate==nil,"gated "..id);assert(item.weekly~=true,"weekly "..id);assert(item.finish==nil,"legendary "..id)
				assert(id~=Wear.WingsId and not Wear.Retired[id]and not Wear.Retired[item.base or ""],"not used "..id)
				for _,key in ipairs(item.keys or {})do assert(not slots[key],r.id.." wears two in "..key);slots[key]=true end
			end
			local a=Cast.appearance(r,"pip",byId)
			for _,id in ipairs(r.outfit)do
				local found=false
				for _,v in pairs(a.wearables)do if v==id then found=true end end
				assert(found,"appearance misses "..id)
			end
			assert(a.mainColour==r.main and a.secondaryColour==r.secondary)
			assert((r.finish=="standard")==(a.paintMat==nil))
		end
	end)
	test("cast: colours and finishes are ColourCatalog rows; no sparkle, held, pearl, glassy, glitter or frosted",function()
		local Colours=require(Shared.ColourCatalog)
		local banned={pearl=true,glassy=true,glitter=true,frosted=true}
		for _,r in ipairs(Cast.Rows)do
			for _,id in ipairs({r.main,r.secondary})do
				if id~="original"then
					local row=Colours.colour(id)
					assert(row,"no colour "..id.." ("..r.id..")")
					assert(row.tier~="sparkle"and not Colours.Hold[id]and row.retired~=true,"not used: "..id)
				end
			end
			if r.finish~="standard"then
				local mat=Colours.mat(r.finish)
				assert(mat,"no finish "..r.finish)
				assert(mat.tier~="sparkle"and not Colours.Hold[r.finish]and not banned[r.finish],"not used: "..r.finish)
			end
		end
	end)
	test("cast: names are starter or Names Egg pieces, never epic, stat, keeper or book",function()
		local Names=require(Shared.NameCatalog)
		for _,r in ipairs(Cast.Rows)do
			assert(#r.name>=1 and #r.name<=Names.MaxPieces,r.id)
			for _,id in ipairs(r.name)do
				local piece=Names.piece(id)
				assert(piece,"no name piece "..id)
				assert(piece.lane=="starter"or piece.lane=="egg","earned piece "..id)
				assert(piece.rarity~="epic","epic piece "..id)
			end
		end
	end)

	test("cast: the tap card's look rows, \"{item} · {egg}\", none for an undyed channel, standard finish or starter piece",function()
		local Copy=require(Shared.UICopy)
		local Names=require(Shared.NameCatalog)
		local eggs={Copy.get("hatch.egg.outfit.name"),Copy.get("hatch.egg.paint.name"),Copy.get("hatch.egg.name.name")}
		for _,r in ipairs(Cast.Rows)do
			local rows=Cast.lookRows(r)
			local want=#r.outfit+(if r.main~="original"then 1 else 0)+(if r.secondary~="original"and r.secondary~=r.main then 1 else 0)
				+(if r.finish~="standard"then 1 else 0)
			for _,id in ipairs(r.name)do if Names.piece(id).lane~="starter"then want+=1 end end
			assert(#rows==want,r.id.." rows "..#rows.." want "..want)
			for _,text in ipairs(rows)do
				local egg=false
				for _,e in ipairs(eggs)do if string.find(text," · "..e,1,true)then egg=true end end
				assert(egg,"row names its egg: "..text)
				assert(not string.find(string.lower(text),"guest",1,true),"never the word guest")
			end
		end
		local marsh=Cast.lookRows(Cast.ById.marshmallow)
		assert(#marsh==3,"Marshmallow: two outfit rows and its name, no paint rows")
	end)

	-- ── GuestSchedule ───────────────────────────────────────────────────────────────────────────────────────────────
	local bake=fakeBake()
	local W=Schedule.world(bake)
	assert(W.usable and W.arrival==1)
	local function lineup(count,at)
		local slots={}
		for i=1,count do table.insert(slots,{id=Cast.Rows[i].id,at=at or 0,lane=i-1,n=i})end
		return slots
	end
	test("schedule: the grid (three windows a cycle, 12 lanes) and the same actor for the same seed, slot and time",function()
		assert(math.abs(W.cycle-3*W.window)<1e-9 and W.window>=Schedule.MinWindow and W.window<=Schedule.MaxWindow)
		local slots=lineup(11,0);local stage=Schedule.stage(slots)
		for _,t in ipairs({5,61.3,400,1234.5,8000})do
			for i,slot in ipairs(slots)do
				local g=Cast.ById[slot.id]
				local a=Schedule.actor(W,g,slot,77,t,nil,stage)
				local b=Schedule.actor(Schedule.world(bake),g,slot,77,t,nil,Schedule.stage(lineup(11,0)))
				if a then
					assert(b and a.action==b.action and a.actionId==b.actionId and a.startTime==b.startTime and a.endTime==b.endTime,"same "..i)
					assert(a.from[1]==b.from[1]and a.to[3]==b.to[3])
				else assert(b==nil)end
			end
		end
		-- a different seed moves somebody
		local moved=false
		for t=300,3000,97 do
			for _,slot in ipairs(slots)do
				local a=Schedule.actor(W,Cast.ById[slot.id],slot,77,t,nil,stage)
				local b=Schedule.actor(W,Cast.ById[slot.id],slot,78,t,nil,stage)
				if a and b and(a.to[1]~=b.to[1]or a.to[3]~=b.to[3])then moved=true end
			end
		end
		assert(moved,"the seed decides")
	end)
	test("schedule: walks follow baked edges; at most 4 walk at once; never a lead* action; previous always; string ids",function()
		local slots=lineup(11,0);local stage=Schedule.stage(slots)
		local walks,maxWalking=0,0
		for t=0,3*3600,1.5 do
			local walking=0
			for _,slot in ipairs(slots)do
				local a=Schedule.actor(W,Cast.ById[slot.id],slot,5,t,{on=true,offset=0},stage)
				if a then
					assert(string.sub(a.action,1,4)~="lead","lead action")
					assert(a.previous~=nil,"previous at "..t.." "..a.action)
					assert(type(a.actionId)=="string"and type(a.generation)=="string")
					assert(t>=a.startTime-1e-6 and t<=a.endTime+1e-6,"actor covers now")
					if Schedule.walking(a,t)then
						walking+=1
						if a.route then
							walks+=1
							for i=1,#a.route-1 do assert(edgeSet[a.route[i]..":"..a.route[i+1]],"off-edge hop")end
							assert(a.endTime-a.startTime<=W.window+1e-6,"walk fits the window")
						end
					end
				end
			end
			maxWalking=math.max(maxWalking,walking)
		end
		assert(walks>100,"walks "..walks)
		assert(maxWalking<=Schedule.MaxWalking and maxWalking>=2,"walking "..maxWalking)
	end)
	test("schedule: arrives from the arrival spot after `at`, leaves to it after `leave`, then gone",function()
		local slot={id="teacup",at=100,lane=3,n=1};local stage=Schedule.stage({slot})
		local g=Cast.ById.teacup
		assert(Schedule.actor(W,g,slot,1,99,nil,stage)==nil,"not before")
		local ka=Schedule.cycles(W,slot)
		local start=Schedule.walkStart(W,3,ka)
		assert(start>=100 and start<100+W.cycle)
		local a=Schedule.actor(W,g,slot,1,start+.5,nil,stage)
		assert(a and a.arriving and a.route[1]==W.arrival)
		slot.leave=start+3*W.cycle+5
		local _,kd=Schedule.cycles(W,slot)
		local out=Schedule.walkStart(W,3,kd)
		assert(out>=slot.leave)
		local b=Schedule.actor(W,g,slot,1,out+.5,nil,stage)
		assert(b and b.leaving and b.route[#b.route]==W.arrival)
		assert(Schedule.actor(W,g,slot,1,Schedule.goneAt(W,slot),nil,stage)==nil,"gone")
	end)
	test("schedule: night (the garden hour) sleeps most at rest spots; Lantern stays up; no park or ball at night",function()
		local slots=lineup(11,0)
		slots[9]={id="lantern",at=0,lane=8,n=9}
		local stage=Schedule.stage(slots)
		local hour={on=true,offset=0}
		local t=3000+3*W.cycle -- inside the night (2880-3600 of the hour), past the first walks
		local sleeping,awake=0,0
		for _,slot in ipairs(slots)do
			local g=Cast.ById[slot.id]
			local role=Schedule.roleAt(W,g,stage,t,hour)
			local a=Schedule.actor(W,g,slot,9,t,hour,stage)
			assert(a)
			local kind=W.spots[Schedule.destination(W,g,slot,9,math.floor((t-slot.lane*W.spacing)/W.cycle),hour,stage)][4]
			if role=="sleep"then sleeping+=1;assert(kind=="rest","a sleeper sleeps at a rest spot")
			elseif role=="awake"then awake+=1;assert(kind=="lawn"or kind=="path","awake: lawn or path, got "..kind)end
		end
		assert(sleeping==7 and awake==2,sleeping.." "..awake)
		assert(Schedule.nightRole(Cast.ById.lantern,4,false)=="awake")
		assert(Schedule.nightRole(Cast.ById.teacup,9,true)=="sleep"and Schedule.nightRole(Cast.ById.teacup,9,false)=="awake")
		assert(not Schedule.isNight(100,hour)and Schedule.isNight(3000,hour)and not Schedule.isNight(3000,nil))
	end)
	test("schedule (review 1): a guest faces one way at each spot, from (guest, spot) alone; every walk starts and ends on it",function()
		local slots=lineup(11,0);local stage=Schedule.stage(slots)
		local hour={on=true,offset=0}
		local walksChecked=0
		for t=0,2*3600,2.5 do
			for _,slot in ipairs(slots)do
				local g=Cast.ById[slot.id];local index=Cast.Index[g.id]
				local a=Schedule.actor(W,g,slot,5,t,hour,stage)
				if a and a.spot and a.spot~=W.arrival then
					assert(math.abs(a.yaw-Schedule.facing(5,index,a.spot))<1e-9,"hold yaw from the spot")
				elseif a and a.route and not a.leaving then
					local y0=Activity.sample(a,a.startTime).yaw
					local y1=Activity.sample(a,a.endTime).yaw
					local f0,f1=Schedule.facing(5,index,a.route[1]),Schedule.facing(5,index,a.route[#a.route])
					local function same(x,y)return math.abs(math.atan2(math.sin(x-y),math.cos(x-y)))<2e-3 end
					if not a.arriving then assert(same(y0,f0),"walk starts at the old facing")end
					assert(same(y1,f1),"walk ends turned to the new facing");walksChecked+=1
				end
			end
		end
		assert(walksChecked>50,walksChecked)
	end)
	test("schedule (review 6): a hold's start never moves later, so its age never steps back (sleepers stay asleep)",function()
		local slots=lineup(11,0);local stage=Schedule.stage(slots)
		local hour={on=true,offset=0}
		local last={}
		for t=0,3*3600,1 do
			for _,slot in ipairs(slots)do
				local a=Schedule.actor(W,Cast.ById[slot.id],slot,5,t,hour,stage)
				local prev=last[slot.id]
				if a and a.spot and a.action~="wanderPause"then
					if prev and prev.spot==a.spot and prev.action==a.action and a.action~="none"and not prev.dozy then
						assert(a.startTime<=prev.startTime+1e-6,slot.id.." age stepped back at "..t)
						assert(a.actionId==prev.actionId or a.startTime<prev.startTime,"one hold, one id")
					end
					last[slot.id]={spot=a.spot,action=a.action,startTime=a.startTime,actionId=a.actionId,
						dozy=Schedule.roleAt(W,Cast.ById[slot.id],stage,t,hour)=="dozy"}
				else last[slot.id]=nil end
			end
		end
	end)
	test("schedule (review 3): the follow holds at any depth (Dumpling's past cycles read the same as when drawn)",function()
		local slots={{id="apricot",at=0,lane=0,n=1},{id="dumpling",at=0,lane=4,n=2}}
		local stage=Schedule.stage(slots)
		local d=Cast.ById.dumpling
		local followed=0
		for k=0,400 do
			local a=Schedule.destination(W,d,slots[2],11,k,nil,stage)
			for depth=1,4 do assert(Schedule.destination(W,d,slots[2],11,k,nil,stage,depth)==a,"depth "..depth.." at "..k)end
			local t=Schedule.walkStart(W,4,k)
			local kl=math.floor(t/W.cycle)
			local lead=Schedule.destination(W,Cast.ById.apricot,slots[1],11,kl,nil,stage,0,true)
			if Schedule.present(W,slots[1],t)and table.find(W.neighbours[lead]or {},a)then followed+=1 end
		end
		assert(followed>300,"follows "..followed)
	end)
	test("schedule (review 8): dropping a departed Lantern's record changes nobody's night role",function()
		local slots=lineup(11,0)
		slots[2]={id="lantern",at=0,lane=1,n=2,leave=2000}
		local with=Schedule.stage(slots)
		local without=Schedule.stage({table.unpack(slots,3)})
		local hour={on=true,offset=0}
		for t=6000,6000+3600*3,60 do
			if Schedule.isNight(t,hour)then
				for i=3,#slots do
					local g=Cast.ById[slots[i].id]
					assert(Schedule.roleAt(W,g,with,t,hour)==Schedule.roleAt(W,g,without,t,hour),g.id)
				end
			end
		end
	end)
	test("schedule: a disabled spot or edge is never walked (the server's mask)",function()
		local off,cut={[11]=true},{[1]=false}
		local M=Schedule.world(bake,off,cut)
		assert(M.usable)
		local slots=lineup(8,0);local stage=Schedule.stage(slots)
		for t=0,1800,2 do
			for _,slot in ipairs(slots)do
				local a=Schedule.actor(M,Cast.ById[slot.id],slot,3,t,nil,stage)
				if a and a.route then for _,i in ipairs(a.route)do assert(i~=11,"masked spot walked")end end
				if a then assert(not(a.to[1]==10 and a.to[3]==0),"masked spot held")end
			end
		end
		local dead=Schedule.world(bake,{[1]=true})
		assert(not dead.usable,"no arrival, no guests")
	end)
	test("schedule: decode reads the director's text and drops unknown ids",function()
		local text=game:GetService("HttpService"):JSONEncode({v=1,seed=4,slots={{id="teacup",at=1,lane=2,n=1},{id="nobody",at=1,lane=3}},off={3},cut={}})
		local d=Schedule.decode(text)
		assert(d and d.seed==4 and #d.slots==1 and d.slots[1].id=="teacup"and d.off[3])
		assert(Schedule.decode("")==nil and Schedule.decode("nope")==nil)
	end)

	-- ── GuestDirector ───────────────────────────────────────────────────────────────────────────────────────────────
	local function rig(options)
		options=options or {}
		local r={now=1000,players=1,on=true,quiet=false,ready=true,scene={},hour={on=false,offset=0},logs={},texts={}}
		r.deps={now=function()return r.now end,players=function()return r.players end,on=function()return r.on end,
			quiet=function()return r.quiet end,hour=function()return r.hour end,ready=function()return r.ready end,
			valid=options.valid or function()return true end,scene=function()return r.scene end,
			publish=function(text)table.insert(r.texts,text)end,log=function(text)table.insert(r.logs,text)end,
			seed=options.seed or 42,bake=options.bake or fakeBake(),hash=function()return options.hash or "test"end}
		r.d=Director.new(r.deps)
		function r.run(seconds,step)
			for _=1,math.floor(seconds/(step or 1))do r.now+=(step or 1);r.d:step(r.now)end
		end
		function r.here()return Director.active(r.d)end
		function r.last()return Schedule.decode(r.texts[#r.texts])end
		return r
	end
	test("director: the stage is 12 minus the players (at most 11), filled one arrival a step, stamped 2 s ahead",function()
		local r=rig()
		r.d:step(r.now)
		assert(#r.here()==1 and r.here()[1].at==r.now+Director.Ahead,"one a step, ahead")
		r.run(15)
		assert(#r.here()==11,#r.here())
		local lanes,places={},{}
		for _,slot in ipairs(r.d.slots)do
			assert(not lanes[slot.lane],"lane twice");lanes[slot.lane]=true
			assert(not places[slot.n],"night place twice");places[slot.n]=true
		end
		-- the first three: one rest, one ball, one social (FABLE-CALLS "Rotation")
		local first={}
		for i=1,3 do first[Cast.ById[r.d.slots[i].id].role]=true end
		assert(first.rest and first.ball and first.social)
		r.players=5;r.d:step(r.now+1)
		assert(#r.here()==7,"joins: the oldest leave")
		local leaving=0
		for _,slot in ipairs(r.d.slots)do if slot.leave then leaving+=1;assert(slot.leave==r.now+1+Director.Ahead)end end
		assert(leaving==4)
		r.players=12;r.run(2);assert(#r.here()==0)
		r.players=3;r.run(30);assert(#r.here()>=1,"a free lane: a newcomer at once")
		r.run(200);assert(#r.here()==9,"leaves: newcomers as the lanes free")
		local d=r.last();assert(d and #d.slots>=9)
	end)
	test("director: a rotation every 240 s (480 at night), the same role in, never one of the last three out",function()
		local r=rig()
		r.run(15)
		assert(#r.here()==11)
		local before={}
		for _,slot in ipairs(r.here())do before[slot.id]=true end
		r.run(Director.Rotation-20)
		local same=0;for _,slot in ipairs(r.here())do if before[slot.id]then same+=1 end end
		assert(same==11,"no rotation before 240 s")
		r.run(25)
		same=0;for _,slot in ipairs(r.here())do if before[slot.id]then same+=1 end end
		assert(same==10 and #r.here()==11,"one out, one in")
		-- many rotations: the newcomer is never one of the three that left last, and the role mix holds
		for _=1,30 do
			local lastOut=table.clone(r.d.lastOut)
			local ids={};for _,slot in ipairs(r.here())do ids[slot.id]=true end
			r.run(Director.Rotation)
			for _,slot in ipairs(r.here())do
				if not ids[slot.id]then for _,out in ipairs(lastOut)do assert(out~=slot.id,"one of the last three out came back")end end
			end
			local roles={}
			for _,slot in ipairs(r.here())do local role=Cast.ById[slot.id].role;roles[role]=(roles[role]or 0)+1 end
			for role,minimum in pairs(Cast.Minimum)do assert((roles[role]or 0)>=minimum,role)end
		end
		-- the night: 480 s
		r.hour={on=true,offset=0}
		local t0=r.now
		local night=(2880-(t0%3600))%3600
		r.run(night+10)
		local ids={};for _,slot in ipairs(r.here())do ids[slot.id]=true end
		r.run(300)
		local same2=0;for _,slot in ipairs(r.here())do if ids[slot.id]then same2+=1 end end
		assert(same2>=10,"at most one rotation in 300 s of night")
	end)
	test("director: quiet (a first petting pending) holds every arrival, leave and rotation",function()
		local r=rig();r.quiet=true
		r.run(30);assert(#r.d.slots==0 and #r.texts==0,"nothing while quiet")
		r.quiet=false;r.run(15);assert(#r.here()==11)
		r.quiet=true;r.players=6;r.run(300)
		assert(#r.here()==11,"no leave while quiet")
	end)
	test("director: the re-check masks failing spots and edges (published), and runs again on a new wander scene",function()
		local bad={[5]=true}
		local calls=0
		local r=rig({valid=function(a,b)
			calls+=1
			for i in pairs(bad)do
				local s=fakeBake().Spots[i]
				if(a.X==s[1]and a.Z==s[3])or(b.X==s[1]and b.Z==s[3])then return false end
			end
			return true
		end})
		r.run(3)
		local d=r.last()
		assert(d and d.off[5],"spot 5 masked")
		for e,edge in ipairs(fakeBake().Edges)do
			if edge[1]==5 or edge[2]==5 then assert(d.cut[e],"edge "..e.." cut")end
		end
		local first=calls
		r.run(3);assert(calls==first,"no re-check without a new scene")
		bad={};r.scene={};r.run(2)
		assert(calls>first and not next(r.last().off),"a new scene re-checks")
		r.ready=false;r.scene={};local c=calls;r.run(2);assert(calls==c,"no re-check without the garden floor")
	end)
	test("director: never an unvalidated spot (nothing before the first re-check); the switch off clears",function()
		local r=rig();r.ready=false
		r.run(10);assert(#r.d.slots==0 and #r.texts==0)
		r.ready=true;r.run(5);assert(#r.here()>0)
		r.on=false;r.run(1);assert(#r.d.slots==0 and r.texts[#r.texts]=="","off: empty text")
	end)
	test("director: an empty bake logs one line and publishes nothing; a stale world hash refuses the same way",function()
		local empty={Version=1,WorldHash="",Longest=0,Spots={},Edges={},Next={}}
		local r=rig({bake=empty})
		r.run(20)
		assert(#r.logs==1 and string.find(r.logs[1],"no baked spots")and #r.texts==0,#r.logs)
		local s=rig({hash="other"})
		s.run(20)
		assert(#s.logs==1 and string.find(s.logs[1],"stale")and #s.texts==0)
	end)
	test("director (review 5): at and leave are stamped rounded, the values it publishes",function()
		local r=rig();r.now=1000.123456
		r.d:step(r.now)
		local slot=r.d.slots[1]
		assert(slot.at==1002.12,slot.at)
		assert(r.last().slots[1].at==slot.at)
		r.players=12;r.d:step(r.now+.004567)
		assert(slot.leave==Director.stamp(r.now+.004567+Director.Ahead)and slot.leave*100==math.floor(slot.leave*100+.5))
	end)
	test("director: publishes only on change",function()
		local r=rig()
		r.run(15);local n=#r.texts
		r.run(30);assert(#r.texts==n,"steady: no publish")
	end)

	-- ── Alive: the default ──────────────────────────────────────────────────────────────────────────────────────────
	test("alive: guests missing is on in the beta place and Studio, off on live; config and override still decide",function()
		local flags={AliveGuests=true}
		local function at(place,studio,config,override)
			return Alive.resolve("guests",config,override,Alive.ceiling("guests",flags,place,studio),Alive.beta(place,studio))
		end
		assert(at(Places.Beta,false)==true,"beta")
		assert(at(Places.Live,true)==true and at(0,true)==true,"Studio")
		assert(at(Places.Live,false)==false,"live")
		assert(at(1,false)==false,"another place: the ceiling")
		assert(at(Places.Live,false,true)==true and at(Places.Beta,false,false)==false,"the key")
		assert(at(Places.Live,false,nil,true)==true and at(Places.Beta,false,true,false)==false,"the override")
		assert(table.find(Alive.Features,"guests")and require(Shared.FeatureFlags).AliveGuests==true)
		assert(Alive.resolve("guests",nil,nil,false,true)==false,"no ceiling, no guests")
		-- every other feature's missing value is unchanged by the beta argument (slice G2: `grow` and `moments` share
		-- the pattern, pinned in GrowServer.spec)
		for _,f in ipairs(Alive.Features)do
			if Alive.BetaDefaults[f]==nil then assert(Alive.resolve(f,nil,nil,true,true)==Alive.resolve(f,nil,nil,true,false),f)end
		end
	end)

	-- ── GuestBake ───────────────────────────────────────────────────────────────────────────────────────────────────
	test("bake: the shipped GuestSpots is well formed and its world hash is current (skipped while empty)",function()
		assert(Bake.problem(Spots)==nil,Bake.problem(Spots))
		local hash=Bake.worldHash()
		assert(type(hash)=="string"and #hash==8 and hash==Bake.worldHash(),"the hash is stable")
		if #Spots.Spots>0 then
			assert(Spots.WorldHash==hash,"GuestSpots is stale: the world data moved since the bake (re-run scripts/BakeGuestSpots.server.lua)")
			local W2=Schedule.world(Spots)
			assert(W2.usable,"the bake reaches no spot from the arrival spot")
			for i,s in ipairs(Spots.Spots)do assert(Bake.excluded(s[1],s[3])==nil or s[4]=="arrival","spot "..i.." in a keep-out")end
		end
	end)
	test("bake: routes and paths; keep-outs (plaza, course); the module text",function()
		local b=fakeBake()
		local path=Bake.path(b.Next,1,7)
		assert(path and path[1]==1 and path[#path]==7)
		for i=1,#path-1 do assert(edgeSet[path[i]..":"..path[i+1]])end
		local next2=Bake.routes(b.Spots,b.Edges,{[11]=true})
		local p2=Bake.path(next2,3,12)
		assert(p2,"around the masked spot");for _,i in ipairs(p2)do assert(i~=11)end
		local hub=require(Shared.HollowWorldLayout).Hub
		assert(Bake.excluded(hub.X,hub.Z)=="plaza")
		local text=Bake.source(b)
		assert(string.find(text,"WorldHash=\"test\"",1,true)and string.find(text,"\"arrival\"",1,true))
		assert(Bake.problem(b)==nil)
		local broken=table.clone(b);broken.Spots={{0,0,0,"lawn",1}};broken.Next={{1}};broken.Edges={}
		assert(Bake.problem(broken)=="arrivals 0")
	end)
	return{passed=#cases,cases=cases}
end
