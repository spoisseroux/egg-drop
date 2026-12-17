-- Retention slice 10 across versions (SLICE7-PLAN 10.1, the architect table 10.7, house rules): the live build (v1211,
-- ed2c349d) loads a save this build wrote with invite.paid / eggs / got / gotDay (a credited invitee who also claimed a
-- friend's egg) and rack.last.src = "friend" (a Friend Egg pulled): Ready; it saves over it and keeps `invite` and the
-- rack's last pull exactly; it refuses a `bank = "friend"` pull as InvalidRack with nothing charged; this build loads it
-- back and spends the banked egg. Offline only (scripts/run_dash_server_specs.py).
return function(_,offline)
	local new,live=offline.new,offline.live
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function copy(v)if type(v)~="table"then return v end;local r={};for k,x in pairs(v)do r[k]=copy(x)end;return r end
	local function same(a,b)
		if type(a)~=type(b)then return false end
		if type(a)~="table"then return a==b end
		for k,v in pairs(a)do if not same(v,b[k])then return false end end
		for k in pairs(b)do if a[k]==nil then return false end end
		return true
	end
	local function open(tree,db,c)
		local H=tree.require(tree.server.HatchProgress)
		local adapter={now=function()return c.now end,guid=function()c.serial+=1;return "i10x"..c.serial end,random=function()return .37 end,wait=function()end,
			update=function(key,transform)local value=transform(copy(db[key]));if value then db[key]=copy(value)end;return copy(value)end}
		local h=H.load(1,{},adapter);h.restricted=false
		return h,H
	end
	local function later(db,c,seconds)c.now+=seconds or 200;db.player_1.hatching.lease.expiresAt=0 end
	local Onboard=new.require(new.shared.Onboard)
	local Rack=new.require(new.shared.DailyRack)
	local Teach=new.require(new.shared.TeachMarks)
	local LiveRack=live.require(live.shared.DailyRack)
	local function pull(H,h,id,bank)
		local rack=H.public(h).rack
		local view=rack.pets.pip
		return H.rackEgg(h,"outfit",{requestId=id,petId="pip",day=rack.day,price=0,mode=view.mode or rack.mode,poolKey=view.poolKey,free=true,bank=bank})
	end
	-- A save written by this build: recorded (friends at the join), graduated, credited (an egg), a friend's egg claimed
	-- (a second), one pulled from the friend bank (rack.last.src = "friend").
	local function slice10Save()
		local db,c={},{now=1795410000+3600,serial=0}
		local h,H=open(new,db,c)
		assert(h.status=="Ready")
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		assert(H.inviteRecord(h,77,1))
		H.release(h);later(db,c)
		db.player_1.hatching.teachMask=Teach.with(db.player_1.hatching.teachMask,"done")
		db.player_1.hatching.nectar=5000
		h,H=open(new,db,c)
		assert(h.status=="Ready","this build loads its own save: "..tostring(h.status))
		local okC,whyC=H.inviteCredit(h,true)
		assert(okC,"credit: "..tostring(whyC))
		local okM,whyM,decisions=H.mailClaim(h,{{op="inv:5",k="inv",from=5,at=c.now}},{["5"]=true})
		assert(okM and whyM=="Saved"and decisions[1].outcome=="claimed","claim: "..tostring(whyM))
		local okP,whyP,record=pull(H,h,"i10x-pull","friend")
		assert(okP and whyP=="Saved"and record.src=="friend","pull: "..tostring(whyP))
		H.release(h);later(db,c)
		return db,c
	end

	local ok,problem=pcall(function()
		Onboard.inject({flags={OnboardingV3=true},studio=true,invitereward=true})
		Rack.inject({flags={DailyRack=true},studio=true,toydaily=true})
		pcall(LiveRack.inject,{flags={DailyRack=true},studio=true,toydaily=true})
		test("the live build loads a slice 10 save (Ready), saves over it and keeps invite and rack.last.src exactly",function()
			local db,c=slice10Save()
			local before=copy(db.player_1.hatching)
			assert(before.invite.eggs==1 and before.invite.paid==1 and same(before.invite.got,{5})and type(before.invite.gotDay)=="string")
			assert(before.rack.last.src=="friend")
			assert(before.build>=new.require(new.server.HatchProgress).Build and before.build>live.require(live.server.HatchProgress).Build,"the new stamp")
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live loads it: "..tostring(o.status))
			assert(OH.grantPurchase(o,"fund-live",3,false),"live saves over it")
			local after=db.player_1.hatching
			assert(same(after.invite,before.invite),"live keeps invite")
			assert(same(after.rack.last,before.rack.last),"live keeps rack.last (src friend)")
			-- live refuses the friend bank: InvalidRack, nothing charged, the egg stays banked
			local nectar=after.nectar
			local okL,whyL=pull(OH,o,"i10x-live","friend")
			assert(not okL and whyL=="InvalidRack","live refuses bank friend: "..tostring(whyL))
			assert(db.player_1.hatching.nectar==nectar and db.player_1.hatching.invite.eggs==1)
			OH.release(o);later(db,c)
			local back,BH=open(new,db,c)
			assert(back.status=="Ready","this build loads it back")
			assert(same(back.state.invite,before.invite))
			local okB,whyB,record=pull(BH,back,"i10x-back","friend")
			assert(okB and whyB=="Saved"and record.src=="friend",tostring(whyB))
			assert(db.player_1.hatching.invite.eggs==0 and db.player_1.hatching.nectar==nectar)
			BH.release(back)
		end)
		test("malformed slice 10 fields load Ready on both builds; this build reads them closed and live keeps them",function()
			local db,c=slice10Save()
			local junk={v=1,by=77,at=1,day="1",f=1,paid="x",eggs={},got="x",gotDay={}}
			db.player_1.hatching.invite=junk
			local o,OH=open(live,db,c)
			assert(o.status=="Ready","live: "..tostring(o.status))
			assert(OH.grantPurchase(o,"fund-live-2",3,false))
			assert(same(db.player_1.hatching.invite,junk),"live keeps it")
			OH.release(o);later(db,c)
			local back,BH=open(new,db,c)
			assert(back.status=="Ready","this build: "..tostring(back.status))
			local okB,whyB=pull(BH,back,"i10x-junk","friend")
			assert(not okB and(whyB=="NoFreeEgg"or whyB=="NotReady"),"bad eggs read 0: "..tostring(whyB))
			assert(select(2,BH.inviteCredit(back,true))=="AlreadyPaid","bad paid never pays")
			BH.release(back)
		end)
	end)
	Onboard.inject(nil)
	pcall(Rack.inject,nil)
	pcall(LiveRack.inject,nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
