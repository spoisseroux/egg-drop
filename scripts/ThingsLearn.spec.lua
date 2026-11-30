-- Things to do's learn rows (beta 44: artifacts/qa-2026-11-28-beta44/ONBOARD-SIMPLIFY-BRIEF.md section 4, ARCH-REVIEW-SIMPLIFY
-- 9 and 11; Spencer's notes 13, 14 and 24): Customize, Dress up, Finish quests, the book and Deck style, each ticked from a
-- latch or a saved fact (never a client-only latch), the done ones below the undone ones with their button kept; no
-- learn rows without `teach`; no Play Den row; the Show me ring's way through the pet screen; the window focus rule.
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.ThingsLearn)(PlayerScripts.Client).
return function(client)
	local Page=require(client.ThingsPage)
	local Wiring=require(client.TeachWiring)
	local Focus=require(client.WindowFocus)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Teach=require(Shared.TeachMarks)
	local Coach=require(Shared.CoachMarks)
	local UICopy=require(Shared.UICopy)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function ids(rows)local out={};for _,r in ipairs(rows)do table.insert(out,r.id)end;return table.concat(out,",")end

	test("ticks: each from its latch or saved fact (ARCH-REVIEW-SIMPLIFY 9)",function()
		local none=Page.learn({},{})
		for _,id in ipairs(Page.LearnOrder)do assert(none[id].done==false,id)end
		assert(Page.learn({teachMask=Teach.with(0,"dress")}).customize.done,"lesson A's latch")
		assert(Page.learn({petHues={pip={main={rose=1}}}}).customize.done,"paint on a pet")
		assert(Page.learn({},{teachMask=Teach.with(0,"dress")}).customize.done,"this session's latch")
		assert(Page.learn({petWearables={pip={equipped={hat="beret"}}}}).dress.done,"a wearable saved as equipped")
		assert(not Page.learn({petWearables={pip={equipped={}}},teachMask=Teach.with(0,"wardrobe")}).dress.done,"never the client-only wardrobe latch")
		assert(Page.learn({coachMask=Coach.bit("questDone")}).quests.done and Page.learn({lastQuestClaim={id="q"}}).quests.done)
		assert(Page.learn({},{coachMask=Coach.bit("book")}).book.done and Page.learn({coachMask=Coach.bit("style")}).style.done)
		local q=Page.learn({quests={daily={{ready=true},{claimed=true},{ready=false}}}}).quests
		assert(q.count==2 and q.total==3,"2/3 today")
		local s=Page.learn({faceplates={}}).style;assert(s.owned==0 and s.total>0)
		assert(Page.learn({teachMask=Teach.with(0,"stats")}).stats.done and Page.learn({},{teachMask=Teach.with(0,"stats")}).stats.done,
			"beta 46 note 13: the `stats` latch (the panel opened), saved or this session's")
	end)

	test("rows: in the brief's order after the deck, the done ones below the undone; none without teach; no den",function()
		local learn=Page.learn({})
		local rows=Page.rows({learn=learn,park=true})
		assert(ids(rows)=="deck,customize,dress,stats,quests,book,style,park","the order: "..ids(rows))
		learn.customize.done=true;learn.book.done=true
		rows=Page.rows({learn=learn,park=true})
		assert(ids(rows)=="deck,dress,stats,quests,style,customize,book,park","ticked ones drop: "..ids(rows))
		for _,r in ipairs(rows)do if r.id=="stats"then assert(r.button==UICopy.get("things.show")and r.name~=nil and r.icon=="bars","Show me")end end
		for _,r in ipairs(rows)do
			if r.id=="customize"then assert(r.tick==true and r.button~=nil,"ticked, button kept")end
			if r.id=="dress"then assert(r.tick==false)end
		end
		assert(ids(Page.rows({park=true}))=="deck,park","teach off (no learn facts): as built")
		assert(not string.find(ids(Page.rows({den=true,learn=learn})),"den"),"note 24: no Play Den row")
		local gift=Page.rows({gift="paint",learn=learn});assert(gift[1].id=="gift"and gift[2].id=="deck","a waiting gift still leads")
		local dash=Page.rows({learn=learn,dash={phase="idle"}});assert(dash[#dash].id=="dash","the race stays last")
	end)

	test("Show me (ARCH-REVIEW-SIMPLIFY 11): Customize first, then the Colour tab; the Dress up row opens the Wardrobe itself",function()
		assert(Wiring.showTarget("customize",{hueOpen=false})=="dressUp")
		assert(Wiring.showTarget("customize",{hueOpen=true,tab="finish"})=="tab")
		assert(Wiring.showTarget("customize",{hueOpen=true,tab="hue"})=="tab","the Colour tab is first: ringed a moment (ColourSeen)")
		-- beta 60 row 8: no Dress up ring and no Outfit tab; the row's button opens the Wardrobe (things.act)
		assert(not Wiring.ShowKinds.dress and Wiring.showTarget("dress",{hueOpen=false})=="done")
		local w=Wiring.new({lessons={read=function()return{on=true,graduated=false,latched={}}end},teach=function()return true end,
			clientUI={},roomView={},board={GetAttribute=function()return "Room"end},attr=function()return nil end,text=function(k)return k end,
			live=function()return false end,focused=function()return true end})
		assert(not w:showMe("dress"),"no Show me ring for Dress up")
		for _,r in ipairs(Page.rows({learn=Page.learn({})}))do
			if r.id=="dress"then assert(r.button==UICopy.get("things.open"),"Dress up: Open (the Wardrobe)")end
		end
		assert(Wiring.ShowFor==12 and Wiring.AllSetAfter==.6)
		assert(Wiring.showTarget("stats",{})=="stats"and Wiring.showTarget("stats",{statsOpen=true})=="done","beta 46 note 13: Stats until the panel opens")
	end)

	test("beta 46 note 13: Show me Stats rings the pet screen's Stats button, ends when the panel opens, and the panel latches `stats`",function()
		local statsOpen=false
		local button={Name="StatsButton"}
		local latched={}
		local shown
		local pointer={show=function(_,node,words,opts)shown={node=node,words=words,opts=opts}return true end,hide=function()shown=nil end,step=function()end}
		local w=Wiring.new({lessons={read=function()return{on=true,graduated=false,latched={}}end,latch=function(_,id)table.insert(latched,id);return true end},
			teach=function()return true end,clientUI={stats={isOpen=function()return statsOpen end},deck=nil},
			roomView={focusing=true,focusUI={statsButton=button}},board={GetAttribute=function()return "Room"end},attr=function()return nil end,
			text=function(key)return key end,live=function(node)return node~=nil end,showPointer=pointer,focused=function()return true end})
		assert(w:showMe("stats")and not w:showMe("park"))
		w:stepShow(.1);assert(shown and shown.node==button and shown.words=="teach.stats"and shown.opts.glyph=="Y","the Stats button ringed")
		statsOpen=true;w:stepShow(.1);assert(shown==nil and w.show==nil,"the panel open: done")
		pcall(w.step,w,1,.1);assert(table.find(latched,"stats"),"the panel open latches `stats`")
		local n=#latched;pcall(w.step,w,2,.1);assert(#latched==n,"once")
	end)

	test("the window's focus (note 13): lost on release, back on focus or any input",function()
		assert(Focus.after(true,"lost")==false and Focus.after(false,"gained")==true and Focus.after(false,"input")==true)
		assert(Focus.after(false,"other")==false and Focus.after(true,"other")==true)
		-- beta 46 notes 1 and 15: the mouse moving, its wheel or a stick count as input too; a key's change does not
		assert(Focus.moved({UserInputType={Name="MouseMovement"},KeyCode={Name="Unknown"}})and Focus.moved({UserInputType={Name="MouseWheel"}}))
		assert(Focus.moved({UserInputType={Name="Gamepad1"},KeyCode={Name="Thumbstick1"}})and not Focus.moved({UserInputType={Name="Keyboard"},KeyCode={Name="W"}}))
		assert(not Focus.moved(nil))
	end)

	return{passed=#cases,cases=cases}
end
