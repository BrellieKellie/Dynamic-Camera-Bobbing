
---------------------------------------------------- Declarations
-------------------------- Services
local RunService = game:GetService("RunService")

local Players = game:GetService("Players")


-------------------------- Player
local Player : Player = Players.LocalPlayer

local Camera : Camera = workspace.CurrentCamera

local Character : Model = Player.Character or Player.CharacterAdded:Wait()
local Humanoid : Humanoid = Character:WaitForChild("Humanoid")
local Animator : Animator = Humanoid:WaitForChild("Animator")

local HumanoidRootPart : BasePart = Character:WaitForChild("HumanoidRootPart")
local torso : BasePart = Character:WaitForChild("Torso")
local leftarm : BasePart = Character:WaitForChild("Left Arm")
local rightarm : BasePart = Character:WaitForChild("Right Arm")
local leftleg : BasePart = Character:WaitForChild("Left Leg")
local rightleg : BasePart = Character:WaitForChild("Right Leg")


-- Redefine player on respawn
Player.CharacterAdded:Connect(function(NewCharacter)
	Character = NewCharacter

	Humanoid = Character:WaitForChild("Humanoid")
	Animator = Humanoid:WaitForChild("Animator")

	HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")
	torso = Character:WaitForChild("Torso")
	leftarm = Character:WaitForChild("Left Arm")
	rightarm = Character:WaitForChild("Right Arm")
	leftleg = Character:WaitForChild("Left Leg")
	rightleg = Character:WaitForChild("Right Leg")

end)



-------------------------- Constants
local BOBBING_STRENGHT = 1



-------------------------- Status
local Status = {
	lastHealth = Humanoid.Health
}



---------------------------------------------------- Functions (Boilerplate)
-------------------------- Camera

-- Interpolate the camera on a calculated easing style. This should be used for camera orientation only.
function InterpolateCameraOrientation(Camera : Camera, GoalOffset : CFrame, LoopResolution : number)
	if not Camera or not Camera:IsA("Camera") or not GoalOffset or not LoopResolution then return end


	-- HOW: as the index gets absolutely bigger (e.g. 0.85), the speed of the camera rotating is faster. 
	-- We want to use the difference of it to 1 (e.g. 0.15) to slow down the camera.

	for i = 1, -1, -LoopResolution do 
		local dt = RunService.RenderStepped:Wait()
		local Goal = Camera.CFrame * GoalOffset
		Camera.CFrame = Camera.CFrame:Lerp(Goal, math.clamp(((if i > 0 then 1 - i else 1 - -i) * (dt * 100)), 0, 1)) 
	end
end


-- Calculate the camera bobbing effect with the goal of the rotation provided.
local function RunCameraBobble(Rotation : Vector3, loopResolution : number, Speed : number, ReturnSpeed : number)

	-- Calculate the camera goals based on the resolution
	local TotalPositive = Rotation:Abs()
	local randomVerse = math.random(-1, 1)
	local loopIncrement = 1 / loopResolution

	local goalIn = CFrame.Angles(math.rad((-Rotation.X / loopIncrement) / 2), math.rad(((randomVerse * Rotation.X) / loopIncrement) / 2), math.rad(((Rotation.Z / 2) / loopIncrement)))
	local goalOut = CFrame.Angles(math.rad((Rotation.X / loopIncrement) / 2), math.rad(((-randomVerse * Rotation.X) / loopIncrement) / 2), math.rad(((-Rotation.Z / 2) / loopIncrement)))

	-- Calculate the camera bobbing effect based on limb orientation
	InterpolateCameraOrientation(Camera, goalIn, loopResolution * (Speed / 1))
	InterpolateCameraOrientation(Camera, goalOut, loopResolution * (ReturnSpeed / 1))
end




-------------------------- Animation

-- Find if the player is currently playing an idle animation, and if it is an idle animation return true.
local function isPlayingIdleAnimation()
	
	-- Loop through all the tracks and check if the animation is an idle animation.
	local tracks = Animator:GetPlayingAnimationTracks()
	
	for k, track : AnimationTrack in tracks do
		if track.IsPlaying and track.Priority == Enum.AnimationPriority.Idle 
			and (track.Name:lower() == "idle" or track.Name:lower() == "idle2") then
			return true
		end
	end
	
	return false -- Return false if loop went through and no idle animation was found.
end



-------------------------- Character

-- Find if the player is currently holding a tool. Returns boolean and the tool if true.
local function isHoldingTool()
	return Character:FindFirstChildOfClass("Tool") ~= nil, Character:FindFirstChildOfClass("Tool")
end




---------------------------------------------------- Character-based camera bobbing
-------------------------- Bobbing calculations

-- Apply bobbing to a limb based on its orientation difference.
local function RunPartBasedBobble(FactorPart : BasePart, Strength : number, loopResolution : number, 
	Speed : number, ReturnSpeed : number)

	if Players:GetAttribute("IsPlayerLocked") or Player:GetAttribute("IsCameraLocked") then return end

	-- Get whole CFrame difference
	local OrientationDifference = FactorPart.Orientation
	task.wait()
	OrientationDifference = (OrientationDifference - FactorPart.Orientation)

	local ODReduced = OrientationDifference * Strength

	RunCameraBobble(ODReduced, loopResolution, Speed, ReturnSpeed)
end



-------------------------- Extra Bobbing Features

-- Run frame based bobbing based on upper limbs if holding a tool.
local function TryToolBobbing(Strength : number)

	local isHoldingTool, Tool = isHoldingTool()
	if not isHoldingTool then return end
	
	RunPartBasedBobble(rightarm, Strength, 0.1, 1, 0.334)
	RunPartBasedBobble(leftarm, Strength, 0.1, 1, 0.334)

end


-- Runs frame based bobbing designed for attack hits.
local function HitBobbing(Strength : number)
	RunCameraBobble((Vector3.new(math.random(-100, 100), math.random(-100, 100), math.random(-100, 100)) / 100) * Strength, 0.1, 4, 1)
end


---------------------------------------------------- Function connections

-- Bob based on health change (e.g. damage from attack)
Humanoid.HealthChanged:Connect(function(newHealth)
	if newHealth < Status.lastHealth then
		local HealthDiff = Status.lastHealth - newHealth
		local Strength = (HealthDiff + 5) * BOBBING_STRENGHT
		HitBobbing(Strength)
	end
	Status.lastHealth = newHealth
end)


-------------------------- General Movement Bobbing

-- Run the bobbing loop
task.spawn(function()
	while task.wait() do

		if Humanoid.Health > 0 and not isPlayingIdleAnimation() then
			task.spawn(function()
				local Strength = 0.02 * BOBBING_STRENGHT

				RunPartBasedBobble(leftleg, Strength, 0.2, 1, 1)
				RunPartBasedBobble(rightleg, Strength, 0.2, 1, 1)
				RunPartBasedBobble(torso, Strength, 0.3, 1, 1)

				TryToolBobbing(Strength)
			end)
		end
	end

end)
