-- Studio Edit (execute_luau, datamodel_type "Edit"), after the pals' FBX files are uploaded as Models: loads each one, reads
-- its meshes and returns the "pets" part of assets/garden-babies/pals-studio-import.json. Nothing is parented or saved.
-- Fill in the uploaded Model ids first.
local IDS={puppy=0,kitten=0,fox=0,fawn=0,axolotl=0,dragon=0}
local InsertService,HttpService=game:GetService("InsertService"),game:GetService("HttpService")
local out={}
for species,id in pairs(IDS)do
	if id>0 then
		local ok,model=pcall(InsertService.LoadAsset,InsertService,id)
		if not ok then return species.." failed: "..tostring(model)end
		local parts={}
		for _,p in ipairs(model:GetDescendants())do
			if p:IsA("MeshPart")then
				-- raw 100x MeshSize and the import's template-space position x100, as bunny-studio-import.json
				parts[p.Name]={id=string.gsub(p.MeshId,"^http.-id=","rbxassetid://"),ms={p.MeshSize.X,p.MeshSize.Y,p.MeshSize.Z},
					pos={p.Position.X*100,p.Position.Y*100,p.Position.Z*100},size={p.Size.X,p.Size.Y,p.Size.Z}}
			end
		end
		out[species]={assetId=tostring(id),parts=parts}
		model:Destroy()
	end
end
return HttpService:JSONEncode(out)
