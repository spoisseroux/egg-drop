-- The petting screen's pure rules that live in PetCuddleUI (beta 42 D13 and D15): what the hints call the pet, and the
-- vignette gui's order under the focus gui. The drawn screen itself is checked in Studio (PetFocusUI spec).
-- Usage (Client): require(<client>.ZZSpecs.PetCuddleUI)(<client>); offline in scripts/run_dash_server_specs.py.
return function(client)
	local Cuddle=require(client.PetCuddleUI)
	local cases={}
	local function test(name,run)run();table.insert(cases,name)end

	test("D13: the hints call a named pet by its name and an unnamed one (its pill reads Pet) by its species",function()
		assert(Cuddle.callName({name="Zivvi",named=true,species="Bear"})=="Zivvi")
		assert(Cuddle.callName({name="Pet",named=false,species="Bear"})=="Bear")
		assert(Cuddle.callName({name="Pet",named=false})=="Pet","no species: the pill's word")
		assert(Cuddle.callName({name="Bear"})=="Bear","an older card without the flag keeps its name")
		assert(Cuddle.callName(nil)=="your pet"and Cuddle.callName({name=""})=="your pet")
	end)

	test("D15: the vignette's own gui sits one below the focus gui (40 while it owns input, 9 otherwise), never negative",function()
		assert(Cuddle.underOrder(40)==39 and Cuddle.underOrder(9)==8 and Cuddle.underOrder(0)==0 and Cuddle.underOrder(nil)==0)
	end)

	test("Fable fix 6: an instant visit says Touch until Keep rubbing (from .6 s), held until .25 s of real rubbing",function()
		local C=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PetCuddle"))
		local instant=C.new("instant")
		assert(Cuddle.hintKey(instant,false,false)=="pet.cuddle.touch"and Cuddle.hintKey(instant,true,false)=="pet.cuddle.touch")
		assert(Cuddle.hintKey(instant,true,true)=="pet.cuddle.more","Keep rubbing! once more")
		assert(Cuddle.hintKey(C.new(false),true,true)=="pet.cuddle.rub"and Cuddle.hintKey(C.new(true),false,false)=="pet.cuddle.rub","other visits: Rub")
		assert(not C.moreDue(10,10.59)and C.moreDue(10,10.61)and not C.moreDue(10,11,true)and not C.moreDue(nil,11),"Keep rubbing! at .6 s, once")
		assert(not Cuddle.hintGone(0)and not Cuddle.hintGone(.24)and Cuddle.hintGone(.25)and not Cuddle.hintGone(nil))
	end)

	return{passed=#cases,cases=cases}
end
