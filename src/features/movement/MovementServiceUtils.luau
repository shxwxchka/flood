local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local terrain = Workspace.Terrain

type TraceResult = {
	fraction: number,
	endPos: Vector3,
	normal: Vector3,
	position: Vector3,
	instance: Instance?,
}

export type MoveState = {
	position: Vector3,
	prevOrigin: Vector3,
	velocity: Vector3,
	yaw: number,
	pitch: number,
	prevYaw: number,
	onGround: boolean,
	groundPart: BasePart?,
	groundContactY: number,
	surfaceFriction: number,
	waterLevel: number,
	waterJumpTime: number,
	waterJumpVelocity: Vector3,
	fallVelocity: number,
	recategorize: boolean,
	jumpHeld: boolean,
	jumpSpent: boolean,
	jumpCount: number,
}

export type PartContact = {
	normal: Vector3,
	position: Vector3,
	approachSpeed: number,
}

local UNITS_TO_STUDS = 0.068
local HULL_DENSITY = 0.7
local HULL_FRICTION = 0.3
local HULL_ELASTICITY = 0
local DIST_EPSILON = 0.02
local TRACE_BACKOFF = 0.1
local CLEARANCE_PROBE_LENGTH = TRACE_BACKOFF + DIST_EPSILON / 0.2
local CLEARANCE_DIRECTIONS = { Vector3.xAxis, -Vector3.xAxis, Vector3.zAxis, -Vector3.zAxis }
local MIN_WATER_JUMP_TIME = 0
local TERRAIN_VOXEL_SIZE = 4
local WALKABLE_NORMAL_Y = 0.7
local WATER_JUMP_DURATION_MS = 2000
local WATER_JUMP_MAX_MS = 10000
local STOP_SPEED_STUDS = 10 * UNITS_TO_STUDS
local BOUNCE = 0
local STEP_STUDS = 18 * UNITS_TO_STUDS
local EYE_STUDS = 64 * UNITS_TO_STUDS
local GROUND_SURFACE_FRICTION = 1
local LAND_SLOW = false
local REFERENCE_TICK_RATE = 60
local TICK_RATE = 200 / 3
local MAX_TICKS_PER_FRAME = 8
local TICK_INTERVAL = 1 / math.max(TICK_RATE, 1)
local SUBSTEP_COUNT = math.clamp(math.round(REFERENCE_TICK_RATE * TICK_INTERVAL), 1, 8)
local SUBSTEP_DT = TICK_INTERVAL / SUBSTEP_COUNT
local AIR_SPEED_CAP_SCALE = math.sqrt(SUBSTEP_DT * REFERENCE_TICK_RATE)

local MovementServiceUtils = {}

function MovementServiceUtils.toStuds(_self: MovementServiceUtils, units: number): number
	return units * UNITS_TO_STUDS
end

function MovementServiceUtils.sourceDirection(
	_self: MovementServiceUtils,
	forwardComponent: number,
	leftComponent: number,
	upComponent: number
): Vector3
	return Vector3.new(-forwardComponent, upComponent, leftComponent)
end

function MovementServiceUtils.yawForward(self: MovementServiceUtils, yaw: number): Vector3
	local radians = math.rad(yaw)

	return self:sourceDirection(math.cos(radians), math.sin(radians), 0)
end

function MovementServiceUtils.yawRight(self: MovementServiceUtils, yaw: number): Vector3
	local radians = math.rad(yaw)

	return self:sourceDirection(math.sin(radians), -math.cos(radians), 0)
end

function MovementServiceUtils.viewDirection(self: MovementServiceUtils, pitch: number, yaw: number): Vector3
	local pitchRadians, yawRadians = math.rad(pitch), math.rad(yaw)

	return self:sourceDirection(
		math.cos(pitchRadians) * math.cos(yawRadians),
		math.cos(pitchRadians) * math.sin(yawRadians),
		-math.sin(pitchRadians)
	)
end

function MovementServiceUtils.anglesFromDirection(_self: MovementServiceUtils, direction: Vector3): (number, number)
	local magnitude = direction.Magnitude

	if magnitude < 1e-6 then
		return 0, 0
	end

	local forwardComponent = -direction.X / magnitude
	local leftComponent = direction.Z / magnitude
	local upComponent = direction.Y / magnitude
	local pitch = -math.deg(math.asin(math.clamp(upComponent, -1, 1)))
	local yaw = math.deg(math.atan2(leftComponent, forwardComponent)) % 360

	return pitch, yaw
end

function MovementServiceUtils.shortestAngleDelta(
	_self: MovementServiceUtils,
	fromAngle: number,
	toAngle: number
): number
	return (toAngle - fromAngle + 180) % 360 - 180
end

function MovementServiceUtils.clipVelocity(
	_self: MovementServiceUtils,
	velocity: Vector3,
	normal: Vector3,
	overbounce: number
): Vector3
	local clipped = velocity - normal * (velocity:Dot(normal) * overbounce)
	local remainingIntoPlane = clipped:Dot(normal)

	if remainingIntoPlane < 0 then
		clipped -= normal * remainingIntoPlane
	end

	return clipped
end

function MovementServiceUtils.withoutVertical(_self: MovementServiceUtils, vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

function MovementServiceUtils.isNaNVector(_self: MovementServiceUtils, vector: Vector3): boolean
	return vector.X ~= vector.X or vector.Y ~= vector.Y or vector.Z ~= vector.Z
end

function MovementServiceUtils.hullCenter(_self: MovementServiceUtils, position: Vector3, height: number): CFrame
	return CFrame.new(position + Vector3.new(0, height / 2, 0))
end

function MovementServiceUtils.createHull(_self: MovementServiceUtils, position: Vector3, size: Vector3): Part
	local hull = Instance.new("Part")
	hull.Name = "Hull"
	hull.Anchored = true
	hull.CanCollide = true
	hull.CanQuery = false
	hull.CanTouch = true
	hull.Massless = false
	hull.CastShadow = false
	hull.CustomPhysicalProperties = PhysicalProperties.new(HULL_DENSITY, HULL_FRICTION, HULL_ELASTICITY)
	hull.CFrame = CFrame.new((position or Vector3.zero) + Vector3.new(0, size.Y / 2, 0))
	hull.Size = size
	hull.Color = Color3.fromRGB(0, 255, 255)
	hull.Transparency = 0.75
	hull.Material = Enum.Material.SmoothPlastic
	hull.Parent = Workspace

	return hull
end

function MovementServiceUtils.placeHull(self: MovementServiceUtils, hull: Part, position: Vector3, velocity: Vector3)
	hull.CFrame = self:hullCenter(position, hull.Size.Y)
	hull.AssemblyLinearVelocity = velocity
	hull.AssemblyAngularVelocity = Vector3.zero
end

function MovementServiceUtils.createFitProbe(_self: MovementServiceUtils, size: Vector3): Part
	local fitProbe = Instance.new("Part")
	fitProbe.Anchored = true
	fitProbe.CanCollide = false
	fitProbe.CanQuery = false
	fitProbe.CanTouch = false
	fitProbe.Size = size

	return fitProbe
end

function MovementServiceUtils.newMoveState(_self: MovementServiceUtils, position: Vector3, yaw: number): MoveState
	return {
		position = position,
		prevOrigin = position,
		velocity = Vector3.zero,
		yaw = yaw,
		pitch = 0,
		prevYaw = yaw,
		onGround = false,
		groundPart = nil,
		groundContactY = position.Y,
		surfaceFriction = 1,
		waterLevel = 0,
		waterJumpTime = MIN_WATER_JUMP_TIME,
		waterJumpVelocity = Vector3.zero,
		fallVelocity = 0,
		recategorize = true,
		jumpHeld = false,
		jumpSpent = false,
		jumpCount = 0,
	}
end

function MovementServiceUtils.traceHull(
	self: MovementServiceUtils,
	from: Vector3,
	to: Vector3,
	width: number,
	height: number,
	traceParams: RaycastParams
): TraceResult
	local delta = to - from
	local distance = delta.Magnitude

	if distance < 1e-6 then
		return { fraction = 1, normal = Vector3.zero, position = from, instance = nil, endPos = from }
	end

	local direction = delta / distance
	local hit = Workspace:Blockcast(
		self:hullCenter(from - direction * TRACE_BACKOFF, height),
		Vector3.new(width, height, width),
		direction * (distance + TRACE_BACKOFF + 0.2),
		traceParams
	)

	if not hit then
		return { fraction = 1, normal = Vector3.zero, position = to, instance = nil, endPos = to }
	end

	local travelled = hit.Distance - TRACE_BACKOFF
	local approachCosine = -direction:Dot(hit.Normal)
	local safeDistance = if approachCosine > 1e-4
		then travelled - DIST_EPSILON / approachCosine
		else travelled - DIST_EPSILON

	if distance <= safeDistance then
		return { fraction = 1, normal = Vector3.zero, position = to, instance = nil, endPos = to }
	end

	safeDistance = math.max(safeDistance, 0)

	return {
		fraction = safeDistance / distance,
		endPos = from + direction * safeDistance,
		normal = hit.Normal,
		position = hit.Position,
		instance = hit.Instance,
	}
end

function MovementServiceUtils.resolveClearance(
	self: MovementServiceUtils,
	position: Vector3,
	hullSize: Vector3,
	traceParams: RaycastParams
): Vector3
	local pushes: { { normal: Vector3, depth: number } } = {}

	for _, direction in CLEARANCE_DIRECTIONS do
		local hit = Workspace:Blockcast(
			self:hullCenter(position - direction * TRACE_BACKOFF, hullSize.Y),
			hullSize,
			direction * CLEARANCE_PROBE_LENGTH,
			traceParams
		)

		if hit then
			local normal = hit.Normal
			local facing = -direction:Dot(normal)

			if facing > 0.2 then
				local depth = DIST_EPSILON - (hit.Distance - TRACE_BACKOFF) * facing

				if depth > 0 then
					local merged = false

					for _, push in pushes do
						if push.normal:Dot(normal) > 0.999 then
							push.depth = math.max(push.depth, depth)
							merged = true

							break
						end
					end

					if not merged then
						table.insert(pushes, { normal = normal, depth = depth })
					end
				end
			end
		end
	end

	local offset = Vector3.zero

	for _, push in pushes do
		local flatNormal = self:withoutVertical(push.normal)
		local flatLength = flatNormal.Magnitude

		offset += flatNormal / flatLength * (push.depth / flatLength)
	end

	if offset.Magnitude < 1e-6 then
		return position
	end

	local target = position + offset
	local trace = self:traceHull(position, target, hullSize.X, hullSize.Y, traceParams)

	if trace.fraction < 1 then
		local remaining = target - trace.endPos
		local slide = remaining - trace.normal * remaining:Dot(trace.normal)

		if slide.Magnitude > 1e-6 then
			return self:traceHull(trace.endPos, trace.endPos + slide, hullSize.X, hullSize.Y, traceParams).endPos
		end
	end

	return trace.endPos
end

function MovementServiceUtils.hullFits(
	self: MovementServiceUtils,
	position: Vector3,
	fitProbe: Part,
	overlapParams: OverlapParams
): boolean
	fitProbe.CFrame = self:hullCenter(position, fitProbe.Size.Y)

	return #Workspace:GetPartsInPart(fitProbe, overlapParams) == 0
end

function MovementServiceUtils.movablePart(_self: MovementServiceUtils, instance: Instance?): BasePart?
	if instance and instance:IsA("BasePart") and not instance.Anchored then
		local assemblyRoot = instance.AssemblyRootPart

		if assemblyRoot == nil or not assemblyRoot.Anchored then
			return instance
		end
	end

	return nil
end

function MovementServiceUtils.recordTouch(
	self: MovementServiceUtils,
	touchedParts: { [BasePart]: PartContact },
	trace: TraceResult,
	velocity: Vector3
)
	local part = self:movablePart(trace.instance)

	if part then
		local approachSpeed = -velocity:Dot(trace.normal)

		if approachSpeed > 0 then
			local existing = touchedParts[part]

			if existing == nil or existing.approachSpeed < approachSpeed then
				touchedParts[part] = { normal = trace.normal, position = trace.position, approachSpeed = approachSpeed }
			end
		end
	end
end

function MovementServiceUtils.pushTouchedParts(
	self: MovementServiceUtils,
	touchedParts: { [BasePart]: PartContact },
	hullMass: number
)
	for part, contact in touchedParts do
		if part.Parent ~= nil and self:movablePart(part) then
			local partMass = part.AssemblyMass
			local totalMass = hullMass + partMass

			if totalMass > 0 then
				local pushDirection = -contact.normal
				local partSpeed = part:GetVelocityAtPosition(contact.position):Dot(pushDirection)
				local sharedSpeed = (hullMass * contact.approachSpeed + partMass * partSpeed) / totalMass

				if sharedSpeed > partSpeed then
					part:ApplyImpulseAtPosition(
						pushDirection * (partMass * (sharedSpeed - partSpeed)),
						contact.position
					)
				end
			end
		end
	end

	table.clear(touchedParts)
end

function MovementServiceUtils.applyStandingWeight(
	self: MovementServiceUtils,
	move: {
		position: Vector3,
		onGround: boolean,
		groundPart: BasePart?,
		groundContactY: number,
	},
	hullMass: number,
	frameDt: number
)
	local groundPart = move.groundPart

	if not move.onGround or groundPart == nil or groundPart.Parent == nil or self:movablePart(groundPart) == nil then
		return
	end

	local contactPoint = Vector3.new(move.position.X, move.groundContactY, move.position.Z)
	local weightImpulse = Vector3.new(0, -hullMass * Workspace.Gravity * frameDt, 0)

	groundPart:ApplyImpulseAtPosition(weightImpulse, contactPoint)
end

function MovementServiceUtils.isWaterPart(_self: MovementServiceUtils, instance: Instance): boolean
	return instance:IsA("BasePart")
		and (instance:GetAttribute("Contents") == "water" or string.lower(instance.Name) == "water")
end

function MovementServiceUtils.trackWaterPart(
	self: MovementServiceUtils,
	instance: Instance,
	waterParts: { [BasePart]: true },
	traceParams: RaycastParams,
	overlapParams: OverlapParams
)
	if instance:IsA("BasePart") and self:isWaterPart(instance) then
		waterParts[instance] = true
		traceParams:AddToFilter(instance)
		overlapParams:AddToFilter(instance)
	end
end

function MovementServiceUtils.untrackWaterPart(
	_self: MovementServiceUtils,
	instance: Instance,
	waterParts: { [BasePart]: true }
)
	if instance:IsA("BasePart") then
		waterParts[instance] = nil
	end
end

function MovementServiceUtils.terrainWaterAt(_self: MovementServiceUtils, point: Vector3): boolean
	local cellMin = Vector3.new(
		math.floor(point.X / TERRAIN_VOXEL_SIZE) * TERRAIN_VOXEL_SIZE,
		math.floor(point.Y / TERRAIN_VOXEL_SIZE) * TERRAIN_VOXEL_SIZE,
		math.floor(point.Z / TERRAIN_VOXEL_SIZE) * TERRAIN_VOXEL_SIZE
	)

	local cellRegion = Region3.new(cellMin, cellMin + Vector3.one * TERRAIN_VOXEL_SIZE)
	local voxels = table.pack(terrain:ReadVoxels(cellRegion, TERRAIN_VOXEL_SIZE))
	local materials: any = voxels[1]

	return materials[1][1][1] == Enum.Material.Water
end

function MovementServiceUtils.waterContains(
	self: MovementServiceUtils,
	point: Vector3,
	waterParts: { [BasePart]: true }
): boolean
	for part in waterParts do
		local localPoint = part.CFrame:PointToObjectSpace(point)
		local halfSize = part.Size * 0.5

		if
			math.abs(localPoint.X) <= halfSize.X
			and math.abs(localPoint.Y) <= halfSize.Y
			and math.abs(localPoint.Z) <= halfSize.Z
		then
			return true
		end
	end

	return self:terrainWaterAt(point)
end

function MovementServiceUtils.updateWaterLevel(
	self: MovementServiceUtils,
	move: MoveState,
	waterParts: { [BasePart]: true },
	waterFeetOffset: number,
	hullHeight: number,
	eyeStuds: number
): boolean
	local position = move.position
	local level = if not self:waterContains(position + Vector3.new(0, waterFeetOffset, 0), waterParts)
		then 0
		elseif not self:waterContains(position + Vector3.new(0, hullHeight * 0.5, 0), waterParts) then 1
		elseif self:waterContains(position + Vector3.new(0, eyeStuds, 0), waterParts) then 3
		else 2

	move.waterLevel = level

	return level > 1
end

function MovementServiceUtils.clampVelocity(_self: MovementServiceUtils, move: MoveState, maxVelocityStuds: number)
	local velocity = move.velocity
	local x = if velocity.X == velocity.X then math.clamp(velocity.X, -maxVelocityStuds, maxVelocityStuds) else 0
	local y = if velocity.Y == velocity.Y then math.clamp(velocity.Y, -maxVelocityStuds, maxVelocityStuds) else 0
	local z = if velocity.Z == velocity.Z then math.clamp(velocity.Z, -maxVelocityStuds, maxVelocityStuds) else 0

	move.velocity = Vector3.new(x, y, z)
end

function MovementServiceUtils.applyHalfGravity(
	self: MovementServiceUtils,
	move: MoveState,
	gravityStuds: number,
	substepDt: number,
	maxVelocityStuds: number
)
	move.velocity -= Vector3.new(0, gravityStuds * 0.5 * substepDt, 0)

	self:clampVelocity(move, maxVelocityStuds)
end

function MovementServiceUtils.zeroVerticalVelocity(self: MovementServiceUtils, move: MoveState)
	move.velocity = self:withoutVertical(move.velocity)
end

function MovementServiceUtils.leaveGround(_self: MovementServiceUtils, move: MoveState)
	move.onGround = false
	move.groundPart = nil
end

function MovementServiceUtils.landOnGround(
	self: MovementServiceUtils,
	move: MoveState,
	groundTrace: TraceResult,
	groundSurfaceFriction: number
)
	move.onGround = true
	move.groundPart = self:movablePart(groundTrace.instance)
	move.groundContactY = groundTrace.position.Y
	move.surfaceFriction = groundSurfaceFriction
	move.waterJumpTime = MIN_WATER_JUMP_TIME

	self:zeroVerticalVelocity(move)
end

function MovementServiceUtils.categorizePosition(
	self: MovementServiceUtils,
	move: MoveState,
	hullSize: Vector3,
	traceParams: RaycastParams,
	waterParts: { [BasePart]: true },
	waterFeetOffset: number,
	eyeStuds: number,
	launchSpeed: number,
	groundProbeDepth: number,
	walkableNormalY: number,
	groundSurfaceFriction: number
)
	move.surfaceFriction = 1

	self:updateWaterLevel(move, waterParts, waterFeetOffset, hullSize.Y, eyeStuds)

	if move.velocity.Y > launchSpeed then
		self:leaveGround(move)

		return
	end

	local position = move.position
	local probeOffset = Vector3.new(0, groundProbeDepth, 0)
	local centerTrace = self:traceHull(position, position - probeOffset, hullSize.X, hullSize.Y, traceParams)
	local groundTrace = centerTrace

	if centerTrace.instance and centerTrace.normal.Y < walkableNormalY then
		local quarterWidth = hullSize.X / 4

		local quarterOffsets = {
			Vector3.new(-quarterWidth, 0, -quarterWidth),
			Vector3.new(quarterWidth, 0, quarterWidth),
			Vector3.new(-quarterWidth, 0, quarterWidth),
			Vector3.new(quarterWidth, 0, -quarterWidth),
		}

		for _, quarterOffset in quarterOffsets do
			local quarterOrigin = position + quarterOffset

			groundTrace =
				self:traceHull(quarterOrigin, quarterOrigin - probeOffset, hullSize.X / 2, hullSize.Y, traceParams)

			if groundTrace.instance and groundTrace.normal.Y >= walkableNormalY then
				break
			end

			groundTrace = centerTrace
		end
	end

	if groundTrace.instance and groundTrace.normal.Y >= walkableNormalY then
		self:landOnGround(move, groundTrace, groundSurfaceFriction)
	else
		self:leaveGround(move)

		if move.velocity.Y > 0 then
			move.surfaceFriction = 0.25
		end
	end
end

function MovementServiceUtils.unstickFromGround(
	self: MovementServiceUtils,
	move: MoveState,
	hullSize: Vector3,
	traceParams: RaycastParams,
	stepStuds: number,
	groundProbeDepth: number,
	walkableNormalY: number
)
	local position = move.position
	local trace = self:traceHull(
		position + Vector3.new(0, stepStuds, 0),
		position - Vector3.new(0, groundProbeDepth, 0),
		hullSize.X,
		hullSize.Y,
		traceParams
	)

	if trace.instance and trace.normal.Y >= walkableNormalY and trace.endPos.Y > position.Y then
		move.position = trace.endPos
	end
end

function MovementServiceUtils.tryPlayerMove(
	self: MovementServiceUtils,
	move: MoveState,
	hullSize: Vector3,
	touchedParts: { [BasePart]: PartContact },
	traceParams: RaycastParams,
	substepDt: number,
	walkableNormalY: number,
	bounce: number,
	firstDestination: Vector3?,
	firstTrace: TraceResult?
)
	local planes: { Vector3 } = {}
	local planeCount = 0
	local originalVelocity = move.velocity
	local primalVelocity = move.velocity
	local totalFraction = 0
	local timeLeft = substepDt

	for _ = 1, 4 do
		if move.velocity.Magnitude == 0 then
			break
		end

		local destination = move.position + move.velocity * timeLeft
		local trace = if firstDestination
				and firstTrace
				and destination == firstDestination
			then firstTrace
			else self:traceHull(move.position, destination, hullSize.X, hullSize.Y, traceParams)

		totalFraction += trace.fraction

		if trace.fraction > 0 then
			move.position = trace.endPos
			planeCount = 0
			originalVelocity = move.velocity
		end

		if trace.fraction == 1 then
			break
		end

		self:recordTouch(touchedParts, trace, move.velocity)

		timeLeft -= timeLeft * trace.fraction

		if planeCount >= 5 then
			move.velocity = Vector3.zero

			break
		end

		planeCount += 1
		planes[planeCount] = trace.normal

		if planeCount ~= 1 or move.onGround then
			local planeIndex = 1

			while planeIndex <= planeCount do
				move.velocity = self:clipVelocity(originalVelocity, planes[planeIndex], 1)

				local otherIndex = 1

				while
					otherIndex <= planeCount
					and (otherIndex == planeIndex or not (move.velocity:Dot(planes[otherIndex]) < 0))
				do
					otherIndex += 1
				end

				if planeCount < otherIndex then
					break
				end

				planeIndex += 1
			end

			if planeCount < planeIndex then
				if planeCount == 2 then
					local crease = planes[1]:Cross(planes[2])

					if crease.Magnitude > 0 then
						crease = crease.Unit
					end

					move.velocity = crease * crease:Dot(move.velocity)
				else
					move.velocity = Vector3.zero

					break
				end
			end

			if move.velocity:Dot(primalVelocity) <= 0 then
				move.velocity = Vector3.zero

				break
			end
		else
			local plane = planes[1]
			local overbounce = if plane.Y > walkableNormalY then 1 else 1 + bounce * (1 - move.surfaceFriction)

			originalVelocity = self:clipVelocity(originalVelocity, plane, overbounce)

			move.velocity = originalVelocity
		end
	end

	if totalFraction == 0 then
		move.velocity = Vector3.zero
	end
end

function MovementServiceUtils.wishDirection(
	_self: MovementServiceUtils,
	wishForward: Vector3,
	wishRight: Vector3,
	forwardMove: number,
	sideMove: number,
	walkSpeedStuds: number
): (Vector3, number)
	local wish = wishForward * forwardMove + wishRight * sideMove
	local magnitude = wish.Magnitude

	if magnitude < 1e-6 then
		return Vector3.zero, 0
	end

	return wish / magnitude, math.min(magnitude, walkSpeedStuds)
end

function MovementServiceUtils.accelerate(
	_self: MovementServiceUtils,
	move: MoveState,
	wishDir: Vector3,
	wishSpeed: number,
	acceleration: number,
	substepDt: number
)
	local addSpeed = wishSpeed - move.velocity:Dot(wishDir)

	if addSpeed <= 0 then
		return
	end

	local accelerationSpeed = math.min(acceleration * substepDt * wishSpeed * move.surfaceFriction, addSpeed)

	move.velocity += wishDir * accelerationSpeed
end

function MovementServiceUtils.airAccelerate(
	_self: MovementServiceUtils,
	move: MoveState,
	wishDir: Vector3,
	wishSpeed: number,
	acceleration: number,
	airSpeedCapStuds: number,
	substepDt: number
)
	if move.waterJumpTime ~= MIN_WATER_JUMP_TIME then
		return
	end

	local addSpeed = math.min(wishSpeed, airSpeedCapStuds) - move.velocity:Dot(wishDir)

	if addSpeed <= 0 then
		return
	end

	local accelerationSpeed = math.min(acceleration * wishSpeed * substepDt * move.surfaceFriction, addSpeed)

	move.velocity += wishDir * accelerationSpeed
end

function MovementServiceUtils.applyGroundFriction(
	_self: MovementServiceUtils,
	move: MoveState,
	stopSpeedStuds: number,
	minFrictionSpeed: number,
	friction: number,
	substepDt: number
)
	if move.waterJumpTime ~= MIN_WATER_JUMP_TIME then
		return
	end

	local velocity = move.velocity
	local speed = velocity.Magnitude

	if speed < minFrictionSpeed then
		return
	end

	local drop = 0

	if move.onGround then
		local control = if speed < stopSpeedStuds then stopSpeedStuds else speed

		drop = control * friction * move.surfaceFriction * substepDt
	end

	local newSpeed = math.max(speed - drop, 0)

	if newSpeed ~= speed then
		move.velocity = velocity * (newSpeed / speed)
	end
end

function MovementServiceUtils.stayOnGround(
	self: MovementServiceUtils,
	move: MoveState,
	hullSize: Vector3,
	traceParams: RaycastParams,
	groundProbeDepth: number,
	stepStuds: number,
	walkableNormalY: number,
	stayOnGroundMinDrop: number
)
	local position = move.position

	local raisedOrigin = self:traceHull(
		position,
		position + Vector3.new(0, groundProbeDepth, 0),
		hullSize.X,
		hullSize.Y,
		traceParams
	).endPos
	local trace =
		self:traceHull(raisedOrigin, position - Vector3.new(0, stepStuds, 0), hullSize.X, hullSize.Y, traceParams)

	if
		trace.fraction > 0
		and trace.fraction < 1
		and trace.normal.Y >= walkableNormalY
		and math.abs(position.Y - trace.endPos.Y) > stayOnGroundMinDrop
	then
		move.position = trace.endPos
	end
end

function MovementServiceUtils.stepMove(
	self: MovementServiceUtils,
	move: MoveState,
	hullSize: Vector3,
	touchedParts: { [BasePart]: PartContact },
	traceParams: RaycastParams,
	substepDt: number,
	stepStuds: number,
	walkableNormalY: number,
	bounce: number,
	firstDestination: Vector3,
	firstTrace: TraceResult
)
	local startOrigin, startVelocity = move.position, move.velocity

	self:tryPlayerMove(
		move,
		hullSize,
		touchedParts,
		traceParams,
		substepDt,
		walkableNormalY,
		bounce,
		firstDestination,
		firstTrace
	)
	local flatOrigin, flatVelocity = move.position, move.velocity

	move.position, move.velocity = startOrigin, startVelocity
	move.position = self:traceHull(
		move.position,
		move.position + Vector3.new(0, stepStuds + DIST_EPSILON, 0),
		hullSize.X,
		hullSize.Y,
		traceParams
	).endPos

	self:tryPlayerMove(move, hullSize, touchedParts, traceParams, substepDt, walkableNormalY, bounce, nil, nil)

	local downTrace = self:traceHull(
		move.position,
		move.position - Vector3.new(0, stepStuds + DIST_EPSILON, 0),
		hullSize.X,
		hullSize.Y,
		traceParams
	)

	if downTrace.normal.Y < walkableNormalY then
		move.position, move.velocity = flatOrigin, flatVelocity

		return
	end

	move.position = downTrace.endPos

	local steppedOrigin = move.position
	local flatDistanceSquared = (flatOrigin.X - startOrigin.X) ^ 2 + (flatOrigin.Z - startOrigin.Z) ^ 2
	local steppedDistanceSquared = (steppedOrigin.X - startOrigin.X) ^ 2 + (steppedOrigin.Z - startOrigin.Z) ^ 2

	if flatDistanceSquared > steppedDistanceSquared then
		move.position, move.velocity = flatOrigin, flatVelocity
	else
		move.velocity = Vector3.new(move.velocity.X, flatVelocity.Y, move.velocity.Z)
	end
end

function MovementServiceUtils.walkMove(
	self: MovementServiceUtils,
	move: MoveState,
	hullSize: Vector3,
	touchedParts: { [BasePart]: PartContact },
	traceParams: RaycastParams,
	wishForward: Vector3,
	wishRight: Vector3,
	forwardMove: number,
	sideMove: number,
	walkSpeedStuds: number,
	accelerate: number,
	substepDt: number,
	minMoveSpeed: number,
	groundProbeDepth: number,
	stepStuds: number,
	walkableNormalY: number,
	stayOnGroundMinDrop: number,
	bounce: number
)
	local wishDir, wishSpeed = self:wishDirection(wishForward, wishRight, forwardMove, sideMove, walkSpeedStuds)
	local wasOnGround = move.onGround

	self:zeroVerticalVelocity(move)
	self:accelerate(move, wishDir, wishSpeed, accelerate, substepDt)
	self:zeroVerticalVelocity(move)

	if move.velocity.Magnitude < minMoveSpeed then
		move.velocity = Vector3.zero

		return
	end

	local destination = move.position + move.velocity * substepDt
	local trace = self:traceHull(move.position, destination, hullSize.X, hullSize.Y, traceParams)

	if trace.fraction == 1 then
		move.position = trace.endPos

		self:stayOnGround(
			move,
			hullSize,
			traceParams,
			groundProbeDepth,
			stepStuds,
			walkableNormalY,
			stayOnGroundMinDrop
		)
	elseif (wasOnGround or move.waterLevel ~= 0) and move.waterJumpTime == MIN_WATER_JUMP_TIME then
		self:stepMove(
			move,
			hullSize,
			touchedParts,
			traceParams,
			substepDt,
			stepStuds,
			walkableNormalY,
			bounce,
			destination,
			trace
		)

		self:stayOnGround(
			move,
			hullSize,
			traceParams,
			groundProbeDepth,
			stepStuds,
			walkableNormalY,
			stayOnGroundMinDrop
		)
	end
end

function MovementServiceUtils.airMove(
	self: MovementServiceUtils,
	move: MoveState,
	hullSize: Vector3,
	touchedParts: { [BasePart]: PartContact },
	traceParams: RaycastParams,
	wishForward: Vector3,
	wishRight: Vector3,
	forwardMove: number,
	sideMove: number,
	walkSpeedStuds: number,
	airAccelerate: number,
	airSpeedCapStuds: number,
	substepDt: number,
	walkableNormalY: number,
	bounce: number
)
	local wishDir, wishSpeed = self:wishDirection(wishForward, wishRight, forwardMove, sideMove, walkSpeedStuds)

	self:airAccelerate(move, wishDir, wishSpeed, airAccelerate, airSpeedCapStuds, substepDt)
	self:tryPlayerMove(move, hullSize, touchedParts, traceParams, substepDt, walkableNormalY, bounce, nil, nil)
end

function MovementServiceUtils.limitBunnyHopSpeed(_self: MovementServiceUtils, move: MoveState, walkSpeedStuds: number)
	local speedCap = walkSpeedStuds * 1.2

	if speedCap <= 0 then
		return
	end

	local speed = move.velocity.Magnitude

	if speedCap < speed then
		move.velocity *= speedCap / speed
	end
end

function MovementServiceUtils.tryJump(
	self: MovementServiceUtils,
	move: MoveState,
	substepDt: number,
	swimUpSpeed: number,
	autoBunnyHopping: boolean,
	enableBunnyHopping: boolean,
	walkSpeedStuds: number,
	jumpPowerStuds: number,
	gravityStuds: number,
	maxVelocityStuds: number
)
	if move.waterJumpTime ~= MIN_WATER_JUMP_TIME then
		move.waterJumpTime = math.max(move.waterJumpTime - substepDt, MIN_WATER_JUMP_TIME)

		return
	end

	if move.waterLevel >= 2 then
		self:leaveGround(move)

		move.velocity = Vector3.new(move.velocity.X, swimUpSpeed, move.velocity.Z)

		return
	end

	if move.onGround then
		if move.jumpSpent and not autoBunnyHopping then
			return
		end

		self:leaveGround(move)

		if not enableBunnyHopping then
			self:limitBunnyHopSpeed(move, walkSpeedStuds)
		end

		move.velocity += Vector3.new(0, jumpPowerStuds, 0)

		self:applyHalfGravity(move, gravityStuds, substepDt, maxVelocityStuds)

		move.jumpSpent = true
		move.jumpCount += 1

		return
	end

	move.jumpSpent = true
end

function MovementServiceUtils.updateJumpInput(
	self: MovementServiceUtils,
	move: MoveState,
	substepDt: number,
	swimUpSpeed: number,
	autoBunnyHopping: boolean,
	enableBunnyHopping: boolean,
	walkSpeedStuds: number,
	jumpPowerStuds: number,
	gravityStuds: number,
	maxVelocityStuds: number
)
	if move.jumpHeld then
		self:tryJump(
			move,
			substepDt,
			swimUpSpeed,
			autoBunnyHopping,
			enableBunnyHopping,
			walkSpeedStuds,
			jumpPowerStuds,
			gravityStuds,
			maxVelocityStuds
		)
	else
		move.jumpSpent = false
	end
end

function MovementServiceUtils.handleLanding(
	_self: MovementServiceUtils,
	move: MoveState,
	landSlow: boolean,
	landSlowFallSpeed: number
)
	if not move.onGround or move.fallVelocity <= 0 then
		return
	end

	if landSlow and move.fallVelocity > landSlowFallSpeed and move.waterLevel == 0 then
		move.velocity = Vector3.new(move.velocity.X * 0.75, move.velocity.Y, move.velocity.Z * 0.75)
	end

	move.fallVelocity = 0
end

function MovementServiceUtils.tryStartWaterJump(
	self: MovementServiceUtils,
	move: MoveState,
	hullSize: Vector3,
	traceParams: RaycastParams,
	fitProbe: Part,
	overlapParams: OverlapParams,
	viewForward: Vector3,
	waterJumpFallLimit: number,
	waterJumpReach: number,
	waterJumpPushSpeed: number,
	eyeStuds: number,
	waterJumpClearance: number,
	waterJumpLandingDepth: number,
	walkableNormalY: number,
	waterJumpLiftSpeed: number,
	waterJumpDurationMs: number
)
	if move.waterJumpTime ~= MIN_WATER_JUMP_TIME or move.velocity.Y < -waterJumpFallLimit then
		return
	end

	local flatForward = self:withoutVertical(viewForward)

	if flatForward.Magnitude < 1e-6 then
		return
	end

	flatForward = flatForward.Unit

	local flatVelocity = self:withoutVertical(move.velocity)

	if flatVelocity.Magnitude > 0 and flatVelocity.Unit:Dot(flatForward) < 0 then
		return
	end

	local reach = flatForward * waterJumpReach
	local waistOrigin = move.position + Vector3.new(0, hullSize.Y * 0.5, 0)
	local wallTrace = self:traceHull(waistOrigin, waistOrigin + reach, hullSize.X, hullSize.Y, traceParams)

	if wallTrace.fraction >= 1 then
		return
	end

	local pushOffVelocity = -wallTrace.normal * waterJumpPushSpeed
	local ledgeOrigin = Vector3.new(waistOrigin.X, move.position.Y + eyeStuds + waterJumpClearance, waistOrigin.Z)

	if not self:hullFits(ledgeOrigin, fitProbe, overlapParams) then
		return
	end

	if self:traceHull(ledgeOrigin, ledgeOrigin + reach, hullSize.X, hullSize.Y, traceParams).fraction < 1 then
		return
	end

	local landingStart = ledgeOrigin + reach
	local landingTrace = self:traceHull(
		landingStart,
		landingStart - Vector3.new(0, waterJumpLandingDepth, 0),
		hullSize.X,
		hullSize.Y,
		traceParams
	)

	if landingTrace.fraction < 1 and landingTrace.normal.Y >= walkableNormalY then
		move.waterJumpVelocity = pushOffVelocity
		move.velocity = Vector3.new(move.velocity.X, waterJumpLiftSpeed, move.velocity.Z)
		move.jumpSpent = true
		move.waterJumpTime = waterJumpDurationMs
	end
end

function MovementServiceUtils.continueWaterJump(
	_self: MovementServiceUtils,
	move: MoveState,
	substepDt: number,
	waterJumpMaxMs: number
)
	if move.waterJumpTime > waterJumpMaxMs then
		move.waterJumpTime = waterJumpMaxMs
	end

	if move.waterJumpTime == MIN_WATER_JUMP_TIME then
		return
	end

	move.waterJumpTime -= substepDt * 1000

	if move.waterJumpTime <= MIN_WATER_JUMP_TIME or move.waterLevel == 0 then
		move.waterJumpTime = MIN_WATER_JUMP_TIME
	end

	move.velocity = Vector3.new(move.waterJumpVelocity.X, move.velocity.Y, move.waterJumpVelocity.Z)
end

function MovementServiceUtils.waterMove(
	self: MovementServiceUtils,
	move: MoveState,
	hullSize: Vector3,
	touchedParts: { [BasePart]: PartContact },
	traceParams: RaycastParams,
	viewForward: Vector3,
	wishRight: Vector3,
	forwardMove: number,
	sideMove: number,
	walkSpeedStuds: number,
	sinkSpeed: number,
	substepDt: number,
	friction: number,
	minFrictionSpeed: number,
	accelerate: number,
	stepStuds: number,
	waterFeetOffset: number,
	walkableNormalY: number,
	bounce: number
)
	local wishVelocity = viewForward * forwardMove + wishRight * sideMove

	if move.jumpHeld then
		wishVelocity += Vector3.new(0, walkSpeedStuds, 0)
	elseif forwardMove == 0 and sideMove == 0 then
		wishVelocity -= Vector3.new(0, sinkSpeed, 0)
	else
		wishVelocity += Vector3.new(0, math.clamp(forwardMove * viewForward.Y * 2, 0, walkSpeedStuds), 0)
	end

	local wishSpeed = wishVelocity.Magnitude
	local wishDir = if wishSpeed > 0 then wishVelocity / wishSpeed else Vector3.zero

	if walkSpeedStuds < wishSpeed then
		wishSpeed = walkSpeedStuds
	end

	wishSpeed *= 0.8

	local speed = move.velocity.Magnitude
	local newSpeed = 0

	if speed > 0 then
		newSpeed = speed - substepDt * speed * friction * move.surfaceFriction

		if newSpeed < minFrictionSpeed then
			newSpeed = 0
		end

		move.velocity *= newSpeed / speed
	end

	if minFrictionSpeed <= wishSpeed then
		local addSpeed = wishSpeed - newSpeed

		if addSpeed > 0 then
			local accelerationSpeed = math.min(accelerate * wishSpeed * substepDt * move.surfaceFriction, addSpeed)

			move.velocity += wishDir * accelerationSpeed
		end
	end

	local destination = move.position + move.velocity * substepDt
	local trace = self:traceHull(move.position, destination, hullSize.X, hullSize.Y, traceParams)

	if trace.fraction == 1 then
		local raisedDestination = destination + Vector3.new(0, stepStuds + waterFeetOffset, 0)

		move.position = self:traceHull(raisedDestination, destination, hullSize.X, hullSize.Y, traceParams).endPos
	elseif move.onGround then
		self:stepMove(
			move,
			hullSize,
			touchedParts,
			traceParams,
			substepDt,
			stepStuds,
			walkableNormalY,
			bounce,
			destination,
			trace
		)
	else
		self:tryPlayerMove(move, hullSize, touchedParts, traceParams, substepDt, walkableNormalY, bounce, nil, nil)
	end
end

function MovementServiceUtils.fullWalkMove(
	self: MovementServiceUtils,
	move: MoveState,
	hullSize: Vector3,
	touchedParts: { [BasePart]: PartContact },
	traceParams: RaycastParams,
	overlapParams: OverlapParams,
	fitProbe: Part,
	waterParts: { [BasePart]: true },
	viewForward: Vector3,
	wishForward: Vector3,
	wishRight: Vector3,
	forwardMove: number,
	sideMove: number,
	landedThisTick: boolean,
	config: {
		waterFeetOffset: number,
		gravityStuds: number,
		maxVelocityStuds: number,
		waterJumpFallLimit: number,
		waterJumpReach: number,
		waterJumpPushSpeed: number,
		waterJumpClearance: number,
		waterJumpLandingDepth: number,
		waterJumpLiftSpeed: number,
		swimUpSpeed: number,
		autoBunnyHopping: boolean,
		enableBunnyHopping: boolean,
		walkSpeedStuds: number,
		jumpPowerStuds: number,
		minFrictionSpeed: number,
		friction: number,
		accelerate: number,
		airAccelerate: number,
		airSpeedCapStuds: number,
		launchSpeed: number,
		groundProbeDepth: number,
		minMoveSpeed: number,
		stayOnGroundMinDrop: number,
		landSlowFallSpeed: number,
	}
)
	if not self:updateWaterLevel(move, waterParts, config.waterFeetOffset, hullSize.Y, EYE_STUDS) then
		self:applyHalfGravity(move, config.gravityStuds, SUBSTEP_DT, config.maxVelocityStuds)
	end

	if move.waterJumpTime ~= MIN_WATER_JUMP_TIME then
		self:continueWaterJump(move, SUBSTEP_DT, WATER_JUMP_MAX_MS)

		self:tryPlayerMove(move, hullSize, touchedParts, traceParams, SUBSTEP_DT, WALKABLE_NORMAL_Y, BOUNCE, nil, nil)

		self:updateWaterLevel(move, waterParts, config.waterFeetOffset, hullSize.Y, EYE_STUDS)

		return
	end

	if move.waterLevel >= 2 then
		if move.waterLevel == 2 then
			self:tryStartWaterJump(
				move,
				hullSize,
				traceParams,
				fitProbe,
				overlapParams,
				viewForward,
				config.waterJumpFallLimit,
				config.waterJumpReach,
				config.waterJumpPushSpeed,
				EYE_STUDS,
				config.waterJumpClearance,
				config.waterJumpLandingDepth,
				WALKABLE_NORMAL_Y,
				config.waterJumpLiftSpeed,
				WATER_JUMP_DURATION_MS
			)
		end

		if move.velocity.Y < 0 and move.waterJumpTime ~= MIN_WATER_JUMP_TIME then
			move.waterJumpTime = MIN_WATER_JUMP_TIME
		end

		self:updateJumpInput(
			move,
			SUBSTEP_DT,
			config.swimUpSpeed,
			config.autoBunnyHopping,
			config.enableBunnyHopping,
			config.walkSpeedStuds,
			config.jumpPowerStuds,
			config.gravityStuds,
			config.maxVelocityStuds
		)

		self:waterMove(
			move,
			hullSize,
			touchedParts,
			traceParams,
			viewForward,
			wishRight,
			forwardMove,
			sideMove,
			config.walkSpeedStuds,
			config.sinkSpeed,
			SUBSTEP_DT,
			config.friction,
			config.minFrictionSpeed,
			config.accelerate,
			STEP_STUDS,
			config.waterFeetOffset,
			WALKABLE_NORMAL_Y,
			BOUNCE
		)

		self:categorizePosition(
			move,
			hullSize,
			traceParams,
			waterParts,
			config.waterFeetOffset,
			EYE_STUDS,
			config.launchSpeed,
			config.groundProbeDepth,
			WALKABLE_NORMAL_Y,
			GROUND_SURFACE_FRICTION
		)

		if move.onGround then
			self:zeroVerticalVelocity(move)
		end

		return
	end

	self:updateJumpInput(
		move,
		SUBSTEP_DT,
		config.swimUpSpeed,
		config.autoBunnyHopping,
		config.enableBunnyHopping,
		config.walkSpeedStuds,
		config.jumpPowerStuds,
		config.gravityStuds,
		config.maxVelocityStuds
	)

	if move.onGround then
		self:zeroVerticalVelocity(move)

		if not landedThisTick then
			self:applyGroundFriction(move, STOP_SPEED_STUDS, config.minFrictionSpeed, config.friction, SUBSTEP_DT)
		end
	end

	self:clampVelocity(move, config.maxVelocityStuds)

	if move.onGround then
		self:walkMove(
			move,
			hullSize,
			touchedParts,
			traceParams,
			wishForward,
			wishRight,
			forwardMove,
			sideMove,
			config.walkSpeedStuds,
			config.accelerate,
			SUBSTEP_DT,
			config.minMoveSpeed,
			config.groundProbeDepth,
			STEP_STUDS,
			WALKABLE_NORMAL_Y,
			config.stayOnGroundMinDrop,
			BOUNCE
		)
	else
		self:airMove(
			move,
			hullSize,
			touchedParts,
			traceParams,
			wishForward,
			wishRight,
			forwardMove,
			sideMove,
			config.walkSpeedStuds,
			config.airAccelerate,
			config.airSpeedCapStuds * AIR_SPEED_CAP_SCALE,
			SUBSTEP_DT,
			WALKABLE_NORMAL_Y,
			BOUNCE
		)
	end

	self:categorizePosition(
		move,
		hullSize,
		traceParams,
		waterParts,
		config.waterFeetOffset,
		EYE_STUDS,
		config.launchSpeed,
		config.groundProbeDepth,
		WALKABLE_NORMAL_Y,
		GROUND_SURFACE_FRICTION
	)

	self:clampVelocity(move, config.maxVelocityStuds)

	if
		not self:updateWaterLevel(move, waterParts, config.waterFeetOffset, hullSize.Y, EYE_STUDS)
		and move.waterJumpTime == MIN_WATER_JUMP_TIME
	then
		self:applyHalfGravity(move, config.gravityStuds, SUBSTEP_DT, config.maxVelocityStuds)
	end

	if move.onGround then
		self:zeroVerticalVelocity(move)
	end

	self:handleLanding(move, LAND_SLOW, config.landSlowFallSpeed)
end

function MovementServiceUtils.playerMove(
	self: MovementServiceUtils,
	move: MoveState,
	hullSize: Vector3,
	touchedParts: { [BasePart]: PartContact },
	traceParams: RaycastParams,
	overlapParams: OverlapParams,
	fitProbe: Part,
	waterParts: { [BasePart]: true },
	viewForward: Vector3,
	wishForward: Vector3,
	wishRight: Vector3,
	forwardMove: number,
	sideMove: number,
	landedThisTick: boolean,
	config: any
)
	if move.recategorize then
		self:unstickFromGround(move, hullSize, traceParams, STEP_STUDS, config.groundProbeDepth, WALKABLE_NORMAL_Y)
	end

	move.position = self:resolveClearance(move.position, hullSize, traceParams)

	if move.recategorize then
		move.recategorize = false

		self:categorizePosition(
			move,
			hullSize,
			traceParams,
			waterParts,
			config.waterFeetOffset,
			EYE_STUDS,
			config.launchSpeed,
			config.groundProbeDepth,
			WALKABLE_NORMAL_Y,
			GROUND_SURFACE_FRICTION
		)
	elseif move.velocity.Y > config.ungroundSpeed then
		self:leaveGround(move)
	end

	if not move.onGround then
		move.fallVelocity = -move.velocity.Y
	end

	self:fullWalkMove(
		move,
		hullSize,
		touchedParts,
		traceParams,
		overlapParams,
		fitProbe,
		waterParts,
		viewForward,
		wishForward,
		wishRight,
		forwardMove,
		sideMove,
		landedThisTick,
		config
	)
end

function MovementServiceUtils.runTick(
	self: MovementServiceUtils,
	move: MoveState,
	hullSize: Vector3,
	touchedParts: { [BasePart]: PartContact },
	traceParams: RaycastParams,
	overlapParams: OverlapParams,
	fitProbe: Part,
	waterParts: { [BasePart]: true },
	forwardInput: number,
	sideInput: number,
	jumpDown: boolean,
	jumpPressed: boolean,
	pitch: number,
	yaw: number,
	config: any
)
	move.prevOrigin = move.position
	move.prevYaw = move.yaw

	local forwardMove, sideMove = forwardInput * config.walkSpeedStuds, sideInput * config.walkSpeedStuds
	local inputSpeedSquared = forwardMove * forwardMove + sideMove * sideMove

	if inputSpeedSquared > 0 and config.walkSpeedStuds * config.walkSpeedStuds < inputSpeedSquared then
		local inputScale = config.walkSpeedStuds / math.sqrt(inputSpeedSquared)
		forwardMove *= inputScale
		sideMove *= inputScale
	end

	local startYaw, startPitch = move.yaw, move.pitch
	local yawDelta = self:shortestAngleDelta(startYaw, yaw)

	move.yaw, move.pitch = yaw, pitch

	local freshJump = jumpDown and (jumpPressed or not move.jumpSpent)
	local jumpCountBefore = move.jumpCount
	local landedThisTick = false

	for substep = 1, SUBSTEP_COUNT do
		local progress = substep / SUBSTEP_COUNT
		local substepYaw = startYaw + yawDelta * progress
		local wishForward = self:yawForward(substepYaw)
		local wishRight = self:yawRight(substepYaw)
		local viewForward = self:viewDirection(startPitch + (pitch - startPitch) * progress, substepYaw)

		local jumpSpent = if substep == 1 then move.jumpSpent else jumpDown

		if freshJump and move.jumpCount == jumpCountBefore then
			jumpSpent = false
		end

		move.jumpHeld = jumpDown
		move.jumpSpent = jumpSpent

		local wasAirborne = not move.onGround

		self:playerMove(
			move,
			hullSize,
			touchedParts,
			traceParams,
			overlapParams,
			fitProbe,
			waterParts,
			viewForward,
			wishForward,
			wishRight,
			forwardMove,
			sideMove,
			landedThisTick,
			config
		)

		if wasAirborne and move.onGround then
			landedThisTick = true
		end
	end

	move.jumpSpent = jumpDown

	if self:isNaNVector(move.position) then
		move.position = move.prevOrigin
		move.velocity = Vector3.zero
	end
end

function MovementServiceUtils.keyAxis(
	_self: MovementServiceUtils,
	positiveKey: Enum.KeyCode,
	negativeKey: Enum.KeyCode
): number
	local value = 0

	if UserInputService:IsKeyDown(positiveKey) then
		value += 1
	end

	if UserInputService:IsKeyDown(negativeKey) then
		value -= 1
	end

	return value
end

function MovementServiceUtils.present(self: MovementServiceUtils, move: MoveState, hull: Part, alpha: number)
	local position = move.prevOrigin:Lerp(move.position, alpha)

	self:placeHull(hull, position, move.velocity)
end

function MovementServiceUtils.process(
	self: MovementServiceUtils,
	frameDt: number,
	hull: Part,
	move: MoveState,
	touchedParts: { [BasePart]: PartContact },
	traceParams: RaycastParams,
	overlapParams: OverlapParams,
	fitProbe: Part,
	waterParts: { [BasePart]: true },
	jumpPressedSinceTick: boolean,
	tickAccumulator: number,
	config: any
): (boolean, number)
	local pitch, yaw = self:anglesFromDirection(Workspace.CurrentCamera.CFrame.LookVector)
	local typing = UserInputService:GetFocusedTextBox() ~= nil
	local forwardInput = if typing then 0 else self:keyAxis(Enum.KeyCode.W, Enum.KeyCode.S)
	local sideInput = if typing then 0 else self:keyAxis(Enum.KeyCode.D, Enum.KeyCode.A)
	local jumpDown = not typing and UserInputService:IsKeyDown(Enum.KeyCode.Space)

	local accumulator = math.min(tickAccumulator + frameDt, TICK_INTERVAL * MAX_TICKS_PER_FRAME)
	local jumpPressed = jumpPressedSinceTick

	while accumulator >= TICK_INTERVAL do
		accumulator -= TICK_INTERVAL

		self:runTick(
			move,
			hull.Size,
			touchedParts,
			traceParams,
			overlapParams,
			fitProbe,
			waterParts,
			forwardInput,
			sideInput,
			jumpDown or jumpPressed,
			jumpPressed,
			pitch,
			yaw,
			config
		)

		jumpPressed = false
	end

	self:pushTouchedParts(touchedParts, hull.AssemblyMass)
	self:applyStandingWeight(move, hull.AssemblyMass, frameDt)
	self:present(move, hull, accumulator / TICK_INTERVAL)

	return jumpPressed, accumulator
end

type MovementServiceUtils = typeof(MovementServiceUtils)

return MovementServiceUtils :: MovementServiceUtils
