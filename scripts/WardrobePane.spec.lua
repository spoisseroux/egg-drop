-- Beta (60) note 5: the Wardrobe's preview pane top-down (WardrobePaneLayout). From the well: the colour row, the name
-- with its chip, the note and status (or the level line and its bar), the button pinned to the foot with Clear or more
-- above it; nothing overlaps the button at any phone size; a short pane gives way (tight lines, the colour's name, the
-- note) before the well drops under its floor; the name takes the room beside its chip.
-- Offline: scripts/run_dash_server_specs.py (client). Studio: require(PlayerScripts.Client.ZZSpecs.WardrobePane)(Client).
return function(client,offline)
	local Layout=require(client.WardrobePaneLayout)
	local Row=require(client.SwatchRow)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	local function check(p,pw,ph,compact,row,label)
		local function say(what)return label.." "..what end
		assert(p.well.y==p.pad and p.well.h>=Layout.WellFloor,say("well"))
		local y=p.well.y+p.well.h
		if row then
			assert(p.row and p.row.y==y+Row.Above,say("the row under the well"))
			y=p.row.y+Row.Size+(if p.row.name then Row.NameGap+Row.nameHeight(compact)else 0)
		else assert(p.row==nil,say("no row"))end
		assert(p.name.y>=y,say("the name under the row"))
		assert(p.lines.note>=p.name.y+p.name.h,say("the note under the name"))
		assert(p.lines.status>=p.lines.note+p.lines.noteH,say("the status under the note"))
		local foot=p.action.y
		assert(foot+p.action.h==ph-p.pad,say("the button pinned to the foot"))
		assert(p.lines.status+p.lines.statusH+Layout.Clear<=foot,say("an unlocked item's words clear of the button"))
		local l=p.locked
		assert(l.status>=p.name.y+p.name.h and l.bar==l.status+l.statusH+Layout.BarGap,say("the level line, then its bar"))
		assert(l.bar+Layout.Bar+Layout.Clear<=foot,say("the bar clear of the button: "..(l.bar+Layout.Bar).." vs "..foot))
		if l.note then assert(l.status>=p.lines.note+p.lines.noteH,say("under the note when it stays"))end
		local lines,note=Layout.lines(p,{})
		assert(lines.status==l.status and note==l.note,say("Layout.lines: locked"))
		lines,note=Layout.lines(p,nil)
		assert(lines==p.lines and note==p.note,say("Layout.lines: unlocked"))
	end

	test("every phone pane: top-down, the button at the foot, nothing on it",function()
		for _,pw in ipairs({200,232})do
			for ph=230,560,3 do
				for _,row in ipairs({true,false})do
					local p=Layout.plan(pw,ph,true,{row=row})
					check(p,pw,ph,true,row,pw.."x"..ph..(if row then " closet" else ""))
				end
			end
		end
		check(Layout.plan(328,404,false,{row=true}),328,404,false,true,"regular closet")
		check(Layout.plan(328,404,false,{row=false}),328,404,false,false,"regular")
	end)

	test("the beta (60) phone (232 x 259 closet): the well keeps 72+, the colour's name gives way, the lines stay",function()
		local p=Layout.plan(232,259,true,{row=true})
		assert(p.well.h>=72,"well "..p.well.h)
		assert(p.tight and p.row.name==false and p.note,"tight lines, no colour name, the note kept")
		-- Before: the well's 80 floor put the name at 168 and the button at 199 (the stack ran past the foot).
		assert(p.lines.status+p.lines.statusH+Layout.Clear<=p.action.y)
	end)

	test("a roomy pane keeps everything and the leftover sits above the button, not in the well past its cap",function()
		local p=Layout.plan(232,560,true,{row=true})
		assert(not p.tight and p.row.name and p.note and p.locked.note,"nothing given up")
		assert(p.well.h==math.floor(p.width*Layout.WellShare),"the well stops at its share")
		assert(p.action.y-(p.lines.status+p.lines.statusH)>Layout.Clear,"room above the button")
		-- The regular pane is unchanged in what it shows.
		local r=Layout.plan(328,404,false,{row=true})
		assert(not r.tight and r.row.name and r.note and r.well.h>=120 and r.action.h==56)
	end)

	test("the name takes the room beside its chip and shrinks a little before it truncates",function()
		local p=Layout.plan(232,300,true,{row=true})
		local function measure(text,size)return #text*size*.5 end
		local w,size=Layout.nameFit(p,66,"Rose Pom Beanie",measure)
		assert(w==p.width-66-Layout.ChipGap and w>112,"wider than the old fixed 112: "..w)
		assert(measure("Rose Pom Beanie",size)<=w and size<=p.name.size and size>=p.name.size-4)
		local full=Layout.nameFit(p,0,"None",measure)
		assert(full==p.width,"no chip: the whole width")
		local _,small=Layout.nameFit(p,66,string.rep("W",60),measure)
		assert(small==p.name.size-4,"a name that never fits: the smallest size, then it truncates")
	end)

	return{passed=#cases,cases=cases}
end
