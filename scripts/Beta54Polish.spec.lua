-- Beta 54 (artifacts/qa-2026-11-29-beta54/FEEDBACK.md) notes 2, 3, 4 and 6, the pure halves:
--  2  the Bonus Egg card's live egg: a turn every Card.Spin seconds with a gentle bob; Z's leave the egg's top, rise,
--     drift sideways, grow and fade, 2 or 3 in the air at once, from a fixed pool; Reduced Motion one still Z; the idle
--     loop does no work while the card is hidden and disconnects for good once it is gone.
--  3  the Wardrobe's tab bar: a press is a tap until it travels DragScroll.Threshold px sideways; a drag moves the
--     canvas (mouse) and swallows its tap (mouse and touch) for a short window; the wheel scrolls sideways, clamped.
--  4  the Hatch eggs tile's "?": on the tile's right edge, centred on its height, its 44 px pad inside the tile and clear
--     of the price; the header's round key's text size, never under 14.
--  6  the Today's picks sheet in onboarding carries the "after the tutorial" notice; outside it, none. "Your gift"
--     resolves (it was shadowed by the rack.gift table).
-- Offline: scripts/run_dash_server_specs.py. Studio: require(PlayerScripts.Client.ZZSpecs.Beta54Polish)(PlayerScripts.Client).
return function(client)
	local Card=require(client.InfoCard)
	local Drag=require(client.DragScroll)
	local Rack=require(client.RackShop)
	local Copy=require(game:GetService("ReplicatedStorage").Shared.UICopy)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function near(a,b,eps)return math.abs(a-b)<=(eps or 1e-6)end

	test("2: the egg turns once every Card.Spin seconds and bobs inside its amplitude",function()
		assert(Card.Spin>=6 and Card.Spin<=10,"about 8 s a turn")
		local a0,b0=Card.eggPose(0)
		assert(a0==0 and near(b0,0))
		local half=Card.eggPose(Card.Spin/2)
		assert(near(half,math.pi,1e-4),"half a turn at Spin / 2")
		assert(near(Card.eggPose(Card.Spin),0,1e-4)and near(Card.eggPose(Card.Spin*3+1),Card.eggPose(1),1e-4),"endless: it wraps")
		for t=0,20,.07 do
			local angle,bob=Card.eggPose(t)
			assert(angle>=0 and angle<math.pi*2+1e-9 and math.abs(bob)<=Card.Bob.amp+1e-9 and Card.Bob.amp<=.06,"gentle bob")
		end
	end)

	test("2: Z's in the air: 2 or 3 at once from a fixed pool, rising, drifting, growing, fading in and out",function()
		local Z=Card.Zzz
		assert(Z.pool>=math.ceil(Z.life/Z.every),"the pool covers every Z alive at once")
		for t=Z.life,40,.03 do
			local zs=Card.zzz(t)
			assert(#zs>=2 and #zs<=3,"2 or 3 alive at "..t..": "..#zs)
			local slots={}
			for _,z in ipairs(zs)do
				assert(not slots[z.slot],"one Z per slot");slots[z.slot]=true
				assert(z.slot>=1 and z.slot<=Z.pool and z.alpha>=0 and z.alpha<=1 and z.p>=0 and z.p<1)
			end
		end
		assert(#Card.zzz(0)==1,"the first Z starts at once")
		-- one Z's life: from the egg's top, up and sideways, bigger, faded at both ends
		local born,mid,old=Card.zAt(4,0),Card.zAt(4,.5),Card.zAt(4,.999)
		assert(born.alpha==0 and near(old.alpha,0,.01)and mid.alpha==1,"fades in and out")
		assert(born.y>mid.y and mid.y>old.y,"rises")
		assert(old.x>born.x,"drifts sideways")
		assert(old.scale>mid.scale and mid.scale>born.scale and born.scale>=.5 and old.scale<=1.3,"grows a little")
		assert(born.y<=.4 and born.x>=.5,"starts near the egg's top")
		assert(old.y>=-.15 and old.x+.1<=1.1,"stays in the hero window")
		local still=Card.zzzStill()
		assert(still.alpha==1 and still.slot==1,"Reduced Motion: one still Z, fully shown")
		assert(Copy.get("info.nest.z")=="Z")
	end)

	test("2: the idle loop: runs while shown, skips while hidden, stops and disconnects once the card is gone",function()
		local fired,disconnected=nil,0
		local signal={Connect=function(_,fn)fired=fn;return{Disconnect=function()disconnected+=1;fired=nil end}end}
		local now,alive,shown=100,true,true
		local poses,placed=0,{}
		local idle=Card.idle({signal=signal,clock=function()return now end,alive=function()return alive end,shown=function()return shown end,
			pose=function(angle,bob)poses+=1;assert(type(angle)=="number"and type(bob)=="number")end,
			place=function(slot,z)placed[slot]=z end,warm=Card.Zzz.every*1.5})
		assert(idle.running()and fired,"the loop starts on open")
		now+=.5;fired()
		assert(poses==1,"a frame poses the egg")
		local count=0;for slot=1,Card.Zzz.pool do if placed[slot]then count+=1 end end
		assert(count>=2,"warm: Z's already in the air on open")
		shown=false;now+=.5;fired()
		assert(poses==1,"hidden: no work")
		shown=true;now+=.5;fired()
		assert(poses==2)
		alive=false;fired()
		assert(not idle.running()and disconnected==1 and fired==nil,"gone: disconnected for good")
		idle.stop();assert(disconnected==1,"stop twice is safe")
		local other=Card.idle({signal=signal,clock=function()return now end,alive=function()return true end,shown=function()return true end,
			pose=function()end,place=function()end})
		other.stop()
		assert(not other.running()and disconnected==2,"close stops it")
	end)

	test("4: the tile's \"?\" sits on the right edge, centred, its pad in the tile and clear of the price",function()
		for _,phone in ipairs({false,true})do
			for _,w in ipairs({260,300,420,560})do
				for _,h in ipairs({44,56,76,96,120})do
					local at=Card.tileAsk(w,h,phone)
					local label=string.format("%s %dx%d",phone and "phone"or "desktop",w,h)
					local d=at.disc
					assert(d.size==(if phone then Card.TileAsk.phone else Card.TileAsk.drawn),label.." drawn size")
					assert(near(d.cy,h/2),label.." vertically centred")
					assert(d.cx+d.size/2<=w-6 and d.cx+d.size/2>=w-16,label.." on the right edge")
					local p=at.pad
					assert(p.w==44 and p.h==math.min(44,h),label.." 44 px pad")
					assert(p.x>=0 and p.x+p.w<=w+1e-9 and p.y>=0 and p.y+p.h<=h+1e-9,label.." pad inside the tile")
					assert(near(p.x+p.w/2,d.cx)and near(p.y+p.h/2,d.cy),label.." pad centred on the disc (the round key draws it so)")
					assert((w-Card.TileAsk.priceRight-at.shift)<=p.x-Card.TileAsk.clear,label.." the price ends before the pad")
					assert(at.shift<=48,label.." the price moves only a little")
					assert(at.textSize>=Card.Floor,label.." the ? at 14 px or more")
				end
			end
		end
	end)

	test("3: tab drag vs tap, the swallow window, the canvas and wheel clamps",function()
		local now=0
		local t=Drag.tracker(nil,function()return now end)
		-- a tap with a little wobble stays a tap
		t.press(100,0,"mouse")
		assert(t.move(103)==nil and t.move(96)==nil,"under the threshold: no scroll")
		assert(t.release()==false and not t.swallowing(),"a tap selects")
		-- a drag
		t.press(100,40,"mouse")
		assert(t.move(100+Drag.Threshold-1)==nil)
		assert(t.move(100-Drag.Threshold)==-Drag.Threshold and t.dragging(),"past the threshold: a drag")
		assert(t.swallowing(),"a tap while dragging is the drag's")
		assert(t.release()==true)
		now+=Drag.Swallow*.5;assert(t.swallowing(),"Activated just after the release is still swallowed")
		now+=Drag.Swallow;assert(not t.swallowing(),"the next tap selects")
		-- touch: the engine scrolls; the tracker only swallows
		t.press(10,0,"touch")
		assert(t.move(40)==nil and t.dragging(),"touch drag: no canvas move from us")
		assert(t.release()==true and t.swallowing())
		now+=1
		assert(t.release()==false,"a release with no press is nothing")
		-- vertical travel alone is not a sideways drag
		assert(not Drag.isDrag(0,40)and Drag.isDrag(-6,0)and Drag.isDrag(6,0))
		-- the canvas follows the pointer inside [0, content - view]
		assert(Drag.canvasFor(40,-30,900,500)==70 and Drag.canvasFor(40,100,900,500)==0 and Drag.canvasFor(380,-100,900,500)==400)
		assert(Drag.canvasFor(0,-50,400,500)==0,"nothing to scroll: stays at 0")
		-- the wheel: down (negative) scrolls right, up scrolls left, clamped
		assert(Drag.wheel(0,-1,900,500)==Drag.WheelStep and Drag.wheel(100,1,900,500)==100-Drag.WheelStep)
		assert(Drag.wheel(390,-1,900,500)==400 and Drag.wheel(10,2,900,500)==0)
	end)

	test("6: the picks sheet in onboarding says the picks come after the tutorial; outside it, nothing",function()
		assert(Rack.laterNotice(nil)==nil and Rack.laterNotice({})==nil and Rack.laterNotice({onboarding=false})==nil,"no notice outside onboarding")
		local gift=Rack.laterNotice({gift="beanie"})
		assert(gift==Copy.get("rack.gift.later")and string.find(gift,"tutorial",1,true),"the gift path: the notice")
		assert(Rack.laterNotice({onboarding=true})==Copy.get("rack.gift.laterAll"))
		local sheet=Rack.sheet(nil,{gift="beanie",petId="pip",onboarding=true})
		assert(sheet.notice==gift and sheet.cards[1].id=="beanie","the sheet carries it, the gift still first")
		assert(Rack.sheet(nil,{petId="pip"}).notice==nil,"after onboarding: no notice")
		assert(Rack.paintSheet({},{},{onboarding=true}).notice==Copy.get("rack.gift.laterAll")and Rack.paintSheet({},{},{}).notice==nil)
		-- the gift's pill words resolve (rack.gift was a table and a string at once; the string was lost)
		assert(Copy.get("rack.yourGift")=="Your gift"and Copy.has("rack.gift.per"))
		for _,key in ipairs({"rack.gift.later","rack.gift.laterAll"})do
			local text=Copy.get(key)
			assert(not string.find(text,"%d")and not string.find(string.lower(text),"hurry")and #text<=72,key.." short and calm")
		end
	end)

	return{passed=#cases,cases=cases}
end
