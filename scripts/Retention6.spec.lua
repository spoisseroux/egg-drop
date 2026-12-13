-- Retention slice 6 (artifacts/retention-2026-12-03/SLICE6-PLAN.md, Fable's calls, the architect review), the client:
--   NestClient    a pet gift parses with no item; the nest's copy says "a new pal" (never the name, never "tomorrow");
--                 palBusy while the pal's crack plays or its claim is on the wire
--   CoachCards    the arrival hatch is held while the nest is busy with the pal
--   TomorrowChips the stamp-seven chip shows the Paint Egg (public.days.stampEgg); the pal rail line (its real clock,
--                 untucked asks for the tuck, nothing once ready or with no pal)
--   RackShop      the days bank: banked eggs, which bank a press spends, the request's bank (toy allowed), FREE tiles
--   Order4        the card's pal tagline
--   DaysClient    the model (junk-safe), the chip, the once-a-session pop, the milestone line, the card's pips and bar
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.Retention6)(PlayerScripts.Client).
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local UICopy=require(Shared.UICopy)
	local Nest=require(Shared.Nest)
	local Eggs=require(Shared.EggCatalog)
	local NestClient=require(client.NestClient)
	local Cards=require(client.CoachCards)
	local Chips=require(client.TomorrowChips)
	local RackShop=require(client.RackShop)
	local Order4=require(client.Order4)
	local Days=require(client.DaysClient)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local NOW=1795410000
	local function nestPublic(extra)
		local p={at=NOW,readyAt=NOW+Nest.Seconds,n=0,egg=1,tucked=true,pet="pip",gift={kind="pet",stars=10}}
		for k,v in pairs(extra or {})do p[k]=v end
		return p
	end

	local ok,problem=pcall(function()
		-- ── NestClient ────────────────────────────────────────────────────────────────────────────────────────────────
		test("parse: a pet gift keeps kind pet with no item (even when one is sent); others unchanged",function()
			local v=NestClient.parse(nestPublic({gift={kind="pet",item="blip",stars=10}}))
			assert(v.gift.kind=="pet"and v.gift.item==nil and v.gift.stars==10)
			assert(NestClient.holdsPal(v))
			local hat=NestClient.parse(nestPublic({gift={kind="hat",item="beanie",stars=10}}))
			assert(hat.gift.kind=="hat"and hat.gift.item=="beanie"and not NestClient.holdsPal(hat))
			assert(NestClient.parse(nestPublic({gift={kind="hat",stars=10}})).gift.kind=="stars","no item: Stars, as before")
			assert(not NestClient.holdsPal(nil)and not NestClient.holdsPal({}))
		end)
		test("the nest's words: inside, how, the first tuck say a new pal, never its name and never tomorrow",function()
			local v=NestClient.parse(nestPublic())
			assert(NestClient.inside(v)==UICopy.get("onb3.nest.insidePal"))
			local how=NestClient.how(v)
			assert(string.find(how,"new pal",1,true),how)
			local tucked=NestClient.tuckedFirstLine(v)
			assert(tucked==UICopy.get("onb3.nest.tuckedFirstPal",{hours=Nest.Hours}))
			for _,line in ipairs({NestClient.inside(v),how,tucked})do
				assert(not string.find(string.lower(line),"tomorrow",1,true)and not string.find(line,"Bunny",1,true),line)
			end
			local hat=NestClient.parse(nestPublic({gift={kind="hat",item="beanie",stars=10}}))
			assert(NestClient.tuckedFirstLine(hat)==UICopy.get(NestClient.Copy.tuckedFirst,{hours=Nest.Hours}),"others: today's line")
		end)
		test("palBusy: the pal's crack (a pet receipt), or its claim in flight; never another gift's",function()
			local pal=NestClient.parse(nestPublic())
			local self=setmetatable({view=pal},{__index=NestClient})
			assert(self:palBusy()==false)
			self.waiting={t=0}
			assert(self:palBusy()==true,"the claim on the wire")
			self.waiting=nil
			self.hatching={t=0,receipt={kind="pet",item="blip",stars=10}}
			assert(self:palBusy()==true,"the crack")
			self.hatching={t=0,receipt={kind="hat",item="beanie",stars=10}}
			assert(self:palBusy()==false)
			self.view=NestClient.parse(nestPublic({gift={kind="hat",item="beanie",stars=10}}))
			self.hatching=nil;self.waiting={t=0}
			assert(self:palBusy()==false,"a hat's claim")
		end)

		-- ── CoachCards: the arrival waits for the crack ───────────────────────────────────────────────────────────────
		test("arrivalDue: held while the nest is busy with the pal; due once it is not",function()
			local earned={Order={"blip"},enabled=function()return true end}
			local ctx={earned=earned,mask=0,seen={},inventoryMask=bit32.bor(Eggs.mask({"pip"}),Eggs.bit("blip"))}
			assert(Cards.arrivalDue(ctx)=="blip")
			ctx.nestPalBusy=true
			assert(Cards.arrivalDue(ctx)==nil)
			local fake=setmetatable({options={nestPalBusy=function()return true end}},{__index=Cards})
			assert(fake:nestPalBusy()==true)
			fake.options.nestPalBusy=function()error("boom")end
			assert(fake:nestPalBusy()==false,"an erroring option: not busy")
			fake.options.nestPalBusy=nil
			assert(fake:nestPalBusy()==false)
		end)

		-- ── TomorrowChips ─────────────────────────────────────────────────────────────────────────────────────────────
		test("the stamp chip: stamp seven next shows the Paint Egg while public.days.stampEgg; otherwise today's chip",function()
			local state={stamps=6,dailyAvailable=false,inventoryMask=Eggs.mask({"pip"}),days={stampEgg=true}}
			local chip=Chips.stamp(state)
			assert(chip.icon=="egg"and chip.text==UICopy.get("tomorrow.stampEgg",{reward=require(Shared.StampCard).reward(6)}),chip.text)
			state.days.stampEgg=false
			assert(Chips.stamp(state).icon~="egg")
			state.days=nil
			assert(Chips.stamp(state).icon~="egg","no days key: today's chip")
			assert(Chips.stamp({stamps=13,dailyAvailable=false,days={stampEgg=true}}).icon~="egg","the second card's seventh: not the egg")
		end)
		test("the pal rail line: the egg's real clock, the tuck ask, nothing once ready or with no pal",function()
			local state={nest=nestPublic({readyAt=NOW+3*3600+60})}
			local line=Chips.palRail(state,NOW)
			assert(line==UICopy.get("tomorrow.railPal",{hours=select(2,Nest.countdown(3*3600+60))}),tostring(line))
			assert(not string.find(string.lower(line),"tomorrow",1,true))
			state.nest.readyAt=NOW+600
			assert(Chips.palRail(state,NOW)==UICopy.get("tomorrow.railPalMinutes",{minutes=select(2,Nest.countdown(600))}))
			state.nest.paused=true;state.nest.tucked=false
			assert(Chips.palRail(state,NOW)==UICopy.get("tomorrow.railPalUntucked"))
			state.nest.paused=false;state.nest.ready=true
			assert(Chips.palRail(state,NOW)==nil)
			assert(Chips.palRail({nest=nestPublic({gift={kind="hat",stars=10}})},NOW)==nil)
			assert(Chips.palRail({},NOW)==nil and Chips.palRail(nil,NOW)==nil)
		end)

		-- ── RackShop: the days bank ───────────────────────────────────────────────────────────────────────────────────
		test("days bank: banked counts (junk reads 0), the press's bank, the request carries bank days (toy allowed)",function()
			assert(RackShop.daysBanked({days={eggs={toy=2,paint=0}}},"toy")==2)
			assert(RackShop.daysBanked({days={eggs={toy=-1,paint=1.5}}},"toy")==0 and RackShop.daysBanked({days={eggs={paint=1.5}}},"paint")==0)
			assert(RackShop.daysBanked({},"toy")==0 and RackShop.daysBanked({days={eggs={deck=3}}},"deck")==0)
			local view={items={},poolKey="k",mode="fixed",price=0}
			local r=RackShop.request({day=1},view,"op1",false,"toy","pip",true,"days")
			assert(r and r.free==true and r.bank=="days"and r.price==0 and r.egg=="toy")
			assert(RackShop.request({day=1},view,"op1",false,"toy","pip",true,nil)==nil,"no bank: the Paint Egg only")
			assert(RackShop.request({day=1},view,"op1",false,"deck","pip",true,"days")==nil)
			local p=RackShop.request({day=1},view,"op1",false,"paint","pip",true,nil)
			assert(p and p.bank==nil,"the weekly Daily egg's request is today's")
			assert(RackShop.freeBank({days={eggs={toy=1}}},"toy",{kind="gift"})==nil,"never while a gift waits")
		end)

		-- ── Order4 ────────────────────────────────────────────────────────────────────────────────────────────────────
		test("the order4 card: the pal tagline while the egg holds the pal",function()
			local get=function(key)return UICopy.get(key)end
			assert(Order4.cardSpec(get,true).tagline==UICopy.get("onb4.card.linePal"))
			assert(Order4.cardSpec(get,false).tagline==UICopy.get("onb4.card.line"))
			assert(Order4.cardSpec(get).tagline==UICopy.get("onb4.card.line"))
		end)

		-- ── DaysClient ────────────────────────────────────────────────────────────────────────────────────────────────
		test("Days: the model reads public.days (junk-safe); the chip says Day n",function()
			assert(Days.model(nil)==nil and Days.model({})==nil and Days.model({days={n=0}})==nil and Days.model({days={n="x"}})==nil)
			local m=Days.model({days={n=3,today=true,ticked=true,next={day=7,kind="paint"},eggs={toy=1,paint="x"},paid={toy3=true}}})
			assert(m.n==3 and m.ticked and m.next.day==7 and m.eggs.toy==1 and m.eggs.paint==0 and m.paid.toy3 and not m.paid.paint7)
			assert(Days.chip(m)==Days.Heart.." "..UICopy.get("days.chip",{n=3}))
			assert(Days.chip(nil)==nil)
		end)
		test("Days: the pop once a session, only on a tick; the milestone line only when this tick paid it",function()
			local m=Days.model({days={n=3,ticked=true,eggs={toy=1},paid={toy3=true}}})
			local session={celebrated=false}
			assert(Days.celebrate(m,session))
			session.celebrated=true
			assert(not Days.celebrate(m,session))
			assert(not Days.celebrate(Days.model({days={n=3,ticked=false}}),{}))
			assert(Days.giftLine(m)==UICopy.get("days.eggReady",{day=3,gift=UICopy.get("days.gift.toy")}))
			assert(Days.giftLine(Days.model({days={n=4,ticked=true,eggs={toy=1},paid={toy3=true}}}))==nil,"day 4: nothing")
			assert(Days.giftLine(Days.model({days={n=3,ticked=true,eggs={toy=0},paid={toy3=true}}}))==nil,"spent: no line")
		end)
		test("Days: the card (title, sub with the pet's name, seven pips from the stamps, the next bar, the line)",function()
			local m=Days.model({days={n=5,ticked=false,next={day=7,kind="paint"}}})
			local card=Days.cardModel(m,"Pip",9)
			assert(card.title==UICopy.get("days.title",{n=5})and card.sub==UICopy.get("days.sub",{pet="Pip"}))
			assert(#card.stamps.pips==7 and card.stamps.pips[2]==true and card.stamps.pips[3]==false,"9 stamps: 2 on this card")
			assert(card.next.text==UICopy.get("days.next",{day=7,gift=UICopy.get("days.gift.paint")}))
			assert(math.abs(card.next.progress-.5)<1e-6,"from day 3 to day 7: half way at day 5")
			assert(card.line==UICopy.get("days.line",{next=6}))
			local all=Days.cardModel(Days.model({days={n=9}}),nil,0)
			assert(all.next==nil and all.line==UICopy.get("days.lineAll")and all.sub==UICopy.get("days.subPlain"))
			assert(not string.find(string.lower(all.line),"streak",1,true))
		end)
	end)
	if not ok then error(problem,0)end
	return {passed=#cases,cases=cases}
end
