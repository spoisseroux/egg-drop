-- Server-wide rare hatch (2026-11-30; Spencer: "something quick to build and push to live is server wide rare hatch
-- notifications etc"), the client half (HatchAnnounceClient): the line in chat in the tier's colour with the plain
-- words (DashAnnounce.chat escapes them), the translator and its fallback, the rail where there is no chat, malformed
-- packets dropped, the escaping of a name for the chat window's rich text, the burst's distance and Reduced Motion gate.
-- Usage (Client): require(ZZSpecs.RareHatchClient)(StarterPlayerScripts.Client)
-- Offline: scripts/run_dash_server_specs.py
return function(client)
	local Shared=game:GetService("ReplicatedStorage").Shared
	local A=require(Shared.HatchAnnounce)
	local Dash=require(client.DashAnnounce)
	local Client=require(client.HatchAnnounceClient)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local packet={kind="hatch",userId=3,name="Sky",item="Pebble",itemKind="charm",word="epic",percent=2/102*100}

	test("chat first: the plain line and the tier's colour (epic pink, sparkle gold, rare violet)",function()
		local said,colour
		local function chat(text,c)said,colour=text,c;return true end
		assert(Client.post(packet,{chat=chat})=="chat")
		assert(said=="✨ Sky hatched an EPIC Pebble Charm! (1.961%)"and colour==A.ChatColours.epic,tostring(said))
		local s=table.clone(packet);s.word="sparkle";s.percent=1;s.item="Angel Wings";s.itemKind="outfit"
		assert(Client.post(s,{chat=chat})=="chat"and said=="✨ Sky hatched a SPARKLE Angel Wings! (1%)"and colour=="#FFD166")
		local r=table.clone(packet);r.word="rare";r.percent=1.2;r.item="Bureau";r.itemKind="name"
		assert(Client.post(r,{chat=chat})=="chat"and colour==A.ChatColours.rare)
	end)
	test("a name can never open a tag: the chat window gets it escaped",function()
		assert(Dash.escape("<b>Sky&Co</b>")=="&lt;b&gt;Sky&amp;Co&lt;/b&gt;")
		local said
		local p=table.clone(packet);p.name="<font>Sky</font>"
		Client.post(p,{chat=function(text)said=text;return true end})
		assert(said=="✨ <font>Sky</font> hatched an EPIC Pebble Charm! (1.961%)","post hands the plain words; DashAnnounce.chat escapes")
	end)
	test("the translator's own entries (ui.<key>) when it has them; a throw or an empty answer: UICopy",function()
		local asked={}
		local translator={FormatByKey=function(_,key,vars)
			table.insert(asked,key)
			if key=="ui.rareHatch.item.charm"then return "amuleto "..vars.name end
			return "¡"..vars.player.." sacó "..vars.item.."! ("..vars.chance..")"
		end}
		local said
		Client.post(packet,{chat=function(text)said=text;return true end,translator=translator})
		assert(said=="¡Sky sacó amuleto Pebble! (1.961%)"and asked[1]=="ui.rareHatch.item.charm"and asked[2]=="ui.rareHatch.say.epic")
		Client.post(packet,{chat=function(text)said=text;return true end,translator={FormatByKey=function()error("no key")end}})
		assert(said=="✨ Sky hatched an EPIC Pebble Charm! (1.961%)")
	end)
	test("no chat (false or a throw): the rail with the plain words; neither: nil; malformed or too common: nothing",function()
		local queued={}
		local rail={enqueue=function(owner,key,item)table.insert(queued,{owner=owner,key=key,item=item})end}
		local owner={}
		assert(Client.post(packet,{chat=function()return false end,rail=rail,owner=owner})=="rail")
		assert(#queued==1 and queued[1].owner==owner and queued[1].key=="rareHatch.say.epic:3"and queued[1].item.text=="✨ Sky hatched an EPIC Pebble Charm! (1.961%)")
		local real=warn
		warn=function()end
		local ok,where=pcall(Client.post,packet,{chat=function()error("no chat")end,rail=rail,owner=owner})
		warn=real
		assert(ok and where=="rail"and #queued==2)
		assert(Client.post(packet,{chat=function()return false end})==nil)
		local common=table.clone(packet);common.percent=10 -- above the 8% line (Spencer 2026-12-01)
		for _,bad in ipairs({5,{},{kind="won",name="Sky"},common})do
			assert(Client.post(bad,{chat=function()error("never")end})==nil)
			assert(Client.burst(bad)==false)
		end
	end)
	test("the burst: within Near studs of the hatcher and not Reduced Motion; silent and gone after Life seconds",function()
		assert(Client.sees(0,false)and Client.sees(Client.Near,false)and not Client.sees(Client.Near+.1,false))
		assert(not Client.sees(10,true)and not Client.sees(0/0,false)and not Client.sees(nil,false))
		assert(Client.Life==3 and Client.Count>0)
	end)
	return{passed=#cases,cases=cases}
end
