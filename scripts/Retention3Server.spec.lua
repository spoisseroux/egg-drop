-- Retention slice 3 code review (server half, pure): a never-paid save's refused first award retries fast (FirstRetry s)
-- at most FirstRetries times a session, then the normal SpacingSeconds, so a refusal that persists never re-runs the
-- save write every second for a whole hold. Off (no options.first): today's spacing from the first refusal.
-- Offline: scripts/run_dash_server_specs.py. Studio: require(ServerScriptService.Server.ZZSpecs.Retention3Server)(ServerScriptService.Server).
return function(server)
	local Contact=require(server.PetContact)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end
	local function fixture(first)
		local c={now=0,serial=0,awards={}}
		local state={mode="Room",petId="pip",owned=true,alive=true,ready=true,status="Ready",
			character={},root={},epoch=1,position=Vector3.new(0,7,0),capReached=false}
		local broker=Contact.new({now=function()return c.now end,guid=function()c.serial+=1;return "g"..c.serial end,
			read=function()return state end,anchor=function()return Vector3.new(2.6,4.025,3)end,random=function()return .1 end,
			candidate=function(lease)return table.freeze({id="c"..(#c.awards+1),sequence=1,day="20",petId=lease.petId,leaseId=lease.id})end,
			award=function()table.insert(c.awards,c.now)end, -- every write refused (state untouched: a definitive refusal)
			emit=function()end,first=if first then function(s)return s.lastPetAward==nil end else nil})
		assert(broker:begin({requestGeneration=1,petId="pip"}))
		local lease=broker.lease.id
		function c.hold(untilAt)while c.now+.25<=untilAt+1e-9 do c.now+=.25;broker:pulse(lease)end end
		return broker,c
	end
	test("never paid: the first try at .25 s, FirstRetries fast retries, then the normal spacing",function()
		assert(Contact.FirstRetries==3 and Contact.FirstRetry==1 and Contact.FirstOpportunity==.25)
		local _,c=fixture(true)
		c.hold(.25);assert(#c.awards==1 and c.awards[1]==.25,"the first pulse pays")
		c.hold(3.25);assert(#c.awards==4,"three fast retries, a second apart: "..#c.awards)
		c.hold(3.25+Contact.SpacingSeconds-.25);assert(#c.awards==4,"then the spacing: no write every second")
		c.hold(3.25+Contact.SpacingSeconds);assert(#c.awards==5)
		c.hold(3.25+Contact.SpacingSeconds*2);assert(#c.awards==6,"still the spacing")
	end)
	test("off (no options.first): today's window and spacing from the first refusal",function()
		local _,c=fixture(false)
		c.hold(Contact.OpportunitySeconds);assert(#c.awards==1)
		c.hold(Contact.OpportunitySeconds+Contact.SpacingSeconds-.25);assert(#c.awards==1)
	end)
	return {passed=#cases,cases=cases}
end
