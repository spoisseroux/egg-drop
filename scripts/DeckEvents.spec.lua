-- 2026-12-02 deck round analytics (src/server/DeckEvents.lua): each round logs one start and one end or quit; fields
-- stay short and low-cardinality; the session's end carries rounds finished and how the last one went. Pure.
-- Offline: scripts/run_dash_server_specs.py.
return function(server)
	local E=require(server.DeckEvents)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	test("a round: start once on the first drop, end once at settle with outcome and stats",function()
		local board={}
		local s=E.started(board,{heat="medium",templateId="lantern_chain",variant="aim",guided=false})
		assert(#s==1 and s[1].name=="DeckRoundStart"and s[1].value==1)
		assert(s[1].fields[1]=="medium"and s[1].fields[2]=="lantern_chain:aim"and s[1].fields[3]=="chosen")
		local e=E.ended(board,{heat="medium",templateId="lantern_chain",variant="aim",success=true,tidy=true,reason="x",
			score=420,chain=4,clears=1,maxTier=5,goalsMet=2,drops=24})
		assert(#e==2 and e[1].name=="DeckRoundEnd"and e[1].value==420 and e[1].fields[3]=="win_tidy")
		assert(e[2].name=="DeckRoundStats"and e[2].value==4 and e[2].fields[1]=="t5"and e[2].fields[2]=="g2c1"and e[2].fields[3]=="24+")
		assert(#E.ended(board,{success=true})==0,"never twice")
		assert(#E.abandoned(board,10,"restart")==0,"an ended round is not a quit")
		local again=E.started(board,{heat="easy",templateId="bank_pair",guided=true})
		assert(again[1].value==2 and again[1].fields[3]=="guided","the session's second round")
	end)

	test("outcomes: tidy win, win, overflow, incomplete; quits only after a drop",function()
		assert(E.outcome(true,true)=="win_tidy"and E.outcome(true,false)=="win")
		assert(E.outcome(false,false,"Overflow")=="overflow"and E.outcome(false,false,"Bank pair incomplete")=="incomplete")
		local board={};E.started(board,{heat="hard",templateId="bank_pair"})
		local q=E.abandoned(board,7,"left")
		assert(#q==1 and q[1].name=="DeckRoundQuit"and q[1].value==7 and q[1].fields[3]=="left"and board.deckLastOutcome=="quit")
		local b2={};E.started(b2,{heat="hard",templateId="bank_pair"})
		assert(#E.abandoned(b2,0,"restart")==0,"no drop, no quit")
		assert(#E.abandoned({},5,"restart")==0,"no round, nothing")
	end)

	test("session end and buckets; junk never escapes into a field",function()
		local board={};E.started(board,{heat="easy",templateId="creek_crossing"})
		E.ended(board,{heat="easy",success=false,reason="Overflow"})
		local last=E.sessionEnd(board.deckFinished,board.deckLastOutcome,board.deckLastHeat)
		assert(last.name=="DeckSessionEnd"and last.value==1 and last.fields[1]=="overflow"and last.fields[2]=="easy"and last.fields[3]=="1")
		local none=E.sessionEnd(0,nil,nil);assert(none.fields[1]=="none"and none.fields[2]=="none"and none.fields[3]=="0")
		assert(E.dropsBucket(3)=="1-6"and E.dropsBucket(12)=="7-12"and E.dropsBucket(20)=="19-23"and E.dropsBucket(36)=="24+")
		assert(E.roundsBucket(4)=="3-5"and E.roundsBucket(40)=="11+")
		local odd=E.start({heat="lava",templateId=string.rep("x",80),round=0})
		assert(odd.fields[1]=="medium"and #odd.fields[2]<=24 and odd.value==1)
	end)

	return {passed=#cases,cases=cases}
end
