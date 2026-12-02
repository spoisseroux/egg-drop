-- 2026-12-02 "Aim pays": the direct hit (ClientBoardMirror.watchDirect / noteDirect): the dropped ball merging with its
-- match on its first contact, never after touching the floor, a bank, another ball or a side wall, never with an item
-- mark; a streak counts direct hits in a row and a drop without one resets it. Pure (a fake board). Offline client spec.
return function(client)
	local Mirror=require(client.ClientBoardMirror)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function egg(id,x,extra)local e={id=id,x=x,y=10,radius=.72,hasContact=false};for k,v in pairs(extra or {})do e[k]=v end;return e end
	local function mirror()return setmetatable({directStreak=0},{__index=Mirror})end
	local function step(m,board,merges)
		m:watchDirect(board)
		for _,merge in ipairs(merges or {})do m:noteDirect(merge)end
	end

	test("a clean drop onto its match is a direct hit; streaks count across drops",function()
		local m=mirror()
		local board={fallingId=10,eggs={egg(10,0)}}
		step(m,board)
		local hit={firstId=4,secondId=10};step(m,board,{hit})
		assert(hit.direct==true and hit.directStreak==1)
		board.fallingId=11;board.eggs={egg(11,1)}
		local again={firstId=11,secondId=5};step(m,board,{again})
		assert(again.direct==true and again.directStreak==2,"two in a row")
	end)

	test("touched first (floor, bank, a ball, a side wall) or an item mark: not direct, and the streak resets",function()
		for _,extra in ipairs({{hasContact=true},{x=5.5-.72},{mark="magnet"}})do
			local m=mirror();m.directStreak=3
			local e=egg(20,extra.x or 0,extra)
			local board={fallingId=20,eggs={e}}
			step(m,board)
			local merge={firstId=20,secondId=7};step(m,board,{merge})
			assert(not merge.direct,"touched: "..tostring(extra.hasContact or extra.x or extra.mark))
			board.fallingId=21;board.eggs={egg(21,0)};step(m,board)
			assert(m.directStreak==0,"a drop with no direct hit resets the streak")
		end
	end)

	test("only the dropped ball's own merge counts, once; a later merge of the result is not direct",function()
		local m=mirror()
		local board={fallingId=30,eggs={egg(30,0)}}
		step(m,board)
		local other={firstId=1,secondId=2};local mine={firstId=30,secondId=3};local chain={firstId=31,secondId=8}
		step(m,board,{other,mine,chain})
		assert(not other.direct and mine.direct and not chain.direct)
		local again={firstId=30,secondId=9};m:noteDirect(again);assert(not again.direct,"once")
	end)

	test("code review: a bump in the same step as the merge, or a magnet pulling its tier: not direct",function()
		local m=mirror()
		local board={fallingId=40,eggs={egg(40,0)}}
		step(m,board)
		m:bumpedThisStep({[40]={speed=6}})
		local merge={firstId=40,secondId=2};m:noteDirect(merge);assert(not merge.direct,"bumped this step")
		local n=mirror()
		local pulled={fallingId=41,eggs={egg(41,0,{tier=1}),egg(5,2,{tier=1,mark="magnet",hasContact=true,magnetTicks=30})}}
		pulled.eggs[1].tier=1
		step(n,pulled)
		local merge2={firstId=41,secondId=6};n:noteDirect(merge2);assert(not merge2.direct,"a live magnet of its tier")
		local o=mirror()
		local other={fallingId=42,eggs={egg(42,0,{tier=2}),egg(5,2,{tier=1,mark="magnet",hasContact=true,magnetTicks=30})}}
		step(o,other)
		local merge3={firstId=42,secondId=7};o:noteDirect(merge3);assert(merge3.direct,"a magnet of another tier does not matter")
	end)

	return {passed=#cases,cases=cases}
end
