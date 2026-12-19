-- The owner's test command replies (slice N1, artifacts/qa-2026-12-15-beta89/SLICE-N1-PLAN.md 1; Spencer's beta (89)
-- note 1: the commands were silent). Connected only inside init's owner chat block (the beta place or Studio and
-- SimCheck.isOwner), so live never runs it; the answer goes to that owner alone (the TestReply RemoteEvent; the client's
-- TestReplyClient posts it as a system line in chat).
--   claim    each handler claims the message as soon as it parses it (before anything yields): token = reply.claim(m).
--   answer   token.done(text): at once ("invite: on (this server)", the value as resolved, read back from its workspace
--            attribute, so a gate that keeps it off says so; the warn-only commands' own warn line). token.refuse(why).
--   verdict  Wait s after the message (reply.heard): a known word nobody claimed, or claimed and refused -> "<message>:
--            not done (<why>)"; a claim still running waits for its answer (up to Late s); an unknown "/word" -> "Not a
--            test command: /word"; Roblox's own (Roblox: /e, /w, /mute, ...) and plain chat -> nothing.
-- One message text is one entry while it waits: the same text twice inside Wait s is answered once.
local Reply={}
Reply.Remote="TestReply"
Reply.Wait=1   -- s after the message before the verdict (every handler has claimed by then)
Reply.Late=30  -- s a claimed command may take to answer (a save write) before "not done (no answer)"
Reply.Many=4   -- more switches than this in one answer: counted ("all: 26 on, 2 off (off: invite, dailybeat)")
Reply.Max=200  -- characters of the message quoted back
-- The first words the owner block's handlers take (read from each parse: AliveConfig .. PetScaleConfig, FindsHost
-- parseNow, HushHost.parse, DeckNetSim, FreshSave, /stars, TestUnlock, DeckDailyEggState, InviteState, DaysState).
-- PlayerScale's word is "/scale" (PlayerScale.parse), not "/playerscale".
Reply.Words=table.freeze({alive=true,onboard=true,dash=true,aero=true,todo=true,feel=true,bounds=true,finds=true,welcomesim=true,
	thisweek=true,rack=true,hour=true,catchup=true,rarehatch=true,hush=true,tier=true,tierpets=true,scale=true,petscale=true,den=true,
	netsim=true,freshsave=true,stars=true,unlockall=true,dailyegg=true,invite=true,nest=true,days=true,levels=true,
	grow=true, -- slice G2: GrowState.parse ("/grow <n>", "/grow clear")
	moment=true, -- slice M1: GardenMoments.parse ("/moment <name>")
	palcard=true, -- retention slice 12a: PalCard.parse ("/palcard")
	away=true, -- retention slice 9: AwayState.parse ("/away <hours>")
	ping=true, -- retention slice 8: PingState.parse ("/ping due", "/ping ask")
	together=true, -- retention slice 14: TogetherState.parse ("/together", "/together reset")
	wish=true, -- batch 2 lane B: FindsHost.parseWish ("/wish")
	golden=true, -- batch 2 lane B: GuestDirector.parseGolden ("/golden")
	rarelook=true, -- batch 2 lane C: TopupTests.parse ("/rarelook")
	level=true, -- batch 2 lane C: TopupTests.parse ("/level <stat> <n>")
	store=true, -- batch 2 lane C: StoreConfig.parse ("/store hatch3 on|off|clear"); TopupTests.parse ("/store hatch3 own|unown")
	pot=true, -- batch 2 lane A: PotState.parse ("/pot", "/pot seeds <n>", "/pot ripe|golden|clear")
	pals=true, -- batch 2 lane A: PalGone.parse ("/pals", "/pals back")
	treat=true, -- retention slice 11 v1: TreatState.parse ("/treat", "/treat reset")
	mail=true, -- retention slice 10: MailHost.parse ("/mail", "/mail claim", "/mail add <id>")
	clip=true}) -- clip director v1: ClipShots.parse ("/clip list | <id> | reel | clean | frame | stop")
-- Roblox's own chat commands: never answered.
Reply.Roblox=table.freeze({e=true,emote=true,w=true,whisper=true,mute=true,unmute=true,help=true,console=true,t=true,team=true})

-- Pure: the message's kind ("known", "unknown", "roblox") and its first word (lower case, no slash); nil for plain chat.
function Reply.classify(message)
	if type(message)~="string"then return nil end
	local word=string.match(message,"^%s*/(%S*)")
	if word==nil then return nil end
	word=string.lower(word)
	if word==""then return nil end
	if Reply.Roblox[word]then return "roblox",word end
	if Reply.Words[word]then return "known",word end
	return "unknown",word
end
-- Pure: the message as quoted back (trimmed, capped).
function Reply.quote(message)
	local text=string.match(tostring(message),"^%s*(.-)%s*$")or ""
	if #text>Reply.Max then text=string.sub(text,1,Reply.Max).."..."end
	return text
end
function Reply.notDone(message,why)
	local text=Reply.quote(message)..": not done"
	if why~=nil and tostring(why)~=""then text..=" ("..tostring(why)..")"end
	return text
end
function Reply.unknown(word)return "Not a test command: /"..tostring(word)end
-- Pure: one value as said: on / off for a switch, a number rounded to 3 places, "unset" when nothing is published.
function Reply.value(v)
	if v==true then return "on"end
	if v==false then return "off"end
	if v==nil then return "unset"end
	if type(v)=="number"then return(string.format("%.3f",v):gsub("%.?0+$",""))end
	return tostring(v)
end
-- Pure: {{feature, value}} as one line, "(this server)" after it. More than Many: counted, the off ones named.
function Reply.readback(rows)
	if type(rows)~="table"or #rows==0 then return "done (this server)"end
	if #rows>Reply.Many then
		local on,off,offNames=0,0,{}
		for _,row in ipairs(rows)do
			if row[2]==true then on+=1 else off+=1;table.insert(offNames,tostring(row[1]))end
		end
		local text="all: "..on.." on, "..off.." off"
		if off>0 then text..=" (off: "..table.concat(offNames,", ")..")"end
		return text.." (this server)"
	end
	local parts={}
	for _,row in ipairs(rows)do table.insert(parts,tostring(row[1])..": "..Reply.value(row[2]))end
	return table.concat(parts,", ").." (this server)"
end
-- Pure: the features a switch command names (its parse result: features, or one feature), or nil (the switch's all).
function Reply.featuresOf(parsed)
	if type(parsed)~="table"then return nil end
	if type(parsed.features)=="table"then return parsed.features end
	if type(parsed.feature)=="string"then return {parsed.feature}end
	return nil
end

-- deps: send(text) (the owner's remote), delay(s, fn) (task.delay), warn(text) (a send that fails).
function Reply.new(deps)
	local self={entries={}}
	local function entry(message)
		local e=self.entries[message]
		if not e then e={open=0,replied=false};self.entries[message]=e end
		return e
	end
	local function say(e,text)
		if e.replied then return end
		e.replied=true
		local ok,problem=pcall(deps.send,text)
		if not ok and deps.warn then pcall(deps.warn,"[TestReply] "..tostring(problem))end
	end
	-- The verdict on an entry with nothing running: done already said, else not done (why) for a known word.
	local function settle(message,e)
		if self.entries[message]==e then self.entries[message]=nil end
		if e.replied then return end
		local kind,word=Reply.classify(message)
		if kind=="known"then say(e,Reply.notDone(message,e.why or(if e.claims then nil else "not understood")))
		elseif kind=="unknown"and not e.claims then say(e,Reply.unknown(word))end
	end
	-- A message from the owner: the verdict Wait s later.
	function self.heard(message)
		if Reply.classify(message)==nil then return end
		local e=entry(message)
		if e.timed then return end
		e.timed=true
		deps.delay(Reply.Wait,function()
			e.late=true
			if e.open>0 then
				deps.delay(Reply.Late,function()
					if e.open>0 then e.open=0;e.why=e.why or "no answer"end
					settle(message,e)
				end)
				return
			end
			settle(message,e)
		end)
	end
	-- A handler took the message (call before anything yields). -> token {done(text), refuse(why)}, each once.
	function self.claim(message)
		local e=entry(message)
		e.claims=(e.claims or 0)+1
		e.open+=1
		local closed=false
		local token={}
		function token.done(text)
			if closed then return end
			closed=true;e.open-=1
			say(e,tostring(text))
			if e.late and e.open<=0 then settle(message,e)end
		end
		function token.refuse(why)
			if closed then return end
			closed=true;e.open-=1
			if why~=nil then e.why=e.why or tostring(why)end
			if e.late and e.open<=0 then settle(message,e)end
		end
		return token
	end
	-- A handler: when `parsed` is truthy the message is claimed and fn(token, parsed) runs protected (an error refuses
	-- with it; returning without an answer refuses with no reason). -> true when it was claimed.
	function self.run(message,parsed,fn)
		if not parsed then return false end
		local token=self.claim(message)
		local ok,problem=pcall(fn,token,parsed)
		if not ok then token.refuse(tostring(problem))else token.refuse(nil)end
		return true
	end
	-- A switch config (AliveConfig's publisher and its family, PlayerScaleConfig, PetScaleConfig): parse, command, then
	-- the resolved values read back (config.readback). Refused (the build ceiling off): "not done (not in this build)".
	function self.switch(message,config)
		return self.run(message,config.parse(message),function(token,parsed)
			if config.command(message)~=true then token.refuse("not in this build");return end
			local rows=if config.readback then config.readback(Reply.featuresOf(parsed))else nil
			token.done(Reply.readback(rows))
		end)
	end
	return self
end

-- The owner's remote, made once (only the owner block asks for it: the beta place or Studio).
function Reply.remote()
	local remotes=game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
	local remote=remotes:FindFirstChild(Reply.Remote)
	if not remote then
		remote=Instance.new("RemoteEvent")
		remote.Name=Reply.Remote
		remote.Parent=remotes
	end
	return remote
end

return Reply
