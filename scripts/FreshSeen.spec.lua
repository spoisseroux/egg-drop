-- NEW until tapped, the client set (qa-2026-11-29-beta55/PLAN-ONE-ENTRY.md B and C). FreshSeen takes the snapshot's
-- rack.fresh (or a rack holding it), has(key) is true while the save lists a key not tapped this session, seen(key)
-- hides it at once and queues it, and flush(now) sends at most Fresh.Batch keys every Fresh.SendEvery seconds. A tapped
-- key the server still lists stays hidden this session (a lost or refused send comes back next session, never as a
-- flicker now). Also the shared key builders and the tolerant read the save and the client share.
-- Offline: scripts/run_dash_server_specs.py (client). Studio: require(PlayerScripts.Client.ZZSpecs.FreshSeen)(Client).
return function(client)
	local Seen=require(client.FreshSeen)
	local Fresh=require(game:GetService("ReplicatedStorage").Shared.FreshItems)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	test("keys: one builder per kind, outfits per pet; bad parts give nil; the tolerant read keeps unknown prefixes",function()
		assert(Fresh.outfit("pip","beanie_sky")=="outfit:pip:beanie_sky"and Fresh.toy("ball")=="toy:ball")
		assert(Fresh.toySkin("ball_sky")=="toyskin:ball_sky"and Fresh.paint("mint")=="paint:mint"and Fresh.mat("gloss")=="mat:gloss")
		assert(Fresh.charm("star")=="charm:star")
		assert(Fresh.outfit("pip","")==nil and Fresh.toy(nil)==nil and Fresh.charm(3)==nil)
		local list=Fresh.read({fresh={"toy:ball","toy:ball",7,"nope","later:thing","x:"}})
		assert(#list==2 and list[1]=="toy:ball"and list[2]=="later:thing","repeats, junk and an empty value dropped; a later kind kept")
		assert(#Fresh.read({fresh="toy:ball"})==0 and #Fresh.read(nil)==0,"a malformed field never errors")
	end)

	test("has / seen: listed and not tapped; a tap hides at once, queues once and tells the listeners",function()
		local sent={}
		local s=Seen.new({send=function(keys)table.insert(sent,keys)end})
		local changes=0;s:onChanged(function()changes+=1 end)
		s:update({"outfit:pip:beanie","toy:ball"})
		assert(changes==1,"the visible set changed")
		assert(s:has("outfit:pip:beanie")and s:has("toy:ball")and not s:has("toy:bone"))
		assert(s:any("outfit:pip:")and not s:any("charm:"))
		assert(s:seen("toy:ball")==true and not s:has("toy:ball")and changes==2)
		assert(s:seen("toy:ball")==false and #s.queue==1,"a second tap sends nothing more")
		assert(s:seen("toy:bone")==false,"never listed: nothing to see")
		s:update({"outfit:pip:beanie","toy:ball"})
		assert(changes==2,"the same list: no repaint")
	end)

	test("a tapped key the server still lists stays hidden this session; a new key shows",function()
		local s=Seen.new({send=function()end})
		s:update({fresh={"paint:mint"}})
		s:seen("paint:mint")
		s:update({fresh={"paint:mint","mat:gloss"}})
		assert(not s:has("paint:mint")and s:has("mat:gloss"),"hidden survives update; the rack form is read too")
		s:update({fresh={}})
		assert(not s:has("mat:gloss")and next(s:visible())==nil)
	end)

	test("flush: batches of Fresh.Batch keys, one send every Fresh.SendEvery seconds, nothing when empty",function()
		local sent={}
		local s=Seen.new({send=function(keys)table.insert(sent,keys)end})
		local list={};for i=1,Fresh.Batch+3 do table.insert(list,"charm:c"..i)end
		s:update(list)
		assert(s:flush(0)==nil and #sent==0,"nothing queued yet")
		for _,key in ipairs(list)do s:seen(key)end
		local first=s:flush(10)
		assert(first and #first==Fresh.Batch and #sent==1,"one batch of "..Fresh.Batch)
		assert(s:flush(10+Fresh.SendEvery*.5)==nil and #sent==1,"not before SendEvery")
		local second=s:flush(10+Fresh.SendEvery)
		assert(second and #second==3 and #sent==2,"the rest on the next tick")
		assert(s:flush(100)==nil,"empty: no send")
		assert(Seen.new({}):flush(0)==nil,"no sender: no send")
		assert(Fresh.SendEvery>=1 and Fresh.Batch<=16,"the plan's ceiling: one send a second, 16 keys")
	end)
	return {passed=#cases,cases=cases}
end
