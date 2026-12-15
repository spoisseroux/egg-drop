-- Retention slice 7 (artifacts/retention-2026-12-03/SLICE7-PLAN.md, Fable's calls and the architect table 7.1-7.7), the
-- server and shared parts:
--   Invite        refOf (none, self, bad, a real id), parseLaunch (whitelist only, junk-safe), launchData, the client
--                 action's whitelist, messageId (nil until Spencer's string id is filled in)
--   InviteState   read is total and fails closed; newSave (new and not a failed load); record once (`by` immutable,
--                 anything stored refuses); clear; the beta command's parse
--   Hatching      inviteRecord (the candidate frozen, AlreadyRecorded inside the write, nothing paid), betaInviteClear
--                 refused on the live place, the invite field outside `valid`, Build bumped
--   TeachMarks    inviteAsked (26) is an after-done latch gated per id on `invite` (eggTime: `gifts` and `corner`, slice N1)
--   Switches      invitedby default on, invite and dailybeat default off, appended last
--   InviteHost    the join read and its retries, `joined` once, the record only on a new save with `invitedby` on, a
--                 self-invite logs and records nothing, the one-shot landing attributes only with `invite` on, the
--                 client action's caps; with `invite` off and `invitedby` off nothing at all happens but the log
--   DeckEvents    a Daily started with the Beat line shown is DeckRoundStart field 3 "beat"
-- Offline: DASH_SPECS="Invite7Server" python scripts/run_dash_server_specs.py
return function(server)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Onboard=require(Shared.Onboard)
	local Invite=require(Shared.Invite)
	local Teach=require(Shared.TeachMarks)
	local Places=require(Shared.Places)
	local H=require(server.HatchProgress)
	local State=require(server.InviteState)
	local Host=require(server.InviteHost)
	local Events=require(server.DeckEvents)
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
	local ON={flags={OnboardingV3=true},studio=true}
	local function env(extra)local e=copy(ON);for k,v in pairs(extra or {})do e[k]=v end;return e end
	local START=1795410000+3600
	local fixtures=0
	local function adapterFor(db,c)
		return {now=function()return c.now end,guid=function()c.serial+=1;return c.prefix..c.serial end,
			random=function()return .5 end,wait=function()end,
			update=function(key,transform)
				if c.down then error("down")end
				c.writes+=1
				local value=transform(copy(db[key]))
				if value then db[key]=copy(value)end
				return copy(value)
			end}
	end
	local function fresh()
		fixtures+=1
		local db,c={},{now=START,serial=0,writes=0,prefix="i7_"..fixtures.."_"}
		local h=H.load(1,{},adapterFor(db,c));assert(h.status=="Ready","fixture "..tostring(h.status))
		assert(H.grantStarter(h,false,false))
		assert(H.command(h,"ack",h.state.lastHatch.id,h.state.revision))
		H.release(h);c.now+=200
		db.player_1.hatching.lease.expiresAt=0
		h=H.load(1,{},adapterFor(db,c));assert(h.status=="Ready");h.restricted=false
		return h,db,c
	end

	local ok,problem=pcall(function()
		-- ── Invite: pure ──────────────────────────────────────────────────────────────────────────────────────────────
		test("refOf: none (missing, 0, no table), self, bad (strings, negatives, fractions, NaN, huge), a real id",function()
			assert(select(2,Invite.refOf(nil,5))=="none"and select(2,Invite.refOf({},5))=="none"and select(2,Invite.refOf({ReferredByPlayerId=0},5))=="none")
			assert(select(2,Invite.refOf({ReferredByPlayerId=5},5))=="self")
			for _,bad in ipairs({"77",-3,1.5,0/0,2^53,math.huge,true,{}})do
				local id,why=Invite.refOf({ReferredByPlayerId=bad},5)
				assert(id==nil and why=="bad",tostring(bad))
			end
			local id,why=Invite.refOf({ReferredByPlayerId=77},5)
			assert(id==77 and why==nil)
		end)
		test("parseLaunch: our {k=inv, w} only; anything else (junk, a forged id, long, other kinds) is nil",function()
			for _,w in ipairs({"pal","park","menu"})do
				assert(Invite.parseLaunch(Invite.launchData(w))==w,w)
			end
			assert(Invite.launchData("daily")==nil and Invite.launchData(nil)==nil)
			for _,s in ipairs({nil,"","{","null","[]",'{"k":"inv","w":"daily"}','{"k":"x","w":"pal"}','{"w":"pal"}',
				'{"k":"inv","w":7}',string.rep("a",201),123})do
				assert(Invite.parseLaunch(s)==nil,tostring(s))
			end
			assert(not string.find(Invite.launchData("pal"),"%d"),"no user id in the launch data")
		end)
		test("clientEvent: the whitelist (stage, where, n 0..20 whole); the value and fields",function()
			local e=Invite.clientEvent({stage="sent",where="pal",n=3})
			assert(e and e.stage=="sent"and e.where=="pal"and e.n==3)
			assert(Invite.clientEvent({stage="shown",where="menu"}).n==0)
			for _,bad in ipairs({nil,"x",{stage="joined",where="pal"},{stage="recorded",where="pal"},{stage="sent",where="daily"},
				{stage="sent",where="pal",n=21},{stage="sent",where="pal",n=-1},{stage="sent",where="pal",n=1.5},{stage="sent",where="pal",n="2"}})do
				assert(Invite.clientEvent(bad)==nil)
			end
			local v,f=Invite.clientFields({stage="sent",where="park",n=4})
			assert(v==4 and f[1]=="sent"and f[2]=="park")
			v=Invite.clientFields({stage="sent",where="park",n=0})
			assert(v==1,"an empty sent list counts one")
			assert(Invite.clientFields({stage="closed",where="pal",n=9})==1)
		end)
		test("messageId: nil until the Creator Hub string is filled in (one constant per universe)",function()
			assert(Invite.MessageIds.beta==nil and Invite.MessageIds.live==nil)
			assert(Invite.messageId(Places.Beta)==nil and Invite.messageId(Places.Live)==nil and Invite.messageId(1)==nil)
		end)
		test("UICopy: Fable's lines, no reward words, no 'connection'",function()
			local UICopy=require(Shared.UICopy)
			local keys={"invite.pal.title","invite.go","invite.later","invite.park","invite.button","invite.prompt","invite.land.here",
				"invite.land.away","invite.land.joined","invite.find","invite.someone","daily.beat"}
			for _,key in ipairs(keys)do
				local text=UICopy.get(key,{name="Sam",score="1,950"})
				assert(type(text)=="string"and text~=""and text~=key,key)
				local lower=string.lower(text)
				assert(not string.find(lower,"egg")and not string.find(lower,"reward")and not string.find(lower,"connection"),key)
			end
			assert(UICopy.get("invite.land.here",{name="Sam"})=="Sam invited you! They're here in the garden.")
			assert(UICopy.get("daily.beat",{name="Sam",score="1,950"})=="Beat Sam: 1,950")
		end)

		-- ── InviteState: pure ─────────────────────────────────────────────────────────────────────────────────────────
		test("read: absent; a record; fails closed (bad by or at is no inviter, bad f reads 0, bad day nil, junk broken)",function()
			assert(not State.read({}).present and State.read(nil).present==false)
			local v=State.read({invite={v=1,by=77,at=START,day="20780",f=1,later="keep"}})
			assert(v.present and v.by==77 and v.at==START and v.day=="20780"and v.f==1 and not v.broken)
			for _,bad in ipairs({{by="77",at=START},{by=-1,at=START},{by=1.5,at=START},{by=77,at=-1},{by=77,at="x"},{by=77},{at=START}})do
				local r=State.read({invite=bad})
				assert(r.present and r.by==nil and r.broken,"fails closed")
			end
			assert(State.read({invite={by=77,at=START,f=2}}).f==0 and State.read({invite={by=77,at=START,f="1"}}).f==0)
			assert(State.read({invite={by=77,at=START,day={}}}).day==nil)
			assert(State.read({invite="junk"}).broken and State.read({invite=4}).present)
		end)
		test("newSave: a new record and not a failed load (architect 7.4)",function()
			assert(State.newSave({newSave=true}))
			assert(not State.newSave({newSave=true,loadFailed=true}))
			assert(not State.newSave({newSave=false})and not State.newSave({})and not State.newSave(nil))
		end)
		test("record: once; anything stored refuses (by immutable); a bad candidate refuses; clear",function()
			local s={}
			assert(State.record(s,{by=77,at=START,day="20780",f=1}))
			assert(same(s.invite,{v=1,by=77,at=START,day="20780",f=1}))
			local okAgain,why=State.record(s,{by=88,at=START,day="20780",f=0})
			assert(not okAgain and why=="AlreadyRecorded"and s.invite.by==77)
			assert(select(2,State.record({invite="junk"},{by=88,at=START,day="1"}))=="AlreadyRecorded","a malformed field is never overwritten")
			for _,bad in ipairs({{by=0,at=START,day="1"},{by=77,at=-1,day="1"},{by=77,at=START,day=""},{by=77,at=START},nil})do
				assert(select(2,State.record({},bad))=="InvalidInvite")
			end
			assert(({}).invite==nil)
			local t={}
			State.record(t,{by=77,at=START,day="1",f=true})
			assert(t.invite.f==0,"f is 1 or 0")
			assert(State.clear(s)and s.invite==nil and select(2,State.clear(s))=="NoInvite")
		end)
		test("parse: /invite from <id|name> [returning], /invite clear; anything else nil",function()
			local c=State.parse("/invite from 12345")
			assert(c.kind=="from"and c.who==12345 and not c.returning)
			c=State.parse("/Invite From Player2 returning")
			assert(c.kind=="from"and c.who=="Player2"and c.returning)
			assert(State.parse("/invite from -1").who==-1)
			assert(State.parse("/invite clear").kind=="clear")
			for _,bad in ipairs({"/invite","/invite from","/invite from 1 2","/invite from 1 later","invite from 1",string.rep("a",90),nil})do
				assert(State.parse(bad)==nil,tostring(bad))
			end
		end)

		-- ── Hatching ──────────────────────────────────────────────────────────────────────────────────────────────────
		test("Build is bumped; the invite field is not in `valid` (a broken record still loads Ready, kept as stored)",function()
			assert(H.Build>=20261215)
			local h,db,c=fresh()
			H.release(h);c.now+=200
			db.player_1.hatching.lease.expiresAt=0
			db.player_1.hatching.invite={v=9,by="junk",at={},paid=true}
			local again=H.load(1,{},adapterFor(db,c))
			assert(again.status=="Ready","a junk invite never blocks a load: "..tostring(again.status))
			again.restricted=false
			assert(H.grantPurchase(again,"fund-i7",3,false))
			assert(same(db.player_1.hatching.invite,{v=9,by="junk",at={},paid=true}),"kept as stored")
			assert(select(2,H.inviteRecord(again,77,1))=="AlreadyRecorded")
		end)
		test("inviteRecord: the record (by, at, day, f) once; nothing paid; AlreadyRecorded; a bad id refuses",function()
			local h,db=fresh()
			local nectar,stamps=h.state.nectar,h.state.stamps
			assert(select(2,H.inviteRecord(h,-4,1))=="InvalidInvite"and select(2,H.inviteRecord(h,0,1))=="InvalidInvite")
			local ok1,why1=H.inviteRecord(h,77,1)
			assert(ok1,"record: "..tostring(why1))
			local rec=db.player_1.hatching.invite
			assert(rec.v==1 and rec.by==77 and rec.at==START+200 and rec.f==1 and type(rec.day)=="string")
			assert(h.state.nectar==nectar and h.state.stamps==stamps,"slice 7 pays nothing")
			local ok2,why2=H.inviteRecord(h,88,0)
			assert(not ok2 and why2=="AlreadyRecorded"and db.player_1.hatching.invite.by==77)
		end)
		test("betaInviteClear: the beta place clears; the live place is refused",function()
			local h,db=fresh()
			assert(H.inviteRecord(h,77,0))
			assert(select(2,H.betaInviteClear(h,{place=Places.Live,studio=true}))=="BetaOnly")
			assert(db.player_1.hatching.invite~=nil)
			assert(H.betaInviteClear(h,{place=Places.Beta,studio=false}))
			assert(db.player_1.hatching.invite==nil)
			assert(H.inviteRecord(h,88,0)and db.player_1.hatching.invite.by==88)
		end)

		-- ── TeachMarks and the switches ───────────────────────────────────────────────────────────────────────────────
		-- Slice N1 (SLICE-N1-PLAN 2): eggTime's gate is `eggtime` (Onboard.eggTimeOn: gifts and corner), open by default
		-- with `gifthere` off
		test("TeachMarks: inviteAsked is bit 26, a valid mark, gated per id on `invite` (eggTime on gifts and corner)",function()
			assert(Teach.Bits.inviteAsked==26 and Teach.validId("inviteAsked"))
			assert(Teach.AfterDone.inviteAsked=="invite"and Teach.AfterDone.eggTime=="eggtime"and Teach.AfterDone.eggTimeParked=="eggtime")
			Onboard.inject(env())
			assert(not Teach.afterDoneOpen("inviteAsked"),"invite defaults off")
			Onboard.inject(env({invite=true}))
			assert(Teach.afterDoneOpen("inviteAsked"))
			Onboard.inject(env({invite=true,gifts=false}))
			assert(Teach.afterDoneOpen("inviteAsked")and not Teach.afterDoneOpen("eggTime"),"each id its own gate")
			Onboard.inject(env({invite=true,corner=false}))
			assert(not Teach.afterDoneOpen("eggTime"),"no egg corner: no Egg time!")
			Onboard.inject(env({gifthere=false}))
			assert(Teach.afterDoneOpen("eggTime"),"gifthere off: Egg time! still latches")
			Onboard.inject(env({invite=false}))
			assert(not Teach.afterDoneOpen("inviteAsked")and Teach.afterDoneOpen("eggTime"))
			assert(not Teach.afterDoneOpen("dress")and not Teach.afterDoneOpen("nope"))
			Onboard.inject(env())
		end)
		test("switches: invitedby on, invite and dailybeat off by default; appended last; explicit values win",function()
			local n=table.find(Onboard.Features,"comeback")
			-- (the retention Comeback slice appends `comeback` after them; later slices append after it)
			assert(Onboard.Features[n-3]=="invitedby"and Onboard.Features[n-2]=="invite"and Onboard.Features[n-1]=="dailybeat"and Onboard.Features[n]=="comeback")
			assert(Onboard.Attributes.invitedby=="Onboard_invitedBy"and Onboard.Attributes.invite=="Onboard_invite"and Onboard.Attributes.dailybeat=="Onboard_dailyBeat")
			assert(Onboard.Keys.invitedby=="onboard_invitedby"and Onboard.Keys.invite=="onboard_invite"and Onboard.Keys.dailybeat=="onboard_dailybeat")
			assert(Onboard.resolve(nil,nil,true,"invitedby")==true and Onboard.resolve(nil,nil,true,"invite")==false and Onboard.resolve(nil,nil,true,"dailybeat")==false)
			assert(Onboard.resolve(false,nil,true,"invitedby")==false and Onboard.resolve(true,nil,true,"invite")==true and Onboard.resolve(nil,true,true,"dailybeat")==true)
			Onboard.inject(env())
			assert(Onboard.on("invitedby")and not Onboard.on("invite")and not Onboard.on("dailybeat"))
			Onboard.inject(env({invitedby=false,invite=true,dailybeat=true}))
			assert(not Onboard.on("invitedby")and Onboard.on("invite")and Onboard.on("dailybeat"))
			Onboard.inject(env())
		end)

		-- ── InviteHost ────────────────────────────────────────────────────────────────────────────────────────────────
		local function harness(opts)
			opts=opts or {}
			local h,db,c=fresh()
			local switches={invitedby=opts.invitedby~=false,invite=opts.invite==true}
			local logs,attrs,inviterAttrs={},{},{}
			local folder={SetAttribute=function(_,k,v)attrs[k]=v end}
			local player={UserId=opts.self or 5,DisplayName="Newbie",Name="Newbie"}
			local board={player=player,nursery=h,profileReady=true,mode=opts.mode or "Room",folder=folder,
				profile={newSave=opts.newSave~=false,loadFailed=opts.loadFailed==true}}
			local inviter={UserId=77,DisplayName="Sam"}
			local inviterBoard={player=inviter,folder={SetAttribute=function(_,k,v)inviterAttrs[k]=v end}}
			local boards={[player]=board}
			if opts.inviterHere then boards[inviter]=inviterBoard end
			local clock={t=0}
			local reads=0
			local friendsAsked=0
			local host=Host.mount({boards=boards,nursery=H,canProgress=function()return opts.canProgress~=false end,
				economy={event=function(p,name,value,fields)table.insert(logs,{p=p,name=name,value=value,fields=fields})end},
				clock=function()return clock.t end,spawn=function(f)f()end,env=opts.env,wait=function()end,
				heartbeat={Connect=function()return {Disconnect=function()end}end},
				on=function(feature)return switches[feature]==true end,
				joinData=function()
					reads+=1
					if opts.lateRead and reads<opts.lateRead then return {}end
					return opts.join or {ReferredByPlayerId=77,LaunchData=Invite.launchData("pal")}
				end,
				friends=function()friendsAsked+=1;return opts.friends end,
				name=function(id)return if id==77 then "Sam"else nil end,
				inServer=function(id)return if id==77 and opts.inviterHere then inviter else nil end})
			local function run(seconds)
				for _=1,seconds do clock.t+=1;host:step()end
			end
			return {host=host,h=h,db=db,c=c,board=board,logs=logs,attrs=attrs,inviterAttrs=inviterAttrs,run=run,switches=switches,
				reads=function()return reads end,friendsAsked=function()return friendsAsked end}
		end
		local function names(logs,which)
			local out={}
			for _,l in ipairs(logs)do if l.fields[1]==which then table.insert(out,l)end end
			return out
		end
		test("host: a new save with a referral logs joined (new, here_pal), records once (friends) and logs recorded",function()
			local t=harness({inviterHere=true,friends=true})
			t.run(8)
			local joined=names(t.logs,"joined")
			assert(#joined==1 and joined[1].name=="Invite"and joined[1].fields[2]=="new"and joined[1].fields[3]=="here_pal",joined[1]and joined[1].fields[3])
			local rec=t.db.player_1.hatching.invite
			assert(rec and rec.by==77 and rec.f==1,"recorded")
			local recorded=names(t.logs,"recorded")
			assert(#recorded==1 and recorded[1].fields[2]=="pal"and recorded[1].fields[3]=="friends")
			t.run(10)
			assert(#names(t.logs,"joined")==1 and #names(t.logs,"recorded")==1 and t.friendsAsked()==1,"once")
		end)
		test("host: no landing attributes while `invite` is off (the default); on: both one-shots",function()
			local t=harness({inviterHere=true})
			t.run(8)
			assert(t.attrs.InviteLanding==nil and t.inviterAttrs.InviteJoined==nil)
			local u=harness({inviterHere=true,invite=true})
			u.run(8)
			assert(type(u.attrs.InviteLanding)=="string"and type(u.inviterAttrs.InviteJoined)=="string")
			local landing=game:GetService("HttpService"):JSONDecode(u.attrs.InviteLanding)
			if type(landing)=="table"then assert(landing.n=="Sam"and landing.here==true and landing.id==77 and landing.new==true)end
			u.run(10)
		end)
		test("host: a returning save logs joined `returning`, never records",function()
			local t=harness({newSave=false})
			t.run(10)
			assert(names(t.logs,"joined")[1].fields[2]=="returning"and names(t.logs,"joined")[1].fields[3]=="away_pal")
			assert(t.db.player_1.hatching.invite==nil and #names(t.logs,"recorded")==0)
			local f=harness({newSave=true,loadFailed=true})
			f.run(10)
			assert(f.db.player_1.hatching.invite==nil,"a failed load is not a new save")
		end)
		test("host: `invitedby` off records nothing (joined still logged)",function()
			local t=harness({invitedby=false})
			t.run(10)
			assert(#names(t.logs,"joined")==1 and t.db.player_1.hatching.invite==nil and #names(t.logs,"recorded")==0)
		end)
		test("host: a self-invite logs `self` and nothing else; no referral logs nothing",function()
			local t=harness({join={ReferredByPlayerId=5},invite=true})
			t.run(15)
			assert(#t.logs==1 and t.logs[1].fields[2]=="self"and t.db.player_1.hatching.invite==nil and t.attrs.InviteLanding==nil)
			local n=harness({join={LaunchData=Invite.launchData("pal")},invite=true})
			n.run(15)
			assert(#n.logs==0 and n.db.player_1.hatching.invite==nil and n.attrs.InviteLanding==nil)
			assert(n.reads()==Host.ReadTries,"the read gives up after ReadTries")
		end)
		test("host: a late referral (the third read) still records; a forged LaunchData is no label",function()
			local t=harness({lateRead=3,join={ReferredByPlayerId=77,LaunchData='{"k":"inv","w":"hack"}'}})
			t.run(12)
			assert(t.db.player_1.hatching.invite and t.db.player_1.hatching.invite.by==77)
			assert(names(t.logs,"joined")[1].fields[3]=="away"and names(t.logs,"recorded")[1].fields[2]=="none")
		end)
		test("host: never mid-round or busy; records once the board settles",function()
			local t=harness({mode="Board"})
			t.board.round={over=false}
			t.run(10)
			assert(t.db.player_1.hatching.invite==nil,"mid-round: waits")
			t.board.round.over=true
			t.board.nurseryBusy=true
			t.run(5)
			assert(t.db.player_1.hatching.invite==nil,"busy: waits")
			t.board.nurseryBusy=false
			t.run(5)
			assert(t.db.player_1.hatching.invite and t.db.player_1.hatching.invite.f==0,"friends unknown reads 0")
		end)
		test("host: a save that already holds an invite is never overwritten",function()
			local t=harness()
			assert(H.inviteRecord(t.h,99,1))
			t.run(10)
			assert(t.db.player_1.hatching.invite.by==99 and #names(t.logs,"recorded")==0)
		end)
		test("host: the client action is whitelisted and capped at StageCap per stage a session; nothing saved",function()
			local t=harness({join={}})
			local writes=t.c.writes
			for _=1,Invite.StageCap+3 do t.host:clientEvent(t.board,{stage="shown",where="menu"})end
			assert(t.host:clientEvent(t.board,{stage="sent",where="pal",n=2}))
			assert(not t.host:clientEvent(t.board,{stage="joined",where="pal"})and not t.host:clientEvent(t.board,"x"))
			assert(#names(t.logs,"shown")==Invite.StageCap and #names(t.logs,"sent")==1 and names(t.logs,"sent")[1].value==2)
			assert(t.c.writes==writes,"analytics only")
		end)
		test("host: the beta command runs the join path (from an id, returning, self) and clears",function()
			local t=harness({join={},invite=true})
			t.run(12)
			assert(#t.logs==0)
			assert(t.host:command(t.board,"/invite from 77"))
			t.run(6)
			assert(t.db.player_1.hatching.invite and t.db.player_1.hatching.invite.by==77)
			assert(type(t.attrs.InviteLanding)=="string")
			local Hb=H.betaInviteClear
			local was=H.betaInviteClear
			H.betaInviteClear=function(handle)return Hb(handle,{place=Places.Beta,studio=false})end
			assert(t.host:command(t.board,"/invite clear"))
			H.betaInviteClear=was
			assert(t.db.player_1.hatching.invite==nil)
			assert(t.host:command(t.board,"/invite from -2 returning"))
			t.run(6)
			assert(t.db.player_1.hatching.invite==nil,"a Studio id never records")
			assert(t.host:command(t.board,"/invite from 5"))
			t.run(4)
			assert(names(t.logs,"joined")[#names(t.logs,"joined")].fields[2]=="self")
			assert(not t.host:command(t.board,"/nope"))
		end)
		test("code review 2: the beta commands are refused on the live place (Studio on it too); nothing recorded",function()
			local t=harness({join={},invite=true,env={place=Places.Live,studio=true}})
			t.run(12)
			assert(not t.host:command(t.board,"/invite from 77")and not t.host:command(t.board,"/invite clear"))
			t.run(6)
			assert(t.db.player_1.hatching.invite==nil and t.attrs.InviteLanding==nil and #t.logs==0)
			local b=harness({join={},env={place=Places.Beta,studio=false}})
			assert(b.host:command(b.board,"/invite from 77"))
		end)
		test("code review 3: a new save quitting mid-round hands its referral to the close task, written once",function()
			local t=harness({mode="Board",friends=true})
			t.board.round={over=false}
			t.run(10)
			assert(t.db.player_1.hatching.invite==nil,"mid-round: the loop waits")
			local pending=t.host:leave(t.board)
			assert(pending and pending.ref==77 and pending.f==1 and pending.label=="pal")
			assert(t.host:leave(t.board)==nil,"handed over once")
			t.board.closing=true
			local ok,why=t.host:leaveWrite(t.board,pending)
			assert(ok,"leave write: "..tostring(why))
			assert(t.db.player_1.hatching.invite.by==77 and t.db.player_1.hatching.invite.f==1)
			assert(#names(t.logs,"recorded")==1)
			t.run(5)
			assert(#names(t.logs,"recorded")==1,"the loop never writes it again")
		end)
		test("code review 3: nothing handed over for a returning save, invitedby off, a stored record, no referral, or a busy handle",function()
			local r=harness({newSave=false,mode="Board"});r.board.round={over=false};r.run(10)
			assert(r.host:leave(r.board)==nil)
			local o=harness({invitedby=false,mode="Board"});o.board.round={over=false};o.run(10)
			assert(o.host:leave(o.board)==nil)
			local d=harness();d.run(10)
			assert(d.db.player_1.hatching.invite~=nil and d.host:leave(d.board)==nil,"already written by the loop")
			local n=harness({join={}});n.run(12)
			assert(n.host:leave(n.board)==nil)
			local b=harness({mode="Board"});b.board.round={over=false};b.run(10)
			local pending=b.host:leave(b.board)
			b.board.nurseryBusy=true
			local ok,why=b.host:leaveWrite(b.board,pending)
			assert(not ok and why=="Busy"and b.db.player_1.hatching.invite==nil,"never a second concurrent write")
		end)
		test("host: fields helpers",function()
			assert(same(Host.joinedFields("new",true,nil),{"joined","new","here"}))
			assert(same(Host.joinedFields("returning",false,"menu"),{"joined","returning","away_menu"}))
			assert(same(Host.recordedFields(nil,0),{"recorded","none","notFriends"}))
			assert(Host.recordDue({on=true,newSave=true,stored=false,ref=77})and not Host.recordDue({on=false,newSave=true,ref=77})
				and not Host.recordDue({on=true,newSave=true,stored=true,ref=77})and not Host.recordDue({on=true,newSave=true,ref=-1}))
		end)

		-- ── DeckEvents ────────────────────────────────────────────────────────────────────────────────────────────────
		test("DeckEvents: a Daily started with the Beat line is field 3 \"beat\"; guided wins; otherwise chosen",function()
			assert(Events.start({heat="medium",templateId="a",beat=true}).fields[3]=="beat")
			assert(Events.start({heat="medium",templateId="a",beat=true,guided=true}).fields[3]=="guided")
			assert(Events.start({heat="medium",templateId="a"}).fields[3]=="chosen")
		end)
	end)
	Onboard.inject(nil)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
