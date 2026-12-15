-- Beta (66) (Spencer: "a free gift for you! took way too long to appear over the bears head after petting"). The client
-- half of the hello's gift, fake deps only:
--   * Chain.helloReady: the Outfit gift is ready on this client's own hello (the live needHi bit) only where the server's
--     GiftEggs.due("outfit") must agree, checked against due itself with the board's queued bits (what giftEgg reads)
--   * Chain.waitFor: the hello's gift waits HelloBeat (at most 0.3 s), not PaintDelay; the old order keeps PaintDelay
--   * the controller: no bubble in the petting screen, the bubble within 0.5 s of the garden coming back, the shop and
--     Hatch free! on the early gift (the ask says `early`), and a snapshot that disagrees closes it
--   * Chain.retryAsk / askGap: an early ask waits out NotDue (EarlyTries, EarlyGap); any other ask is as before
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.Beta66GiftHello)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Chain=require(client.GiftChain)
	local Gifts=require(Shared.GiftEggs)
	local Coach=require(Shared.CoachMarks)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local HI=Coach.with(0,"needHi")
	local function closet(n)local owned={};for i=1,n do owned[i]="x"..i end;return {pip={owned=owned,equipped={}}}end

	-- One case, two views: the raw save the server holds (gifts.v, the records) and the snapshot the client gets from it
	-- (HatchProgress.giftsPublic's shape: owed, granted, ready from the SAVED facts only, the Outfit hat for the pet out).
	local function views(c)
		local raw={gifts=if c.owed==false then nil else {v=1},inventoryMask=c.inventory or 1,totalWins=0,coachMask=c.saved or 0,
			nest={tucked=false,n=0},stats={rounds=0},toyUnlocks={},lastPetAward=c.award,petWearables=c.wearables}
		if c.granted and raw.gifts then raw.gifts.outfit={op="o",item="beanie",day="20000",rounds=0}end
		local ctx={nest=true,rack=true,order3=c.order3~=false,petId="pip"}
		local savedDue=Gifts.due(raw,"outfit","20000",ctx)
		local public={inventoryMask=raw.inventoryMask,coachMask=raw.coachMask,lastPetAward=raw.lastPetAward,petWearables=raw.petWearables,
			stats=raw.stats,toyUnlocks=raw.toyUnlocks,nectar=0,totalWins=0,
			gifts=if raw.gifts==nil then nil else {owed=true,granted={outfit=c.granted==true},
				ready=if c.ready~=nil then c.ready elseif savedDue then "outfit"else nil,
				outfit=if c.granted then nil else Gifts.outfitItem(raw,"pip")}}
		local live={order3=c.order3~=false,mask=if c.live==false then 0 else HI,hiAllowed=c.allowed~=false,petId=if c.pet==false then nil else "pip"}
		-- what the server's giftEgg reads: the save and the board's queued bits (the coachMark handler drops a bit it does
		-- not allow, so the queue has needHi only when it was allowed)
		local queued=if live.hiAllowed and Coach.has(live.mask,"needHi")then HI else 0
		local serverDue=Gifts.due(raw,"outfit","20000",{nest=true,rack=true,order3=ctx.order3,petId="pip",mask=queued})
		return public,live,serverDue
	end

	test("pure: helloReady on the live hello only where the server agrees; every other case nil",function()
		local public,live,due=views({})
		assert(Chain.helloReady(public,live)=="outfit"and due,"the hello only on this client (queued on the board): ready, and the server agrees")
		local f=Chain.facts(public,live)
		assert(f.ready=="outfit"and f.early==true and Chain.next(f)=="outfit"and Chain.shopGift(f,nil)=="outfit")
		local function none(c,why)local p,l=views(c);assert(Chain.helloReady(p,l)==nil,why)end
		none({order3=false},"the old order: the tuck opens it, not the hello")
		none({live=false},"no hello yet")
		none({allowed=false},"a needHi the server would drop (Onboard `needs` off)")
		none({pet=false},"no pet out known")
		none({saved=HI},"the hello saved: the snapshot's own ready decides")
		none({award={id="a",sequence=1,day="20000",petId="pip"}},"a pet award saved: the snapshot decides")
		none({granted=true},"already given")
		none({owed=false},"not owed (or the switch off)")
		none({inventory=0},"no pet owned")
		none({wearables=closet(Gifts.OwnedLimit)},"a full closet (ClosetFull)")
		none({ready="toy"},"the server already says something")
		local p,l=views({});p.gifts.outfit=nil
		assert(Chain.helloReady(p,l)==nil,"no Outfit hat offered (rack off, or none left)")
		assert(Chain.helloReady(nil,l)==nil and Chain.helloReady(p,nil)==nil)
	end)

	test("pure: every prediction matches GiftEggs.due with the board's queue (never a gift the server refuses)",function()
		local predicted=0
		for _,order3 in ipairs({true,false})do for _,liveHi in ipairs({true,false})do for _,allowed in ipairs({true,false})do
			for _,saved in ipairs({0,HI})do for _,granted in ipairs({false,true})do for _,inventory in ipairs({0,1})do
				for _,full in ipairs({false,true})do
					local c={order3=order3,live=liveHi,allowed=allowed,saved=saved,granted=granted,inventory=inventory,
						wearables=if full then closet(Gifts.OwnedLimit)else closet(3)}
					local public,live,due=views(c)
					local mine=Chain.helloReady(public,live)
					if mine~=nil then
						predicted+=1
						assert(mine=="outfit"and due==true,"a prediction the server's due refuses")
					end
				end
			end end end
		end end end
		assert(predicted>=1,"the grid has a predicted case")
	end)

	test("pure: waitFor: the hello's gift HelloBeat (<= 0.3 s), the old order's PaintDelay, the rest Free",function()
		assert(Chain.HelloBeat<=.3)
		assert(Chain.waitFor("outfit",{order3=true})==Chain.HelloBeat)
		assert(Chain.waitFor("outfit",{order3=false})==Chain.PaintDelay and Chain.waitFor("paint",{order3=true})==Chain.PaintDelay)
		assert(Chain.waitFor("deck",{order3=true})==Chain.Free and Chain.waitFor("toy",nil)==Chain.Free)
	end)

	test("pure: an early ask waits out NotDue a while; every other ask as before",function()
		assert(Chain.retryAsk("Rejected","NotDue",0,true)and not Chain.retryAsk("Rejected","NotDue",0,false))
		assert(Chain.retryAsk("Rejected","NotDue",Chain.EarlyTries-1,true)and not Chain.retryAsk("Rejected","NotDue",Chain.EarlyTries,true))
		assert(Chain.retryAsk("Rejected","Busy",Chain.AskTries,true),"early: the longer budget covers Busy too")
		assert(not Chain.retryAsk("Rejected","Busy",Chain.AskTries,false),"not early: AskTries as before")
		assert(not Chain.retryAsk("Saved",nil,0,true)and not Chain.retryAsk("Rejected","AllOwned",0,true))
		assert(Chain.askGap("NotDue",true)==Chain.EarlyGap and Chain.askGap("Busy",true)==.8 and Chain.askGap("NotDue",false)==.8)
		assert(Chain.EarlyTries*Chain.EarlyGap>=10,"long enough for the hello's own write")
	end)

	local function rig(state)
		local r={state=state,now=0,gate=nil,busy=false,near=false,shown=false,head=nil,mask=HI,allowed=true,
			cranks={},shops={},leads={},refusals={}}
		r.chain=Chain.new({state=function()return r.state end,clock=function()return r.now end,gate=function()return r.gate end,
			busy=function()return r.busy end,near=function()return r.near end,distance=function()return if r.near then 3 else 40 end,
			bubble={set=function(v,h)r.shown=v==true;if v then r.head=h end end,hop=function()end},
			openShop=function(kind)table.insert(r.shops,kind)end,teach=function()return true end,order3=function()return true end,
			deckNext=function()return false end,ribbon=function()end,row=function()end,lead=function(t)table.insert(r.leads,t)end,
			crank=function(kind,done,ask)table.insert(r.cranks,{kind=kind,done=done,ask=ask})end,replay=function()end,
			refused=function(why)table.insert(r.refusals,why)end,mask=function()return r.mask end,park=function()return true end,
			pet=function()return "pip"end,hiAllowed=function()return r.allowed end,
			come=function()return false end}) -- slice N1: the beta 66 words (the come lead's are the SliceN1 spec's)
		function r.run(seconds)
			local t=0
			while t<seconds-1e-9 do r.now+=.1;t+=.1;r.chain:step(r.now)end
		end
		return r
	end

	test("controller: no bubble in the petting screen; within 0.5 s of the garden; the shop and Hatch free! say early",function()
		local public=views({})
		local r=rig(public)
		r.gate="greeting";r.run(4)
		assert(not r.shown,"the petting screen and its exit: no bubble over it")
		r.gate=nil;r.run(.2);assert(not r.shown,"a beat first, never a pop during the exit")
		r.run(.4);assert(r.shown and r.head=="onbGift.paint","the gift's bubble HelloBeat and a frame after the garden")
		r.chain:tap();assert(r.leads[1]=="Eggs")
		r.near=true;r.run(.2);r.chain:tap()
		assert(r.shops[1]=="outfit"and r.chain:offer()=="outfit","at the machine: the shop on the gift, before any snapshot")
		assert(r.chain:shopCrank("outfit")and #r.cranks==1 and r.cranks[1].ask.early==true,"Hatch free!: the ask says early")
		-- the snapshot catches up (the queued bit published): the step goes on, nothing asked twice
		r.state.gifts.ready="outfit";r.run(1)
		assert(#r.cranks==1 and r.chain.active and r.chain.active.phase=="cranking")
		r.cranks[1].done("Saved")
		assert(r.chain.active.phase=="reveal")
	end)

	test("controller: the server's own answer wins; no hello, no bubble",function()
		local r=rig(views({}))
		r.run(1);assert(r.shown,"ready on the live hello")
		-- the hello saved and still nothing ready (the server disagrees): the step closes
		r.state.coachMask=HI;r.run(.5)
		assert(not r.shown and r.chain.active==nil,"the snapshot's hello with no ready: closed")
		local quiet=rig(views({}));quiet.mask=0;quiet.run(3);assert(not quiet.shown,"no hello yet")
		local dropped=rig(views({}));dropped.allowed=false;dropped.run(3);assert(not dropped.shown,"a hello the server drops")
		-- with the server's ready the ask is never early
		local server=rig(views({}));server.state.gifts.ready="outfit";server.run(1);server.near=true;server.run(.2)
		server.chain:tap();assert(server.chain:shopCrank("outfit")and server.cranks[1].ask.early==false)
	end)

	return {passed=#cases,cases=cases}
end
