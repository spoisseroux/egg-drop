-- Hatch x3 (batch 2 lane C; artifacts/handoff-2026-12/PLAN-2.md "Hatch x3", FABLE-BRIEFS-2.md 8). A game pass: the egg
-- machine hatches three of one egg in a row. Three ORDINARY rack buys (`rackEgg`), each its own op with its own request
-- id, each sent only after the previous one's WearableResult answered (RackShop.mount.pressThree): three cranks of the
-- machine, the same odds, the same price each. Nothing new on the server but the pass (StoreService: listed only while
-- `store_hatch3` is on and paid random items are not restricted, failing closed; an owner keeps it). The nursery
-- snapshot says `hatch3 = true` when this player may use it.
--   the button  owner only: "x3 · {price} ★" beside Hatch on the Paint, Outfit and Deck Eggs (never a gift, a free or
--               banked egg, the Toy, Snack, Names or Stat Eggs, or before the save graduated: the first session).
--               Fewer than 3 picks left that you do not own: "x2"; one: no button. Not enough Stars: dimmed, "Need
--               {price} ★" (a tap asks for Stars like Hatch).
--   the ask     ConfirmDialog (spend tone): "Hatch 3 {egg}s?", "{price} ★ for three. Same odds as one at a time."
--   the run     stops at the first buy that fails (wallet short, the picks changed, anything) and reveals what was bought;
--               then the reveals one at a time, 0.4 s apart, the rarest last.
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Shared=ReplicatedStorage:WaitForChild("Shared")
local Copy=require(Shared.UICopy)
local Rack=require(script.Parent.RackShop)
local Three={}
Three.Eggs=table.freeze({paint=true,outfit=true,deck=true})
Three.Max=3
Three.Gap=.4        -- s between one answer and the next send (the server spaces rack buys .3 s apart)
Three.RevealGap=.4  -- s between one reveal closing and the next opening
Three.Width=table.freeze({phone=86,desktop=132}) -- phone: about half the pane's 174 (at 96 Hatch kept 70 and lost its word)

-- Pure: the save has graduated (no x3 in the first session: TeachMarks `done`).
function Three.graduated(state)
	local ok,yes=pcall(function()return require(Shared.TeachMarks).has(state.teachMask,"done")end)
	return ok and yes==true
end
-- Pure: how many this egg's x-button buys (0, 2 or 3). state: the nursery snapshot; gift: a gift chain egg is waiting.
function Three.count(state,egg,gift)
	if type(state)~="table"or state.hatch3~=true or gift==true or not Three.Eggs[egg]then return 0 end
	if not Three.graduated(state)then return 0 end
	local a=Rack.action(state,egg,false)
	if a.free or(not a.enabled and not a.short)then return 0 end
	local view=Rack.eggView(state,egg)
	if type(view)~="table"then return 0 end
	local left=0
	for _,e in ipairs(Rack.entries(view))do if not e.owned and not e.locked then left+=1 end end
	local n=math.min(Three.Max,left)
	return if n>=2 then n else 0
end
-- Pure: the button for a tile, or nil. -> {n, each, price (total), text, enabled, need, short}
function Three.button(state,egg,gift)
	local n=Three.count(state,egg,gift)
	if n<2 then return nil end
	local each=Rack.price(state,egg)or 0
	local price=each*n
	local short=price-(tonumber(state.nectar)or 0)
	return {n=n,each=each,price=price,text=Copy.get(if n==3 then "hatch3.button"else "hatch3.button2",{price=price}),
		enabled=short<=0,short=if short>0 then short else nil,need=if short>0 then Copy.get("hatch3.need",{price=price})else nil}
end
-- Pure: the confirm dialog's words for one button. eggName: the egg's own name ("Paint Egg").
function Three.ask(b,eggName)
	local two=b.n==2
	return {title=Copy.get(if two then "hatch3.title2"else "hatch3.title",{egg=eggName}),
		line=Copy.get(if two then "hatch3.line2"else "hatch3.line",{price=b.price}),
		confirm=Copy.get(if two then "hatch3.confirm2"else "hatch3.confirm"),cancel=Copy.get("hatch3.cancel")}
end
-- Pure: the reveal order, the rarest last (ties: the order they were bought). got: {{record}}.
function Three.order(got)
	local list={}
	for index,g in ipairs(got or {})do table.insert(list,{g=g,i=index})end
	table.sort(list,function(a,b)
		local x=Rack.Rank[a.g.record and a.g.record.rarity]or 0
		local y=Rack.Rank[b.g.record and b.g.record.rarity]or 0
		if x~=y then return x<y end
		return a.i<b.i
	end)
	local out={}
	for _,e in ipairs(list)do table.insert(out,e.g)end
	return out
end

-- ── The pane (EggHatchView calls paint after its footer) ─────────────────────────────────────────────────────────────
-- The x button sits right of Hatch on the same row; Hatch gives it the room. Hidden: Hatch at its own width again.
-- The button a view shows on tile `id` now, or nil: never while a buy is out, nor on the tile that hatches a gift. The
-- view says which tile that is with a boolean (EggHatchView:giftSelected), so `false` is no gift: testing it against nil
-- hid the button from every owner (2026-12-19).
function Three.current(view,id)
	if view.pending or view.rackLatch then return nil end
	return Three.button(view.state,id,view:giftSelected()==true)
end
function Three.paint(view,id,phone)
	local hatch=view.hatchButton
	if not hatch then return end
	-- the width Hatch has on its own belongs to this Hatch: a rebuilt pane (another screen size) brings a new one, and the
	-- old pane's x button is gone with it (2026-12-19: a phone kept the desktop width, so both ran off the panel)
	if view.threeHatch~=hatch then view.threeHatch,view.threeHatchW,view.threeButton=hatch,hatch.Size.X.Offset,nil end
	local b=Three.current(view,id)
	view.threeNow=b and{id=id,b=b}or nil
	local button=view.threeButton
	if not b then
		if button then button.Visible=false end
		if hatch.Size.X.Offset~=view.threeHatchW then hatch.Size=UDim2.fromOffset(view.threeHatchW,hatch.Size.Y.Offset)end
		return
	end
	local Kit=require(script.Parent.DeckKit)
	local w=if phone then Three.Width.phone else Three.Width.desktop
	if not button then
		button=Kit.button(hatch.Parent,"HatchThreeButton",{variant="secondary",text=b.text,size=Vector2.new(w,hatch.Size.Y.Offset),
			textSize=if phone then 14 else nil,selectable=true})
		button.Activated:Connect(function()Three.press(view)end)
		view.threeButton=button
	end
	button.Visible=true
	if phone then
		-- side by side on a phone: one word and no key caps (the price is on the chip above)
		Kit.setText(hatch,Copy.get("info.hatch"))
		Kit.setGlyphVisible(hatch,false)
		Kit.setGlyphVisible(button,false)
	end
	hatch.Size=UDim2.fromOffset(view.threeHatchW-w-8,hatch.Size.Y.Offset)
	button.Size=UDim2.fromOffset(w,hatch.Size.Y.Offset)
	button.Position=UDim2.fromOffset(hatch.Position.X.Offset+view.threeHatchW-w,hatch.Position.Y.Offset)
	Kit.setText(button,if b.enabled then b.text else b.need)
	Kit.setEnabled(button,b.enabled)
	button:SetAttribute("Count",b.n)
	button:SetAttribute("AccessibleLabel",b.text)
end
-- A press of the x button: the ask, then three (or two) buys through the machine (view.onRackThree: RackShop's
-- mount.pressThree). Short of Stars: the same "need more Stars" card Hatch opens. -> true when the ask opened.
function Three.press(view)
	local now=view.threeNow
	if not now or view.rackLatch or view.pending or not view.onRackThree then return false end
	local b=now.b
	if b.short then
		pcall(function()view:askStars({id=now.id,name=Copy.get(Rack.Kinds[now.id].name),cost=b.price})end)
		return false
	end
	local Confirm=require(script.Parent.ConfirmDialog)
	local words=Three.ask(b,Copy.get(Rack.Kinds[now.id].name))
	local handle=Confirm.ask({title=words.title,line=words.line,confirm=words.confirm,cancel=words.cancel,tone="spend",
		onConfirm=function()Three.start(view,now.id)end})
	return handle~=nil
end
-- After the ask: re-read the button (the snapshot may have moved while the ask was up), then send.
function Three.start(view,egg)
	if view.destroyed then return false end
	local b=Three.current(view,egg)
	if not b or not b.enabled then return false end
	view.rackLatch=os.clock();view.rackNote=nil
	local finished=false
	local ok,sent=pcall(view.onRackThree,function(outcome)
		if finished then return end
		finished=true
		view.rackLatch=nil
		view.rackNote=type(outcome)=="table"and outcome.text or nil
		if not view.destroyed and view.shade and view.shade.Visible then view:update(view.state)end
	end,egg,b.n)
	if not ok or sent~=true then view.rackLatch=nil;pcall(view.refreshFooter,view);return false end
	if view.onAccepted then pcall(view.onAccepted,"confirm")end
	pcall(view.refreshFooter,view)
	return true
end
return Three
