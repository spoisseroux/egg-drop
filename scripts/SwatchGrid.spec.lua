-- Beta 61 row 11 (qa-2026-11-30-beta61/LOOK-SWATCHES.md): the many-colour swatch selector's maths. The row wraps to at
-- most two rows (36 px, 10 apart, 10 between rows), then a "+N" chip in the last slot; order chosen, fresh, owned,
-- locked, the chosen always in the rows and the order kept while it is; 1, 5, 12 and 30 colours at Fable's phone and
-- desktop widths and the panes' real ones. The colour sheet: 5 / 7 columns of 44 px, 12 apart, grouped by family past
-- 20, a phone sheet at the foot no taller than 60% of the screen, a desktop popover above the row (below when it must),
-- opened on the chosen; a locked colour's line is its gate.
-- Offline: scripts/run_dash_server_specs.py (client). Studio: require(PlayerScripts.Client.ZZSpecs.SwatchGrid)(Client).
return function(client)
	local Row=require(client.SwatchRow)
	local Sheet=require(client.SwatchSheet)
	local C=require(game:GetService("ReplicatedStorage").Shared.ColourCatalog)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function entries(n,opts)
		opts=opts or {}
		local out={}
		for i=1,n do
			out[i]={id="c"..i,name="Colour "..i,color=Color3.new((i%7)/7,(i%5)/5,(i%3)/3),fresh=opts.fresh and opts.fresh[i]or false,
				locked=opts.locked and opts.locked[i]or false,family=opts.family and opts.family(i)or nil}
		end
		return out
	end
	local PHONE,DESKTOP=300,460 -- Fable's estimates
	local WARDROBE_PHONE,WARDROBE_DESKTOP=208,296 -- the closet pane's inner widths (232 and 328 px panes)

	test("perRow: Fable's 6 and 10, the closet panes' 4 and 6",function()
		assert(Row.perRow(PHONE)==6 and Row.perRow(DESKTOP)==10,Row.perRow(PHONE).." / "..Row.perRow(DESKTOP))
		assert(Row.perRow(WARDROBE_PHONE)==4 and Row.perRow(WARDROBE_DESKTOP)==6)
		assert(Row.perRow(10)==1,"at least one")
		assert(Row.RowStep==46 and Row.RowGap==10 and Row.Size==36 and Row.Gap==10 and Row.Hit==44,"sizes unchanged")
		assert(Row.rowsHeight(1)==36 and Row.rowsHeight(2)==82 and Row.height(false,2)==82+4+18 and Row.height(true)==36+4+16)
	end)
	test("Fable's table: 1, 5, 12, 30 colours at phone and desktop widths, two rows",function()
		local function plan(n,w)return Row.plan(n,w,2)end
		for _,w in ipairs({PHONE,DESKTOP})do
			local one=plan(1,w)
			assert(one.rows==1 and one.shown==1 and one.chip==0)
			assert(math.abs((one.xs[1]+Row.Size/2)-w/2)<=1,"one swatch, centred")
			local five=plan(5,w)
			assert(five.rows==1 and five.shown==5 and five.chip==0)
			assert(math.abs((five.xs[1]+five.xs[5]+Row.Size)/2-w/2)<=1,"one row, centred")
		end
		local p12,d12=plan(12,PHONE),plan(12,DESKTOP)
		assert(p12.rows==2 and p12.shown==12 and p12.chip==0 and p12.ys[7]==p12.ys[1]+Row.RowStep and p12.xs[7]==p12.xs[1],"phone: two rows of 6")
		assert(d12.rows==2 and d12.shown==12 and d12.chip==0 and d12.ys[11]>d12.ys[10]and d12.xs[11]==d12.xs[1],"desktop: 10 + 2, left-aligned")
		local p30,d30=plan(30,PHONE),plan(30,DESKTOP)
		assert(p30.rows==2 and p30.shown==11 and p30.chip==19 and p30.slots==12,"phone: 6, then 5 and +19")
		assert(d30.rows==2 and d30.shown==19 and d30.chip==11 and d30.slots==20,"desktop: 10, then 9 and +11")
		assert(Row.chipText(19)=="+19"and Row.chipLabel(19)=="19 more colours")
		-- the chip is the last slot of row 2
		assert(p30.ys[12]==p30.ys[1]+Row.RowStep and p30.xs[12]==p30.xs[6])
	end)
	test("every plan stays inside its strip (the chosen ring too) at every width, one or two rows",function()
		for _,rows in ipairs({1,2})do
			for w=60,520,7 do
				for _,n in ipairs({1,2,5,6,7,11,12,13,30,64})do
					local p=Row.plan(n,w,rows)
					assert(p.rows<=rows and p.slots==p.shown+(if p.chip>0 then 1 else 0)and p.shown+p.chip==n,"counts "..n.."@"..w)
					assert(p.slots<=p.perRow*rows)
					for i=1,p.slots do
						assert(p.xs[i]-Row.Edge>=0 and p.xs[i]+Row.Size+Row.Edge<=math.max(w,Row.Size+Row.Edge*2),("x %d of %d @%d"):format(i,n,w))
						assert(p.ys[i]-Row.Edge>=0 and p.ys[i]+Row.Size+Row.Edge<=Row.stripHeight(rows),"y inside the strip")
					end
					if p.chip>0 then assert(p.slots==p.perRow*rows,"the chip only when the rows are full")end
				end
			end
		end
		-- one row (a phone's Toys row): the chip in the last slot of row 1
		local toy=Row.plan(30,WARDROBE_PHONE,1)
		assert(toy.rows==1 and toy.shown==3 and toy.chip==27)
	end)
	test("order: chosen, fresh, owned, locked; kept while the chosen is in the rows, else the chosen comes forward",function()
		local list=entries(8,{fresh={[5]=true},locked={[2]=true,[7]=true}})
		local ordered=Row.order(list,"c4")
		local ids={};for i,e in ipairs(ordered)do ids[i]=e.id end
		assert(table.concat(ids,",")=="c4,c5,c1,c3,c6,c8,c2,c7",table.concat(ids,","))
		-- a tap on a swatch in the rows: the order stays
		local kept=Row.keepOrder(list,"c1",ids,5)
		local k={};for i,e in ipairs(kept)do k[i]=e.id end
		assert(table.concat(k,",")==table.concat(ids,","),"kept: "..table.concat(k,","))
		-- picked in the sheet (behind the chip): it comes to the front
		local moved=Row.keepOrder(list,"c8",ids,5)
		assert(moved[1].id=="c8","the chosen always shows")
		-- another set of ids: a fresh order
		assert(Row.keepOrder(entries(3),"c2",ids,5)[1].id=="c2")
		assert(Row.chosenIndex(ordered,"c4")==1)
		-- 30 colours, the chosen far down: first in the rows
		local many=entries(30)
		local p=Row.plan(30,PHONE,2)
		local o=Row.keepOrder(many,"c29",nil,p.shown)
		assert(o[1].id=="c29"and Row.chosenIndex(o,"c29")<=p.shown)
	end)
	test("the sheet: 5 / 7 columns of 44, 12 apart; grouped by family past 20; the chosen in view when it opens",function()
		assert(Sheet.columns(true)==5 and Sheet.columns(false)==7 and Sheet.Swatch==44 and Sheet.Gap==12)
		assert(Sheet.gridWidth(true)==5*44+4*12+10 and Sheet.gridWidth(false)==7*44+6*12+10)
		assert(Sheet.width(false,1280)==Sheet.gridWidth(false)+Sheet.Pad*2+Sheet.BarRoom,"desktop: the grid decides (seven 44s do not fit 360)")
		assert(Sheet.width(true,844)==Sheet.PhoneWidth and Sheet.width(true,300)==300,"phone: up to 420, never past the screen")
		local small=Sheet.groups(entries(20))
		assert(#small==1 and small[1].family==nil and #small[1].entries==20,"20: one group, no labels")
		local fam={"Blues","Reds","Greens"}
		local big=Sheet.groups(entries(30,{family=function(i)return fam[i%3+1]end}))
		assert(#big==3 and big[1].family=="Reds"and big[2].family=="Greens"and big[3].family=="Blues","in ColourCatalog.Families order")
		assert(#big[1].entries+#big[2].entries+#big[3].entries==30)
		local g=Sheet.grid(entries(30,{family=function(i)return fam[i%3+1]end}),true)
		local labels,swatches=0,0
		local seen={}
		for _,item in ipairs(g.items)do
			if item.kind=="label"then labels+=1 else
				swatches+=1
				local key=item.x..":"..item.y;assert(not seen[key],"overlap");seen[key]=true
				assert(item.x>=Sheet.Edge and item.x+Sheet.Swatch+Sheet.Edge<=Sheet.gridWidth(true),"inside the grid")
			end
		end
		assert(labels==3 and swatches==30 and g.height>0)
		local plain=Sheet.grid(entries(12),false)
		assert(plain.at.c8==plain.at.c1+Sheet.Swatch+Sheet.Gap and plain.at.c7==plain.at.c1,"7 a row on a desktop")
		-- opens on the chosen: its swatch inside the window, the scroll clamped
		local tall=Sheet.grid(entries(64),true)
		for _,id in ipairs({"c1","c30","c64"})do
			local y=Sheet.scrollTo(tall,id,180)
			assert(y>=0 and y<=tall.height-180 and tall.at[id]>=y and tall.at[id]+Sheet.Swatch<=y+180,id)
		end
		assert(Sheet.scrollTo(tall,"nope",180)==0)
		-- families from the colour when an entry names none: the catalogue's plainest rows land where they belong
		assert(Sheet.familyOf(Color3.new(1,1,1))=="Neutrals"and Sheet.familyOf(Color3.new(.9,.1,.1))=="Reds")
		assert(Sheet.familyOf(Color3.new(.1,.3,.9))=="Blues"and Sheet.familyOf(Color3.new(.2,.8,.2))=="Greens")
		assert(table.find(C.Families,Sheet.familyOf(Color3.new(.5,.3,.1))))
	end)
	test("the sheet's place: a phone sheet at the foot, at most 60% tall; a desktop popover above the row, else below",function()
		for _,size in ipairs({{844,390},{874,360},{932,430},{390,844}})do
			local sw,sh=size[1],size[2]
			for _,contentH in ipairs({60,200,900})do
				local f=Sheet.frame(true,sw,sh,contentH)
				assert(f.h<=math.floor(sh*Sheet.MaxShare)and f.y+f.h==sh and f.x>=0 and f.x+f.w<=sw,"phone "..sw.."x"..sh)
				assert(f.view==f.h-Sheet.Header-Sheet.Pad and f.view<=contentH)
			end
		end
		local f=Sheet.frame(false,1280,720,900,100,500,296,82)
		assert(not f.below and f.y+f.h<=500-8 and f.w==Sheet.width(false,1280)and f.h<=Sheet.DesktopMax,"above the row")
		assert(f.x>=8 and f.x+f.w<=1280-8)
		local low=Sheet.frame(false,1280,720,900,100,40,296,82)
		assert(low.below and low.y>=40+82+8,"no room above: under the row")
		local edge=Sheet.frame(false,1280,720,300,1250,500,20,40)
		assert(edge.x+edge.w<=1280-8,"kept on screen")
	end)
	test("the sheet's line: the chosen name; a locked one says its gate; the title counts",function()
		local list=entries(3,{locked={[2]=true}})
		list[2].gate={stat="heart",level=15}
		assert(Sheet.line(list,"c1")=="Colour 1")
		assert(Sheet.line(list,"c2")=="Colour 2, needs Heart 15")
		assert(Sheet.line(list,"zz")=="")
		assert(Sheet.countText(30)=="30 colours")
	end)
	return{passed=#cases,cases=cases}
end
