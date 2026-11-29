-- Things to do: which line is due, every gate, the caps, veterans and "once" (ThingsTips, CoachMarks), and the page's rows and
-- layout (ThingsPage). Pure: no instances, no writes.
-- Usage (Client): require(PlayerScripts.Client.ZZSpecs.ThingsTips)(PlayerScripts.Client)
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Coach=require(Shared.CoachMarks)
	local UICopy=require(Shared.UICopy)
	local Notices=require(client.NoticeCards)
	local Tips=require(client.ThingsTips)
	local Page=require(client.ThingsPage)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function with(base,t)local c=table.clone(base);for k,v in pairs(t or {})do c[k]=v end;return c end
	local GATE={on=true,mode="Room",canRoam=true,idleFor=5,awayFor=0,roomFor=5,windowActive=true,railEmpty=true,parkPending=0,action="idle"}
	local toured=Coach.with(0,"gardenIntro")
	local CTX={mask=toured,seen={},totalWins=1,owned=1,firstEgg=true,dashOn=false,raced=false,playDates=0,returning=false,now=1000,gate=GATE}
	test("the park line: a new player, after the tour and the first egg, who has not been there",function()
		local id,copy=Tips.due(CTX);assert(id=="parkInvite"and copy=="parkInvite")
		assert(Tips.due(with(CTX,{mask=0}))==nil,"not before the tour")
		assert(Tips.due(with(CTX,{firstEgg=false}))==nil,"not before the first egg")
		assert(Tips.due(with(CTX,{owned=0}))==nil,"not before the first pet")
		assert(Tips.due(with(CTX,{mask=Coach.with(toured,"park")}))==nil and Tips.due(with(CTX,{seen={park=true}}))==nil,"not once they have been")
		assert(Tips.due(with(CTX,{totalWins=Coach.VeteranWins}))==nil,"never a veteran")
		assert(Tips.due(with(CTX,{mask=Coach.with(toured,"parkInvite")}))==nil and Tips.due(with(CTX,{seen={parkInvite=true}}))==nil,"once")
	end)
	local DASH=with(CTX,{mask=Coach.with(toured,"park"),dashOn=true})
	test("the race line: after a play date, or at once for a returning player, veterans too; never both, never once raced",function()
		assert(Tips.due(DASH)==nil,"a new player plays in the park first")
		local id,copy=Tips.due(with(DASH,{playDates=1}));assert(id=="dashIntro"and copy=="dashIntro")
		id,copy=Tips.due(with(DASH,{returning=true}));assert(id=="dashIntro"and copy=="dashNew")
		id,copy=Tips.due(with(DASH,{returning=true,totalWins=50,mask=0}));assert(id=="dashIntro"and copy=="dashNew","a veteran from before the tour")
		assert(Tips.due(with(DASH,{returning=true,dashOn=false}))==nil,"only while the race is on")
		assert(Tips.due(with(DASH,{returning=true,raced=true}))==nil)
		assert(Tips.due(with(DASH,{returning=true,mask=Coach.with(DASH.mask,"dashSeen")}))==nil,"raced in another session: the saved mark")
		assert(Tips.due(with(DASH,{returning=true,mask=Coach.with(DASH.mask,"dashIntro")}))==nil,"one bit: the other wording never follows")
		assert(Tips.due(with(DASH,{returning=true,playDates=3,seen={dashIntro=true}}))==nil)
		assert(Tips.returning({coachMask=toured,totalWins=0})and Tips.returning({coachMask=0,totalWins=Coach.VeteranWins})and not Tips.returning({coachMask=0,totalWins=2})and not Tips.returning(nil))
	end)
	local FINDS=with(CTX,{mask=Coach.with(toured,"park"),findsNear=true})
	test("tip 3, the finds line: once ever, the first time a find sparkles near; veterans too; after the park and race lines",function()
		local id,copy=Tips.due(FINDS);assert(id=="findsIntro"and copy=="findsIntro")
		assert(Tips.due(with(FINDS,{findsNear=false}))==nil and Tips.due(with(CTX,{mask=FINDS.mask}))==nil,"only with a find near")
		assert(Tips.due(with(FINDS,{totalWins=50,mask=0}))=="findsIntro","a veteran from before the tour")
		assert(Tips.due(with(FINDS,{mask=Coach.with(FINDS.mask,"findsIntro")}))==nil and Tips.due(with(FINDS,{seen={findsIntro=true}}))==nil,"once")
		assert(Tips.due(with(FINDS,{firstEgg=false}))==nil and Tips.due(with(FINDS,{owned=0}))==nil,"after the first egg, as the others")
		assert(Tips.due(with(FINDS,{shown=2}))==nil and Tips.due(with(FINDS,{shown=1,lastAt=900}))==nil,"the caps")
		assert(Tips.due(with(FINDS,{mask=toured}))=="parkInvite","the park line first")
		assert(Tips.due(with(FINDS,{dashOn=true,returning=true}))=="dashIntro","the race line first")
		for reason,change in pairs({menu={modal=true},race={engaged=true},petting={petting=true},moving={idleFor=.3},rail={railEmpty=false},roam={mode="Board"}})do
			assert(Tips.due(with(FINDS,{gate=with(GATE,change)}))==nil,reason)
		end
		assert(Coach.Gated.findsIntro=="tips")
	end)
	test("every gate holds a line back, and gives its reason",function()
		for reason,change in pairs({off={on=false},roam={canRoam=false},reveal={revealPending=true},menu={modal=true},hatch={hatch=true},card={card=true},tour={tour=true},
			greeting={greeting=true},race={engaged=true},care={care=true},petting={petting=true},purchase={purchase=true},away={awayFor=20},moving={idleFor=.3},
			settling={roomFor=1},rail={railEmpty=false}})do
			assert(Tips.blocked(with(GATE,change))==reason,reason);assert(Tips.due(with(CTX,{gate=with(GATE,change)}))==nil,reason)
		end
		assert(Tips.blocked(with(GATE,{mode="Board"}))=="roam"and Tips.blocked(with(GATE,{windowActive=false}))=="away"and Tips.blocked(nil)=="off")
		assert(Tips.blocked(with(GATE,{parkPending=1}))=="playDate")
		for _,action in ipairs({"parkApproach","parkSwing","parkCheer"})do assert(Tips.blocked(with(GATE,{action=action}))=="playDate",action)end
		assert(Tips.blocked(GATE)==nil)
	end)
	test("a waiting line lets its place on the rail and the settle time go, a shown one walking too; nothing else",function()
		assert(Tips.blocked(with(GATE,{railEmpty=false,roomFor=0}),"queued")==nil and Tips.blocked(with(GATE,{idleFor=0}),"queued")=="moving")
		assert(Tips.blocked(with(GATE,{railEmpty=false,roomFor=0,idleFor=0}),"shown")==nil)
		for reason,change in pairs({roam={mode="Board"},menu={modal=true},race={engaged=true},playDate={action="parkDig"},purchase={purchase=true},off={on=false},away={windowActive=false}})do
			assert(Tips.blocked(with(GATE,change),"shown")==reason and Tips.blocked(with(GATE,change),"queued")==reason,reason)
		end
	end)
	test("caps: two a session, five minutes apart",function()
		assert(Tips.Max==2 and Tips.Gap==300)
		assert(Tips.due(with(CTX,{shown=2}))==nil and Tips.due(with(CTX,{shown=1}))=="parkInvite")
		assert(Tips.due(with(CTX,{shown=1,lastAt=701}))==nil and Tips.due(with(CTX,{shown=1,lastAt=700}))=="parkInvite")
	end)
	test("bits 11 to 14 are appended, fit the saved range and older ones are kept",function()
		assert(Coach.Bits.parkInvite==11 and Coach.Bits.dashIntro==12 and Coach.Bits.dashSeen==13 and Coach.Bits.findsIntro==14)
		local mask=0
		for _,id in ipairs(Coach.Order)do mask=Coach.with(mask,id)end
		assert(Coach.integer(mask)and mask==2^#Coach.Order-1 and #Coach.Order>=15 and Coach.valid({coachMask=mask}),"every bit up to the last appended one")
		assert(not Coach.validId("nope")and Coach.validId("dashSeen")and Coach.validId("findsIntro"))
	end)
	test("lines: a notice with Show me each, short titles, no Stars, nothing left to fill",function()
		for _,id in ipairs({"parkInvite","dashIntro","dashNew","findsIntro"})do
			assert(Notices.go(id).target=="show"and Notices.go(id).text==UICopy.get("things.show"),id)
			local text=Notices.title(id)
			assert(#string.split(text," ")<=4)
			for _,card in ipairs(Notices.cards(id,{pet="Bear"}))do text..=" "..card.line;assert(#card.line<=60,card.line)end
			assert(not string.find(text,"Star",1,true)and not string.find(text,"{",1,true),text)
		end
	end)
	test("rows: what is open now, live counts, and Stars only with the prizes on",function()
		local rows=Page.rows({})
		assert(#rows==1 and rows[1].id=="deck"and rows[1].help==nil)
		rows=Page.rows({park=true,playDate={count=2,target=3}});assert(#rows==2 and rows[2].line==UICopy.get("park.playDate",{count=2,target=3}))
		rows=Page.rows({park=true,playDate={count=9,target=3}});assert(rows[2].line==UICopy.get("park.playDate",{count=3,target=3}))
		rows=Page.rows({park=true});assert(rows[2].line==UICopy.get("park.playDate",{count=0,target=3}))
		local function dash(phase,count,extra)return Page.rows(with({park=true,dash={phase=phase,count=count}},extra))[3]end
		assert(dash("gather",3).line==UICopy.get("things.dash.gather",{count=3})and dash("live").line==UICopy.get("things.dash.live")and dash("idle").line==UICopy.get("things.dash.idle"))
		local saved={paid=2,limit=5}
		assert(dash("idle",0,{saved=saved}).line==UICopy.get("things.dash.idle"),"prizes off")
		assert(dash("idle",0,{saved=saved,prizes=true}).line==UICopy.get("things.dash.prizes",{done=2,total=5}))
		assert(dash("idle",0,{prizes=true}).line==UICopy.get("things.dash.idle"))
		assert(dash("idle",0,{new=true}).new and not dash("idle").new)
		for _,row in ipairs(Page.rows({park=true,playDate={count=1,target=3},dash={phase="idle"},saved=saved}))do assert(not string.find(row.name..row.line..row.button,"Stars",1,true)and not string.find(row.line,"★",1,true),row.id)end
	end)
	test("the finds row: only with finds on, before the race (which stays last), and how many wait",function()
		local function ids(rows)local out={};for _,row in ipairs(rows)do table.insert(out,row.id)end;return table.concat(out,",")end
		assert(ids(Page.rows({park=true,dash={phase="idle"}}))=="deck,park,dash","off: no row")
		local rows=Page.rows({park=true,finds={waiting=2,count=3,limit=12},dash={phase="idle"},new=true})
		assert(ids(rows)=="deck,park,finds,dash"and rows[#rows].id=="dash"and rows[#rows].new,"before the race")
		assert(ids(Page.rows({finds={waiting=0}}))=="deck,finds")
		local function line(finds)return Page.rows({finds=finds})[2].line end
		assert(line({waiting=2,count=3,limit=12})==UICopy.get("things.finds.waiting",{count=2}))
		assert(line({waiting=1,count=0,limit=12})==UICopy.get("things.finds.one"))
		assert(line({waiting=0,count=5,limit=12})==UICopy.get("things.finds.later")and line({waiting=0})==UICopy.get("things.finds.later"))
		assert(line({waiting=0,count=12,limit=12})==UICopy.get("things.finds.done")and line({waiting=0,count=13,limit=12})==UICopy.get("things.finds.done"))
		assert(line({waiting="junk",count={},limit=nil})==UICopy.get("things.finds.later"),"junk reads as nothing waiting")
		local finds=Page.rows({finds={waiting=3}})[2]
		assert(finds.button==UICopy.get("things.show")and finds.help==nil and finds.name==UICopy.get("things.finds.name"))
		for _,key in ipairs({"things.finds.name","things.finds.waiting","things.finds.one","things.finds.later","things.finds.done","finds.name","finds.gain"})do
			local text=UICopy.get(key,{count=3});assert(text~=key and #text<=60 and not string.find(text,"Star",1,true),key)
		end
	end)
	test("layout: rows and 44 px buttons inside every page, apart from each other",function()
		for _,case in ipairs({{568,250,true},{667,300,true},{844,312,true},{812,294,true},{848,608,false}})do
			for count=1,4 do
				local W,H,phone=case[1],case[2],case[3]
				local L=Page.layout(W,H,phone,count)
				local label=W.."x"..H.." "..count
				local s=L.scroll
				-- up to three rows never scroll (two on the 250 px phone sheet, where three cards at RowMin do not fit)
				local fits=if phone and H<260 then 2 else 3
				assert(count<=fits and s==nil or count>fits,label.." up to "..fits.." rows never scroll")
				if s then assert(s.y>=(if phone then 64 else 84)and s.y+s.h<=H-(if phone then 20 else 60)and s.canvas>s.h,label.." the window")end
				for i,r in ipairs(L.rows)do
					if s then assert(r.x>=0 and r.x+r.w<=W and r.y>=0 and r.y+r.h<=s.canvas,label.." row in the canvas "..i)
					else assert(r.x>=0 and r.x+r.w<=W and r.y>=(if phone then 64 else 84)and r.y+r.h<=H-(if phone then 20 else 60),label.." row "..i)end
					local above=L.rows[i-L.cols]
					if above then assert(r.y-(above.y+above.h)>=6,label.." gap")end
				end
				local h=L.rows[1].h
				for _,b in ipairs({L.go,L.help})do assert(b.w>=44 and b.h>=44 and b.y>=0 and b.y+b.h<=h and b.x>=0 and b.x+b.w<=L.rows[1].w,label.." button")end
				assert(L.help.x+L.help.w<L.go.x and L.name.x+L.name.w<L.help.x and L.name.w>=140 and L.name.y>=0 and L.line.y+L.line.h<=h,label.." text")
				assert(L.pad+L.disc<L.name.x and L.disc<=h)
			end
		end
	end)
	test("beta 49 note 5: every card is roomy (76-104 px desktop, 60-76 phone) at any count; button, ? and disc centred, not full height",function()
		for _,case in ipairs({{568,250,true},{667,300,true},{844,312,true},{812,294,true},{848,608,false},{1180,608,false}})do
			for _,count in ipairs({1,3,5,8,10,14})do
				local W,H,phone=case[1],case[2],case[3]
				local L=Page.layout(W,H,phone,count)
				local label=W.."x"..H.." "..count
				local h=L.rows[1].h
				local lo,hi=if phone then 60 else 76,if phone then 76 else 104
				assert(h>=lo and h<=hi,label.." card height "..h)
				for _,r in ipairs(L.rows)do assert(r.h==h,label.." one height for every card")end
				local gap=L.gap
				for i=1+L.cols,count do assert(L.rows[i].y-(L.rows[i-L.cols].y+h)==gap,label.." even gaps")end
				-- the buttons: Hit tall (a touch target), centred as drawn (face and ledge, within 1 px), at most 3/4 of the
				-- card, room above and below (beta 50: 5 px round a 50 px drawn key on the 60 px phone card; it was 8 over the
				-- face and 2 under its ledge)
				for _,b in ipairs({L.go,L.help})do
					local above,below=b.y,h-(b.y+b.h+b.ledge)
					assert(b.h==Page.Hit and math.abs(above-below)<=1 and b.h<=h*.75 and above>=5 and below>=5,label.." button centred "..above.."/"..below)
				end
				-- the disc centred as the card draws it, with room round it
				local dy=math.floor((h-L.disc)/2)
				assert(math.abs(dy-(h-dy-L.disc))<=1 and dy>=10,label.." disc centred")
				-- title and line: their sizes fit their boxes, the pair centred with breathing room, the line under the title
				assert(L.name.h>=L.nameSize and L.line.h>=L.lineSize,label.." text boxes hold their sizes")
				local top,bottom=L.name.y,h-(L.line.y+L.line.h)
				assert(L.line.y>=L.name.y+L.name.h and top>=8 and bottom>=8 and math.abs(top-bottom)<=1,label.." text centred "..top.."/"..bottom)
				-- a list longer than the page scrolls instead of squeezing
				local lines=math.ceil(count/L.cols)
				if L.scroll then assert(L.scroll.canvas==lines*h+(lines-1)*gap and L.scroll.h<L.scroll.canvas,label.." scrolls")end
			end
		end
		-- the beta 49 shot: ten rows on the desktop panel scroll at the roomy height (they were squeezed to Hit + 2 = 46)
		local L=Page.layout(848,608,false,10)
		assert(L.rows[1].h>=76)
		L=Page.layout(568,250,true,10)
		assert(L.cols==1 and L.scroll and L.rows[1].h>=60)
	end)
	test("beta 50 note 6: the green key is centred as drawn, its face up by half its ledge (the ? too)",function()
		assert(Page.Ledge.go==6 and Page.Ledge.help==3,"DeckKit's primary ledge and a compact secondary's")
		for _,case in ipairs({{844,312,true,4},{568,250,true,3},{848,608,false,3},{848,608,false,10},{375,600,true,5}})do
			local L=Page.layout(case[1],case[2],case[3],case[4])
			local h=L.rows[1].h
			for _,b in ipairs({L.go,L.help})do
				local faceMiddle=b.y+b.h/2
				assert(faceMiddle<h/2 and h/2-faceMiddle<=b.ledge/2+1,"the face sits above the middle by about half the ledge")
				local above,below=b.y,h-(b.y+b.h+b.ledge)
				assert(math.abs(above-below)<=1,"the drawn key: as much card above as below")
			end
			-- the disc and the text block have no ledge: centred on the card
			local dy=math.floor((h-L.disc)/2);assert(math.abs(dy-(h-dy-L.disc))<=1)
			assert(math.abs(L.name.y-(h-L.line.y-L.line.h))<=1)
		end
	end)
	test("beta 50 note 7: two columns where they fit (content >= 720, columns >= 340), one below",function()
		assert(Page.columns(719,14)==1 and Page.columns(720,14)==2 and Page.columns(694,14)==1 and Page.columns(800,14)==2 and Page.columns(681,0)==1 and Page.columns(740,6)==2 and Page.columns(335,6)==1)
		for _,case in ipairs({{848,608,false,2},{844,312,true,2},{812,294,true,2},{667,300,true,1},{568,250,true,1}})do
			local W,H,phone,cols=case[1],case[2],case[3],case[4]
			for _,count in ipairs({1,2,3,4,5,8,11})do
				local L=Page.layout(W,H,phone,count)
				local label=W.."x"..H.." "..count
				assert(L.cols==cols,label.." columns "..L.cols)
				local one=Page.layout(600,H,phone,math.ceil(count/cols)) -- a one-column page with as many rows
				assert(one.cols==1)
				local h,w=L.rows[1].h,L.rows[1].w
				assert(h==one.rows[1].h,label.." the same card height as a page of as many rows")
				for i,r in ipairs(L.rows)do
					assert(r.h==h and r.w==w,label.." one size")
					assert(r.col==(i-1)%cols+1 and r.line==math.floor((i-1)/cols)+1,label.." row-major "..i)
					if cols==2 then assert(w>=Page.ColumnMin,label.." column width")end
					if r.col==2 then
						local left=L.rows[i-1]
						assert(r.y==left.y and r.x-(left.x+left.w)==L.gap,label.." the gap across is the gap down")
						assert(r.x+r.w<=W-(if phone then 20 else 24),label.." inside the page")
					end
				end
				-- the text stops before the ? and the key; with no ? it runs to the key
				assert(L.name.x+L.name.w<L.help.x and L.help.x+L.help.w<L.go.x and L.go.x+L.go.w<=w,label.." parts in order")
				assert(L.wide==L.go.x-8-L.name.x and L.wide>L.name.w and L.name.w>=140,label.." text room")
				-- the wrapped arrangement: title over two lines, centred with room, inside the card
				local wn,wl=L.wrap.name,L.wrap.line
				assert(wl.y>=wn.y+wn.h and wl.h>=2*L.lineSize and wn.y>=4 and h-(wl.y+wl.h)>=4 and math.abs(wn.y-(h-wl.y-wl.h))<=1,label.." wrap")
			end
		end
		-- two columns take a narrower key than one (176 desktop, 112 phone)
		assert(Page.layout(848,608,false,4).go.w<176 and Page.layout(844,312,true,4).go.w<112 and Page.layout(667,300,true,4).go.w==112)
	end)
	test("beta 50: the text boxes, the line wrapping only when it does not fit, and running to the key without a ?",function()
		local L=Page.layout(848,608,false,6)
		local t=Page.textFor(L,true,50);assert(not t.wrap and t.name.w==L.name.w and t.line.y==L.line.y and t.line.h==L.line.h)
		t=Page.textFor(L,false,50);assert(not t.wrap and t.name.w==L.wide and t.line.w==L.wide)
		t=Page.textFor(L,true,L.name.w+1);assert(t.wrap and t.line.y==L.wrap.line.y and t.line.h==L.wrap.line.h and t.name.y==L.wrap.name.y)
		t=Page.textFor(L,false,L.name.w+1);assert(not t.wrap,"no ?: the line has the wide box")
		assert(Page.textFor(L,false,nil).wrap==false)
	end)
	test("beta 50: focus on the grid, row-major; up/down keep the column, left/right walk the parts across",function()
		local asks={[2]=true,[5]=true}
		local function has(i)return asks[i]==true end
		local function go(index,part,action,cols,count)
			local at=Page.navigate({index=index,part=part},action,cols,count or 5,has)
			return if at then at.index..":"..at.part else "nil"
		end
		-- two columns, five cards: 1 2 / 3 4 / 5
		assert(go(1,2,"right",2)=="2:1","right into the next card lands on its ? first")
		assert(go(2,1,"right",2)=="2:2" and go(2,2,"right",2)=="nil","the right edge")
		assert(go(2,2,"left",2)=="2:1" and go(2,1,"left",2)=="1:2" and go(1,2,"left",2)=="nil","left back across")
		assert(go(1,2,"down",2)=="3:2" and go(3,2,"down",2)=="5:2" and go(5,2,"down",2)=="nil","down a column")
		assert(go(2,1,"down",2)=="4:2","no ? below: the key")
		assert(go(4,2,"down",2)=="5:2","the odd last row: down from above its empty slot")
		assert(go(5,2,"up",2)=="3:2" and go(4,2,"up",2)=="2:2" and go(2,2,"up",2)=="nil" and go(1,2,"up",2)=="nil","up")
		assert(go(3,2,"right",2)=="4:2" and go(5,2,"right",2)=="nil","no card to the right of the last")
		assert(go(3,2,"down",2,4)=="nil","an even count: nothing below the last row")
		-- one column: as before (left to the ?, right to the key, up and down a row)
		assert(go(1,2,"left",1)=="nil" and go(2,2,"left",1)=="2:1" and go(2,1,"right",1)=="2:2" and go(1,2,"right",1)=="nil")
		assert(go(1,2,"down",1)=="2:2" and go(2,1,"down",1)=="3:2" and go(4,2,"down",1)=="5:2" and go(5,2,"down",1)=="nil" and go(1,2,"up",1)=="nil")
		assert(go(1,2,"open",2)=="nil")
	end)
	return{passed=#cases,cases=cases}
end
