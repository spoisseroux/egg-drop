-- Read-only Studio probe for walk-through meshes (beta 46 note 5: "a lot of missing colliders around on meshes too, just
-- in general, players can walk thru some stuff"). Run through Studio MCP execute_luau on the beta place
-- (107705084891479) in Play mode on the CLIENT (the Aero kit, the grove and the world finish art are client or server
-- clones: Play shows them all). It changes nothing: it lists every visible part that does not collide, stands in the
-- walking band (ground to ground + 5 studs at its footprint) and is at least 1 stud across, with no colliding part
-- (visible or not: the invisible boxes, columns and balls count) overlapping the middle of its box. Merged island meshes
-- (WorldMesh spanning more than 60 studs) are skipped: their own collision is the mesh's. Plants (foliage, leaf,
-- understory, frond bushes), light, glow, water and cloud are walk-through by design and skipped too.
-- Output: one line per candidate, biggest footprint first: full name, centre, size, ground there. Paste the list into
-- artifacts/qa-2026-11-28-beta46/WORLD-ART-NEEDS.md (collision section) for the code lane to cover with boxes.
local Shared=game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Layout=require(Shared:WaitForChild("HollowWorldLayout"))
local skipKinds={foliage=true,foliage_blossom=true,leaf=true,grass=true,glow=true,glow_warm=true,glow_aqua=true,glow_pink=true,
	water=true,water_stream=true,water_pool=true,foam=true,cloud=true,bubble=true,fall=true,kitfoam=true,ray=true}
local function kind(part)
	return string.match(part.Name,"__([%a_]+)")or ""
end
local function visible(part)
	return part.Transparency<.9 and part.LocalTransparencyModifier<.9
end
local solids,candidates={},{}
for _,part in ipairs(workspace:GetDescendants())do
	if part:IsA("BasePart")and not part:IsDescendantOf(workspace.CurrentCamera)then
		local character=part:FindFirstAncestorOfClass("Model")
		if character and character:FindFirstChildOfClass("Humanoid")then continue end
		if part.CanCollide then
			table.insert(solids,part)
		elseif visible(part)then
			local s=part.Size
			local merged=part:GetAttribute("WorldMesh")==true and math.max(s.X,s.Z)>60
			local dressing=part:GetAttribute("WorldDressing")~=nil
			if not merged and not dressing and not skipKinds[kind(part)]and math.max(s.X,s.Z)>=1 and s.Y>=.8 then
				table.insert(candidates,part)
			end
		end
	end
end
-- Overlap of two oriented boxes, approximated by their world AABBs (enough for a list to look at).
local function aabb(cf,size)
	local r,u,l=cf.RightVector,cf.UpVector,cf.LookVector
	local e=Vector3.new(math.abs(r.X)*size.X+math.abs(u.X)*size.Y+math.abs(l.X)*size.Z,
		math.abs(r.Y)*size.X+math.abs(u.Y)*size.Y+math.abs(l.Y)*size.Z,
		math.abs(r.Z)*size.X+math.abs(u.Z)*size.Y+math.abs(l.Z)*size.Z)/2
	return cf.Position-e,cf.Position+e
end
local function overlaps(a0,a1,b0,b1)
	return a0.X<b1.X and b0.X<a1.X and a0.Y<b1.Y and b0.Y<a1.Y and a0.Z<b1.Z and b0.Z<a1.Z
end
local boxes={}
for i,p in ipairs(solids)do local lo,hi=aabb(p.CFrame,p.Size);boxes[i]={lo,hi}end
local out={}
for _,part in ipairs(candidates)do
	local c=part.Position
	local ground=Layout.groundY(c.X,c.Z)
	local lo,hi=aabb(part.CFrame,part.Size)
	if hi.Y>ground+.3 and lo.Y<ground+5 then
		-- The middle half of the part's box: is any colliding part in it?
		local mid0,mid1=aabb(part.CFrame,part.Size*.5)
		local covered=false
		for _,b in ipairs(boxes)do if overlaps(mid0,mid1,b[1],b[2])then covered=true;break end end
		if not covered then
			table.insert(out,{part=part,area=(hi.X-lo.X)*(hi.Z-lo.Z),ground=ground})
		end
	end
end
table.sort(out,function(a,b)return a.area>b.area end)
local lines={string.format("walk-through candidates: %d (of %d visible non-colliding parts, %d colliders)",#out,#candidates,#solids)}
for i,row in ipairs(out)do
	if i>80 then table.insert(lines,"... "..(#out-80).." more");break end
	local p,s=row.part.Position,row.part.Size
	table.insert(lines,string.format("%s  at (%.1f, %.1f, %.1f)  size (%.1f, %.1f, %.1f)  ground %.1f",row.part:GetFullName(),p.X,p.Y,p.Z,s.X,s.Y,s.Z,row.ground))
end
print(table.concat(lines,"\n"))
return table.concat(lines,"\n")
