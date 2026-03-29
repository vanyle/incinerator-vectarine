--- Code related to showing the landfill scene

local Debug = require("@vectarine/debug")
local Graphics = require("@vectarine/graphics")
local Io = require("@vectarine/io")
local Loader = require("@vectarine/loader")
local Persist = require("@vectarine/persist")
local Physics = require("@vectarine/physics")
local Res = require("@vectarine/resource")
local Shop = require("./scene_shop")
local Vec = require("@vectarine/vec")
local Vec4 = require("@vectarine/vec4")
local V2 = Vec.V2

local module = {}

-- Call load script on the dependencies of this script
local requiredResources: { Res.Resource } = {}

local crateImage = Loader.loadImage("textures/crate.png", false)
table.insert(requiredResources, crateImage)
local saw1Image = Loader.loadImage("textures/saw1.png", false)
table.insert(requiredResources, saw1Image)
local saw2Image = Loader.loadImage("textures/saw2.png", false)
table.insert(requiredResources, saw2Image)
local pistonImage = Loader.loadImage("textures/piston.png", false)
table.insert(requiredResources, pistonImage)
local pistonRodImage = Loader.loadImage("textures/piston_rod.png", false)
table.insert(requiredResources, pistonRodImage)

local smokeImages = {}
for i = 1, 9 do
	table.insert(smokeImages, Loader.loadImage("./textures/smoke_0" .. i .. ".png", false))
	table.insert(requiredResources, smokeImages[#smokeImages])
end

function module.requiredResources()
	return requiredResources
end

local boxCollider = Physics.newRectangleCollider(V2(0.05, 0.05))

local animationFrame = 0
local drawSmokeTime = 0
local maxSmoketime = 3
local spawnTimer = 0
local timeSinceExtension = 0
local sawTimer = 0

local PISTON_Y_POS = -0.5
local PISTON_SIZE = V2(0.5, 0.1)

function contains(table, element)
	for _, value in pairs(table) do
		if value == element then
			return true
		end
	end
	return false
end

type LandfillScene = {
	world: Physics.World2,
	piston1: Physics.Object2,
	piston2: Physics.Object2,
	rightGround: Physics.Object2,
	leftGround: Physics.Object2,
	pushTimer: number,
}

function module.newLandfillScene(): LandfillScene
	local landfillScene = {
		world = Physics.newWorld2(V2(0, -0.3)),
		pushTimer = 0,
	}
	local groundCollider = Physics.newRectangleCollider(V2(0.9, 0.2))

	-- Ground
	local holeSize = 0.3
	local rightGround =
		landfillScene.world:createObject(V2(0.9 + holeSize / 2, -0.8), 1.0, groundCollider, { "structure" }, "static")
	local leftGround =
		landfillScene.world:createObject(V2(-0.9 - holeSize / 2, -0.8), 1.0, groundCollider, { "structure" }, "static")

	landfillScene.rightGround = rightGround
	landfillScene.leftGround = leftGround

	-- Calls
	local beamCollider = Physics.newRectangleCollider(V2(0.1, 1))
	local dist = 0.7
	landfillScene.world:createObject(V2(1 + dist, 0.6), 1.0, beamCollider, { "structure" }, "static")
	landfillScene.world:createObject(V2(-1 - dist, 0.6), 1.0, beamCollider, { "structure" }, "static")

	local triangleCollider = Physics.newPolygonCollider({ V2(-0.5, 0), V2(0.5, 0), V2(0, 0.5) })
	landfillScene.world:createObject(V2(0, -0.3), 1.0, triangleCollider, { "structure" }, "static")

	local pistonCollider = Physics.newRectangleCollider(PISTON_SIZE)
	landfillScene.piston1 = landfillScene.world:createObject(
		V2(1.35, PISTON_Y_POS),
		10.0,
		pistonCollider,
		{ "piston", "piston1" },
		"kinematic"
	)
	landfillScene.piston2 = landfillScene.world:createObject(
		V2(-1.35, PISTON_Y_POS),
		10.0,
		pistonCollider,
		{ "piston", "piston2" },
		"kinematic"
	)
	landfillScene.piston1:setRestitution(0.5)
	landfillScene.piston2:setRestitution(0.5)

	return landfillScene
end

function toScreenPos(pos: Vec.Vec2): Vec.Vec2
	local screenSize = Io.getWindowSize()
	local screenRatio = screenSize.y / screenSize.x
	return pos * Vec.V2(screenRatio, 1)
end

function module.drawLandfill(landfillScene: LandfillScene, deltaTime: number)
	if Graphics.drawSplashScreenIfNeeded(requiredResources) then
		return
	end
	for k, o in pairs(landfillScene.world:getObjects()) do
		local worldPoints: { Vec.Vec2 } = o:getPoints()
		local points = {}
		for i, p in ipairs(worldPoints) do
			points[i] = toScreenPos(p)
		end

		local color = Vec4.RED
		if contains(o.tags, "structure") then
			color = Vec4.DARK_GRAY
		end
		if contains(o.tags, "garbage") then
			crateImage:drawPart(points[1], points[2], points[3], points[4], Vec.ZERO2, Vec.V2(1, 1))
		elseif contains(o.tags, "piston1") then
			local p1: Vec.Vec2 = points[1]
			p1.y -= 0.04
			local p2: Vec.Vec2 = points[4]
			p2.y += 0.04
			local pistonHeight = p2.y - p1.y
			local p3 = p2 + Vec.V2(pistonHeight, 0)
			local p4 = p1 + Vec.V2(pistonHeight, 0)
			pistonImage:drawPart(p1, p2, p3, p4, Vec.ZERO2, Vec.V2(1, 1))
			for i = 1, 5 do
				local rod_p1 = p1 + Vec.V2(pistonHeight * i, 0)
				local rod_p2 = p2 + Vec.V2(pistonHeight * i, 0)
				local rod_p3 = p2 + Vec.V2(pistonHeight * (i + 1), 0)
				local rod_p4 = p1 + Vec.V2(pistonHeight * (i + 1), 0)
				pistonRodImage:drawPart(rod_p1, rod_p2, rod_p3, rod_p4, Vec.ZERO2, Vec.V2(1, 1))
			end
		elseif contains(o.tags, "piston2") then
			local p1 = points[2]
			p1.y -= 0.04
			local p2 = points[3]
			p2.y += 0.04
			local pistonHeight = p2.y - p1.y
			local p3 = points[3] - Vec.V2(pistonHeight, 0)
			local p4 = points[2] - Vec.V2(pistonHeight, 0)
			pistonImage:drawPart(p1, p2, p3, p4, Vec.ZERO2, Vec.V2(1, 1))
			for i = 1, 5 do
				local rod_p1 = p1 - Vec.V2(pistonHeight * i, 0)
				local rod_p2 = p2 - Vec.V2(pistonHeight * i, 0)
				local rod_p3 = p2 - Vec.V2(pistonHeight * (i + 1), 0)
				local rod_p4 = p1 - Vec.V2(pistonHeight * (i + 1), 0)
				pistonRodImage:drawPart(rod_p1, rod_p2, rod_p3, rod_p4, Vec.ZERO2, Vec.V2(1, 1))
			end
		else
			Graphics.drawPolygon(points, color)
		end
	end

	-- Draw the saws
	sawTimer += deltaTime * 3

	local sawCenter = V2(0, -1)
	local sawHalf = 0.15
	local c = math.cos(sawTimer)
	local s = math.sin(sawTimer)
	local function sawRotate(dx: number, dy: number): Vec.Vec2
		return V2((sawCenter.x + (dx * c - dy * s)), (sawCenter.y + dx * s + dy * c))
	end

	-- Top half
	saw1Image:drawPart(
		sawRotate(-sawHalf, 0),
		sawRotate(sawHalf, 0),
		sawRotate(sawHalf, sawHalf),
		sawRotate(-sawHalf, sawHalf),
		Vec.V2(0, 0.5),
		Vec.V2(1, 0.5)
	)

	-- Bottom half (rotated 180° more to mirror)
	local c2 = math.cos(sawTimer + math.pi)
	local s2 = math.sin(sawTimer + math.pi)
	local function sawRotate2(dx: number, dy: number): Vec.Vec2
		return V2(sawCenter.x + (dx * c2 - dy * s2), sawCenter.y + dx * s2 + dy * c2)
	end
	saw1Image:drawPart(
		sawRotate2(-sawHalf, 0),
		sawRotate2(sawHalf, 0),
		sawRotate2(sawHalf, sawHalf),
		sawRotate2(-sawHalf, sawHalf),
		Vec.V2(0, 0.5),
		Vec.V2(1, 0.5)
	)

	animationFrame += 0.1
	if drawSmokeTime > 0 then
		drawSmokeTime -= deltaTime
	end

	-- Draw the smoke animation
	if drawSmokeTime > 0 then
		local smokeIndex = (math.floor(drawSmokeTime / maxSmoketime * 3 * #smokeImages)) % #smokeImages
		local smokeImage = smokeImages[smokeIndex]
		if smokeImage then
			smokeImage:draw(Vec.V2(-0.1, -1), Vec.V2(0.2, 0.2))
		end
	end
end

function module.updateLandfill(landfillScene: LandfillScene, shopScene: Shop.ShopScene, deltaTime: number)
	local spawnRate = shopScene.getValue(shopScene.updateIds.MORE_GARBAGE)
	local simulationSpeed = shopScene.getValue(shopScene.updateIds.FASTER_TIME)

	landfillScene.world.gravity = V2(0, shopScene.getValue(shopScene.updateIds.HEAVIER_GARBAGE))

	local totalGarbageObjects = 0
	for k, o in pairs(landfillScene.world:getObjects()) do
		if contains(o.tags, "garbage") then
			totalGarbageObjects += 1
		end
	end

	spawnTimer += deltaTime * simulationSpeed
	if spawnTimer > spawnRate and totalGarbageObjects < 5000 then
		spawnTimer = 0
		local objectDispersion = 1.3
		local xPos = (math.random() * 2 - 1) * objectDispersion
		local garbage = landfillScene.world:createObject(V2(xPos, 1.1), 1.0, boxCollider, { "garbage" }, "dynamic")
		local rotationSpeed = shopScene.getValue(shopScene.updateIds.HELPFUL_ROLLERS)
		garbage.rotationSpeed = math.sign(xPos) * rotationSpeed
		garbage.rotation = math.random() * 2 * math.pi
		garbage:setFriction(shopScene.getValue(shopScene.updateIds.LUBRICANT))
		garbage:setRestitution(0.05)
	end

	local pistonProperties = shopScene.getPair(shopScene.updateIds.STRONGER_COMPRESSORS)
	local pistonStrength = pistonProperties.a
	local pistonMass = pistonProperties.b

	landfillScene.piston1:setMass(pistonMass)
	landfillScene.piston2:setMass(pistonMass)

	local holeSize = shopScene.getValue(shopScene.updateIds.BIGGER_HOLE)
	landfillScene.leftGround.position = V2(-0.9 - holeSize / 2, -0.8)
	landfillScene.rightGround.position = V2(0.9 + holeSize / 2, -0.8)

	local piston1YSpeed = landfillScene.piston1.speed.y
	local piston2YSpeed = landfillScene.piston2.speed.y

	local isExtending = false

	if Io.isKeyJustPressed("Space") then
		isExtending = true
		landfillScene.piston1.speed = Vec.V2(-pistonStrength * 60 * deltaTime, piston1YSpeed)
		landfillScene.piston2.speed = Vec.V2(pistonStrength * 60 * deltaTime, piston2YSpeed)
	end

	-- Force the X position of the piston to avoid weird stuff
	landfillScene.piston1.rotation = 0
	landfillScene.piston2.speed.y = 0
	landfillScene.piston1.angularDamping = 100
	landfillScene.piston2.rotation = 0
	landfillScene.piston2.speed.y = 0
	landfillScene.piston2.angularDamping = 100

	local isAutomatic = shopScene.getValue(shopScene.updateIds.AUTOPUSH) == 1
	if isAutomatic then
		local autopushSpeed = shopScene.getValue(shopScene.updateIds.FASTER_AUTO_PUSH)
		landfillScene.pushTimer += deltaTime * simulationSpeed
		if landfillScene.pushTimer >= 0 and landfillScene.pushTimer <= 0.5 then
			isExtending = true
			landfillScene.piston1.speed = Vec.V2(-pistonStrength * 60 * deltaTime, piston1YSpeed)
			landfillScene.piston2.speed = Vec.V2(pistonStrength * 60 * deltaTime, piston2YSpeed)
		end
		if landfillScene.pushTimer > 0.5 and landfillScene.pushTimer < 0.7 then
			landfillScene.piston1.speed = Vec.V2(pistonStrength * 40 * deltaTime, piston1YSpeed)
			landfillScene.piston2.speed = Vec.V2(-pistonStrength * 40 * deltaTime, piston2YSpeed)
		end

		if landfillScene.pushTimer > autopushSpeed then
			landfillScene.pushTimer = 0
		end
	end

	if isExtending then
		timeSinceExtension = 0
	else
		timeSinceExtension += deltaTime
	end

	local PISTON_REST_POSITION = 2.1
	local RETRACTION_MAX_SPEED = 0.2
	local RETRACTION_STRENGTH = 4 -- need to be high to avoid it getting stuck.

	-- Automatic retraction
	if landfillScene.piston1.position.x < PISTON_REST_POSITION and timeSinceExtension > 0.5 then
		if landfillScene.piston1.speed.x < RETRACTION_MAX_SPEED then
			landfillScene.piston1.speed += Vec.V2(pistonStrength * RETRACTION_STRENGTH * deltaTime, 0)
		end
	end
	if landfillScene.piston2.position.x < -PISTON_REST_POSITION and timeSinceExtension > 0.5 then
		if landfillScene.piston2.speed.x > -RETRACTION_MAX_SPEED then
			landfillScene.piston2.speed -= Vec.V2(pistonStrength * RETRACTION_STRENGTH * deltaTime, 0)
		end
	end

	if landfillScene.piston2.position.x > -PISTON_REST_POSITION and timeSinceExtension > 0.5 then
		if landfillScene.piston2.speed.x > -RETRACTION_MAX_SPEED then
			landfillScene.piston2.speed -= Vec.V2(pistonStrength * RETRACTION_STRENGTH * deltaTime, 0)
		end
	end

	local p = V2(0, 0)

	p = landfillScene.piston1.position
	landfillScene.piston1.position = Vec.V2(math.min(math.max(p.x, 0.5 + holeSize / 2), PISTON_REST_POSITION), p.y)

	p = landfillScene.piston2.position
	landfillScene.piston2.position = Vec.V2(math.max(math.min(p.x, -0.5 - holeSize / 2), -PISTON_REST_POSITION), p.y)

	-- Remove garbage objects that are inside the pistons to avoid them getting stuck and messing with the physics

	local p1Base = landfillScene.piston1.position - Vec.V2(PISTON_SIZE.x * 0.8, PISTON_SIZE.y * 1)
	local p1Size = Vec.V2(PISTON_SIZE.x * 3, PISTON_SIZE.y * 1.2)
	local objectsInPiston1 = landfillScene.world:getObjectsInArea(p1Base, p1Size)
	for k, o in pairs(objectsInPiston1) do
		-- Remove objects stuck inside the piston
		if contains(o.tags, "garbage") then
			landfillScene.world:removeObject(o)
		end
	end

	local p2Base = landfillScene.piston2.position - Vec.V2(PISTON_SIZE.x * 2, PISTON_SIZE.y * 1)
	local p2Size = Vec.V2(PISTON_SIZE.x * 2.5, PISTON_SIZE.y * 1.2)
	local objectsInPiston2 = landfillScene.world:getObjectsInArea(p2Base, p2Size)
	for k, o in pairs(objectsInPiston2) do
		-- Remove objects stuck inside the piston
		if contains(o.tags, "garbage") then
			landfillScene.world:removeObject(o)
		end
	end

	local objects = landfillScene.world:getObjectsInArea(V2(-0.1, -1.1), V2(0.2, 0.15))
	local boxValue = shopScene.getValue(shopScene.updateIds.BOX_VALUE)
	for k, o in pairs(objects) do
		if contains(o.tags, "garbage") then
			shopScene.money += boxValue
			shopScene.totalMoneyEarned += boxValue
			drawSmokeTime = maxSmoketime
			landfillScene.world:removeObject(o)
		end
	end

	for k, o in pairs(landfillScene.world:getObjects()) do
		if contains(o.tags, "garbage") then
			if o.position.y < -1.5 then
				-- Avoid lag due to too many objects falling when the hole is big
				landfillScene.world:removeObject(o)
			end
		end
	end

	landfillScene.world:step(deltaTime * simulationSpeed)
end

return module
