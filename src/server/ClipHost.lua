-- Clip director v1, the server half (artifacts/handoff-2026-12/CLIP-DIRECTOR-PLAN.md, Revision 1 wins). The owner's
-- `/clip` command: made only inside init's owner chat block (the beta place or Studio, SimCheck.isOwner), and checked
-- again here (placeAllowed: never the live place, never another place outside Studio). A test tool on the launch strip
-- list. It never calls one of Nursery's beta functions and never writes a save: every server cue is a call the owner block
-- already makes (`/hour at` through GardenHourConfig, garden.moments:force, guestDirector:goldenNow, findsHost:wishNow).
--   take     /clip <id> [part] [shape]: the needed switches checked first (refused with the switch's name, nothing
--            changed), the hour set (its old Hour_offset kept, nil too), the take sent to the owner's client on the
--            ClipCue remote. The client directs it and asks for the take's own server cues by name, each once; it says
--            when the take ended. A take whose client never answers ends on its own after its length plus Margin.
--   end      the exact old Hour_offset written back (the attribute is the whole server's).
--   reel     every v1 sequence in Fable's order (ClipShots.reel; `from <id>` restarts there), a refusal logged and
--            skipped, the next take after the gap; the client keeps the black between takes until reelEnd.
--   stop     the client told to stop (it restores everything), the hour back, the reel over.
--   arm      /clip glimmer armed: the client watches for the next real Epic or better reveal, says `armedGo` when it has
--            closed, and the garden cameras (ClipShots.Armed) start as a take; /clip stop lets it go.
--   Studio   golden and wish only (wishNow places a real claimable find; golden's line reaches every player and holds
--            real golden days for an hour).
local Places=require(game:GetService("ReplicatedStorage").Shared.Places)
local Shots=require(game:GetService("ReplicatedStorage").Shared.ClipShots)
local Host={}
Host.Remote="ClipCue"
Host.Margin=8        -- s past a take's whole length before the server ends it without the client
Host.Prefix="[Clip] "

-- Pure: the place gate (env = {place, studio}). Never the live place, not even in Studio.
function Host.placeAllowed(env)
	if type(env)~="table"then return false end
	if env.place==Places.Live then return false end
	return env.studio==true or env.place==Places.Beta
end
local function liveEnv()
	return {place=game.PlaceId,studio=game:GetService("RunService"):IsStudio()}
end

-- deps: player, env ({place, studio}; nil: this server), send(packet) (to the owner's client), say(text) (a test reply
-- line), on(feature) (Alive.on), ready(id) -> ok, why (the garden hosts running), hour = {get(), set(at) -> ok,
-- put(value)}, moment(name) -> ok, why, golden() -> ok, why, wish() -> ok, why, delay(s, fn), print(text).
local H={};H.__index=H
Host.H=H
function Host.new(deps)
	return setmetatable({d=deps,serial=0,take=nil,reel=nil,armed=false},H)
end
function H:allowed()return Host.placeAllowed(self.d.env or liveEnv())end
function H:say(text)if self.d.say then pcall(self.d.say,Host.Prefix..text)end end
-- Pure for the specs: why a take may not start (nil: it may).
function H:refusal(seq)
	if not self:allowed()then return "never on this place"end
	if self.take then return "a take is rolling (/clip stop)"end
	local env=self.d.env or liveEnv()
	if seq.studio and env.studio~=true then return seq.id.." is Studio only in v1"end
	for _,feature in ipairs(Shots.needs(seq))do
		local ok,on=pcall(self.d.on,feature)
		if not(ok and on==true)then return "the "..feature.." switch is off (/alive "..feature.." on)"end
	end
	if self.d.ready then
		local ok,ready,why=pcall(self.d.ready,seq.id)
		if not ok then return tostring(ready)end
		if ready~=true then return why or "not ready"end
	end
	return nil
end
-- Start one take. -> ok, text (the answer, or why not).
function H:start(id,part,shape,reel)
	local seq=Shots.sequence(id,part)
	if not seq then return false,"no such take"end
	local why=self:refusal(seq)
	if why then return false,why end
	self.serial+=1
	local take={serial=self.serial,id=id,part=part,seq=seq,cues=Shots.serverCues(seq),fired={},staged={}}
	-- the hour: its old offset kept exactly (nil included); a refused `/hour at` is said in the beat log, never a refusal
	if seq.hour and self.d.hour then
		local okGet,old=pcall(self.d.hour.get)
		take.hourOld=if okGet then old else nil
		local okSet,set=pcall(self.d.hour.set,Shots.Hours[seq.hour])
		take.hourSet=okSet and set==true
		take.staged.hour=if take.hourSet then Shots.Hours[seq.hour]else "unchanged"
	end
	self.take=take
	local okSend=pcall(self.d.send,{kind="take",serial=take.serial,id=id,part=part,shape=shape,staged=take.staged,
		reel=reel,studio=(self.d.env or liveEnv()).studio==true})
	if not okSend then self:finish(take,"send failed");return false,"the client was not told"end
	if self.d.delay then
		self.d.delay(Shots.total(seq)+Host.Margin+(seq.prepare or 0),function()
			if self.take==take then
				self:say(id..": no word from the client, ended")
				-- code review 2: the client is told to stop too, so a wedged take there restores without a rejoin
				pcall(self.d.send,{kind="stop",serial=take.serial})
				self:finish(take,"timeout")
			end
		end)
	end
	return true,string.format("%s%s: rolling, %s s",id,if part then " "..part else "",tostring(seq.length))
end
-- The take is over: the hour back, then the reel's next (or nothing).
function H:finish(take,why)
	if self.take~=take then return false end
	self.take=nil
	if take.hourSet and self.d.hour then pcall(self.d.hour.put,take.hourOld)end
	if self.reel then
		local reel=self.reel
		if why=="stop"or why=="died"or why=="left"then
			self.reel=nil
			pcall(self.d.send,{kind="reelEnd"})
		elseif self.d.delay then
			self.d.delay(Shots.Gap-2*Shots.Fade,function()if self.reel==reel then self:reelNext()end end)
		else
			self:reelNext()
		end
	end
	return true
end
-- A packet from the owner's client: {kind="cue", serial, cue} | {kind="ended", serial, why}.
function H:receive(player,packet)
	if player~=self.d.player or not self:allowed()then return false end
	if type(packet)~="table"then return false end
	if packet.kind=="armedGo"then
		if not self.armed then return false end
		self.armed=false
		local ok,text=self:start("glimmer","armed",nil,nil)
		if not ok then pcall(self.d.send,{kind="disarm"})end
		self:say(if ok then text else "glimmer armed: not rolled ("..tostring(text)..")")
		return ok
	end
	if type(packet.serial)~="number"then return false end
	local take=self.take
	if not take or packet.serial~=take.serial then return false end
	if packet.kind=="ended"then
		local why=if type(packet.why)=="string"and #packet.why<=80 then packet.why else "ended"
		if why~="done"then self:say(take.id..": ended ("..why..")")end
		return self:finish(take,why)
	end
	if packet.kind~="cue"or type(packet.cue)~="string"then return false end
	local cue=packet.cue
	if not take.cues[cue]or take.fired[cue]then return false end -- only the take's own server cues, each once
	take.fired[cue]=true
	local name,arg=Shots.cueName(cue)
	local ok,done,why
	if name=="moment"then ok,done,why=pcall(self.d.moment,arg)
	elseif name=="golden"then ok,done,why=pcall(self.d.golden)
	elseif name=="wish"then ok,done,why=pcall(self.d.wish)
	else return false end
	if not ok then why=tostring(done);done=false end
	if done~=true then self:say(take.id..": "..cue.." not played ("..tostring(why)..")")end
	return done==true
end
-- The reel's next sequence (a refusal is said and skipped).
function H:reelNext()
	local reel=self.reel
	if not reel then return end
	while reel.at<=#reel.list do
		local id=reel.list[reel.at]
		reel.at+=1
		local ok,text=self:start(id,nil,reel.shape,{index=reel.at-1,count=#reel.list})
		if ok then self:say("reel "..(reel.at-1).."/"..#reel.list..": "..text);return end
		self:say("reel: "..id.." skipped ("..tostring(text)..")")
	end
	self.reel=nil
	pcall(self.d.send,{kind="reelEnd"})
	self:say("reel: done")
end
function H:stop(why)
	local take=self.take
	local reel=self.reel
	local armed=self.armed
	self.reel=nil
	self.armed=false
	pcall(self.d.send,{kind="stop",serial=take and take.serial or 0})
	if take then self:finish(take,why or "stop")end
	if reel or take then pcall(self.d.send,{kind="reelEnd"})end
	return take~=nil or reel~=nil or armed
end
-- The command (ClipShots.parse's result). -> ok, text.
function H:command(parsed)
	if type(parsed)~="table"then return false,"not understood"end
	if not self:allowed()then return false,"never on this place"end
	local kind=parsed.kind
	if kind=="list"then return true,Shots.listText((self.d.env or liveEnv()).studio==true)end
	if kind=="stop"then
		if self:stop("stop")then return true,Host.Prefix.."stopped; everything put back"end
		return true,Host.Prefix.."nothing was rolling"
	end
	if kind=="clean"or kind=="frame"then
		local ok=pcall(self.d.send,{kind=kind,on=parsed.on,mode=parsed.mode})
		if not ok then return false,"the client was not told"end
		return true,Host.Prefix..(if kind=="clean"then "clean feed "..(if parsed.on then "on"else "off")else "frame "..parsed.mode)
	end
	if kind=="arm"then
		if self.take or self.reel then return false,"a take is rolling (/clip stop)"end
		if not pcall(self.d.send,{kind="arm"})then return false,"the client was not told"end
		self.armed=true
		return true,Host.Prefix.."armed: the next real Epic, Legendary or Glimmer reveal rolls the garden cameras (/clip stop lets it go)"
	end
	if(kind=="take"or kind=="reel")and self.armed then -- one at a time: what is asked for now wins
		self.armed=false
		pcall(self.d.send,{kind="disarm"})
	end
	if kind=="take"then
		if self.reel then return false,"the reel is rolling (/clip stop)"end
		local ok,text=self:start(parsed.id,parsed.part,parsed.shape,nil)
		return ok,if ok then Host.Prefix..text else text
	end
	if kind=="reel"then
		if self.take or self.reel then return false,"a take is rolling (/clip stop)"end
		local list=Shots.reel()
		local from=if parsed.from then table.find(list,parsed.from)else 1
		if not from then return false,"no such take"end
		self.reel={list=list,at=from,shape=parsed.shape}
		self:reelNext()
		if not self.take and not self.reel then return true,Host.Prefix.."reel: every take refused"end
		return true,Host.Prefix.."reel from "..list[from]
	end
	return false,"not understood"
end
-- The owner left: the hour back, nothing waiting.
function H:destroy()
	self.reel=nil
	self.armed=false
	if self.take then self:finish(self.take,"left")end
end

-- The owner's remote, made once (only the owner block asks for it; never on the live place).
function Host.remote()
	if not Host.placeAllowed(liveEnv())then return nil end
	local remotes=game:GetService("ReplicatedStorage"):WaitForChild("Remotes")
	local remote=remotes:FindFirstChild(Host.Remote)
	if not remote then
		remote=Instance.new("RemoteEvent")
		remote.Name=Host.Remote
		remote.Parent=remotes
	end
	return remote
end
-- The owner block's one call: the remote, the host, its listener and the owner's leave. -> the host, or nil (refused).
function Host.mount(deps)
	if not Host.placeAllowed(deps.env or liveEnv())then return nil end
	local remote=Host.remote()
	if not remote then return nil end
	local player=deps.player
	deps.send=function(packet)remote:FireClient(player,packet)end
	local host=Host.new(deps)
	local listen=remote.OnServerEvent:Connect(function(from,packet)
		if from~=player then return end
		local ok,problem=pcall(host.receive,host,from,packet)
		if not ok then warn("[Clip] "..tostring(problem))end
	end)
	local leave
	leave=game:GetService("Players").PlayerRemoving:Connect(function(gone)
		if gone~=player then return end
		listen:Disconnect();leave:Disconnect()
		pcall(host.destroy,host)
	end)
	return host
end

return Host
