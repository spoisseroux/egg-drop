-- Does the game window have focus? (beta 44 note 13, DIAGNOSIS "shared root suspicion"; ARCH-REVIEW-SIMPLIFY 10). Spencer
-- alt-tabs to type notes: the lessons' ignore clock, the gift bubbles' nudge and park clocks and the Show me ring count
-- only focused time, so nothing is parked or skipped while he is away. WindowFocusReleased sets it false; WindowFocused,
-- or any input at all (the focused event may never come), sets it true again. One shared state; started on first use.
-- Beta 46 notes 1 and 15: "any input" includes the mouse moving or the wheel over the game and a stick pushed
-- (InputChanged), so a player back from alt-tab who only moves the mouse is focused again.
local Focus={}
Focus.state=true
Focus.lostAt=nil -- os.clock() when focus was last lost (nil while focused)
-- Pure: the state after an event ("lost", "gained", "input").
function Focus.after(state,event)
	if event=="lost"then return false end
	if event=="gained"or event=="input"then return true end
	return state
end
-- Pure: does this InputChanged count as the player being here? The mouse, its wheel, a touch or a stick.
local Moves={MouseMovement=true,MouseWheel=true,Touch=true}
local Sticks={Thumbstick1=true,Thumbstick2=true}
function Focus.moved(input)
	if input==nil then return false end
	local kind,key=input.UserInputType,input.KeyCode
	return(kind~=nil and Moves[kind.Name]==true)or(key~=nil and Sticks[key.Name]==true)
end
Focus.MoveGrace=2 -- s after losing focus before a mouse move alone counts as back
function Focus.set(event)
	local before=Focus.state
	Focus.state=Focus.after(Focus.state,event)
	if before and not Focus.state then Focus.lostAt=os.clock()elseif Focus.state then Focus.lostAt=nil end
end
function Focus.start()
	if Focus.started then return end
	Focus.started=true
	local ok,UIS=pcall(function()return game:GetService("UserInputService")end)
	if not ok or not UIS then return end
	pcall(function()
		UIS.WindowFocusReleased:Connect(function()Focus.set("lost")end)
		UIS.WindowFocused:Connect(function()Focus.set("gained")end)
		UIS.InputBegan:Connect(function()Focus.set("input")end)
		-- Code review (beta 47, 2): Roblox can send mouse moves while the cursor merely passes over an unfocused window,
		-- so a move counts as focus only some time after the window lost it (a click or key always counts).
		UIS.InputChanged:Connect(function(input)
			if Focus.moved(input)and(Focus.lostAt==nil or os.clock()-Focus.lostAt>Focus.MoveGrace)then Focus.set("input")end
		end)
	end)
end
function Focus.focused()
	if not Focus.started then Focus.start()end
	return Focus.state
end
return Focus
