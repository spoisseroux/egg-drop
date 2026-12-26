-- The Things to do page (V3-THINGS-TO-DO-PLAN-2026-11-22), inside the Pocket menu (MachineHub): a row per game that is
-- open now, with how it stands and one button: Play (the Pocket Deck) or Show me (ThingsTrail), and a ? where the game has
-- How it works cards. The rows are read again every Refresh seconds while the page shows. MachineHub owns the header,
-- Back and the focus ring; this owns the rows and which of their buttons has the focus.
-- options: {W, H, phone, ring, things = {on(), context(), act(id), help(id), seen(id)}, shown() -> bool, gone()}
local RunService=game:GetService("RunService")
local Kit=require(script.Parent.DeckKit)
local UICopy=require(game:GetService("ReplicatedStorage").Shared.UICopy)
local Page={};Page.__index=Page
Page.Refresh=.5
Page.Hit=44

-- ── Beta 44 learn rows (ONBOARD-SIMPLIFY-BRIEF 4; ARCH-REVIEW-SIMPLIFY 9: ticked from a latch or a saved fact) ──────────
-- Beta 46 note 13 ("we need to add stats to the onboarding?"): See your pet's stats, Show me on the pet screen's Stats.
Page.LearnOrder=table.freeze({"customize","dress","stats","quests","book","style"})
Page.Learn=table.freeze({
	customize=table.freeze({icon="drop",tint="companions",button="things.show"}),
	dress=table.freeze({icon="shirt",tint="companions",button="things.open"}), -- beta 60: opens the Wardrobe
	stats=table.freeze({icon="bars",tint="companions",button="things.show"}),
	quests=table.freeze({icon="quests",tint="quests",button="things.open"}),
	book=table.freeze({icon="book",tint="book",button="things.open"}),
	style=table.freeze({icon="faceplate",tint="style",button="things.open"}),
})
-- Pure: what each learn row says and whether it is ticked, from the owner snapshot. live = {teachMask (this session's
-- latches), coachMask (the coach's, with bits sent this session)}.
--   customize  the `dress` latch (lesson A), or paint on a pet, or a pot used
--   dress      a wearable saved as equipped on a pet (the `wardrobe` latch is client-only and refused after `done`)
--   stats      the `stats` latch: the Stats panel opened (TeachWiring latches it; this session's counts at once)
--   quests     the `questDone` coach bit, or a quest claim saved; the line counts today's dailies
--   book       the `book` coach bit (its first visit); the line is the book's found percent
--   style      the `style` coach bit (its first visit); the line counts the plates owned
function Page.learn(state,live)
	state=type(state)=="table"and state or {}
	live=live or {}
	local Shared=game:GetService("ReplicatedStorage").Shared
	local Teach=require(Shared.TeachMarks)
	local Coach=require(Shared.CoachMarks)
	local teach=Teach.merge(state.teachMask,live.teachMask)
	local coach=Coach.merge(state.coachMask,live.coachMask)
	local dressed=false
	for _,row in pairs(type(state.petWearables)=="table"and state.petWearables or {})do
		if type(row)=="table"and type(row.equipped)=="table"then
			for _,item in pairs(row.equipped)do if type(item)=="string"and item~=""then dressed=true end end
		end
	end
	local done,total=0,0
	local quests=type(state.quests)=="table"and state.quests or {}
	for _,q in ipairs(type(quests.daily)=="table"and quests.daily or {})do
		if type(q)=="table"then total+=1;if q.ready==true or q.claimed==true then done+=1 end end
	end
	local percent=0
	local okBook,progress=pcall(function()return require(Shared.BookCatalog).progress(state)end)
	if okBook and type(progress)=="table"and type(progress.pages)=="table"and #progress.pages>0 then
		local sum=0
		for _,page in ipairs(progress.pages)do sum+=tonumber(page.percent)or 0 end
		percent=math.floor(sum/#progress.pages+.5)
	end
	local owned,styles=0,0
	local okThemes,Themes=pcall(function()return require(Shared.DeckThemes)end)
	if okThemes then
		local plates=type(state.faceplates)=="table"and state.faceplates or {}
		local all=Themes.listed(plates)
		for _,id in ipairs(Themes.BookOnly or {})do table.insert(all,id)end
		styles=#all
		for _,id in ipairs(all)do if table.find(plates,id)then owned+=1 end end
	end
	return{
		customize={done=Teach.has(teach,"dress")or Teach.painted(state)or Teach.potUsed(state)},
		dress={done=dressed},
		stats={done=Teach.has(teach,"stats")},
		quests={done=Coach.has(coach,"questDone")or state.lastQuestClaim~=nil,count=done,total=total},
		book={done=Coach.has(coach,"book"),percent=percent},
		style={done=Coach.has(coach,"style"),owned=owned,total=styles},
	}
end
-- Pure: the learn rows from Page.learn's facts (nil: none), the undone first, each keeping its order. `keep` (the info
-- card's order, INFO-CARD-BRIEF 5a): ticked rows stay where they are (the tick badge only), so the top never reshuffles.
function Page.learnRows(learn,keep)
	if type(learn)~="table"then return {}end
	local undone,done={},{}
	for _,id in ipairs(Page.LearnOrder)do
		local f=learn[id]
		if type(f)=="table"then
			local spec=Page.Learn[id]
			local line=if id=="quests"then UICopy.get("things.quests.line",{done=f.count or 0,total=f.total or 0})
				elseif id=="book"then UICopy.get("things.book.line",{percent=f.percent or 0})
				elseif id=="style"then UICopy.get("things.style.line",{owned=f.owned or 0,total=f.total or 0})
				else UICopy.get("things."..id..".line")
			local row={id=id,icon=spec.icon,tint=spec.tint,name=UICopy.get("things."..id..".name"),line=line,button=UICopy.get(spec.button),tick=f.done==true}
			table.insert(if f.done==true and not keep then done else undone,row)
		end
	end
	for _,row in ipairs(done)do table.insert(undone,row)end
	return undone
end
-- A simpler start (UnlockClient; Onboard `unlocks`): a row leads nowhere hidden (its id: the row's own, or Page.RowUnlock's). Anything missing or broken is open.
local function unlocked(id)
	local ok,open=pcall(function()return require(script.Parent.UnlockClient).open(id)end)
	return not ok or open~=false
end
Page.RowUnlock=table.freeze({customize="looks",stats="stats",quests="quests",book="book",style="style",park="park",finds="finds",dash="dash"})
local function openRows(rows)
	local out={}
	for _,row in ipairs(rows)do
		local id=Page.RowUnlock[row.id]
		if id==nil or unlocked(id)then table.insert(out,row)end
	end
	return if #out==#rows then rows else out
end
-- Pure: the rows, in order. ctx: {den (the Play Den is open), park, playDate={count,target}, finds={waiting,count,limit}, dash={phase,count}, prizes,
-- saved={paid,limit}, new}. Nothing here says Stars unless the race prizes are on. The race stays the last row: paint()
-- marks it seen only there.
function Page.rows(ctx)
	ctx=type(ctx)=="table"and ctx or {}
	local rows={}
	-- The gift chain (GiftChain, Onboard "gifts"): a gift waiting at the egg machine is the top row; Show me starts it.
	if ctx.gift=="paint"or ctx.gift=="toy"or ctx.gift=="snack"then
		table.insert(rows,{id="gift",icon="target",tint="garden",name=UICopy.get("onbGift.row.name"),
			line=UICopy.get(if ctx.gift=="snack"then "onbGift.row.lineSnack"else "onbGift.row.line"),button=UICopy.get("things.show"),new=true})
	-- The weekly Daily egg (WEEKLY-DAILY-EGG "Revised 12-03"): a banked free egg that can be hatched now (ctx.dailyEgg: its
	-- line, RackShop.dailyRow; nil while it cannot, or while a gift chain egg waits). Show me opens Hatch eggs on it.
	elseif type(ctx.dailyEgg)=="string"and ctx.dailyEgg~=""then
		table.insert(rows,{id="dailyEgg",icon="target",tint="garden",name=UICopy.get("onbGift.row.name"),line=ctx.dailyEgg,
			button=UICopy.get("things.show"),new=true})
	end
	-- The Play Den row is gone for now (beta 44 note 24: "we can remove the play den from things to do for now").
	table.insert(rows,{id="deck",icon="faceplate",tint="style",name=UICopy.get("things.deck.name"),line=UICopy.get("things.deck.line"),button=UICopy.get("things.play")})
	-- Beta 44 (ONBOARD-SIMPLIFY-BRIEF 4, notes 13 and 14): the learn rows, each with its tick; the done ones drop below the
	-- undone ones and keep their button. Only with Onboard `teach` (ctx.learn from Page.learn).
	for _,row in ipairs(Page.learnRows(ctx.learn))do table.insert(rows,row)end
	if ctx.park then
		local date=type(ctx.playDate)=="table"and ctx.playDate or {}
		local target=tonumber(date.target)or 3
		table.insert(rows,{id="park",icon="paw",tint="companions",name=UICopy.get("park.name"),help="park",
			line=UICopy.get("park.playDate",{count=math.clamp(tonumber(date.count)or 0,0,target),target=target}),button=UICopy.get("things.show")})
	end
	local finds=ctx.finds
	if type(finds)=="table"then
		local waiting=math.max(0,math.floor(tonumber(finds.waiting)or 0))
		local limit=tonumber(finds.limit)
		local line=if waiting==1 then UICopy.get("things.finds.one")
			elseif waiting>0 then UICopy.get("things.finds.waiting",{count=waiting})
			elseif limit and(tonumber(finds.count)or 0)>=limit then UICopy.get("things.finds.done")
			else UICopy.get("things.finds.later")
		-- Studio check: with nothing waiting Show me has nowhere to go, so it is dimmed (and A does nothing).
		table.insert(rows,{id="finds",icon="sparkle",tint="garden",name=UICopy.get("things.finds.name"),line=line,button=UICopy.get("things.show"),off=waiting==0})
	end
	-- FABLE-BRIEFS-2 1.3: while the wishing star is on (ctx.wish: Alive `wish` and `scene`), one quiet row. Never a timer,
	-- never "missed": nothing to show, so its Show me stays dimmed (as Garden finds with none waiting) and it has no "?".
	if ctx.wish==true then
		table.insert(rows,{id="wish",icon="sparkle",tint="garden",name=UICopy.get("things.wish.name"),line=UICopy.get("things.wish.line"),
			button=UICopy.get("things.show"),off=true,noHelp=true})
	end
	local dash=ctx.dash
	if type(dash)=="table"then
		local saved=ctx.saved
		local line=if dash.phase=="gather"then UICopy.get("things.dash.gather",{count=dash.count or 0})
			elseif dash.phase=="live"then UICopy.get("things.dash.live")
			elseif ctx.prizes==true and type(saved)=="table"and type(saved.limit)=="number"
			then UICopy.get("things.dash.prizes",{done=saved.paid or 0,total=saved.limit})
			else UICopy.get("things.dash.idle")
		local row={id="dash",icon="trophy",tint="quests",name=UICopy.get("dash.title"),help="dash",line=line,new=ctx.new==true,button=UICopy.get("things.show")}
		-- Teach more (TEACH-MORE-BRIEF 2, `dash`): while the Dash lesson waits, its row leads the list (after a waiting gift),
		-- marked new, so "Garden Dash: Show me" is never below the fold.
		if ctx.dashLesson==true then
			row.new=true
			table.insert(rows,if rows[1]and rows[1].id=="gift"then 2 else 1,row)
		else table.insert(rows,row)end
	end
	if ctx.info==true then rows=Page.infoOrder(rows,ctx)end
	return openRows(rows)
end
-- INFO-CARD-BRIEF 5 (Spencer, beta 52 note 3: customization, racing, the parks and stats nearer the top), with the
-- Alive `infocard` switch (ctx.info): the rows in this order, ticked learn rows staying in place, the Dash lesson still
-- leading (after a waiting gift), and every row's "?" opening its info card (help = its id).
Page.InfoOrder=table.freeze({"gift","deck","customize","dress","stats","dash","park","finds","quests","book","style"})
function Page.infoOrder(rows,ctx)
	local byId={}
	for _,row in ipairs(rows)do byId[row.id]=row end
	-- the learn rows again, ticked ones in place
	for _,row in ipairs(Page.learnRows(ctx.learn,true))do byId[row.id]=row end
	local out={}
	for _,id in ipairs(Page.InfoOrder)do
		local row=byId[id]
		if row then row.help=if row.noHelp then nil else id;byId[id]=nil;table.insert(out,row)end
	end
	-- anything this order does not name keeps its place at the end (never dropped)
	for _,row in ipairs(rows)do if byId[row.id]then row.help=if row.noHelp then nil else row.id;byId[row.id]=nil;table.insert(out,row)end end
	if ctx.dashLesson==true then
		for index,row in ipairs(out)do
			if row.id=="dash"then
				table.remove(out,index)
				table.insert(out,if out[1]and out[1].id=="gift"then 2 else 1,row)
				break
			end
		end
	end
	return out
end
Page.RowMin=table.freeze({desktop=76,phone=60})
Page.RowMax=table.freeze({desktop=104,phone=76})
-- Beta 50 note 6 ("the button on each things to do should be moved up a bit? looks a little bottom heavy"): a key's face
-- is its box and its darker ledge hangs below the box (DeckKit Kit.buttonLip: primary 6, a compact secondary 3), so a
-- centred box left the drawn key low. The key is now centred as drawn, face and ledge together. DeckKit is a stand-in
-- offline, so the ledges are copied here.
Page.Ledge=table.freeze({go=6,help=3})
-- Beta 50 note 7 ("maybe we could have two columns for things to do on screen that fit it?"): two columns once the
-- content is TwoColumns wide and each column at least ColumnMin (landscape phones and the desktop panel), one below.
Page.TwoColumns=720
Page.ColumnMin=340
-- Pure: 1 or 2 columns for a content width (the page width less its sides) and the gap between columns.
function Page.columns(width,gap)
	return if width>=Page.TwoColumns and(width-gap)/2>=Page.ColumnMin then 2 else 1
end
-- Pure: where the rows and their parts sit on a W x H page (the hub's own panel or phone sheet). Rows that do not fit at
-- RowMin scroll: `scroll` = {y, h, canvas} is the window on the page, and the rows' y are then in the canvas.
-- Beta 49 note 5 ("the things to do each card is vertically too thin?"): a full list squeezed every card to Hit + 2 px,
-- the title and its line crammed and the button the whole card tall. Each card is now at least RowMin tall (the title
-- and line with room above and below), the button and ? are Hit tall and centred, the icon disc centred, and a long
-- list scrolls instead of squeezing.
-- Beta 50: `cols` 1 or 2; rows go row-major (left, right, the next row), every card one height and one width, the gap
-- the same across as down. In two columns the card is tighter (smaller pad, disc, type and a narrower key). The parts
-- (go, help, name, line) are in the card: `name`/`line` leave room for a ?, `wide` is the text width on a card with no ?,
-- and `wrap` = {name, line} is the title over a two-line line, for a line too long for one.
function Page.layout(W,H,phone,count)
	local x,y,bottom,gap=24,96,548,14
	if phone then x,y,bottom,gap=20,64,H-22,6 end
	local content=W-2*x
	local cols=Page.columns(content,gap)
	local lines=math.ceil(count/cols)
	local n=math.max(3,lines)
	local kind=if phone then "phone"else "desktop"
	local h=math.floor(math.clamp((bottom-y-(n-1)*gap)/n,Page.RowMin[kind],Page.RowMax[kind]))
	local two=cols==2
	local w=if two then math.floor((content-gap)/2)else content
	local pad=if two then(if phone then 10 else 14)else(if phone then 12 else 20)
	local disc=math.min(if two then(if phone then 32 else 44)else(if phone then 36 else 52),h-20)
	local bw=if two then(if phone then 92 else 104)else(if phone then 112 else 176)
	local bh=Page.Hit
	local go={x=w-pad-bw,y=math.floor((h-bh-Page.Ledge.go)/2),w=bw,h=bh,ledge=Page.Ledge.go}
	local help={x=go.x-8-Page.Hit,y=math.floor((h-Page.Hit-Page.Ledge.help)/2),w=Page.Hit,h=Page.Hit,ledge=Page.Ledge.help}
	local tx=pad+disc+(if two then(if phone then 8 else 12)else(if phone then 10 else 18))
	local nameSize=if two then(if phone then 16 else 20)else(if phone then 17 else 24)
	local lineSize=if two then(if phone then 12 else 15)else(if phone then 13 else 17)
	local nameH,lineH=nameSize+(if phone then 3 else 4),lineSize+(if phone then 3 else 5)
	local between=if phone then 2 else(if two then 3 else 4)
	local ty=math.floor((h-nameH-between-lineH)/2)
	-- the wrapped arrangement: two lines of the line at lineSize + 2 each, the three centred together
	local wrapLine=2*(lineSize+2)
	local wy=math.floor((h-nameH-2-wrapLine)/2)
	local textW=help.x-8-tx
	local rows,scroll={},nil
	local total=lines*h+math.max(0,lines-1)*gap
	if count>0 and y+total>bottom then scroll={y=y,h=bottom-y,canvas=total};y=0 end
	for i=1,count do
		local line,col=math.floor((i-1)/cols),(i-1)%cols
		rows[i]={x=x+col*(w+gap),y=y+line*(h+gap),w=w,h=h,col=col+1,line=line+1}
	end
	return{rows=rows,cols=cols,gap=gap,scroll=scroll,pad=pad,disc=disc,go=go,help=help,
		name={x=tx,y=ty,w=textW,h=nameH},line={x=tx,y=ty+nameH+between,w=textW,h=lineH},wide=go.x-8-tx,
		wrap={name={x=tx,y=wy,w=textW,h=nameH},line={x=tx,y=wy+nameH+2,w=textW,h=wrapLine}},
		nameSize=nameSize,lineSize=lineSize,keySize=if two then(if phone then 14 else 17)else(if phone then 15 else 18)}
end
-- Pure: the focus after a key on a grid of `count` cards in `cols` columns. at = {index, part}: part 1 is a card's ?,
-- 2 its button; asks(index) says whether a card has a ?. Up and down keep the column (the part where it can); left and
-- right walk the parts in the order they sit on screen, across a row's cards. Nil: nowhere to go.
function Page.navigate(at,action,cols,count,asks)
	local index,part=at.index,at.part
	cols=math.max(1,cols or 1)
	local function partFor(i,want)return if want==1 and not asks(i)then 2 else want end
	if action=="up"or action=="down"then
		local target=index+(if action=="up"then -cols else cols)
		if target<1 then return nil end
		if target>count then
			-- an odd last row: down from the card above its empty slot lands on its last card
			if math.ceil(target/cols)>math.ceil(count/cols)or math.ceil(index/cols)==math.ceil(count/cols)then return nil end
			target=count
		end
		return{index=target,part=partFor(target,part)}
	end
	local col=(index-1)%cols+1
	if action=="left"then
		if part==2 and asks(index)then return{index=index,part=1}end
		if col>1 then return{index=index-1,part=2}end
		return nil
	elseif action=="right"then
		if part==1 then return{index=index,part=2}end
		if col<cols and index+1<=count then return{index=index+1,part=partFor(index+1,1)}end
		return nil
	end
	return nil
end
-- Pure (INFO-CARD-BRIEF 4): the glass "?" disc's drawn size in its 44 px help slot: 32 in two columns or on a phone.
Page.AskDrawn=table.freeze({full=36,tight=32})
function Page.askDrawn(L,phone)
	return if phone or(L and L.cols==2)then Page.AskDrawn.tight else Page.AskDrawn.full
end
-- Pure: a card's title and line boxes. hasAsk: the card has a ? (its text stops before it); lineWidth: the line's width
-- set on one line at L.lineSize. A line wider than its box wraps to two lines under the title, the three centred.
function Page.textFor(L,hasAsk,lineWidth)
	local w=if hasAsk then L.name.w else L.wide
	local wrap=(tonumber(lineWidth)or 0)>w
	local name,line=if wrap then L.wrap.name else L.name,if wrap then L.wrap.line else L.line
	return{wrap=wrap,name={x=name.x,y=name.y,w=w,h=name.h},line={x=line.x,y=line.y,w=w,h=line.h}}
end

-- A one-line label that shrinks instead of cutting a long translation.
local function label(parent,role,color,r,size,name)
	local t=Kit.text(parent,role,"",color,{Name=name,TextSize=size,TextScaled=true,TextTruncate=Enum.TextTruncate.AtEnd})
	t.Position=UDim2.fromOffset(r.x,r.y);t.Size=UDim2.fromOffset(r.w,r.h)
	Kit.node("UITextSizeConstraint",t,{MaxTextSize=size,MinTextSize=math.min(size,11)})
	return t
end
function Page.new(body,options)
	local self=setmetatable({body=body,o=options,row=1,col=2,views={},elapsed=0},Page)
	local root=Kit.node("Frame",body,{Name="ThingsPage",BackgroundTransparency=1,BorderSizePixel=0,Size=UDim2.fromOffset(options.W,options.H),ZIndex=body.ZIndex+1,Active=false})
	self.root=root
	local ctx=options.things.context()
	self.fresh=ctx.new==true -- the New chip stays for this visit, though seeing the row clears it
	self:build(ctx)
	-- Onboarding part 2 (lesson C, ARCH-REVIEW-P2 1): any opening of the page is seen("page") (coach bit menuSeen).
	if options.things.seen then pcall(options.things.seen,"page")end
	self.connection=RunService.Heartbeat:Connect(function(dt)
		self.elapsed+=dt
		if self.elapsed<Page.Refresh then return end
		self.elapsed=0
		local ok,problem=pcall(self.refresh,self)
		if not ok then
			warn("[Things] page: "..tostring(problem))
			self.connection:Disconnect()
		end
	end)
	return self
end
-- Is the wishing star on here (its row)? Alive `wish` needs `scene` (the star itself), as the server's wishOn.
function Page.wishOn()
	local ok,on=pcall(function()
		local Alive=require(game:GetService("ReplicatedStorage").Shared.Alive)
		return Alive.on("wish")and Alive.on("scene")
	end)
	return ok and on==true
end
function Page:context(ctx)
	ctx=ctx or self.o.things.context()
	ctx.new=self.fresh
	if ctx.wish==nil then ctx.wish=Page.wishOn()end
	return ctx
end
function Page:build(ctx)
	self.root:ClearAllChildren()
	table.clear(self.views)
	ctx=self:context(ctx)
	self.info=ctx.info==true
	local rows=Page.rows(ctx)
	local L=Page.layout(self.o.W,self.o.H,self.o.phone,#rows)
	local holder=self.root
	self.scroller=nil
	if L.scroll then
		holder=Kit.node("ScrollingFrame",self.root,{Name="Rows",BackgroundTransparency=1,BorderSizePixel=0,Position=UDim2.fromOffset(0,L.scroll.y),
			Size=UDim2.fromOffset(self.o.W,L.scroll.h),CanvasSize=UDim2.fromOffset(0,L.scroll.canvas),ScrollBarThickness=4,
			ScrollingDirection=Enum.ScrollingDirection.Y,ElasticBehavior=Enum.ElasticBehavior.Never,Selectable=false,ZIndex=self.root.ZIndex})
		self.scroller=holder
	end
	local ids={}
	for index,row in ipairs(rows)do
		table.insert(ids,row.id)
		local r=L.rows[index]
		local card=Kit.card(holder,"Row_"..row.id,nil,{role="raised",radius=if self.o.phone then 12 else 16})
		card.Position=UDim2.fromOffset(r.x,r.y);card.Size=UDim2.fromOffset(r.w,r.h)
		local disc=Kit.frame(card,"IconDisc",nil,UDim2.fromOffset(L.pad,math.floor((r.h-L.disc)/2)),UDim2.fromOffset(L.disc,L.disc),999)
		disc.BackgroundTransparency=0;disc.BackgroundColor3=Kit.tintColor(row.tint)or Kit.Color.stars
		local icon=Kit.icon(disc,row.icon,math.floor(L.disc*.55),"ink");icon.AnchorPoint=Vector2.new(.5,.5);icon.Position=UDim2.fromScale(.5,.5)
		local view={id=row.id,card=card,help=row.help}
		-- beta 44: a learn row's tick, a green disc on the icon's corner (shown by paint)
		if row.tick~=nil then
			local size=math.max(16,math.floor(L.disc*.42))
			local tick=Kit.frame(card,"Tick",nil,UDim2.fromOffset(L.pad+L.disc-size+4,math.floor((r.h-L.disc)/2)+L.disc-size+4),UDim2.fromOffset(size,size),999)
			tick.BackgroundTransparency=0;tick.BackgroundColor3=Kit.Color.good;tick.ZIndex=disc.ZIndex+3;tick.Visible=false
			local mark=Kit.text(tick,"Name","✓","white",{TextSize=math.floor(size*.75),TextXAlignment=Enum.TextXAlignment.Center})
			mark.Size=UDim2.fromScale(1,1);mark.ZIndex=tick.ZIndex+1
			view.tick=tick
		end
		view.name=label(card,"Name","text",L.name,L.nameSize,"Name")
		view.line=label(card,"Small","soft",L.line,L.lineSize,"Line")
		local chip=Kit.chip(card,"","sticker",20)
		chip.root.Name="New";chip.root.Visible=false;chip.root.Active=false
		view.chip=chip
		if row.help then
			-- INFO-CARD-BRIEF 4: with the info card, the glass "?" disc (44 x 44, drawn 32 in two columns or on a phone)
			local ask=if self.info then require(script.Parent.InfoCard).ask(card,{name="Help",drawn=Page.askDrawn(L,self.o.phone),hit=L.help.w,
					label=UICopy.get("info.ask")})
				else Kit.button(card,"Help",{variant="secondary",text="?",size=Vector2.new(L.help.w,L.help.h),textSize=if self.o.phone then 17 else 20,selectable=false})
			ask.Position=UDim2.fromOffset(L.help.x,L.help.y)
			ask:SetAttribute("AccessibleLabel",UICopy.get("r3.help.button")..", "..row.name)
			ask.Activated:Connect(function()self:focus(index,1);self:act()end)
			view.ask=ask
		end
		local go=Kit.button(card,"Go",{variant="primary",text=row.button,size=Vector2.new(L.go.w,L.go.h),textSize=L.keySize,compact=self.o.phone,selectable=false})
		go.Position=UDim2.fromOffset(L.go.x,L.go.y)
		go:SetAttribute("AccessibleLabel",row.button..", "..row.name)
		go.Activated:Connect(function()self:focus(index,2);self:act()end)
		view.go=go
		self.views[index]=view
	end
	self.ids=table.concat(ids,",")
	self.layoutCache=L
	self:paint(rows)
	if not self.views[self.row]then self.row=#self.views end
end
function Page:paint(rows)
	local L=self.layoutCache
	for index,row in ipairs(rows)do
		local view=self.views[index]
		local changed=view.name.Text~=row.name or view.line.Text~=row.line or row.new~=view.new
		if view.name.Text~=row.name then view.name.Text=row.name end
		if view.line.Text~=row.line then view.line.Text=row.line end
		if view.off~=(row.off==true)then view.off=row.off==true;Kit.setEnabled(view.go,not view.off)end
		if view.tick and view.tick.Visible~=(row.tick==true)then view.tick.Visible=row.tick==true end
		view.card:SetAttribute("Ticked",row.tick)
		if changed or not view.placed then
			view.placed=true
			view.new=row.new
			view.chip.root.Visible=row.new==true
			-- beta 50: the text runs to the button on a card with no ?, and a line too long for one line wraps to two
			local t=Page.textFor(L,view.ask~=nil,Kit.measure(row.line,"Small",L.lineSize).X)
			view.line.TextWrapped=t.wrap
			view.line.Position=UDim2.fromOffset(t.line.x,t.line.y);view.line.Size=UDim2.fromOffset(t.line.w,t.line.h)
			view.name.Position=UDim2.fromOffset(t.name.x,t.name.y)
			local w=t.name.w
			if row.new then
				view.chip.set(UICopy.get("things.new"),"sticker",Kit.Color.stars)
				local cw=view.chip.root.Size.X.Offset
				-- Right after the name while there is room, else at the end of the name's line.
				local nw=math.min(Kit.measure(row.name,"Name",L.nameSize).X,w-cw-8)
				view.chip.root.Position=UDim2.fromOffset(t.name.x+nw+8,t.name.y+math.floor((t.name.h-20)/2))
				w=math.max(20,nw+2)
			end
			view.name.Size=UDim2.fromOffset(w,t.name.h)
		end
		view.card:SetAttribute("Line",row.line)
	end
	-- Code review: in a scrolled list the Dash row counts as seen only once it is inside the window (paint runs on the
	-- refresh timer, so scrolling to it marks it within Page.Refresh). INFO-CARD-BRIEF 5b: keyed on the row's id, not on
	-- it being last (the info order moves it up).
	for index,row in ipairs(rows)do
		if self.views[index]then self.views[index].row=row end
		if row.id=="dash"and self.views[index]and(self.info or index==#rows)and self:inWindow(index)then self.o.things.seen("dash")end
	end
end
function Page:inWindow(index)
	local scroller,L=self.scroller,self.layoutCache
	if not(scroller and L and L.scroll and L.rows[index])then return true end
	local r,top=L.rows[index],scroller.CanvasPosition.Y
	return r.y>=top-1 and r.y+r.h<=top+L.scroll.h+1
end
-- Read the rows again. A game that opened or closed rebuilds the list; the switch going off ends the page.
function Page:refresh()
	if self.destroyed or not self.o.shown()then return end
	if self.o.things.on()~=true then self.o.gone();return end
	local ctx=self:context()
	local rows=Page.rows(ctx)
	local ids={}
	for _,row in ipairs(rows)do table.insert(ids,row.id)end
	if table.concat(ids,",")~=self.ids or(ctx.info==true)~=(self.info==true)then
		local id=self.views[self.row]and self.views[self.row].id
		self:build(ctx)
		for index,view in ipairs(self.views)do if view.id==id then self.row=index end end
		self:focus(self.row,self.col,true)
		return
	end
	self:paint(rows)
end
function Page:focus(row,col,instant)
	self.row=math.clamp(row or self.row,1,math.max(1,#self.views))
	self.col=col or self.col
	local view=self.views[self.row]
	if not view then return end
	if self.col==1 and not view.ask then self.col=2 end
	-- A scrolled list brings the focused row into its window.
	local scroller,L=self.scroller,self.layoutCache
	if scroller and L and L.scroll then
		local r,top=L.rows[self.row],scroller.CanvasPosition.Y
		if r.y<top then scroller.CanvasPosition=Vector2.new(0,r.y)
		elseif r.y+r.h>top+L.scroll.h then scroller.CanvasPosition=Vector2.new(0,r.y+r.h-L.scroll.h)end
	end
	local target=if self.col==1 then view.ask else view.go
	local ring=self.o.ring
	if ring and self.o.shown()then
		ring.attach(target,if self.col==1 then 12 else 14)
		if instant then ring.place(true)end
	end
end
function Page:act()
	local view=self.views[self.row]
	if not view or self.destroyed then return false end
	if self.col==1 then return self.o.things.help(view.help,view.row)==true end
	if view.off then return false end
	return self.o.things.act(view.id)==true
end
-- "left" | "right" | "up" | "down" | "open". True when something moved or opened.
function Page:input(action)
	if action=="open"then return self:act()end
	local views=self.views
	if not views[self.row]then return false end
	-- beta 50: a grid when the page has two columns (Page.navigate); one column moves as it always has
	local cols=self.layoutCache and self.layoutCache.cols or 1
	local part=if self.col==1 and views[self.row].ask then 1 else 2
	local at=Page.navigate({index=self.row,part=part},action,cols,#views,function(i)return views[i]~=nil and views[i].ask~=nil end)
	if not at or(at.index==self.row and at.part==part)then return false end
	self:focus(at.index,at.part)
	return true
end
function Page:destroy()
	if self.destroyed then return end
	self.destroyed=true
	self.connection:Disconnect()
	self.root:Destroy()
end
return Page
