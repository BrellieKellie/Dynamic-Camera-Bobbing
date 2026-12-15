
-- CameraBobbing (Client)
-- Created by @LunixHenry2040
-- December 2026


--------------------------------------------------------------------------------
-- Declarations
--------------------------------------------------------------------------------

--// Services
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")


--// Constants
const BOBBING_STRENGTH = 1


--// Player
local Player : Player = Players.LocalPlayer

local Camera : Camera = workspace.CurrentCamera

local Character : Model = Player.Character or Player.CharacterAdded:Wait()
local Humanoid : Humanoid = Character:WaitForChild("Humanoid")
local Animator : Animator = Humanoid:WaitForChild("Animator")

local HumanoidRootPart : BasePart = Character:WaitForChild("HumanoidRootPart")
local Torso : BasePart = Character:WaitForChild("Torso")
local LeftArm : BasePart = Character:WaitForChild("Left Arm")
local RightArm : BasePart = Character:WaitForChild("Right Arm")
local LeftLeg : BasePart = Character:WaitForChild("Left Leg")
local RightLeg : BasePart = Character:WaitForChild("Right Leg")


-- Redefine player on respawn
Player.CharacterAdded:Connect(function(NewCharacter)
	Character = NewCharacter

	Humanoid = Character:WaitForChild("Humanoid")
	Animator = Humanoid:WaitForChild("Animator")

	HumanoidRootPart = Character:WaitForChild("HumanoidRootPart")
	Torso = Character:WaitForChild("Torso")
	LeftArm = Character:WaitForChild("Left Arm")
	RightArm = Character:WaitForChild("Right Arm")
	LeftLeg = Character:WaitForChild("Left Leg")
	RightLeg = Character:WaitForChild("Right Leg")
end)


--// State
local lastHealth = Humanoid.Health


--------------------------------------------------------------------------------
-- Functions
--------------------------------------------------------------------------------

--// Camera

--[[Interpolate the camera on a calculated easing style. 
	This should be used for camera orientation only.
	As the index gets absolutely bigger (e.g. 0.85), the speed of the camera rotating is faster. 
	We want to use the difference of it to 1 (e.g. 0.15) to slow down the camera. ]]
function interpolateCameraOrientation(camera : Camera, goalOffset : CFrame, loopIncrement : number)
	if not camera or not camera:IsA("Camera") or not goalOffset or not loopIncrement then return end
	
	for i = 1, -1, -loopIncrement do 
		local dt = RunService.RenderStepped:Wait()
		local goal = camera.CFrame * goalOffset
		camera.CFrame = camera.CFrame:Lerp(goal, math.clamp(((if i > 0 then 1 - i else 1 - -i) * (dt * 100)), 0, 1)) 
	end
end


-- Calculate the camera bobbing effect with the goal of the orientation provided.
local function runCameraBobble(targetOrientation : Vector3, loopResolution : number, Speed : number, ReturnSpeed : number)
	
	-- Calculate the camera goals based on the resolution
	local randomVerse = math.random(-1, 1)
	local loopIncrement = 1 / loopResolution
	
	local goalIn = CFrame.Angles(math.rad((-targetOrientation.X / loopIncrement) / 2), math.rad(((randomVerse * targetOrientation.X) / loopIncrement) / 2), math.rad(((targetOrientation.Z / 2) / loopIncrement)))
	local goalOut = CFrame.Angles(math.rad((targetOrientation.X / loopIncrement) / 2), math.rad(((-randomVerse * targetOrientation.X) / loopIncrement) / 2), math.rad(((-targetOrientation.Z / 2) / loopIncrement)))
	
	-- Calculate the camera bobbing effect based on limb orientation
	interpolateCameraOrientation(Camera, goalIn, loopResolution * (Speed / 1))
	interpolateCameraOrientation(Camera, goalOut, loopResolution * (ReturnSpeed / 1))
end


--// Animation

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


--// Character

-- Get if the player is currently holding a tool.
local function getHoldingTool() : Tool
	return Character:FindFirstChildOfClass("Tool")
end


--// Camera Bobbing

-- Apply bobbing to a limb based on its orientation difference.
local function runPartBasedBobble(factorPart : BasePart, strength : number, 
	loopResolution : number, speed : number, returnSpeed : number)
	if Player:GetAttribute("IsPlayerLocked") or Player:GetAttribute("IsCameraLocked") then return end

	-- Get whole CFrame difference
	local orientationDiff = factorPart.Orientation
	
	task.wait() -- Wait a frame to get a different CFrame
	
	orientationDiff = (orientationDiff - factorPart.Orientation)

	local adjustedDiff = orientationDiff * strength

	runCameraBobble(adjustedDiff, loopResolution, speed, returnSpeed)
end


-- Run frame based bobbing based on upper limbs if holding a tool.
local function runToolBobbing(strength : number)
	
	-- Check for tool
	local tool = getHoldingTool()
	if not tool then return end
	
	-- Run bobbing on the arms
	runPartBasedBobble(RightArm, strength, 0.1, 1, 0.334)
	runPartBasedBobble(LeftArm, strength, 0.1, 1, 0.334)
end


-- Runs frame based bobbing designed for attack hits.
local function runHitBobbing(strength : number)
	local orientation = (Vector3.new(math.random(-100, 100), math.random(-100, 100), math.random(-100, 100)) / 100) * strength
	runCameraBobble(orientation, 0.1, 4, 1)
end


--// Runtime

-- Handle bobbing on health changed.
local function onHealthChanged(newHealth : number)
	if not newHealth then return end
	
	-- Calculate bobble strength by the difference in health.
	if newHealth < lastHealth then
		local healthDiff = lastHealth - newHealth
		local strength = (healthDiff + 5) * BOBBING_STRENGTH
		
		runHitBobbing(strength)
	end
	
	lastHealth = newHealth
end


-- Handle runtime bobbing.
local function runtimeBobbing()
	
	-- Main loop
	while task.wait() do

		if Humanoid.Health > 0 and not isPlayingIdleAnimation() then
			task.spawn(function()
				local strength = 0.02 * BOBBING_STRENGTH

				runPartBasedBobble(LeftLeg, strength, 0.2, 1, 1)
				runPartBasedBobble(RightLeg, strength, 0.2, 1, 1)
				runPartBasedBobble(Torso, strength, 0.3, 1, 1)

				runToolBobbing(strength)
			end)
		end
	end
end


--// Connections
Humanoid.HealthChanged:Connect(onHealthChanged)


--// Initialize
task.spawn(runtimeBobbing)
