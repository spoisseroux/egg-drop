-- Deck v2 personal bests (src/shared/DeckBests.lua; Fable DECK-V2-DESIGN B): keys per layout, heat and goal variant;
-- stored tables are cleaned and capped; merges never lower a best; a first score is "saved", only a beaten one is new;
-- score and stamps are separate bests; the board attribute round-trips. Pure. Offline: scripts/run_dash_server_specs.py.
return function(server)
	local B=require(game:GetService("ReplicatedStorage").Shared.DeckBests)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	test("keys: layout | heat | variant; junk refused",function()
		assert(B.key("lantern_chain","medium","aim")=="lantern_chain|medium|aim")
		assert(B.key("bank_pair","easy",nil)=="bank_pair|easy|base"and B.key("bank_pair","daily")=="bank_pair|daily|base")
		assert(B.key("bank_pair","lava")==nil and B.key("",'easy')==nil and B.key(5,"easy")==nil and B.key(string.rep("x",30),"easy")==nil)
	end)

	test("decode cleans and caps; merge keeps the per-key maximum and never lowers",function()
		local raw={["bank_pair|medium|aim"]={s=480,t=2},["bad key"]={s=9,t=1},["creek_crossing|hard|base"]={s=-4,t=9},
			["mirror_marks|easy|base"]={s=1.5,t=1},["ripple_relay|medium|base"]="x"}
		local d=B.decode(raw)
		assert(d["bank_pair|medium|aim"].s==480 and d["bad key"]==nil and d["creek_crossing|hard|base"]==nil)
		assert(d["mirror_marks|easy|base"].s==0 and d["mirror_marks|easy|base"].t==1 and d["ripple_relay|medium|base"]==nil)
		local m=B.merge({["bank_pair|medium|aim"]={s=480,t=2}},{["bank_pair|medium|aim"]={s=400,t=3},["bank_bounce|hard|base"]={s=900,t=1}})
		assert(m["bank_pair|medium|aim"].s==480 and m["bank_pair|medium|aim"].t==3 and m["bank_bounce|hard|base"].s==900)
		local big={};for i=1,100 do big["l"..i.."|easy|base"]={s=i,t=1}end
		local n=0;for _ in pairs(B.decode(big))do n+=1 end
		assert(n==B.MaxKeys,"capped at "..n)
	end)

	test("compare: a first score is saved, not new; beating score or stamps is new; both kept as the best",function()
		local first=B.compare(nil,480,2)
		assert(first.first and not first.beatScore and not first.beatStars and first.best.s==480 and first.best.t==2)
		local higher=B.compare({s=480,t=2},560,1)
		assert(higher.beatScore and not higher.beatStars and higher.best.s==560 and higher.best.t==2,"stamps kept")
		local stars=B.compare({s=480,t=2},300,3)
		assert(stars.beatStars and not stars.beatScore and stars.best.s==480 and stars.best.t==3)
		local same=B.compare({s=480,t=2},480,2);assert(not same.beatScore and not same.beatStars and not same.first)
		local junk=B.compare({s=480,t=2},0/0,9);assert(not junk.beatScore and not junk.beatStars)
	end)

	test("the board attribute round-trips; none is empty",function()
		assert(B.encode({s=480,t=2})=="480,2"and B.encode(nil)==""and B.encode({s=0,t=0})=="")
		local e=B.decodeAttr("480,2");assert(e.s==480 and e.t==2)
		assert(B.decodeAttr("")==nil and B.decodeAttr("480")==nil and B.decodeAttr(nil)==nil and B.decodeAttr("4,8")==nil)
	end)

	return {passed=#cases,cases=cases}
end
