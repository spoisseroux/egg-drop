-- Deck v2 tension (2026-12-02, Fable DECK-V2-DESIGN D): the Tidy stamp's line, drawn on the board so the prize at risk is
-- visible while playing. A dotted gold line at the heat's tidy height (BoardConfig heat bonusHeight) with a small
-- "★ TIDY" tag; while the pile's top is over it the line and tag dim and the tag reads "☆ TIDY"; back under, it
-- relights with a soft tick. Presentation only (the sim decides tidy at the round's end). Hidden with FeatureFlags.DeckStars
-- off, on the Welcome round and when the round is over.
local UICopy=require(game:GetService("ReplicatedStorage").Shared.UICopy)
local Line={}
Line.__index=Line
Line.Gold=Color3.fromHex("#FFD86B")
Line.Dashes=18
-- Fable PHONE-READABILITY D: 3 pt dashes at .15 lit / .65 dim, the tag 13 with an ink stroke (was 2 pt, .35 / .8, 11)
Line.LitAlpha,Line.DimAlpha=.15,.65 -- dash transparency lit / dimmed
-- Pure: lit when the pile's top is at or under the line (a small margin so a ball resting on it does not flicker).
function Line.lit(top,lineY)return type(top)~="number"or type(lineY)~="number"or top<=lineY+.05 end

function Line.new(parent,options)
	options=options or {}
	local self=setmetatable({audio=options.audio,lit=true,shown=false},Line)
	local root=Instance.new("Frame");root.Name="TidyLine";root.BackgroundTransparency=1;root.BorderSizePixel=0
	root.AnchorPoint=Vector2.new(0,.5);root.ZIndex=5;root.Visible=false;root.Active=false;root.Parent=parent
	for index=1,Line.Dashes do
		local dash=Instance.new("Frame");dash.Name="Dash";dash.BorderSizePixel=0;dash.BackgroundColor3=Line.Gold
		dash.BackgroundTransparency=Line.LitAlpha;dash.ZIndex=5
		dash.Position,dash.Size=UDim2.fromScale((index-1)/Line.Dashes,.5),UDim2.new(.35/Line.Dashes,0,0,3)
		dash.AnchorPoint=Vector2.new(0,.5);dash.Parent=root
	end
	local tag=Instance.new("TextLabel");tag.Name="Tag";tag.BackgroundTransparency=1;tag.ZIndex=6
	tag.AnchorPoint=Vector2.new(0,1);tag.Position=UDim2.new(0,4,.5,-3);tag.Size=UDim2.fromOffset(0,16);tag.AutomaticSize=Enum.AutomaticSize.X
	tag.FontFace=Font.new("rbxasset://fonts/families/BuilderSans.json",Enum.FontWeight.Bold);tag.TextSize=13
	tag.TextColor3=Line.Gold;tag.TextStrokeColor3=Color3.fromHex("#15143A");tag.TextStrokeTransparency=.2;tag.Text="★ "..UICopy.get("deck.stars.tidy");tag.Parent=root
	self.root,self.tag=root,tag
	return self
end
function Line:place(left,width,lineY)
	self.root.Position=UDim2.fromOffset(left,lineY);self.root.Size=UDim2.fromOffset(width,8)
end
-- show: the line is wanted (a field round on, stars on, not over); top / lineY: the pile's top and the line, in studs.
function Line:update(show,top,lineY,audible)
	if self.root.Visible~=show then self.root.Visible=show end
	-- code review: hidden, the line goes back to its lit look (a round that ended over it never starts the next one dim)
	if not show then if not self.lit then self:paint(true)end;return end
	local lit=Line.lit(top,lineY)
	if lit==self.lit then return end
	self:paint(lit)
	if lit and audible and self.audio then pcall(function()self.audio:play("deck_tidy_relight",1,.28)end)end
end
function Line:paint(lit)
	self.lit=lit
	for _,dash in ipairs(self.root:GetChildren())do
		if dash:IsA("Frame")then dash.BackgroundTransparency=if lit then Line.LitAlpha else Line.DimAlpha end
	end
	self.tag.TextTransparency=if lit then 0 else .25
	self.tag.Text=(if lit then "★ "else "☆ ")..UICopy.get("deck.stars.tidy")
end
function Line:destroy()self.root:Destroy()end
return Line
