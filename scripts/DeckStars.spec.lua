-- Deck v2 star rating (src/shared/DeckStars.lua; Fable DECK-V2-DESIGN section A): stamps only on a win; Sharp per heat
-- (Easy score 1200; Medium 1100 or a V+V clear; Hard a clear and 1300); pay 6 +2 tidy +2 sharp; the attribute round-trips.
-- Pure. Offline: scripts/run_dash_server_specs.py.
return function(server)
	local Stars=require(game:GetService("ReplicatedStorage").Shared.DeckStars)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	test("a loss earns nothing; a win earns Goals, plus Tidy and Sharp; pay 6 / 8 / 10",function()
		local lost=Stars.evaluate({heat="medium",success=false,tidy=true,score=5000,clears=3})
		assert(lost.stars==0 and lost.reward==0 and not lost.sharp)
		local plain=Stars.evaluate({heat="medium",success=true,tidy=false,score=900,clears=0})
		assert(plain.stars==1 and plain.reward==6 and plain.goals and not plain.tidy and not plain.sharp)
		local tidy=Stars.evaluate({heat="medium",success=true,tidy=true,score=900,clears=0})
		assert(tidy.stars==2 and tidy.reward==8)
		local all=Stars.evaluate({heat="medium",success=true,tidy=true,score=1100,clears=0})
		assert(all.stars==3 and all.reward==10 and all.reward==Stars.MaxReward)
	end)

	test("Sharp per heat: Easy by score only, Medium by score or a clear, Hard by a clear and a score",function()
		assert(Stars.sharp("easy",1200,0)and not Stars.sharp("easy",1199,5),"Easy: score, never a clear")
		assert(Stars.sharp("medium",1100,0)and Stars.sharp("medium",10,1)and not Stars.sharp("medium",1099,0))
		assert(Stars.sharp("hard",1300,1)and not Stars.sharp("hard",1299,3)and not Stars.sharp("hard",99999,0),"Hard: both")
		assert(Stars.sharp("lava",1100,0),"an unknown heat reads as Medium")
		-- the Daily (36 drops) has its own Sharp score
		local d=Stars.evaluate({heat="medium",daily=true,success=true,tidy=true,score=2199,clears=4})
		assert(not d.sharp and Stars.evaluate({heat="medium",daily=true,success=true,score=2200}).sharp,"Daily: 2200, clears do not count")
		assert(not Stars.sharp("medium",0/0,0/0)and not Stars.sharp("medium",-5,-1),"junk is zero")
	end)

	test("the stamps attribute round-trips; a non-win never carries Tidy or Sharp; the hint names the nearest miss",function()
		for _,e in ipairs({Stars.evaluate({heat="easy",success=true,tidy=true,score=1300}),Stars.evaluate({heat="hard",success=true,clears=1,score=1400}),
			Stars.evaluate({heat="medium",success=false})})do
			local d=Stars.decode(Stars.encode(e))
			assert(d.goals==e.goals and d.tidy==e.tidy and d.sharp==e.sharp and d.stars==e.stars)
		end
		local forged=Stars.decode("0,1,1");assert(forged.stars==0 and not forged.tidy and not forged.sharp)
		assert(Stars.decode("1,1")==nil and Stars.decode(5)==nil)
		assert(Stars.nextMissing({goals=true,tidy=false,sharp=true})=="tidy"and Stars.nextMissing({goals=true,tidy=true,sharp=false})=="sharp")
		assert(Stars.nextMissing({goals=true,tidy=true,sharp=true})==nil and Stars.nextMissing({goals=false})==nil)
		assert(Stars.sharpScore("hard")==1300 and Stars.sharpScore("easy")==1200 and Stars.sharpByClear("medium")and not Stars.sharpByClear("easy"))
	end)

	return {passed=#cases,cases=cases}
end
