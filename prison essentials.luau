-- made by juju_le_belge, from pure hatered
-- feel free to skid, im gone
-- tons of unfinished stuff and i won't finish them
-- put alot of work and hate into this
-- some parts are obviously ai and some others are obviously human

if game.PlaceId ~= 155615604 and game.PlaceId ~= 135564683255158 and _env.devMode ~= true then
	notify("Prison Essentials", "This game is not supported (PlaceId: " .. tostring(game.PlaceId) .. ").")
	return
end

local fflags = {
	["DFIntS2PhysicsSenderRate"] = 9999,
	["DFIntDataSenderRate"] = 9999,
	["DFIntPhysicsSenderMaxBandwidthBps"] = 2^31-1,
	["DFIntNumFramesToKeepAfterInterpolation"] = 1,
}

for flag, value in pairs(fflags) do
	pcall(function()
		setfflag(flag, value)
	end)
end

while not game:IsLoaded() do
	task.wait(.2)
end

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")

local localPlayer = Players.LocalPlayer

local userRemoteControlWhitelist = {
	[1381151434] = true,
	[9145178925] = true,
	[4904124487] = true,
	[1650710859] = true,
}

local blacklistedAnimIds = {
	[148840371] = true,
	[72042024] = true,
}

local carflingOffsets = {
	CFrame.new(-1.44970703, -2.206954956, 8.91259766),
	CFrame.new(-1.44970703, -2.206954956, 8.41259766),
}

local carKidnapOffsets = {
	CFrame.new(-5, .2, 0),
	CFrame.new(0, .2, -5),
	CFrame.new(-5, .2, -5),
}

local wheelFlingTargets = {
	[1] = "Head",
	[2] = "Torso",
	[3] = "Head",
	[4] = "Torso",
}

local customToolEntries = {
	"Crude Knife",
	"Hammer",
}

storedCars = {}

local modcarEnabled = false
local killAuraEnabled = false
local killAuraShooting = false
local hidetoolsEnabled = false
local moddedGunsEnabled = false
local noSpreadGunsEnabled = false
local useWhitelist = true
local gunMacroEnabled = false
local antiTaseEnabled = false
local corpseDeleteEnabled = false
local bruteForceAntiFlingEnabled = false
local replicationOffsetEnabled = false
local autoStealCarEnabled = false
local lagOtherClientsEnabled = false
local stopBlacklistedAnimsEnabled = false
local fakeDesyncEnabled = false
local playerAttachEnabled = false
local useRakNetMode = false
local useDesync = false
local punchAuraEnabled = false
local antiCarFlingEnabled = false
local carFlingActive = false
local kidnapFlingActive = false

local antiCarFlingConn = nil
local corpseDeleteCharConn = nil
local bruteForceConns = {}
local replicationOffsetCharConn = nil
local autoStealConn = nil
local fakeDesyncCharConn = nil
local selectedTargetName = nil

local originalGunAttributes = {}
local originalNoSpreadGunAttributes = {}
local cars = {}
local carParts = {}
local killAuraWhitelist = {}
local antiTaseConnections = {}
local rakNetFunctions = {}
local replicationOffsets = {
	Vector3.new(0, -6, 0)
}

local gunTracers = nil
pcall(function()
	local sharedModules = ReplicatedStorage:FindFirstChild("SharedModules")
	local tracersMod = sharedModules and sharedModules:FindFirstChild("GunTracers")
	if tracersMod then
		gunTracers = require(tracersMod)
	end
end)

local simRadius = 2048
local carFlingSpeed = 1000
local getToolSpeed = .05
local kickDelay = .05
local moddedSpeed = 80
local moddedTorque = 2
local wheelauraSpeed = 10
local wheelauraOffset = 12
local gunMacroSwitchDelayMs = 25
local lastGunMacroSwitchTime = 0
local gunMacroIndex = 1
local switchModulo = 4
local firstRadius = 7.5
local secondRadius = 7.5
local farCFrame = CFrame.new(-50000, 50000, 50000)
local infCFrame = CFrame.new(math.huge, math.huge, math.huge)
local closeCFrame = CFrame.new(0, 0, 2000)
local activeKidnapFlingCar = nil
local lastDeathCFrame = nil
local safeTp = false
local lastPos = nil

local DEBUG_ENABLED = false
local DEBUG_LIFETIME = .16

local function createDebugPoint(position, color, size, name)
	if not DEBUG_ENABLED then return end
	local part = Instance.new("Part")
	part.Name = name or "DebugPoint"
	part.Size = Vector3.new(size or 0.4, size or 0.4, size or 0.4)
	part.Shape = Enum.PartType.Ball
	part.Color = color or Color3.fromRGB(255, 255, 255)
	part.Material = Enum.Material.Neon
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CFrame = CFrame.new(position)
	part.Parent = Workspace
	
	Debris:AddItem(part, DEBUG_LIFETIME)
	return part
end

local function getCar()
	for i = #storedCars, 1, -1 do
		local carData = storedCars[i]
		if not carData then continue end
		if not carData.Using then
			carData.Using = true
			storedCars[i] = carData
			return carData.car
		end
	end
	return nil
end

local function freeCar(car)
	if not car then return end
	for i = #storedCars, 1, -1 do
		local carData = storedCars[i]
		if carData.car == car then
			carData.Using = false
			storedCars[i] = carData
			return
		end
	end
end

local function createDebugRay(startPos, endPos, color)
	if not DEBUG_ENABLED then return end
	local distance = (endPos - startPos).Magnitude
	if distance < 0.001 then return end

	local rayPart = Instance.new("Part")
	rayPart.Name = "DebugRay"
	rayPart.Size = Vector3.new(0.1, 0.1, distance)
	rayPart.Color = color or Color3.fromRGB(255, 0, 0)
	rayPart.Material = Enum.Material.Neon
	rayPart.Anchored = true
	rayPart.CanCollide = false
	rayPart.CanQuery = false
	rayPart.CanTouch = false
	rayPart.CFrame = CFrame.lookAt(startPos, endPos) * CFrame.new(0, 0, -distance / 2)
	rayPart.Parent = Workspace

	Debris:AddItem(rayPart, DEBUG_LIFETIME)
	return rayPart
end

local function setHumanoidRootPartCFrame(targetCFrame)
	local root = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	if useRakNetMode then
		rakNetFunctions.setSpoofPosition(true, targetCFrame.Position)
		RunService.Heartbeat:Wait()
		return
	end
	root.CFrame = targetCFrame
	RunService.PostSimulation:Wait()
	root.CFrame = farCFrame
	RunService.Heartbeat:Wait()
	root.CFrame = targetCFrame
end

local function fetchTools(toolNames, speaker)
    local character = speaker.Character
    if not character then return end
    
    local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChild("Humanoid")
    if not humanoidRootPart or not humanoid then return end

    local givers = workspace.Prison_ITEMS:GetChildren()
	local workspaceChildren = workspace:GetChildren()

	for _, v in workspaceChildren do
		if table.find(customToolEntries, v.Name) then
			table.insert(givers, v)
		end
	end

    local giversToInteract = {}

    for _, rawName in toolNames do
        local toolName = rawName:lower():gsub("[%s%-_]", "")
        local candidates = {}

        for _, folder in givers do
            if folder:IsA("Folder") then
                for _, item in folder:GetChildren() do
                    if item.Name:lower():gsub("[%s%-_]", ""):find(toolName) then
                        table.insert(candidates, item)
                    end
                end
            elseif folder:IsA("BasePart") or (folder:IsA("Model") and folder.Name:lower():gsub("[%s%-_]", ""):find(toolName)) then
                table.insert(candidates, folder)
            end
        end

        local closestGiver = nil
        local closestDistance = math.huge
        for _, candidate in candidates do
            local dist = (humanoidRootPart.CFrame.Position - candidate:GetPivot().Position).Magnitude
            if dist < closestDistance then
                closestDistance = dist
                closestGiver = candidate
            end
        end

        if closestGiver then
            table.insert(giversToInteract, closestGiver)
        end
    end

    if #giversToInteract == 0 then
        notify("Prison Essentials:", "No matching tools found.")
        return
    end

    local oldCframe = humanoidRootPart.CFrame
    safeTp = true

	local function equipTools()
		for i, v in speaker.Character:GetChildren() do
			if v:IsA("Tool") then
				v.Parent = speaker.Backpack
			end
		end
		local tools = speaker.Backpack:GetChildren()
		local nonGuns = {}
		for i, tool in ipairs(tools) do
			if tool:GetAttribute("ToolType") ~= "Gun" then
				table.insert(nonGuns, tool)
			end
		end
		if #nonGuns == 0 then return end
		RunService.Heartbeat:Wait()
		for i, v in nonGuns do
			v.Parent = character
		end
		RunService.Heartbeat:Wait()
		RunService.Heartbeat:Wait()
		for i, v in speaker.Backpack:GetChildren() do
			v.Parent = character
		end
	end

	equipTools()

    for _, giver in giversToInteract do
        local giverCFrame = giver:GetPivot()
        local itemPart = giver:FindFirstChildWhichIsA("BasePart")
        
        local t = 0
		equipTools()
		local last = os.clock()
        while t < getToolSpeed do
            local dt = os.clock() - last
            t = t + dt
			last = os.clock()
            
			setHumanoidRootPartCFrame(giverCFrame + Vector3.new(0, -8, 0))
            humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
            humanoidRootPart.AssemblyAngularVelocity = Vector3.zero
            
            if itemPart then
                task.spawn(function()
					if giver.Parent == workspace then
						ReplicatedStorage.Remotes.GiverPressed:FireServer(giver)
					else
                    	ReplicatedStorage.Remotes.InteractWithItem:InvokeServer(itemPart)
					end
                end)
            end
            humanoid:ChangeState(Enum.HumanoidStateType.Running)
        end
		--task.wait(.02)
    end

    setHumanoidRootPartCFrame(oldCframe)
	rakNetFunctions.setSpoofPosition(false)
    humanoid:ChangeState(Enum.HumanoidStateType.Running)
    humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
    humanoidRootPart.AssemblyAngularVelocity = Vector3.zero
	execCmd("unequiptools")
end

local cachedGuns = {}

local function getAllGuns()
    table.clear(cachedGuns)
    
    local player = Players.LocalPlayer
    if not player then return cachedGuns end

    local function scanContainer(container)
        if not container then return end
        for _, item in ipairs(container:GetChildren()) do
            if item:IsA("Tool") and item:GetAttribute("ToolType") == "Gun" then
                table.insert(cachedGuns, item)
            end
        end
    end

    scanContainer(player.Character)
    scanContainer(player:FindFirstChildOfClass("Backpack"))

    return cachedGuns
end

local NUM_SAMPLES = 22
local localSurfaceOffsets = table.create(NUM_SAMPLES)

do
	local phi = math.pi * (3 - math.sqrt(5)) -- Golden angle
	for i = 0, NUM_SAMPLES - 1 do
		local z = - (1 - (i / (NUM_SAMPLES - 1))) 
		local radius = math.sqrt(1 - z * z)
		local theta = phi * i

		local x = math.cos(theta) * radius
		local y = math.sin(theta) * radius
		localSurfaceOffsets[i + 1] = Vector3.new(x, y, z)
	end
end

local ball1Points = table.create(NUM_SAMPLES)
local ball2Points = table.create(NUM_SAMPLES)

local NUM_PAIRS = NUM_SAMPLES * NUM_SAMPLES
local pairIndices = table.create(NUM_PAIRS)
local pairDistances = table.create(NUM_PAIRS)

do
	local idx = 1
	for i = 1, NUM_SAMPLES do
		for j = 1, NUM_SAMPLES do
			pairIndices[idx] = i * 64 + j
			idx += 1
		end
	end
end

do
	local sendRateHz = 60
	local transportChannel = 0
	local timestampLeadMs = 500
	local stepTickLead = 300
	local defaultBurstPairs = 6
	local desyncPulseInterval = 0.15

	local _header30 = nil
	local _basePayload15 = nil
	local _basePos = nil
	local _timeOffset = 0
	local _tickOffset = 0
	local _seq = 0

	local _spoofThread = nil
	local _isSpoofing = false
	local _currentSpoofBuf = nil

	local _desyncThread = nil
	local _isDesynced = false

	local _outBuf = buffer.create(50)

	localPlayer.CharacterAdded:Connect(function(newChar)
		rakNetFunctions.clearSpoofData()
	end)

	local function writeSignedBits50(buf, bitOffset, bitWidth, signedVal)
		local maxVal = 2 ^ bitWidth
		local val = math.round(signedVal)
		if val < 0 then
			val = val + maxVal
		end
		val = val % maxVal

		for i = 0, bitWidth - 1 do
			local bit = bit32.band(bit32.rshift(val, i), 1)
			local pos = bitOffset + i
			local byteIdx = math.floor(pos / 8)
			local bitInByte = pos % 8
			local curByte = buffer.readu8(buf, byteIdx)

			if bit == 1 then
				curByte = bit32.bor(curByte, bit32.lshift(1, bitInByte))
			else
				curByte = bit32.band(curByte, bit32.bnot(bit32.lshift(1, bitInByte)))
			end
			buffer.writeu8(buf, byteIdx, curByte)
		end
	end

	local function buildAirborne50Template(baseHeader30, basePayload15, basePos, targetPos)
		local buf = buffer.create(50)
		buffer.copy(buf, 0, baseHeader30, 0, 30)
		buffer.copy(buf, 30, basePayload15, 0, 15)

		local dx = (targetPos.X - basePos.X)
		local dy = (targetPos.Y - basePos.Y)
		local dz = (targetPos.Z - basePos.Z)

		local adjX = basePos.X + dx
		local adjY = basePos.Y + dy
		local adjZ = basePos.Z + dz

		-- 1. Integer Y height (0-255 studs) written directly into Byte 29
		local yClamped = math.clamp(adjY, 0, 255.96875)
		local yInt = math.floor(yClamped)
		buffer.writeu8(buf, 29, yInt)

		-- 2. X Coordinate at payload bit 0 (packet bit 240): 25-bit signed * 8192
		writeSignedBits50(buf, 30 * 8 + 0, 25, adjX * 8192)

		-- 3. Z Coordinate at payload bit 25 (packet bit 265): 21-bit signed * 512
		writeSignedBits50(buf, 30 * 8 + 25, 21, adjZ * 512)

		-- 4. Fractional Y sub-stud precision (5 bits, 0..31) at payload bit 46 (packet bit 286)
		local yFrac = math.floor((yClamped - yInt) * 32)
		writeSignedBits50(buf, 30 * 8 + 46, 5, yFrac)

		-- Trailing padding bytes 47-49
		buffer.writeu8(buf, 47, 0)
		buffer.writeu8(buf, 48, 0)
		buffer.writeu8(buf, 49, 0)

		return buf
	end

	-- 1. One-shot airborne calibration (auto-jumps if grounded, disconnects immediately -> 100% FPS)
	local function captureSpot(timeout)
		if not RakNet or not RakNet.OnPacketSend then
			notify("Prison Essentials", "RakNet API is not available in this executor.")
			return false
		end
		local maxWait = timeout or 5
		local captured = false

		local char = localPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum then
			return false
		end

		local conn
		conn = RakNet.OnPacketSend.Connect(function(packet)
			if packet.ID == 0x1B and packet.Size == 50 and not captured then
				local b = packet.Data
				local now = os.clock()

				_timeOffset = buffer.readu32(b, 1) - math.floor(now * 1000)
				_tickOffset = buffer.readu32(b, 9) - math.floor(now * 60)
				_seq = (buffer.readu16(b, 45) + 15) % 65536

				_header30 = buffer.create(30)
				buffer.copy(_header30, 0, b, 0, 30)

				_basePayload15 = buffer.create(15)
				buffer.copy(_basePayload15, 0, b, 30, 15)
				_basePos = hrp.Position

				captured = true
				conn:Disconnect()
			end
		end)

		local start = os.clock()
		while not captured and (os.clock() - start) < maxWait do
			task.wait(0.05)
		end

		if not captured and conn then
			conn:Disconnect()
		end

		return captured
	end

	local function sendRawTemplate50(template50, msShift, tickShift)
		if not RakNet or not RakNet.is_enabled or not template50 then
			return false
		end

		local now = os.clock()
		_seq = (_seq + 1) % 65536

		buffer.copy(_outBuf, 0, template50, 0, 50)

		buffer.writeu32(_outBuf, 1, math.floor(now * 1000) + _timeOffset + (msShift or 0))
		buffer.writeu32(_outBuf, 9, math.floor(now * 60) + _tickOffset + (tickShift or 0))
		buffer.writeu16(_outBuf, 45, _seq)

		RakNet.send({
			Data = _outBuf,
			Priority = RakNet.PacketPriority.HIGH_PRIORITY,
			Reliability = RakNet.PacketReliability.UNRELIABLE_SEQUENCED,
			OrderingChannel = 0,
			TransportChannel = transportChannel,
		})

		return true
	end

	-- Helper: instant (old + future) burst
	local function sendBurst50(template50, pairsCount)
		local count = pairsCount or defaultBurstPairs
		for _ = 1, count do
			sendRawTemplate50(template50, -timestampLeadMs, -stepTickLead)
			sendRawTemplate50(template50, timestampLeadMs, stepTickLead)
		end
	end

	-- Internal helper: stops spoof thread & sends return burst without canceling _desyncThread
	local function stopSpoofOnly(clearCache)
		if _spoofThread then
			task.cancel(_spoofThread)
			_spoofThread = nil
		end

		if _isSpoofing and _header30 and _basePayload15 then
			local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
			local returnPos = if hrp then hrp.Position else _basePos
			local returnBuf = buildAirborne50Template(_header30, _basePayload15, _basePos, returnPos)
			sendBurst50(returnBuf, defaultBurstPairs)
		end

		_isSpoofing = false
		_currentSpoofBuf = nil

		if clearCache then
			_header30 = nil
			_basePayload15 = nil
			_basePos = nil
		end
	end

	rakNetFunctions.getSpoofStatus = function()
		return _isSpoofing, _currentSpoofBuf
	end

	rakNetFunctions.getDesyncStatus = function()
		return _isDesynced
	end

	rakNetFunctions.clearSpoofData = function()
		if _desyncThread then
			task.cancel(_desyncThread)
			_desyncThread = nil
		end
		_isDesynced = false
		stopSpoofOnly(true)
	end

	rakNetFunctions.setSpoofPosition = function(enabled, customPos)
		if not enabled then
			-- Keep cached calibration if Desync is pulsing, otherwise clear cache cleanly
			stopSpoofOnly(not _isDesynced)
			return true
		end

		if not _header30 or not _basePayload15 then
			if not captureSpot(5) then
				warn("Failed to capture 50-byte airborne 0x1B packet.")
				return false
			end
		end

		local targetPos = customPos or _basePos
		_currentSpoofBuf = buildAirborne50Template(_header30, _basePayload15, _basePos, targetPos)

		-- If already spoofing, let the existing 60Hz thread send the updated _currentSpoofBuf!
		if _isSpoofing and _spoofThread then
			return true
		end

		_isSpoofing = true
		sendBurst50(_currentSpoofBuf, defaultBurstPairs)

		_spoofThread = task.spawn(function()
			local interval = 1 / sendRateHz
			while _isSpoofing do
				if _currentSpoofBuf then
					sendRawTemplate50(_currentSpoofBuf, timestampLeadMs, stepTickLead)
				end
				task.wait(interval)
			end
		end)

		return true
	end

	rakNetFunctions.setDesync = function(enabled, customPos)
		if _desyncThread then
			task.cancel(_desyncThread)
			_desyncThread = nil
		end

		if not enabled then
			_isDesynced = false
			rakNetFunctions.setSpoofPosition(false)
			return true
		end

		if not _header30 or not _basePayload15 then
			if not captureSpot(5) then
				warn("Failed to capture 50-byte airborne 0x1B packet.")
				return false
			end
		end

		local pulseTarget = customPos or _basePos

		_isDesynced = true
		_desyncThread = task.spawn(function()
			while _isDesynced do
				rakNetFunctions.setSpoofPosition(true, pulseTarget)
				task.wait(desyncPulseInterval)
				if not _isDesynced then
					break
				end
				rakNetFunctions.setSpoofPosition(false)
				task.wait(desyncPulseInterval)
			end
		end)

		return true
	end
end


local ballRaycastParams = RaycastParams.new()
ballRaycastParams.FilterType = Enum.RaycastFilterType.Exclude

function getClosestVisibleSpotDualSurface(ball1, ball2)
	local radius1 = firstRadius
	local radius2 = secondRadius
	local pos1 = ball1.Position
	local pos2 = ball2.Position

	--pos1 = ball1.AssemblyLinearVelocity * (Players.LocalPlayer:GetNetworkPing() / 15) + pos1
	--pos2 = ball2.AssemblyLinearVelocity * (Players.LocalPlayer:GetNetworkPing() / 15) + pos2

	ballRaycastParams.FilterDescendantsInstances = {ball1}

	local cframe1 = CFrame.lookAt(pos1, pos2)
	for i = 1, NUM_SAMPLES do
		local worldPoint = cframe1:PointToWorldSpace(localSurfaceOffsets[i] * radius1)
		ball1Points[i] = worldPoint
		if DEBUG_ENABLED then
			createDebugPoint(worldPoint, Color3.fromRGB(0, 255, 255), 0.3, "HemispherePoint1")
		end
	end

	local cframe2 = CFrame.lookAt(pos2, pos1)
	for i = 1, NUM_SAMPLES do
		local worldPoint = cframe2:PointToWorldSpace(localSurfaceOffsets[i] * radius2)
		ball2Points[i] = worldPoint
		if DEBUG_ENABLED then
			createDebugPoint(worldPoint, Color3.fromRGB(0, 150, 255), 0.3, "HemispherePoint2")
		end
	end

	for i = 1, NUM_SAMPLES do
		local p1 = ball1Points[i]
		for j = 1, NUM_SAMPLES do
			local packedId = i * 64 + j
			pairDistances[packedId] = (ball2Points[j] - p1).Magnitude
		end
	end

	table.sort(pairIndices, function(a, b)
		return pairDistances[a] < pairDistances[b]
	end)

	for i = 1, NUM_PAIRS do
		local packedId = pairIndices[i]
		
		local p1Idx = math.floor(packedId / 64)
		local p2Idx = packedId % 64

		local p1 = ball1Points[p1Idx]
		local p2 = ball2Points[p2Idx]
		local rayDir = p2 - p1

		local hitResult = Workspace:Raycast(p1, rayDir, ballRaycastParams)

		local isClear = not hitResult or hitResult.Instance == ball2 or hitResult.Instance:IsDescendantOf(ball2)

		if isClear then
			local finalTargetSpot = hitResult and hitResult.Position or p2

			if DEBUG_ENABLED then
				createDebugRay(p1, finalTargetSpot, Color3.fromRGB(0, 255, 0))
				createDebugPoint(p1, Color3.fromRGB(255, 215, 0), 0.6, "StartSpot")
				createDebugPoint(finalTargetSpot, Color3.fromRGB(255, 215, 0), 0.6, "EndSpot")
			end

			return finalTargetSpot, p1
		else
			if DEBUG_ENABLED then
				local hitPoint = hitResult.Position
				createDebugRay(p1, hitPoint, Color3.fromRGB(255, 0, 0))
			end
		end
	end

	return nil
end

local function keepVectorOutsideRegion(worldPos, regionCFrame, regionSize)
    local localPos = regionCFrame:PointToObjectSpace(worldPos)
    local halfSize = regionSize / 2

    local insideX = math.abs(localPos.X) < halfSize.X
    local insideZ = math.abs(localPos.Z) < halfSize.Z

    if insideX and insideZ then
        local distToX = halfSize.X - math.abs(localPos.X)
        local distToZ = halfSize.Z - math.abs(localPos.Z)

        if distToX <= distToZ then
            local sign = localPos.X >= 0 and 1 or -1
            localPos = Vector3.new(halfSize.X * sign, localPos.Y, localPos.Z)
        else
            local sign = localPos.Z >= 0 and 1 or -1
            localPos = Vector3.new(localPos.X, localPos.Y, halfSize.Z * sign)
        end
    end

    return regionCFrame:PointToWorldSpace(localPos)
end

	local function updateAntiTase()
	local gunRemotes = ReplicatedStorage:FindFirstChild("GunRemotes")
	local playerTased = gunRemotes and gunRemotes:FindFirstChild("PlayerTased")
	if not playerTased or not getconnections then
		notify("Prison Essentials", "Anti-Tase unavailable (missing GunRemotes.PlayerTased or getconnections).")
		return
	end
	local connections = getconnections(playerTased.OnClientEvent)

	if antiTaseEnabled then
		for i, con in ipairs(connections) do
			if con.Enabled then
				antiTaseConnections[i] = con.Function
				con:Disable()
			end
		end
	else
		for i, con in ipairs(connections) do
			if not con.Enabled and antiTaseConnections[i] then
				con:Enable()
			end
		end
	end
end

local function onRemoteControlChat(speaker, message)
	if not speaker or not message then return end
	if not userRemoteControlWhitelist[speaker.UserId] then return end
	message = message:lower()
	local prefix = message:sub(1, 1)
	if prefix ~= "." and prefix ~= ";" and prefix ~= "!" and prefix ~= "/" and prefix ~= "?" and prefix ~= ":" then return end
	message = message:sub(2)
	local args = message:split(" ")
	local playerName = getPlayer(args[2])[1]
	if playerName ~= localPlayer.Name then return end
	local cmdString = ""
	for i, v in pairs(args) do
		if i ~= 2 then
			cmdString = cmdString .. v .. " "
		end
	end
	execCmd(cmdString)
end

local function isNetworkOwner(part)
	if not part or not part:IsA("BasePart") then
		return false
	end
	return isnetworkowner(part)
	--if part.Anchored or part:IsGrounded() then 
    --    return false 
    --end
    --return part.ReceiveAge == 0
end

local function setPhysicsRootRef(part, owner)
	part:SetAttribute("PhysicsRepRootRef", owner)
	local handle = part:GetAttribute("PhysicsRepRootRef")
	if sethiddenproperty and handle then
		sethiddenproperty(part, "PhysicsRepRootRef", handle)
	end
end

local function touch(a, b)
	if not a or not b then return end
	firetouchinterest(a, b, true)
	firetouchinterest(a, b, false)
end

local function carKick(car)
	if car.Parent == nil then return end
	local character = localPlayer.Character
	local humanoid = character and character:FindFirstChild("Humanoid")
	if not humanoid then return end
	--if isNetworkOwner(car.Body.VehicleSeat) then
	--	return
	--end
	local seat = car.RWD
	local lastSimradius = simRadius
	replicatesignal(seat.RemoteCreateSeatWeld, humanoid)
	local animation = Instance.new("Animation")
   	animation.AnimationId = "rbxassetid://148840371"
	humanoid:LoadAnimation(animation):Play()
end

if ReplicatedStorage:FindFirstChild("Scripts") then
	ReplicatedStorage.Scripts.CharacterCollision.Enabled = false
end

pcall(function()
	game:GetService("NetworkClient"):SetOutgoingKBPSLimit(math.huge)
end)

sethiddenproperty(localPlayer, "MaximumSimulationRadius", math.huge)

task.spawn(function()
	while task.wait(1) do
		for flag, value in fflags do
			pcall(function()
				setfflag(flag, value)
			end)
		end
		sethiddenproperty(localPlayer, "SimulationRadius", simRadius)
	end
end)

RunService.Heartbeat:Connect(function(dt)
	local character = localPlayer.Character
	--localPlayer.ReplicationFocus = workspace
	--setsimulationradius(simRadius)
	if character then
		for i, v in character:GetDescendants() do
			if v:IsA("BasePart") then
				sethiddenproperty(v, "NetworkIsSleeping", false)
			end
		end
	end
	for i, v in storedCars do
		local car = v.car
		local body = car and car:WaitForChild("Body", 1)
		local vehicleSeat = body and body:WaitForChild("VehicleSeat", 1)
		if not car or not car.Parent or not body or not vehicleSeat or not isNetworkOwner(vehicleSeat) then
			table.remove(storedCars, i)
			return
		end
		if not v.Using then
			vehicleSeat.CFrame = farCFrame
			vehicleSeat.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
			sethiddenproperty(vehicleSeat, "NetworkIsSleeping", false)
		end
	end
end)

for i, v in pairs(Players:GetPlayers()) do
	v.Chatted:Connect(function(message)
		onRemoteControlChat(v, message)
	end)
end

Players.PlayerAdded:Connect(function(player)
	player.Chatted:Connect(function(message)
		onRemoteControlChat(player, message)
	end)
end)

Plugin = {
	["PluginName"] = "Prison Essentials",
	["PluginDescription"] = "Advanced utility suite for Prison Life",
	["Commands"] = {
		["carfling"] = {
			["ListName"] = "carfling [player]",
			["Description"] = "Tries to fling the target player",
			["Aliases"] = {"cfling"},
			["Function"] = function(args, speaker)
				local car = getCar()
				if not car then notify("Prison Essentials:", "Could not locate your car. Please get a car.") freeCar(car) return end
				local carSeat = car and car.Body:FindFirstChild("VehicleSeat")

				local players = getPlayer(args[1], speaker)
				local targetName = players[1]
				if not targetName then notify("Prison Essentials:", "Could not find a player matching that name.") freeCar(car) return end
				local target: Player = Players:FindFirstChild(targetName)

				if not target then notify("Prison Essentials:", "Target player is not found.") freeCar(car) return end

				local targetHrp = target.Character:FindFirstChild("HumanoidRootPart")
				if not targetHrp then notify("Prison Essentials:", "Target's RootPart is missing. They may be voided or loading.") freeCar(car) return end
				local targetHumanoid = target.Character:FindFirstChild("Humanoid")
				if not targetHumanoid then notify("Prison Essentials:", "Target's Humanoid is missing. They may be voided or loading.") freeCar(car) return end
				local targetHead = target.Character:FindFirstChild("Head")
				if not targetHead then notify("Prison Essentials:", "Target's Head is missing. They may be voided or loading.") freeCar(car) return end
			
				local bodyPosition = Instance.new("BodyPosition")
				local flinging = false
				local isDead = targetHumanoid.Health <= 0
				local offsetIndex = 1
				local switchIndex = 0
				local deadIndex = -1

				local newCFrame = targetHrp.CFrame * carflingOffsets[offsetIndex]

				bodyPosition.MaxForce = Vector3.one * 1e12
				bodyPosition.P = 1e6
				bodyPosition.D = 1000

				local function updatePosition()
					local targetCharacter = target.Character
					if not targetCharacter or not targetCharacter.Parent then
						return
					end
					targetHrp = targetCharacter:FindFirstChild("HumanoidRootPart")
					targetHead = targetCharacter:FindFirstChild("Head")
					targetHumanoid = targetCharacter:FindFirstChild("Humanoid")
					if not targetHrp then
						return
					end
					if not targetHead then
						return
					end
					if not targetHumanoid then
						return
					end
					local targetPosition
					isDead = targetHumanoid and targetHumanoid.Health <= 0 or false
					--if isDead then
					--	targetPosition = Vector3.new(
					--		math.clamp(targetHead.Position.X, -100000, 100000),
					--		math.clamp(targetHead.Position.Y, -100000, 100000),
					--		math.clamp(targetHead.Position.Z, -100000, 100000)
					--	)
					--else
						targetPosition = Vector3.new(
							math.clamp(targetHrp.Position.X, -5000, 5000),
							math.clamp(targetHrp.Position.Y, -5000, 5000),
							math.clamp(targetHrp.Position.Z, -5000, 5000)
						)
					--end
					
					local targetCFrame = CFrame.new(targetPosition, targetPosition + targetHrp.CFrame.LookVector)
					offsetIndex = offsetIndex + 1
					if offsetIndex > #carflingOffsets then
						offsetIndex = 1
					end

					newCFrame = targetCFrame * carflingOffsets[offsetIndex]
				end

				--humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
				--task.wait(.1)
				--carSeat:Sit(humanoid)

				flinging = true
				carFlingActive = true
				local updateCFrame = true
				toast("Car Fling", "Targeting " .. target.Name)
				--execCmd("view " .. targetName)

				while target.Parent == Players and flinging and carFlingActive and car.Parent ~= nil do
					RunService.PostSimulation:Wait()
					switchIndex = (switchIndex + 1) % switchModulo
					updatePosition()
					--[[if isDead then
						deadIndex = deadIndex + 1
						updateCFrame = false
						if deadIndex <= 0 then
							carSeat.CFrame = newCFrame
							bodyPosition.Parent = car.Body.ColorParts.Hood
							--bodyAngularVelocity.Parent = carSeat
						end
						bodyPosition.Position = newCFrame.Position
					else
						deadIndex = -1
						updateCFrame = true
						bodyPosition.Parent = nil
						--bodyAngularVelocity.Parent = nil
					end]]
					setPhysicsRootRef(carSeat, if (switchIndex == 0 --[[and not isDead]]) then targetHrp else nil)
					sethiddenproperty(carSeat, "NetworkIsSleeping", false)
					if updateCFrame then
						if switchIndex == 0 then
							carSeat.CFrame = newCFrame
						else
							carSeat.CFrame = farCFrame
						end
					end
					--carSeat.AssemblyLinearVelocity = Vector3.yAxis * 1e3
					carSeat.AssemblyAngularVelocity = Vector3.yAxis * 1e4
				end

				carFlingActive = false
				freeCar(car)
				toast("Car Fling", "Stopped")
			end,
		},

		["modcar"] = {
			["ListName"] = "modcar [speed] [torque]",
			["Description"] = "Mods your car",
			["Aliases"] = {"mcar", "fastcar"},
			["Function"] = function(args, speaker)
				modcarEnabled = false

				task.wait()

				modcarEnabled = true

				local character = speaker.Character
				if not character then notify("Prison Essentials:", "Could not locate your Character model. Please respawn.") return end

				local humanoid  = character:FindFirstChild("Humanoid")
				if not humanoid then notify("Prison Essentials:", "Humanoid is missing. Try resetting.") return end

				local carSeat = humanoid.SeatPart
				local isDriving = carSeat and carSeat:IsA("VehicleSeat")
				if not isDriving then notify("Prison Essentials:", "You must be in the driver's seat mod your car.") return end
				local car = carSeat.Parent.Parent

				local newModdedSpeed, newModdedTorque = args[1], args[2]
				if newModdedSpeed then
					moddedSpeed = newModdedSpeed
				end
				if newModdedTorque then
					moddedTorque = newModdedTorque
				end
				
				local con = nil
				con = RunService.PreSimulation:Connect(function(dt)
					if not modcarEnabled then
						notify("Prison Essentials:", "Disabling modcar.")
						con:Disconnect()
						return
					end
					if humanoid.SeatPart ~= carSeat then
						modcarEnabled = false
						return
					end
					car.RWD.MaxSpeed = moddedSpeed
					car.RWD.Torque = moddedTorque
				end)
			end,
		},

		["unmodcar"] = {
			["ListName"] = "unmodcar [speed] [torque]",
			["Description"] = "Unmods your car",
			["Aliases"] = {"rcar", "slowcar"},
			["Function"] = function(args, speaker)
				modcarEnabled = false
			end,
		},

		["cargoto"] = {
			["ListName"] = "cargoto [player]",
			["Description"] = "Teleports your car to said player",
			["Aliases"] = {"cgoto", "cartp", "carteleport", "carto"},
			["Function"] = function(args, speaker)
				local character = speaker.Character
				if not character then notify("Prison Essentials:", "Could not locate your Character model. Please respawn.") return end

				local humanoid = character:FindFirstChild("Humanoid")
				if not humanoid then notify("Prison Essentials:", "Humanoid is missing. Try resetting.") return end

				local carSeat = humanoid.SeatPart
				local isDriving = carSeat and carSeat:IsA("VehicleSeat")
				if not isDriving then notify("Prison Essentials:", "You must be in the driver's seat to perform a Car Teleport.") return end
				local car = carSeat.Parent.Parent

				local players = getPlayer(args[1], speaker)
				local targetName = players[1]
				if not targetName then notify("Prison Essentials:", "Could not find a player matching that name.") return end
				local target = Players:FindFirstChild(targetName)
				

				local wheelOffsets = {}
				
				for i, v in ipairs(car.Wheels:GetChildren()) do
					table.insert(wheelOffsets, {v, carSeat.CFrame:Inverse() * v.CFrame})
				end

				local function updateWheels()
					for i, v in ipairs(wheelOffsets) do
						v[1].CFrame = carSeat.CFrame * v[2]
						v[1].AssemblyLinearVelocity = Vector3.zero
						v[1].AssemblyAngularVelocity = Vector3.zero
					end
				end

				local start = tick()

				while (tick() - start) <= .2 and car.Parent do
					RunService.PostSimulation:Wait()
					carSeat.CFrame = target.Character.HumanoidRootPart.CFrame
					updateWheels()
				end
			end,
		},

		["modguns"] = {
			["ListName"] = "modguns",
			["Description"] = "Mods your guns",
			["Aliases"] = {"opguns"},
			["Function"] = function(args, speaker)
				moddedGunsEnabled = true
				local char = speaker.Character
				local con = nil
				local modGunsCon = nil
				con = speaker.CharacterAdded:Connect(function(a0)
					char = a0
				end)

				local function modGuns()
					if not char then return end
					for _, tool in ipairs(char:GetChildren()) do
						if tool:IsA("Tool") and tool:GetAttribute("ToolType") == "Gun" then
							if not originalGunAttributes[tool] then
								originalGunAttributes[tool] = {
									["AutoFire"] = tool:GetAttribute("AutoFire"),
									["SpreadRadius"] = tool:GetAttribute("SpreadRadius"),
									["FireRate"] = tool:GetAttribute("FireRate"),
								}
							end

							tool:SetAttribute("AutoFire", true)
							tool:SetAttribute("SpreadRadius", 0)
							tool:SetAttribute("FireRate", 0)
							tool:SetAttribute("Local_CurrentAmmo", tool:GetAttribute("CurrentAmmo"))
						end
					end
				end

				modGunsCon = RunService.Heartbeat:Connect(function()
					if not moddedGunsEnabled then
						modGunsCon:Disconnect()
						con:Disconnect()
						return
					end
					modGuns()
				end)
			end,
		},

		["nospread"] = {
			["ListName"] = "nospread",
			["Description"] = "Removes spread from your guns",
			["Aliases"] = {"opguns"},
			["Function"] = function(args, speaker)
				noSpreadGunsEnabled = true
				local char = speaker.Character
				local con = nil
				local modGunsCon = nil
				con = speaker.CharacterAdded:Connect(function(a0)
					char = a0
				end)

				local function modGuns()
					if not char then return end
					for _, tool in ipairs(char:GetChildren()) do
						if tool:IsA("Tool") and tool:GetAttribute("ToolType") == "Gun" then
							if not originalNoSpreadGunAttributes[tool] then
								originalNoSpreadGunAttributes[tool] = {
									["SpreadRadius"] = tool:GetAttribute("SpreadRadius"),
								}
							end

							tool:SetAttribute("SpreadRadius", 0)
						end
					end
				end

				modGunsCon = RunService.Heartbeat:Connect(function()
					if not noSpreadGunsEnabled then
						modGunsCon:Disconnect()
						con:Disconnect()
						return
					end
					modGuns()
				end)
			end,
		},

		["unmodguns"] = {
			["ListName"] = "unmodguns",
			["Description"] = "Unmods your guns",
			["Aliases"] = {"rmguns"},
			["Function"] = function(args, speaker)
				moddedGunsEnabled = false
				for tool, attributes in pairs(originalGunAttributes) do
					if tool and tool.Parent then
						for attrName, attrValue in pairs(attributes) do
							tool:SetAttribute(attrName, attrValue)
						end
					end
				end
				table.clear(originalGunAttributes)
			end,
		},

		["unnospread"] = {
			["ListName"] = "unnospread",
			["Description"] = "Unmods your guns",
			["Aliases"] = {"rmguns"},
			["Function"] = function(args, speaker)
				noSpreadGunsEnabled = false
				for tool, attributes in pairs(originalNoSpreadGunAttributes) do
					if tool and tool.Parent then
						for attrName, attrValue in pairs(attributes) do
							tool:SetAttribute(attrName, attrValue)
						end
					end
				end
				table.clear(originalNoSpreadGunAttributes)
			end,
		},

		["passengerfling"] = {
			["ListName"] = "passengerfling",
			["Description"] = "Tries to fling your passengers",
			["Aliases"] = {"pfling"},
			["Function"] = function(args, speaker)
				local character = speaker.Character
				local humanoid = character and character:FindFirstChild("Humanoid")
				local carSeat = humanoid and humanoid.SeatPart
				local car = (carSeat and carSeat.Parent.Parent) or activeKidnapFlingCar
				if not car then notify("Prison Essentials:", "Could not locate your car. Please get a car.") return end
				carSeat = car.Body:FindFirstChild("VehicleSeat")
				if not carSeat then notify("Prison Essentials:", "Could not locate your car's VehicleSeat. Please get a car.") return end
				local oldCFrame = carSeat.CFrame
				local damageParts = CollectionService:GetTagged("DamagePart")

				local occupants = {}
				for i, v in car.Body:GetChildren() do
					if v:IsA("Seat") and v.Occupant then
						table.insert(occupants, v.Occupant)
					end
				end

				local total = #occupants
				local count = 0
				local flinging = true
				local killing = false

				if total <= 0 then freeCar(car) return end

				local wheelOffsets = {}
				
				for i, v in ipairs(car.Wheels:GetChildren()) do
					table.insert(wheelOffsets, {v, carSeat.CFrame:Inverse() * v.CFrame})
				end

				local function updateWheels()
					for i, v in ipairs(wheelOffsets) do
						v[1].CFrame = carSeat.CFrame * v[2]
						v[1].AssemblyLinearVelocity = Vector3.zero
						v[1].AssemblyAngularVelocity = Vector3.zero
					end
				end

				local function isDone()
					count += 1
					return count == total
				end

				for _, target in occupants do
					if not target.Parent then continue end
					task.spawn(function()
						target.Died:Wait()
						if isDone() then
							flinging = false
						end
					end)
				end

				task.delay(speaker:GetNetworkPing(), function()
					killing = true
				end)

				while flinging and car.Parent do				
					RunService.PostSimulation:Wait()
					carSeat.AssemblyLinearVelocity = Vector3.new(.001, 1, .001) * 1_000_000_000
					if killing then
						for _, target in occupants do
							for _, damagePart in damageParts do
								touch(target.RootPart, damagePart)
							end
						end
					end
					carSeat.CFrame = oldCFrame
				end
				if car and car.Parent then
					RunService.PreSimulation:Wait()
					carSeat.CFrame = oldCFrame
					updateWheels()
					carSeat.AssemblyLinearVelocity = Vector3.zero
					if activeKidnapFlingCar then
						activeKidnapFlingCar = nil
						freeCar(car)
					end
				end
			end,
		},

		["killaura"] = {
			["ListName"] = "killaura [radius1] [radius2]",
			["Description"] = "Kill aura",
			["Aliases"] = {"enablekillaura"},
			["Function"] = function(args, speaker)
				notify("Prison Essentials:", "Kill Aura enabled")

				local newRadius1 = args[1]
				if newRadius1 then
					firstRadius = newRadius1
				end
				local newRadius2 = args[2]
				if newRadius2 then
					secondRadius = newRadius2
				end
				killAuraEnabled = false

				task.wait()

				killAuraEnabled = true

				local character = speaker.Character
				local gun = nil
				local raycastParams = RaycastParams.new()
				raycastParams.FilterType = Enum.RaycastFilterType.Exclude
				raycastParams.FilterDescendantsInstances = {character}
				raycastParams.IgnoreWater = true
				--raycastParams.RespectCanCollide = true

				local connections = {}

				table.insert(connections, speaker.CharacterAdded:Connect(function(newCharacter)
					character = newCharacter
					raycastParams.FilterDescendantsInstances = {character}
				end))
				
				local function shoot(gun, origin, target, instance)
					local shotsTable = {}
					for i = 1, gun:GetAttribute("ProjectileCount") or 1 do
						table.insert(shotsTable, {origin, target, instance})
					end
					local sound = gun.Handle:FindFirstChild("ShootSound")
					if sound then
						local soundClone = sound:Clone()
						soundClone.Parent = gun.Handle
						soundClone:Play()
						Debris:AddItem(soundClone, soundClone.TimeLength + 0.1)
					end
					if gunTracers then
						if gun:GetAttribute("Behavior") == "Taser" then
							gunTracers.createTaser(gun.Muzzle.Position, target)
						elseif gun:GetAttribute("Behavior") == "Sniper" then
							gunTracers.createSniper(gun.Muzzle.Position, target)
						else
							gunTracers.createBullet(gun.Muzzle.Position, target)
						end
					end
					if #shotsTable == 0 then return end
					ReplicatedStorage:WaitForChild("GunRemotes"):WaitForChild("ShootEvent"):FireServer(shotsTable)
					table.clear(shotsTable)
				end

				local function getClosestCharacter()
					local closestDistance = math.huge
					local closestPos = nil
					local closestCharacter = nil
					local closestOtherPart = nil
					local closestOriginPos = nil

					for _, otherPlayer in ipairs(Players:GetPlayers()) do
						if otherPlayer == speaker then continue end
						if useWhitelist then
							if not killAuraWhitelist[otherPlayer.UserId] then continue end
						else
							if killAuraWhitelist[otherPlayer.UserId] then continue end
						end
                        if otherPlayer.Team == speaker.Team then continue end
						if otherPlayer.Team.Name == "Neutral" then continue end

                        local otherCharacter = otherPlayer.Character

                        if not otherCharacter then continue end

                        if otherCharacter:FindFirstChild("ForceField") then continue end

                        local otherHumanoid = otherCharacter:WaitForChild("Humanoid")

                        if not otherHumanoid then continue end

                        if otherHumanoid.Health <= 0 then continue end

						local otherHrp = otherCharacter:FindFirstChild("HumanoidRootPart")

						if not otherHrp then continue end

						local closestOtherDistance = math.huge

                        if speaker.Team.Name == "Guards" and otherPlayer.Team.Name == "Inmates" then
                            if not otherCharacter:GetAttribute("Hostile") then continue end
                        elseif speaker.Team.Name == "Criminals" and otherPlayer.Team.Name == "Inmates" then
                            if not (otherCharacter:GetAttribute("Hostile") or otherCharacter:GetAttribute("Trespassing")) then continue end
						end

                        local charPos = character.HumanoidRootPart.Position

						for _, part in ipairs(otherCharacter:GetDescendants()) do
							if part:IsA("BasePart") then
								local partDistance = (part.Position - charPos).Magnitude
								if partDistance < closestOtherDistance then
									closestOtherDistance = partDistance
									closestOtherPart = part
								end
							end
						end

                        local visiblePos, originPos = getClosestVisibleSpotDualSurface(character.HumanoidRootPart, otherHrp)

						local range = ((gun and gun:IsA("Tool")) and (gun:GetAttribute("Range") or 0))
                        local distance = ((charPos - otherCharacter:GetPivot().Position).Magnitude or math.huge)

						if distance > range then 
						    continue
						end

                        if not visiblePos then continue end
						if closestDistance >= distance then
                            closestDistance = distance
                            closestCharacter = otherCharacter
							closestPos = visiblePos
							closestOriginPos = originPos
                        end
					end

					return closestCharacter, closestPos, closestOriginPos, closestOtherPart
				end

				local function cleanup()
					for i, v in ipairs(connections) do
						v:Disconnect()
					end
					table.clear(connections)
				end

				table.insert(connections, RunService.RenderStepped:Connect(function()
					if not killAuraEnabled then
						cleanup()
						return
					end
					if killAuraShooting then return end
					if not character then return end
					local humanoid = character:FindFirstChild("Humanoid")
					if not humanoid then return end
					if humanoid.Health <= 0 then return end
					gun = (character:FindFirstChildOfClass("Tool") or nil)
					if not gun then return end
					if gun:GetAttribute("ToolType") ~= "Gun" then return end
					if gun:GetAttribute("IsReloading") == true then return end
					local closestOtherCharacter, closestPos, closestOriginPos, closestOtherPart = getClosestCharacter()
					if not closestOtherPart then return end
					if not closestPos then return end
					if not closestOriginPos then return end
					killAuraShooting = true
					if not gun or not gun.Parent then return end
					for i = 1, 1 + math.ceil((gun:GetAttribute("CurrentAmmo") or 0) * .25) do
						shoot(gun, closestOriginPos, closestPos, closestOtherCharacter.HumanoidRootPart)
					end
					if gun:GetAttribute("CurrentAmmo") < (gun:GetAttribute("MaxAmmo") or 0) * 0.1 then
						task.spawn(function()
							ReplicatedStorage:WaitForChild("GunRemotes"):WaitForChild("FuncReload"):InvokeServer()
						end)
					end
					closestPos = nil
					humanoid = nil
					killAuraShooting = false
				end))
			end,
		},

		["togglekillauramode"] = {
			["ListName"] = "togglekillauramode",
			["Description"] = "Toggles between whitelist and blacklist mode for killaura",
			["Aliases"] = {"tkam", "killauramode"},
			["Function"] = function(args, speaker)
				useWhitelist = not useWhitelist
				if useWhitelist then
					notify("Prison Essentials:", "Kill Aura is now in TARGET-ONLY (whitelist) mode — only listed players are targeted.")
				else
					notify("Prison Essentials:", "Kill Aura is now in IGNORE-LISTED (blacklist) mode — listed players are spared.")
				end
			end,
		},

		["addkillaurawhitelist"] = {
			["ListName"] = "addkillaurawhitelist [player]",
			["Description"] = "Adds a player to the killaura whitelist",
			["Aliases"] = {"addkaw", "whitelist"},
			["Function"] = function(args, speaker)
				local players = getPlayer(args[1], speaker)
				for i, v in ipairs(players) do
					local player = Players:FindFirstChild(v)
					if player then
						killAuraWhitelist[player.UserId] = true
						notify("Prison Essentials:", "Added " .. player.Name .. " to the killaura whitelist.")
					end
				end
			end,
		},

		["removekillaurawhitelist"] = {
			["ListName"] = "removekillaurawhitelist [player]",
			["Description"] = "Removes a player from the killaura whitelist",
			["Aliases"] = {"remkaw", "unwhitelist"},
			["Function"] = function(args, speaker)
				local players = getPlayer(args[1], speaker)
				for i, v in ipairs(players) do
					local player = Players:FindFirstChild(v)
					if player then
						killAuraWhitelist[player.UserId] = nil
						notify("Prison Essentials:", "Removed " .. player.Name .. " from the killaura whitelist.")
					end
				end
			end,
		},
		
		["disablekillaura"] = {
			["ListName"] = "disablekillaura",
			["Description"] = "Disables killaura",
			["Aliases"] = {"unkillaura"},
			["Function"] = function(args, speaker)
				notify("Prison Essentials:", "Kill Aura disabled")
				killAuraEnabled = false
			end,
		},

		["kidnapfling"] = {
			["ListName"] = "kidnapfling [plr] [speed]",
			["Description"] = "Kidnapflings the target player",
			["Aliases"] = {},
			["Function"] = function(args, speaker)
				local car = getCar()
				if not car then notify("Prison Essentials:", "Could not locate your car. Please get a car.") freeCar(car) return end
				local carSeat = car.Body:FindFirstChild("VehicleSeat")

				local players = getPlayer(args[1], speaker)
				local targetName = players[1]
				if not targetName then notify("Prison Essentials:", "Could not find a player matching that name.") freeCar(car) return end
				local target = Players:FindFirstChild(targetName)

				local targetChar = target.Character
				if not targetChar then notify("Prison Essentials:", "Target player has no character loaded or is currently dead.") freeCar(car) return end

				local targetHrp = targetChar:FindFirstChild("HumanoidRootPart")
				if not targetHrp then notify("Prison Essentials:", "Target's RootPart is missing. They may be voided or loading.") freeCar(car) return end

				local targetHumanoid = targetChar:FindFirstChild("Humanoid")
				if not targetHumanoid then notify("Prison Essentials:", "Target's humanoid is missing. They may be loading.") freeCar(car) return end

				if targetHumanoid.SeatPart then notify("Prison Essentials:", "Target is sitting. They can't be flung.") freeCar(car) return end

				local wheelOffsets = {}

				for i, v in ipairs(car.Wheels:GetChildren()) do
					table.insert(wheelOffsets, {v, carSeat.CFrame:Inverse() * v.CFrame})
				end

				local function updateWheels()
					for i, v in ipairs(wheelOffsets) do
						v[1].CFrame = carSeat.CFrame * v[2]
						v[1].AssemblyLinearVelocity = Vector3.zero
						v[1].AssemblyAngularVelocity = Vector3.zero
					end
				end

				local offsetIndex = 1
				local switchIndex = 0
				activeKidnapFlingCar = car
				kidnapFlingActive = true
				toast("Kidnap Fling", "Targeting " .. target.Name)

				while targetChar.Parent and car.Parent and kidnapFlingActive do
					RunService.PostSimulation:Wait()
					updateWheels()
					if targetHumanoid.SeatPart and targetHumanoid.SeatPart:IsDescendantOf(car) then execCmd("passengerfling") break end
					local targetCframe = targetHrp.CFrame * carKidnapOffsets[offsetIndex]
					switchIndex = (switchIndex + 1) % switchModulo
					if switchIndex == 0 then
						offsetIndex = offsetIndex + 1
						if offsetIndex > #carKidnapOffsets then
							offsetIndex = 1
						end
						setPhysicsRootRef(carSeat, targetHrp)
						sethiddenproperty(carSeat, "NetworkIsSleeping", false)
						carSeat.CFrame = targetCframe
						updateWheels()
					else
						setPhysicsRootRef(carSeat, nil)
						carSeat.CFrame = farCFrame
					end
				end
				if not kidnapFlingActive then
					activeKidnapFlingCar = nil
					freeCar(car)
					toast("Kidnap Fling", "Stopped")
				end
			end,
		},

		["hidetools"] = {
			["ListName"] = "hidetools",
			["Description"] = "Hides your tools",
			["Aliases"] = {"htools", "invisibletools", "invistools"},
			["Function"] = function(args, speaker)
				hidetoolsEnabled = true
				while hidetoolsEnabled do
					task.wait()
					for i, v in speaker.Backpack:GetChildren() do
						if v:IsA("Tool") then
							v.Grip = CFrame.new(0, -4000, 0)
							for ii, vv in ipairs(v:GetDescendants()) do
								if vv:IsA("BasePart") then
									vv.Massless = true
									vv.RootPriority = -1
								end
							end
						end
					end
				end
			end,
		},

		["unhidetools"] = {
			["ListName"] = "unhidetools",
			["Description"] = "Unhides your tools",
			["Aliases"] = {"unhtools"},
			["Function"] = function(args, speaker)
				hidetoolsEnabled = false
				local character = speaker.Character
				if not character then notify("Prison Essentials:", "Could not locate your Character model. Please respawn.") return end
				for i, v in character:GetChildren() do
					if v:IsA("Tool") then
						v.Grip = CFrame.new(0, 0, 0)
					end
				end
				for i, v in speaker.Backpack:GetChildren() do
					if v:IsA("Tool") then
						v.Grip = CFrame.new(0, 0, 0)
					end
				end
			end,
		},

		["wheelfling"] = {
			["ListName"] = "wheelfling [player] [power] [ping]",
			["Description"] = "Tries to fling the target player",
			["Aliases"] = {"wfling"},
			["Function"] = function(args, speaker)
				local character = speaker.Character
				if not character then notify("Prison Essentials:", "Could not locate your Character model. Please respawn.") return end

				local humanoid = character:FindFirstChild("Humanoid")
				if not humanoid then notify("Prison Essentials:", "Humanoid is missing. Try resetting.") return end

				local carSeat = humanoid.SeatPart
				local isDriving = carSeat and carSeat:IsA("VehicleSeat")
				if not isDriving then notify("Prison Essentials:", "You must be in the driver's seat to perform a Wheel Fling.") return end
				local car = carSeat.Parent.Parent
				local oldCFrame = carSeat.CFrame

				local players = getPlayer(args[1], speaker)
				local targetName = players[1]
				if not targetName then notify("Prison Essentials:", "Could not find a player matching that name.") return end
				local target = Players:FindFirstChild(targetName)

				local newFlingSpeed = args[2]
				if newFlingSpeed then
					carFlingSpeed = newFlingSpeed * 1000
				--else
				--	carFlingSpeed = 1000
				--	notify("Standard Velocity", "No power specified. Using default thrust (1,000).")
				end

				local targetChar = target.Character
				if not targetChar then notify("Prison Essentials:", "Target player has no character loaded or is currently dead.") return end

				local targetHrp = targetChar:FindFirstChild("HumanoidRootPart")
				if not targetHrp then notify("Prison Essentials:", "Target's RootPart is missing. They may be voided or loading.") return end
				local targetHumanoid = targetChar:FindFirstChild("Humanoid")
				if not targetHumanoid then notify("Prison Essentials:", "Target's humanoid is missing. They may be loading.") return end
			
				local currentCons = {}
				local originalWheelOffsets = {}
				local wheels = car.Wheels:GetChildren()
				local cleanedup = false

				for i, v in ipairs(car.Wheels:GetChildren()) do
					table.insert(originalWheelOffsets, {v, carSeat.CFrame:Inverse() * v.CFrame})
				end

				local function returnOriginalWheels()
					for i, v in ipairs(originalWheelOffsets) do
						v[1].CFrame = carSeat.CFrame * v[2]
						v[1].AssemblyLinearVelocity = Vector3.zero
						v[1].AssemblyAngularVelocity = Vector3.zero
					end
				end

				local function updatePosition()
					carSeat.CFrame = oldCFrame
					carSeat.AssemblyLinearVelocity = Vector3.zero
					carSeat.AssemblyAngularVelocity = Vector3.zero
				end

				local function cleanup()
					if cleanedup then return end
					cleanedup = true
					notify("Prison Essentials:", "Target launched. Resetting vehicle position and velocity.")
					if not target.Parent then
						task.wait(6)
						notify("Prison Essentials:", "Target " .. target.Name .. " has been succesfuly kicked!")
					end
					for _, connection in currentCons do
						connection:Disconnect()
					end
					currentCons = {}
					
					for i = 1, 60 do
						RunService.PreSimulation:Wait()
						for i, v in ipairs(wheels) do
							v.CanCollide = true
							setPhysicsRootRef(v, nil)
						end
						carSeat.CFrame = oldCFrame
						carSeat.AssemblyLinearVelocity = Vector3.zero
						carSeat.AssemblyAngularVelocity = Vector3.zero
						updatePosition()
						returnOriginalWheels()
					end
				end

				local function preStep()
					if cleanedup then return end
					if not targetChar.Parent or not car.Parent or not targetHumanoid or targetHumanoid.Health <= 0 then
						cleanup()
						return
					end

					local dir = -(targetHrp.Position - Vector3.new(-238, 80, 1836)).Unit

					for i, w in wheels do
						w.CanCollide = false
						local targetPart = targetChar:FindFirstChild(wheelFlingTargets[i] or "HumanoidRootPart")
						if not targetPart then continue end
						local targetPos = targetPart.Position
						setPhysicsRootRef(w, targetPart)
						w.Position = targetPos
						w.AssemblyLinearVelocity = (carFlingSpeed * dir)
						w.AssemblyAngularVelocity = Vector3.zero
					end
				end

				table.insert(currentCons, RunService.PreSimulation:Connect(function()
					preStep()
				end))

				table.insert(currentCons, RunService.PostSimulation:Connect(function()
					preStep()
					updatePosition()
				end))
				
				table.insert(currentCons, humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
					if not humanoid.SeatPart then
						cleanup()
					end
				end))

				table.insert(currentCons, humanoid:GetPropertyChangedSignal("Health"):Connect(function()
					if humanoid.Health <= 0 then
						cleanup()
					end
				end))

				table.insert(currentCons, targetHumanoid:GetPropertyChangedSignal("Health"):Connect(function()
					if targetHumanoid.Health <= 0 then
						cleanup()
					end
				end))
				
				table.insert(currentCons, car.Destroying:Connect(function()
					cleanup()
				end))

				table.insert(currentCons, target.Destroying:Connect(function()
					cleanup()
				end))

				table.insert(currentCons, target.CharacterRemoving:Connect(function()
					cleanup()
				end))

				table.insert(currentCons, targetHrp.Destroying:Connect(function()
					cleanup()
				end))

				task.delay(10, cleanup)
			end,
		},

		["wheelaura"] = {
			["ListName"] = "wheelaura [range]",
			["Description"] = "Wheel aura",
			["Aliases"] = {"enablewheelaura"},
			["Function"] = function(args, speaker)
				local newFlingSpeed = args[2]
				if newFlingSpeed then
					carFlingSpeed = newFlingSpeed * 1000
				--else
				--	carFlingSpeed = 1000
				--	notify("Standard Velocity", "No power specified. Using default thrust (1,000).")
				end

				local newWheelAuraOffset = args[4]
				if newWheelAuraOffset then
					wheelauraOffset = newWheelAuraOffset
				end

				local newWheelauraSpeed = args[5]
				if newWheelauraSpeed then
					wheelauraSpeed = newWheelauraSpeed
				end

				local character = speaker.Character
				if not character then notify("Prison Essentials:", "Could not locate your Character model. Please respawn.") return end

				local humanoid = character:FindFirstChild("Humanoid")
				if not humanoid then notify("Prison Essentials:", "Humanoid is missing. Try resetting.") return end

				local carSeat = humanoid.SeatPart
				local isDriving = carSeat and carSeat:IsA("VehicleSeat")
				if not isDriving then notify("Prison Essentials:", "You must be in the driver's seat to perform a Wheel Fling.") return end
				local car = carSeat.Parent.Parent

				local players = getPlayer(args[1], speaker)
				local targetName = players[1]
				if not targetName then notify("Prison Essentials:", "Could not find a player matching that name.") return end
				local target = Players:FindFirstChild(targetName)

				local oldCFrame = carSeat.CFrame

				local currentCons = {}
				local originalWheelOffsets = {}

				local wheels = car.Wheels:GetChildren()

				local elapsed = 0

				local cleanedup = false

				for i, v in ipairs(wheels) do
					table.insert(originalWheelOffsets, {v, carSeat.CFrame:Inverse() * v.CFrame})
				end

				local function returnOriginalWheels()
					for i, v in ipairs(originalWheelOffsets) do
						v[1].CFrame = carSeat.CFrame * v[2]
						v[1].AssemblyLinearVelocity = Vector3.zero
						v[1].AssemblyAngularVelocity = Vector3.zero
					end
				end

				local function updatePosition()
					carSeat.CFrame = oldCFrame
					carSeat.AssemblyLinearVelocity = Vector3.zero
					carSeat.AssemblyAngularVelocity = Vector3.zero
				end

				local function cleanup()
					if cleanedup then return end
					cleanedup = true
					notify("Prison Essentials:", "Target launched. Resetting vehicle position and velocity.")
					if not target.Parent then
						task.wait(6)
						notify("Prison Essentials:", "Target " .. target.Name .. " has been succesfuly kicked!")
					end
					for _, connection in ipairs(currentCons) do
						connection:Disconnect()
					end
					currentCons = {}
					
					for _ = 1, 60 do
						RunService.PreSimulation:Wait()
						for _, v in ipairs(wheels) do
							v.CanCollide = true
							setPhysicsRootRef(v, nil)
						end
						updatePosition()
						returnOriginalWheels()
					end
				end

				local function preStep(dt)
					local targetChar = target.Character
					if not targetChar then return end
					local targetHrp = targetChar:FindFirstChild("HumanoidRootPart")
					if not targetHrp then return end

					local dir  = -(targetHrp.Position - Vector3.new(-238, 80, 1836)).Unit

					for i, w in ipairs(wheels) do
						w.CanCollide = false
						local xOffset, zOffset = math.sin(elapsed + (i * (2 * math.pi / #wheels))) * wheelauraOffset * 2, math.cos(elapsed + (i * (2 * math.pi / #wheels))) * wheelauraOffset * 2
						local targetPos = targetHrp.Position + Vector3.new(xOffset, 0, zOffset)
						setPhysicsRootRef(w, targetHrp)
						w.Position = targetPos
						w.AssemblyLinearVelocity = (carFlingSpeed * dir)
						w.AssemblyAngularVelocity = Vector3.zero
					end
				end

				table.insert(currentCons, RunService.PreSimulation:Connect(function(dt)
                    elapsed = elapsed + dt * wheelauraSpeed
					preStep(dt)
				end))

                table.insert(currentCons, RunService.RenderStepped:Connect(function(dt)
                    preStep(dt)
                end))

				table.insert(currentCons, RunService.PostSimulation:Connect(function(dt)
					preStep(dt)
					updatePosition()
				end))

				table.insert(currentCons, humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
					if not humanoid.SeatPart then
						cleanup()
					end
				end))
			end,
		},

		["crash"] = {
			["ListName"] = "crash",
			["Description"] = "Crashes your client",
			["Aliases"] = {},
			["Function"] = function(args, speaker)
				table.clear(getreg())
			end,
		},

		["anticarfling"] = {
			["ListName"] = "anticarfling",
			["Description"] = "Disables car flinging",
			["Aliases"] = {"disablecarfling"},
			["Function"] = function(args, speaker)
				antiCarFlingEnabled = true
				local carContainer = workspace:FindFirstChild("CarContainer")
				if not carContainer then
					notify("Prison Essentials", "CarContainer not found in workspace.")
					return
				end

				local function processCar(car)
					if not antiCarFlingEnabled then return end
					
					local body = car:WaitForChild("Body", 5)
					if not body then return end
					
					task.wait(.1)
					if not antiCarFlingEnabled then return end

					if not table.find(cars, car) then
						table.insert(cars, car)
					end
					
					for _, v in ipairs(body:GetDescendants()) do
						if v:IsA("BasePart") and v.CanCollide then
							carParts[v] = true
							v.CanCollide = false
						end
					end
				end

				for _, car in ipairs(carContainer:GetChildren()) do
					task.spawn(processCar, car)
				end

				if antiCarFlingConn then
					antiCarFlingConn:Disconnect()
				end
				antiCarFlingConn = carContainer.ChildAdded:Connect(function(car)
					task.spawn(processCar, car)
				end)
				toast("Anti Car Fling", "Enabled")
			end,
		},

		["disableanticarfling"] = {
			["ListName"] = "disableanticarfling",
			["Description"] = "Disables anti car flinging",
			["Aliases"] = {"unanticarfling"},
			["Function"] = function(args, speaker)
				antiCarFlingEnabled = false
				if antiCarFlingConn then
					antiCarFlingConn:Disconnect()
					antiCarFlingConn = nil
				end
				for part in pairs(carParts) do
					if part and part.Parent then
						part.CanCollide = true
					end
				end
				table.clear(cars)
				table.clear(carParts)
				toast("Anti Car Fling", "Disabled")
			end,
		},

		["gettool"] = {
			["ListName"] = "gettool [tool]",
			["Description"] = "Gets a tool from the map",
			["Aliases"] = {"getarmor", "getgun", "getitem"},
			["Function"] = function(args, speaker)
				if speaker.Team.Name == "Neutral" then 
					notify("Prison Essentials:", "You must be on a team to use this command.") 
					return 
				end
				if not args[1] then 
					notify("Prison Essentials:", "Please specify a tool name.") 
					return 
				end

				fetchTools({args[1]}, speaker)
			end,
		},

		["gettoolcombo"] = {
			["ListName"] = "gettoolcombo [tool1] [tool2]...",
			["Description"] = "Gets multiple tools from the map in one fast sequence",
			["Aliases"] = {"getarmorcombo", "getguncombo", "getitemcombo", "gtc", "getcombo"},
			["Function"] = function(args, speaker)
				if speaker.Team.Name == "Neutral" then 
					notify("Prison Essentials:", "You must be on a team to use this command.") 
					return 
				end
				if #args == 0 then return end

				fetchTools(args, speaker)
			end,
		},

		["smartdiedtp"] = {
			["ListName"] = "smartdiedtp",
			["Description"] = "Teleports you to the last safe position",
			["Aliases"] = {"sdtp"},
			["Function"] = function(args, speaker)
				if not lastDeathCFrame then
					notify("Prison Essentials:", "No saved death position found!")
					return
				end

				local character = speaker.Character
				if not character or not character:FindFirstChild("HumanoidRootPart") then
					notify("Prison Essentials:", "Could not locate your character.")
					return
				end

				safeTp = true

				local rayOrigin = lastDeathCFrame.Position
				if speaker.Team and speaker.Team.Name == "Criminals" then
					local prisonRegion = ReplicatedStorage:WaitForChild("Regions"):WaitForChild("Prison")
					rayOrigin = keepVectorOutsideRegion(rayOrigin, prisonRegion.CFrame, prisonRegion.Size)
				end

				local safePos = nil
				local groundRay = workspace:Raycast(rayOrigin, Vector3.new(0, -500, 0))

				if groundRay then
					safePos = groundRay.Position + Vector3.new(0, 5.5, 0)
				else
					local ceilingRay = workspace:Raycast(rayOrigin, Vector3.new(0, 500, 0))
					if ceilingRay then
						safePos = ceilingRay.Position + Vector3.new(0, 10.5, 0) 
					else
						safePos = rayOrigin
					end
				end

				local rx, ry, rz = lastDeathCFrame:ToOrientation()
				character:PivotTo(CFrame.new(safePos) * CFrame.Angles(rx, ry, rz))
				RunService.Heartbeat:Wait()
				safeTp = false
			end,
		},

		["savecurrentposition"] = {
			["ListName"] = "savecurrentposition",
			["Description"] = "Saves position by vector coordinates, waypoint name, or character position",
			["Aliases"] = {"scp"},
			["Function"] = function(args, speaker)
				local targetCFrame = nil

				local isNil = getstring(1, args) == "nil" or getstring(1, args) == "null"
				if isNil then
					lastDeathCFrame = nil
					notify("Prison Essentials:", "Saved position cleared.")
					return
				end

				local function getCFrameFromWP(wp)
					if not wp then return nil end

					if wp.COORD and type(wp.COORD) == "table" then
						return CFrame.new(wp.COORD[1], wp.COORD[2], wp.COORD[3])
					elseif wp.COORDS and type(wp.COORDS) == "table" then
						return CFrame.new(wp.COORDS[1], wp.COORDS[2], wp.COORDS[3])
					elseif typeof(wp.CFrame) == "CFrame" then
						return wp.CFrame
					elseif typeof(wp.Position) == "Vector3" then
						return CFrame.new(wp.Position)
					end

					return nil
				end

				local x = tonumber(args[1])
				local y = tonumber(args[2])
				local z = tonumber(args[3])

				local player = getPlayer(args[1], speaker)[1]

				if x and y and z then
					targetCFrame = CFrame.new(x, y, z)
				elseif player then
					local targetCharacter = Players:FindFirstChild(player).Character
					if targetCharacter then
						local targetHrp = targetCharacter:FindFirstChild("HumanoidRootPart")
						if targetHrp then
							targetCFrame = targetHrp.CFrame
						end
					end
				else
					local waypointName = getstring(1, args)
					if waypointName and waypointName ~= "" then
						local tablesToCheck = {}
						if AllWaypoints then table.insert(tablesToCheck, AllWaypoints) end
						if WayPoints then table.insert(tablesToCheck, WayPoints) end
						if pWayPoints then table.insert(tablesToCheck, pWayPoints) end

						for _, wpTable in ipairs(tablesToCheck) do
							for name, wp in pairs(wpTable) do
								local actualName = type(wp) == "table" and wp.NAME or (type(name) == "string" and name)
								if actualName and actualName:lower() == waypointName:lower() then
									targetCFrame = getCFrameFromWP(wp)
									if targetCFrame then break end
								end
							end
							if targetCFrame then break end
						end
					end
				end

				if not targetCFrame then
					local character = speaker.Character
					if not character then 
						notify("Prison Essentials:", "Could not locate your Character model. Please respawn.") 
						return 
					end
					local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
					if not humanoidRootPart then 
						notify("Prison Essentials:", "HumanoidRootPart is missing. Try resetting.") 
						return 
					end
					targetCFrame = humanoidRootPart.CFrame
				end

				lastDeathCFrame = targetCFrame
				notify("Prison Essentials:", "Saved position successfully.")
			end,
		},

		["gunmacro"] = {
			["ListName"] = "gunmacro",
			["Description"] = "Enables gun macro",
			["Aliases"] = {"enablegunmacro"},
			["Function"] = function(args, speaker)
				gunMacroEnabled = true

				local newGunMacroSwitchDelayMs = tonumber(args[1])
				if newGunMacroSwitchDelayMs then
					gunMacroSwitchDelayMs = newGunMacroSwitchDelayMs
				end

				while gunMacroEnabled do
					task.wait()
					if not gunMacroEnabled then break end

					local character = speaker.Character
					if not character then continue end

					local humanoid = character:FindFirstChildOfClass("Humanoid")
					if not humanoid or humanoid.Health <= 0 then continue end

					local guns = getAllGuns()
					if #guns == 0 then continue end

					local delta = tick() - lastGunMacroSwitchTime
					if delta >= (gunMacroSwitchDelayMs / 1000) then
						lastGunMacroSwitchTime = tick()
						
						gunMacroIndex = gunMacroIndex + 1
						if gunMacroIndex > #guns then
							gunMacroIndex = 1
						end
						
						local gun = guns[gunMacroIndex]
						if gun then
							humanoid:UnequipTools()
							humanoid:EquipTool(gun)
						end
					end
				end
			end,
		},

		["disablegunmacro"] = {
			["ListName"] = "disablegunmacro",
			["Description"] = "Disables gun macro",
			["Aliases"] = {"disablegunmacro"},
			["Function"] = function(args, speaker)
				gunMacroEnabled = false
			end,
		},

		["stopblacklistedanims"] = {
			["ListName"] = "stopblacklistedanims",
			["Description"] = "Stops blacklisted animations from playing",
			["Aliases"] = {"stopblackanims", "stopblacklistedanimations"},
			["Function"] = function(args, speaker)
				stopBlacklistedAnimsEnabled = true
			end,
		},

		["unstopblacklistedanims"] = {
			["ListName"] = "unstopblacklistedanims",
			["Description"] = "Allows blacklisted animations to play again",
			["Aliases"] = {"unstopblackanims", "unstopblacklistedanimations"},
			["Function"] = function(args, speaker)
				stopBlacklistedAnimsEnabled = false
			end,
		},

		["kick"] = {
			["ListName"] = "kick [plr]",
			["Description"] = "Kicks target",
			["Aliases"] = {},
			["Function"] = function(args, speaker)
				local character = speaker.Character
				if not character then notify("Prison Essentials:", "Could not locate your Character model. Please respawn.") return end

				local humanoid = character:FindFirstChild("Humanoid")
				if not humanoid then notify("Prison Essentials:", "Humanoid is missing. Try resetting.") return end

				local players = getPlayer(args[1], speaker)
				local targetName = players[1]
				if not targetName then notify("Prison Essentials:", "Could not find a player matching that name.") return end
				local target = Players:FindFirstChild(targetName)
				local targetChar = target.Character
				if not targetChar then notify("Prison Essentials:", "Target has no character") return end
				local targetHumanoid = targetChar:FindFirstChild("Humanoid")
				if not targetHumanoid or targetHumanoid.Health <= 0 or not targetHumanoid.SeatPart then notify("Prison Essentials:", "Target has no humanoid, isn't sitting, or is dead.") return end
				local isCar = targetHumanoid.SeatPart and (targetHumanoid.SeatPart.Name == "VehicleSeat" and targetHumanoid.SeatPart.Parent.Name == "Body")
				if not isCar then notify("Prison Essentials:", "Target is not in a car driver's seat.") return end
				local car = targetHumanoid.SeatPart.Parent.Parent
				if not car then notify("Prison Essentials:", "Could not locate the target's car.") return end
				carKick(car)
				toast("Car Kick", "Attempted kick on " .. target.Name)
				--replicatesignal(localPlayer.Kill)
				--ReplicatedStorage.Remotes.RequestTeamChange:InvokeServer(game.Teams.Neutral, 1)
			end,
		},

		["storecar"] = {
			["ListName"] = "storecar",
			["Description"] = "Stores the car you are currently driving",
			["Aliases"] = {"storevehicle"},
			["Function"] = function(args, speaker)
				local character = speaker.Character
				if not character then notify("Prison Essentials:", "Could not locate your Character model. Please respawn.") return end

				local humanoid = character:FindFirstChild("Humanoid")
				if not humanoid then notify("Prison Essentials:", "Humanoid is missing. Try resetting.") return end

				local function getClosestCar()
					local closestCar = nil
					local closestDistance = math.huge

					for _, car in ipairs(workspace.CarContainer:GetChildren()) do
						if car:IsA("Model") and car:FindFirstChild("Body") and car.Body:FindFirstChild("VehicleSeat") then
							local vehicleSeat = car.Body.VehicleSeat
							--if vehicleSeat.Occupant and vehicleSeat.Occupant.Parent == character then
							--	return car
							--end
							if vehicleSeat.Occupant then continue end

							local distance = (vehicleSeat.Position - character.PrimaryPart.Position).Magnitude
							if distance < closestDistance then
								closestDistance = distance
								closestCar = car
							end
						end
					end

					return closestCar
				end


				local car = getClosestCar()
				if not car then notify("Prison Essentials:", "Could not find a car you are currently near.") return end
				replicatesignal(car.Body.VehicleSeat.RemoteCreateSeatWeld, humanoid)
				task.wait(.1)
				replicatesignal(localPlayer.Kill)
				task.wait(3.1)
				replicatesignal(car.Body.VehicleSeat.RemoteCreateSeatWeld, humanoid)

				task.wait(0.5)

				local wheels = car:FindFirstChild("Wheels")
				if wheels then
					for i, v in car.Wheels:GetChildren() do
						v.CFrame = farCFrame --CFrame.new(0, -1e4, 0)
					end
				end

				table.insert(storedCars, {car = car, Using = false})

				for i, v in ipairs(car.Body:GetDescendants()) do
					if v:IsA("BasePart") then
						v.CustomPhysicalProperties = PhysicalProperties.new(100, 1, 1, 1, 1)
						v.CanCollide = false
						v.CanTouch = false
					end
				end
				toast("Store Car", "Car stored (" .. tostring(#storedCars) .. " total)")
			end,
		},

		["antitase"] = {
			["ListName"] = "antitase",
			["Description"] = "Enables anti-tase",
			["Aliases"] = {"enableantitase"},
			["Function"] = function(args, speaker)
				antiTaseEnabled = true
				updateAntiTase()
			end,
		},

		["unantitase"] = {
			["ListName"] = "unantitase",
			["Description"] = "Disables anti-tase",
			["Aliases"] = {"disableantitase"},
			["Function"] = function(args, speaker)
				antiTaseEnabled = false
				updateAntiTase()
			end,
		},

		["updateantitase"] = {
			["ListName"] = "updateantitase",
			["Description"] = "Updates anti-tase",
			["Aliases"] = {},
			["Function"] = function(args, speaker)
				updateAntiTase()
			end,
		},

		["corpsedelete"] = {
			["ListName"] = "corpsedelete",
			["Description"] = "Deletes your corpse",
			["Aliases"] = {"corpsedel"},
			["Function"] = function(args, speaker)
				local character = speaker.Character or speaker.CharacterAdded:Wait()
				local humanoid: Humanoid = character:WaitForChild("Humanoid")
				local humanoidRootPart = character:WaitForChild("HumanoidRootPart")
				humanoid.RequiresNeck = false
				local oldVel = Vector3.zero
				if corpseDeleteCharConn then
					corpseDeleteCharConn:Disconnect()
				end
				corpseDeleteCharConn = speaker.CharacterAdded:Connect(function(char)
					character = char
					humanoid = character:WaitForChild("Humanoid")
					humanoidRootPart = character:WaitForChild("HumanoidRootPart")
					humanoid.RequiresNeck = false
				end)
				corpseDeleteEnabled = true
				toast("Corpse Delete", "Enabled")
				while corpseDeleteEnabled do
					RunService.Heartbeat:Wait()
					if not corpseDeleteEnabled then break end
					if not humanoid or not humanoidRootPart or not humanoidRootPart.Parent then continue end
					if (humanoid.SeatPart and humanoid.SeatPart:IsA("VehicleSeat")) then continue end
					oldVel = humanoidRootPart.AssemblyLinearVelocity
					humanoidRootPart.AssemblyLinearVelocity = Vector3.yAxis * -2e4
					RunService.RenderStepped:Wait()
					if humanoidRootPart and humanoidRootPart.Parent then
						humanoidRootPart.AssemblyLinearVelocity = oldVel
					end
				end
			end,
		},

		["disablecorpsedelete"] = {
			["ListName"] = "disablecorpsedelete",
			["Description"] = "Disables corpse delete",
			["Aliases"] = {"uncorpsedel"},
			["Function"] = function(args, speaker)
				corpseDeleteEnabled = false
				if corpseDeleteCharConn then
					corpseDeleteCharConn:Disconnect()
					corpseDeleteCharConn = nil
				end
				toast("Corpse Delete", "Disabled")
			end,
		},

		["bruteforceantifling"] = {
			["ListName"] = "bruteforceantifling",
			["Description"] = "Bruteforces anti-fling",
			["Aliases"] = {"baf"},
			["Function"] = function(args, speaker)
				for _, c in ipairs(bruteForceConns) do
					c:Disconnect()
				end
				table.clear(bruteForceConns)
				local character = speaker.Character or speaker.CharacterAdded:Wait()
				local humanoid = character:WaitForChild("Humanoid")
				local head = character:WaitForChild("Head")
				lastPos = nil
				table.insert(bruteForceConns, speaker.CharacterAdded:Connect(function(char)
					character = char
					humanoid = character:WaitForChild("Humanoid")
					head = character:WaitForChild("Head")
					lastPos = nil
				end))
				bruteForceAntiFlingEnabled = true
				table.insert(bruteForceConns, RunService.PreSimulation:Connect(function()
					if not bruteForceAntiFlingEnabled then return end
					if not head or not head.Parent then return end
					lastPos = head.Position * Vector3.new(1, 0, 1)
				end))
				table.insert(bruteForceConns, RunService.PostSimulation:Connect(function(dt)
					if not bruteForceAntiFlingEnabled then return end
					if not head or not head.Parent then return end
					if not lastPos then return end
					if humanoid:GetState() ~= Enum.HumanoidStateType.Dead then return end
					local currentPos = head.Position * Vector3.new(1, 0, 1)
					local delta = (currentPos - lastPos).Magnitude / dt
					if delta > 500 then
						execCmd("rj")
						speaker:Kick("Brute force anti-fling detected a fling. Rejoining...")
					end
				end))
				toast("Brute Force Anti-Fling", "Enabled")
			end,
		},

		["unbruteforceantifling"] = {
			["ListName"] = "unbruteforceantifling",
			["Description"] = "Disables bruteforce anti-fling",
			["Aliases"] = {"unbaf"},
			["Function"] = function(args, speaker)
				bruteForceAntiFlingEnabled = false
				for _, c in ipairs(bruteForceConns) do
					c:Disconnect()
				end
				table.clear(bruteForceConns)
				toast("Brute Force Anti-Fling", "Disabled")
			end,
		},

		["replicationoffset"] = {
			["ListName"] = "replicationoffset",
			["Description"] = "Offsets your replicated position",
			["Aliases"] = {"reoff"},
			["Function"] = function(args, speaker)
				replicationOffsetEnabled = false
				task.wait()
				replicationOffsetEnabled = true
				local realCFrame = CFrame.identity
				local teleported = false
				local teleportIndex = 1

				local character = speaker.Character or speaker.CharacterAdded:Wait()
				local humanoidRootPart: BasePart = character:WaitForChild("HumanoidRootPart")
				realCFrame = humanoidRootPart.CFrame

				if replicationOffsetCharConn then
					replicationOffsetCharConn:Disconnect()
				end
				replicationOffsetCharConn = speaker.CharacterAdded:Connect(function(char)
					character = char
					humanoidRootPart = character:WaitForChild("HumanoidRootPart")
					realCFrame = humanoidRootPart.CFrame
				end)

				RunService:UnbindFromRenderStep("ReplicationOffset")

				RunService:BindToRenderStep("ReplicationOffset", 100, function(delta: number)
					if teleported and humanoidRootPart.Parent then
						local count = math.max(#replicationOffsets, 1)
						teleportIndex = (teleportIndex % count) + 1
						humanoidRootPart.CFrame = realCFrame
						teleported = false
					end
				end)
				toast("Replication Offset", "Enabled")

				while replicationOffsetEnabled do
					RunService.Heartbeat:Wait()
					if not humanoidRootPart.Parent then continue end
					realCFrame = humanoidRootPart.CFrame
					humanoidRootPart.CFrame = realCFrame + (replicationOffsets[teleportIndex] or Vector3.zero)
					teleported = true
				end
			end,
		},

		["addreplicationoffset"] = {
			["ListName"] = "addreplicationoffset",
			["Description"] = "Adds a position offset to replicate",
			["Aliases"] = {""},
			["Function"] = function(args, speaker)
				local x, y, z = tonumber(args[1]), tonumber(args[2]), tonumber(args[3])
				table.insert(replicationOffsets, Vector3.new(x, y, z))
			end,
		},

		["clearreplicationoffsets"] = {
			["ListName"] = "clearreplicationoffsets",
			["Description"] = "Clears all position offsets",
			["Aliases"] = {""},
			["Function"] = function(args, speaker)
				table.clear(replicationOffsets)
			end,
		},

		["disablereplicationoffset"] = {
			["ListName"] = "disablereplicationoffset",
			["Description"] = "Disables replication offset",
			["Aliases"] = {""},
			["Function"] = function(args, speaker)
				replicationOffsetEnabled = false
				if replicationOffsetCharConn then
					replicationOffsetCharConn:Disconnect()
					replicationOffsetCharConn = nil
				end
				RunService:UnbindFromRenderStep("ReplicationOffset")
				toast("Replication Offset", "Disabled")
			end,
		},

		["newjerk"] = {
			["ListName"] = "newjerk",
			["Description"] = "hehe",
			["Aliases"] = {""},
			["Function"] = function(args, speaker)
				local humanoid = speaker.Character:FindFirstChildWhichIsA("Humanoid")
				local backpack = speaker:FindFirstChildWhichIsA("Backpack")
				if not humanoid or not backpack then return end

				local tool = Instance.new("Tool")
				tool.Name = "Jerk Off V2"
				tool.ToolTip = "in the stripped club. straight up \"jorking it\" . and by \"it\" , haha, well. let's justr say. My peanits."
				tool.RequiresHandle = false
				tool.Parent = backpack

				local jorkin = false
				local track: AnimationTrack

				local function stopTomfoolery()
					jorkin = false
					if track then
						track:Stop()
						track = nil
					end
				end

				local function pauseTomfoolery()
					jorkin = false
					if track then
						track:AdjustWeight(0.001)
						--track.Priority = Enum.AnimationPriority.Core
					end
				end

				tool.Equipped:Connect(function()
					jorkin = true
					track:AdjustWeight(10)
					--track.Priority = Enum.AnimationPriority.Action4
				end)
				tool.Unequipped:Connect(pauseTomfoolery)
				humanoid.Died:Connect(stopTomfoolery)

				while task.wait() do
					if not jorkin then continue end

					local isR15 = r15(speaker)
					if not track then
						local anim = Instance.new("Animation")
						anim.AnimationId = not isR15 and "rbxassetid://72042024" or "rbxassetid://698251653"
						track = humanoid:LoadAnimation(anim)
						track.Priority = Enum.AnimationPriority.Action4
						track.Looped = true
						track:Play()
						track:AdjustWeight(10)
					end


					track:AdjustSpeed(isR15 and 0.7 or 0.65)
					track.TimePosition = 0.6
					task.wait(.1)
					while track and track.TimePosition < (not isR15 and 0.65 or 0.7) do task.wait() end
					--if track then
					--	track:Stop()
					--	track = nil
					--end
				end
			end,
		},

		["sitincar"] = {
			["ListName"] = "sitincar",
			["Description"] = "Sit in someone's car",
			["Aliases"] = {},
			["Function"] = function(args, speaker)
				local character = speaker.Character
				if not character then notify("Prison Essentials:", "Could not locate your Character model. Please respawn.") return end

				local humanoid = character:FindFirstChild("Humanoid")
				if not humanoid then notify("Prison Essentials:", "Humanoid is missing. Try resetting.") return end

				local players = getPlayer(args[1], speaker)
				local targetName = players[1]
				if not targetName then notify("Prison Essentials:", "Could not find a player matching that name.") return end
				local target = Players:FindFirstChild(targetName)
				local targetChar = target.Character
				if not targetChar then notify("Prison Essentials:", "Target has no character") return end
				local targetHumanoid = targetChar:FindFirstChild("Humanoid")
				if not targetHumanoid or targetHumanoid.Health <= 0 or not targetHumanoid.SeatPart then notify("Prison Essentials:", "Target has no humanoid, isn't sitting, or is dead.") return end
				local isCar = targetHumanoid.SeatPart.Name == "VehicleSeat" and targetHumanoid.SeatPart.Parent.Name == "Body"
				if not isCar then notify("Prison Essentials:", "Target is not in a car.") return end
				local car = targetHumanoid.SeatPart.Parent.Parent
				local seats = {}
				for i, v in car.Body:GetChildren() do
					if v:IsA("Seat") and not v.Occupant then
						table.insert(seats, v)
					end
				end

				if humanoid.SeatPart then
					humanoid.Jump = true
				end

				if #seats == 0 then notify("Prison Essentials:", "No free passenger seats in " .. target.Name .. "'s car.") return end
				replicatesignal(seats[1].RemoteCreateSeatWeld, humanoid)
				toast("Sit In Car", "Joined " .. target.Name .. "'s car")
			end,
		},

		["autostealcar"] = {
			["ListName"] = "autostealcar",
			["Description"] = "Automatically steals a car when a player enters it",
			["Aliases"] = {"autosteal"},
			["Function"] = function(args, speaker)
				autoStealCarEnabled = true
				if autoStealConn then
					autoStealConn:Disconnect()
				end
				local carContainer = workspace:FindFirstChild("CarContainer")
				if not carContainer then
					notify("Prison Essentials", "CarContainer not found in workspace.")
					return
				end
				autoStealConn = carContainer.ChildAdded:Connect(function(car)
					if not autoStealCarEnabled then return end
					local body = car:WaitForChild("Body", 5)
					if not body then return end
					local seat = body:WaitForChild("VehicleSeat", 1)
					if not seat then return end

					local character = speaker.Character
					if not character then return end
					local humanoid: Humanoid = character:FindFirstChildOfClass("Humanoid")
					local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
					if not humanoid or humanoid.Health <= 0 or humanoid.SeatPart or not humanoidRootPart then return end

					local oldCFrame = humanoidRootPart.CFrame

					replicatesignal(seat.RemoteCreateSeatWeld, humanoid)
					task.wait(1/60)
					replicatesignal(seat.RemoteDestroySeatWeld)
					humanoid:GetPropertyChangedSignal("SeatPart"):Wait()
					RunService.Heartbeat:Wait()
					humanoidRootPart.CFrame = oldCFrame
				end)
				toast("Auto Steal Car", "Enabled")
			end,
		},

		["disableautostealcar"] = {
			["ListName"] = "disableautostealcar",
			["Description"] = "Disables auto steal car",
			["Aliases"] = {"disableautosteal"},
			["Function"] = function(args, speaker)
				autoStealCarEnabled = false
				if autoStealConn then
					autoStealConn:Disconnect()
					autoStealConn = nil
				end
				toast("Auto Steal Car", "Disabled")
			end,
		},

		["lagotherclients"] = {
			["ListName"] = "lagotherclients",
			["Description"] = "Lags other clients",
			["Aliases"] = {"lagothers"},
			["Function"] = function(args, speaker)
				lagOtherClientsEnabled = false
				task.wait()
				lagOtherClientsEnabled = true
				local animName = string.rep("\n", 128)
				while lagOtherClientsEnabled do
					RunService.Heartbeat:Wait()
					local character = speaker.Character
					if not character then continue end
					local humanoid = character:FindFirstChildOfClass("Humanoid")
					if not humanoid then continue end
					local animator = humanoid:FindFirstChildOfClass("Animator")
					if not animator then continue end
					for i = 1, 16 do
						local animation = Instance.new("Animation")
						animation.AnimationId = 'http=507770677\1'..math.random(1, 1000000)..'\n'..animName..'\n'
						local anim = animator:LoadAnimation(animation)
						anim:Play(0, 0.0001, 0)
						anim:Destroy()
						animation:Destroy()
						anim = nil
						animation = nil
					end
				end
			end,
		},

		["disablelagotherclients"] = {
			["ListName"] = "disablelagotherclients",
			["Description"] = "Disables lag other clients",
			["Aliases"] = {"disablelagothers"},
			["Function"] = function(args, speaker)
				lagOtherClientsEnabled = false
			end,
		},

		["fakedesync"] = {
			["ListName"] = "fakedesync",
			["Description"] = "Fakes a desync",
			["Aliases"] = {""},
			["Function"] = function(args, speaker)
				fakeDesyncEnabled = false

				task.wait()

				fakeDesyncEnabled = true
				local character = speaker.Character
				if not character then return end
				local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
				if not humanoidRootPart then return end

				local realCFrame = humanoidRootPart.CFrame
				local oldVel = humanoidRootPart.AssemblyLinearVelocity
				local oldAngularVelocity = humanoidRootPart.AssemblyAngularVelocity
				local i = 0

				if fakeDesyncCharConn then
					fakeDesyncCharConn:Disconnect()
				end
				fakeDesyncCharConn = speaker.CharacterAdded:Connect(function(char)
					character = char
					humanoidRootPart = character:WaitForChild("HumanoidRootPart")
					realCFrame = humanoidRootPart.CFrame
					oldVel = humanoidRootPart.AssemblyLinearVelocity
				end)

				RunService:UnbindFromRenderStep("FakeDesync")

				RunService:BindToRenderStep("FakeDesync", 100, function(delta: number)
					if not humanoidRootPart.Parent then return end
					humanoidRootPart.CFrame = realCFrame
					humanoidRootPart.AssemblyLinearVelocity = oldVel
					humanoidRootPart.AssemblyAngularVelocity = oldAngularVelocity
				end)
				toast("Fake Desync", "Enabled")


				while fakeDesyncEnabled do
					RunService.PostSimulation:Wait()
					if not humanoidRootPart.Parent then continue end
					realCFrame = humanoidRootPart.CFrame
					oldVel = humanoidRootPart.AssemblyLinearVelocity
					oldAngularVelocity = humanoidRootPart.AssemblyAngularVelocity
					i = (i + 1) % 2
					local randomVector = Vector3.new(((math.random() - .5) * 2), ((math.random() - .5) * 2), ((math.random() - .5) * 2)).Unit
					if i ~= 0 then
						humanoidRootPart.CFrame = farCFrame
						humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
						humanoidRootPart.AssemblyAngularVelocity = Vector3.zero
						RunService.Heartbeat:Wait()
						humanoidRootPart.CFrame = closeCFrame * CFrame.new((randomVector * Vector3.new(1, 0, 1)).Unit * 1000, randomVector)
					end
					humanoidRootPart.AssemblyLinearVelocity = (randomVector) * 20000
					humanoidRootPart.AssemblyAngularVelocity = randomVector * 25000
				end
			end,
		},

		["disablefakedesync"] = {
			["ListName"] = "disablefakedesync",
			["Description"] = "Disables fake desync",
			["Aliases"] = {"unfakedesync"},
			["Function"] = function(args, speaker)
				execCmd("breakvelocity")
				fakeDesyncEnabled = false
				if fakeDesyncCharConn then
					fakeDesyncCharConn:Disconnect()
					fakeDesyncCharConn = nil
				end
				RunService.RenderStepped:Wait()
				task.wait()
				RunService:UnbindFromRenderStep("FakeDesync")
				toast("Fake Desync", "Disabled")
			end,
		},

		["kidnapkick"] = {
			["ListName"] = "kidnapkick",
			["Description"] = "Forces target to sit in a car and kicks them",
			["Aliases"] = {},
			["Function"] = function(args, speaker)
				local character = speaker.Character
				if not character then notify("Prison Essentials:", "Could not locate your Character model. Please respawn.") return end

				local humanoid = character:FindFirstChild("Humanoid")
				if not humanoid then notify("Prison Essentials:", "Humanoid is missing. Try resetting.") return end

				--local car = getCar()
				local _cars = workspace.CarContainer:GetChildren()
				local cars = {}

				for i, v in ipairs(_cars) do
					local carSeat = v.Body:FindFirstChild("VehicleSeat")
					if not carSeat then continue end
					if isNetworkOwner(carSeat) then
						table.insert(cars, v)
					end
				end

				--local switchIndex = 0
				--local doing = true

				--while targetChar.Parent and doing do
					--RunService.PostSimulation:Wait()
					--for _, car in cars do
					--	local carSeat = car.Body:FindFirstChild("VehicleSeat")
					--	if not carSeat then continue end
					--	carSeat.CFrame = farCFrame
					--end
					RunService.Heartbeat:Wait()
					--if not car or not car.Parent then break end

					if humanoid.Health > 0 then
						replicatesignal(localPlayer.Kill)
						task.wait(.5)
					end

					local car = cars[1]
					if not car then notify("Prison Essentials:", "Could not find a car to use for kidnapping.") return end
					local carSeat = car.Body:WaitForChild("VehicleSeat")
					local wheels = car:WaitForChild("Wheels")
					if not carSeat then return end
					if not wheels then return end
					local players = getPlayer(args[1], speaker)
					local multipleTargets = #players > 1
					if multipleTargets then kickDelay = 1/30 end
					for i, v in players do
						local target = Players:FindFirstChild(v)
						if target == localPlayer then continue end
						local targetChar = target.Character
						if not targetChar then notify("Prison Essentials:", "Target has no character") continue end
						local targetHumanoid = targetChar:FindFirstChild("Humanoid")
						if not targetHumanoid or targetHumanoid.Health <= 0 then notify("Prison Essentials:", "Target has no humanoid or is dead") continue end
						local targetHrp = targetChar:FindFirstChild("HumanoidRootPart")
						local targetCar = targetHumanoid.SeatPart
						if targetCar and targetCar:IsDescendantOf(workspace.CarContainer) then
							execCmd("kick " .. v)
							continue
						end
						execCmd("setsimradius 2048")
						local dt = 0
						dt += RunService.Heartbeat:Wait()
						setPhysicsRootRef(carSeat, targetHrp)
						carSeat.CFrame = targetHrp.CFrame
						carSeat.AssemblyLinearVelocity = Vector3.zero
						carSeat.AssemblyAngularVelocity = Vector3.zero
						for i, v in wheels:GetChildren() do
							v.CFrame = targetHrp.CFrame
							sethiddenproperty(v, "NetworkIsSleeping", false)
						end
						sethiddenproperty(carSeat, "NetworkIsSleeping", false)
						execCmd("setsimradius 0")
						dt += RunService.Heartbeat:Wait()
						task.wait(math.max(kickDelay - dt, 0))
						if car.Parent --[[and not isNetworkOwner(carSeat)]] then
							carKick(car)
							if multipleTargets then task.wait(kickDelay) end
						end
					end
				--end
				--if targetChar.Parent then
				--	execCmd("kick " .. targetName)
				--end
				--freeCar(car)
			end
		},

		["setsimradius"] = {
			["ListName"] = "setsimradius",
			["Description"] = "Sets the simulation radius for the server",
			["Aliases"] = {},
			["Function"] = function(args, speaker)
				local newRadius = tonumber(args[1])
				if newRadius then
					simRadius = newRadius
					sethiddenproperty(localPlayer, "SimulationRadius", newRadius)
					if setsimulationradius then
						setsimulationradius(newRadius)
					end
					notify("Prison Essentials:", "Simulation radius set to " .. newRadius)
				end
			end
		},

		["setkickdelay"] = {
			["ListName"] = "setkickdelay",
			["Description"] = "Sets the delay before kicking a player after kidnapping them",
			["Aliases"] = {},
			["Function"] = function(args, speaker)
				local newDelay = tonumber(args[1])
				if newDelay then
					kickDelay = newDelay
					notify("Prison Essentials:", "Kick delay set to " .. newDelay .. " seconds")
				end
			end
		},

		["setgettoolspeed"] = {
			["ListName"] = "setgettoolspeed",
			["Description"] = "Sets the speed for the get tool command",
			["Aliases"] = {},
			["Function"] = function(args, speaker)
				local newSpeed = tonumber(args[1])
				if newSpeed then
					getToolSpeed = newSpeed
					notify("Prison Essentials:", "Get tool speed set to " .. newSpeed)
				end
			end
		},

		
		["execute"] = {
			["ListName"] = "execute [script]",
			["Description"] = "Executes a script",
			["Aliases"] = {"exec"},
			["Function"] = function(args, speaker)
				local source = table.concat(args, " ")
				if not source or source == "" then notify("Prison Essentials:", "Please provide a script to execute.") return end
				local func = loadstring(source)
				if not func then notify("Prison Essentials:", "Failed to load script.") return end
				func()
			end,
		},

		["playerattach"] = {
			["ListName"] = "playerattach [plr]",
			["Description"] = "Attaches your character to another player's character",
			["Aliases"] = {"attachplayer"},
			["Function"] = function(args, speaker)
				playerAttachEnabled = false

				task.wait()

				playerAttachEnabled = true

				local players = getPlayer(args[1], speaker)
				local targetName = players[1]
				if targetName == speaker.Name then targetName = players[2] end
				if not targetName then notify("Prison Essentials:", "Could not find a player matching that name.") return end
				local target = Players:FindFirstChild(targetName)

				local i = 0

				while playerAttachEnabled do
					i += 1
					RunService.Heartbeat:Wait()
					if not target or not target.Character then continue end
					local targetHrp = target.Character:FindFirstChild("HumanoidRootPart")
					if not targetHrp then continue end
					local character = speaker.Character
					if not character then continue end
					local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
					if not humanoidRootPart then continue end
					if i % 2 == 0 then
						setPhysicsRootRef(humanoidRootPart, targetHrp)
					else
						setPhysicsRootRef(humanoidRootPart, nil)
					end
				end
			end,
		},

		["unplayerattach"] = {
			["ListName"] = "unplayerattach",
			["Description"] = "Detaches your character from another player's character",
			["Aliases"] = {"detachplayer"},
			["Function"] = function(args, speaker)
				playerAttachEnabled = false
			end,
		},

		["toggleraknetmode"] = {
			["ListName"] = "toggleraknetmode",
			["Description"] = "Toggles RakNet mode",
			["Aliases"] = {"raknetmode"},
			["Function"] = function(args, speaker)
				useRakNetMode = not useRakNetMode
				if useRakNetMode then
					notify("Prison Essentials:", "RakNet mode enabled.")
				else
					notify("Prison Essentials:", "RakNet mode disabled.")
				end
			end,
		},

		["toggledesync"] = {
			["ListName"] = "toggledesync",
			["Description"] = "Toggles desync",
			["Aliases"] = {"desync"},
			["Function"] = function(args, speaker)
				useDesync = not useDesync
				local x, y, z = tonumber(args[1]), tonumber(args[2]), tonumber(args[3])
				local desyncOffset = nil
				if x and y and z then
					desyncOffset = Vector3.new(x, y, z)
				end
				if useDesync then
					rakNetFunctions.setDesync(true, desyncOffset)
					notify("Prison Essentials:", "Desync enabled.")
				else
					rakNetFunctions.setDesync(false)
					notify("Prison Essentials:", "Desync disabled.")
				end
			end,
		},

		["enablespoof"] = {
			["ListName"] = "enablespoof",
			["Description"] = "Enables spoofing",
			["Aliases"] = {"spoofenabler"},
			["Function"] = function(args, speaker)
				local toggled = args[1]
				local x, y, z = tonumber(args[2]), tonumber(args[3]), tonumber(args[4])
				if toggled == "on" then
					local spoofOffset = nil
					if x and y and z then
						spoofOffset = Vector3.new(x, y, z)
					end
					rakNetFunctions.setSpoofPosition(true, spoofOffset)
					notify("Prison Essentials:", "Spoofing enabled.")
				elseif toggled == "off" then
					rakNetFunctions.setSpoofPosition(false)
					notify("Prison Essentials:", "Spoofing disabled.")
				end
			end,
		},

		["punchaura"] = {
			["ListName"] = "punchaura",
			["Description"] = "Punches nearby players",
			["Aliases"] = {"pa"},
			["Function"] = function(args, speaker)
				notify("Prison Essentials:", "Punch aura enabled.")
				punchAuraEnabled = false

				task.wait()

				punchAuraEnabled = true

				while punchAuraEnabled do
					RunService.Heartbeat:Wait()
					local character = speaker.Character
					if not character then continue end
					local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
					if not humanoidRootPart then continue end
					local melee = character:FindFirstChild("Crude Knife") or character:FindFirstChild("Hammer")

					for _, player in Players:GetPlayers() do
						if player == speaker then continue end
						if useWhitelist then
							if not killAuraWhitelist[player.UserId] then continue end
						else
							if killAuraWhitelist[player.UserId] then continue end
						end
						local myTeam = speaker.Team.Name
						local theirTeam = player.Team.Name

						if myTeam == "Guards" and theirTeam == "Guards" then continue end

						local differentTeam = myTeam ~= theirTeam

						local targetChar = player.Character
						if not targetChar then continue end
						
						if myTeam == "Guards" and theirTeam == "Inmates" then
                            if not targetChar:GetAttribute("Hostile") then continue end
						end

						if targetChar:FindFirstChild("Humanoid") and targetChar.Humanoid.Health <= 0 then continue end
						if targetChar:FindFirstChild("ForceField") then continue end
						local targetHrp = targetChar:FindFirstChild("HumanoidRootPart")
						if not targetHrp then continue end

						local distance = (humanoidRootPart.Position - targetHrp.Position).Magnitude
						if distance <= 15 then
							ReplicatedStorage.meleeEvent:FireServer(player, 1, 1)
							if differentTeam and melee then
								local soundValue = nil
								if melee.Name == "Hammer" then
									soundValue = math.random(1, 2)
								end
								ReplicatedStorage.meleeEvent:FireServer(player, soundValue, 1)
							end
						end
					end
				end
			end,
		},

		["disablepunchaura"] = {
			["ListName"] = "disablepunchaura",
			["Description"] = "Disables punch aura",
			["Aliases"] = {"unpa"},
			["Function"] = function(args, speaker)
				punchAuraEnabled = false
				notify("Prison Essentials:", "Punch aura disabled.")
			end,
		},
	},
}

return Plugin
