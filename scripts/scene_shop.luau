local Debug = require("@vectarine/debug")
local Graphics = require("@vectarine/graphics")
local Io = require("@vectarine/io")
local Loader = require("@vectarine/loader")

local _, UiWidgets = Loader.loadScript("scripts/ui_widgets.luau", require("ui_widgets.luau"))
local Text = require("@vectarine/text")
local Vec = require("@vectarine/vec")
local Vec4 = require("@vectarine/vec4")
local V2 = Vec.V2

local module = {}

local MORE_GARBAGE = 1
local HEAVIER_GARBAGE = 2
local STRONGER_COMPRESSORS = 3
local LUBRICANT = 4
local HELPFUL_ROLLERS = 5
local BIGGER_HOLE = 6
local AUTOPUSH = 7
local BOX_VALUE = 8
local FASTER_AUTO_PUSH = 9
local FASTER_TIME = 10

-- UI constants
local columns = 2
local padding = 0.05
local cardHeight = 0.5
local MAXED_SHRINK_DURATION = 1.0

type Update = {
	name: string,
	basePrice: number,
	inflationRate: number,
	values: { number } | { { a: number, b: number } },
	--- How much money before we show this in the shop
	visibilityThreshold: number,
	--- How much money before the description is shown clearly in the shop (usually larger than visibilityThreshold)
	obfuscationThreshold: number,
	requiredUpgrades: { number }?,
}

export type ScrollZone = {
	scrollY: number,
	isDragging: boolean,
	dragStartY: number,
	dragStartScroll: number,
}

export type ShopScene = {
	currentTiers: { [number]: number },
	store: { Update },
	money: number,
	totalMoneyEarned: number,
	scrollZone: ScrollZone,
	maxedTimers: { [number]: number },
	activeShopTab: string,
	getValue: (updateId: number) -> number,
	getPair: (updateId: number) -> { a: number, b: number },
	getPrice: (updateId: number) -> number,
	updateIds: {
		HEAVIER_GARBAGE: number,
		STRONGER_COMPRESSORS: number,
		LUBRICANT: number,
		HELPFUL_ROLLERS: number,
		MORE_GARBAGE: number,
		BIGGER_HOLE: number,
		AUTOPUSH: number,
		BOX_VALUE: number,
		FASTER_AUTO_PUSH: number,
		FASTER_TIME: number,
	},
}

function module.newShopScene(): ShopScene
	-- This function is called when the script is loaded. We can use it to initialize our variables.
	local store: { Update } = {
		[MORE_GARBAGE] = {
			name = "More garbage",
			basePrice = 2,
			inflationRate = 4,
			visibilityThreshold = 0,
			obfuscationThreshold = 0,
			values = { 5, 3, 2, 1, 0.5 },
		},
		[HEAVIER_GARBAGE] = {
			-- Gravity strength
			name = "Heavier garbage",
			basePrice = 4,
			inflationRate = 1.5,
			visibilityThreshold = 0,
			obfuscationThreshold = 0,
			values = { -0.3, -0.5, -0.7, -1, -1.5, -2 },
		},
		[STRONGER_COMPRESSORS] = {
			name = "Stronger compressors",
			basePrice = 6,
			inflationRate = 1.5,
			visibilityThreshold = 0,
			obfuscationThreshold = 0,
			-- Strength, mass
			values = { { a = 1, b = 1 }, { a = 2, b = 3 }, { a = 2, b = 9 }, { a = 2, b = 20 }, { a = 1.5, b = 60 } },
		},
		[LUBRICANT] = {
			--- Restitution coef of the garbage
			name = "Lubricant",
			basePrice = 6,
			inflationRate = 1.5,
			visibilityThreshold = 0,
			obfuscationThreshold = 0,
			values = { 0.9, 0.8, 0.6, 0.4, 0.2, 0.1 },
		},
		[HELPFUL_ROLLERS] = {
			--- Initial rotation speed
			name = "Helpful rollers",
			basePrice = 6,
			inflationRate = 1.5,
			visibilityThreshold = 100,
			obfuscationThreshold = 120,
			values = { 0.0, 0.5, 1, 3, 6, 10, 17 },
		},
		[BIGGER_HOLE] = {
			name = "Bigger hole",
			basePrice = 200,
			inflationRate = 1,
			visibilityThreshold = 100,
			obfuscationThreshold = 130,
			values = { 0.3, 0.4, 0.5, 0.6 },
		},
		[AUTOPUSH] = {
			name = "Automatic push",
			basePrice = 150,
			inflationRate = 1,
			visibilityThreshold = 150,
			obfuscationThreshold = 160,
			values = { 0, 1 },
		},
		[BOX_VALUE] = {
			name = "Box value",
			basePrice = 10,
			inflationRate = 3,
			visibilityThreshold = 30,
			obfuscationThreshold = 50,
			values = { 1, 2, 3, 4, 5 },
		},
		[FASTER_AUTO_PUSH] = {
			name = "Faster auto-push",
			basePrice = 400,
			inflationRate = 1.5,
			visibilityThreshold = 400,
			obfuscationThreshold = 450,
			values = { 20, 10, 5, 3 }, -- how often the automatic push happens (in seconds)
			requiredUpgrades = { AUTOPUSH },
		},
		[FASTER_TIME] = {
			name = "Faster time",
			-- Simulation speed
			basePrice = 900,
			inflationRate = 2,
			visibilityThreshold = 600,
			obfuscationThreshold = 700,
			values = { 1, 2, 3 },
		},
	}

	local currentTiers = {
		[HEAVIER_GARBAGE] = 1,
		[STRONGER_COMPRESSORS] = 1,
		[LUBRICANT] = 1,
		[HELPFUL_ROLLERS] = 1,
		[MORE_GARBAGE] = 1,
		[BIGGER_HOLE] = 1,
		[AUTOPUSH] = 1,
		[BOX_VALUE] = 1,
		[FASTER_AUTO_PUSH] = 1,
		[FASTER_TIME] = 1,
	}

	local function getValue(updateId: number): number
		local update = store[updateId]
		local currentTier = currentTiers[updateId]
		return update.values[currentTier] :: number
	end

	local function getPair(updateId: number): { a: number, b: number }
		local update = store[updateId]
		local currentTier = currentTiers[updateId]
		return update.values[currentTier] :: { a: number, b: number }
	end

	local function getPrice(updateId: number): number
		local update = store[updateId]
		local currentTier = currentTiers[updateId]
		return math.floor(update.basePrice * update.inflationRate ^ (currentTier - 1))
	end

	return {
		currentTiers = currentTiers,
		store = store,
		money = 0,
		totalMoneyEarned = 0,
		scrollZone = { scrollY = 0, isDragging = false, dragStartY = 0, dragStartScroll = 0 },
		maxedTimers = {},
		activeShopTab = "upgrades",
		getValue = getValue,
		getPair = getPair,
		getPrice = getPrice,
		updateIds = {
			HEAVIER_GARBAGE = HEAVIER_GARBAGE,
			STRONGER_COMPRESSORS = STRONGER_COMPRESSORS,
			LUBRICANT = LUBRICANT,
			HELPFUL_ROLLERS = HELPFUL_ROLLERS,
			MORE_GARBAGE = MORE_GARBAGE,
			BIGGER_HOLE = BIGGER_HOLE,
			AUTOPUSH = AUTOPUSH,
			BOX_VALUE = BOX_VALUE,
			FASTER_AUTO_PUSH = FASTER_AUTO_PUSH,
			FASTER_TIME = FASTER_TIME,
		},
	}
end

--- Scrollable zone: clips content to a rectangle and adds a draggable scrollbar.
local SCROLLBAR_WIDTH = 0.03
local SCROLLBAR_TRACK_COLOR = Vec4.createColor(0.2, 0.2, 0.25, 1)
local SCROLLBAR_THUMB_COLOR = Vec4.createColor(0.5, 0.5, 0.6, 1)
local SCROLLBAR_THUMB_HOVER_COLOR = Vec4.createColor(0.65, 0.65, 0.75, 1)

-- Current scroll translation applied via withTransformation.
-- Used by isMouseInRect to convert screen-space mouse to content-space.
local currentScrollTranslationY = 0

local function drawScrollableZone(
	scrollZone: ScrollZone,
	drawContent: (yOffset: number) -> (),
	pos: Vec.Vec2,
	size: Vec.Vec2,
	contentHeight: number
)
	local mouse = Io.getMouse()
	local mouseState = Io.getMouseState()
	local maxScroll = math.max(0, contentHeight - size.y)
	local canScroll = contentHeight > size.y

	scrollZone.scrollY -= Io.getMouseWheel().y * 0.1 * maxScroll

	-- Handle drag scrolling
	if scrollZone.isDragging then
		if mouseState.isLeftDown then
			local dy = mouse.y - scrollZone.dragStartY
			local trackHeight = size.y
			local thumbHeight = (size.y / contentHeight) * trackHeight
			local scrollRange = trackHeight - thumbHeight
			if scrollRange > 0 then
				-- Thumb moves in screen Y; dragging thumb up (positive dy) = scroll decreases
				scrollZone.scrollY = scrollZone.dragStartScroll - (dy / scrollRange) * maxScroll
			end
		else
			scrollZone.isDragging = false
		end
	else
		-- Check for clicks inside the zone
		local inZone = mouse.x >= pos.x and mouse.x <= pos.x + size.x and mouse.y >= pos.y and mouse.y <= pos.y + size.y
		if canScroll and inZone and mouseState.isLeftJustPressed then
			local trackX = pos.x + size.x - SCROLLBAR_WIDTH
			local trackHeight = size.y
			local thumbFrac = size.y / contentHeight
			local thumbHeight = thumbFrac * trackHeight
			local scrollFrac = if maxScroll > 0 then scrollZone.scrollY / maxScroll else 0
			-- Thumb position: at top of zone when scrollY=0, moves down as scrollY increases
			local thumbTop = pos.y + size.y - scrollFrac * (trackHeight - thumbHeight)
			local thumbBottom = thumbTop - thumbHeight

			local onScrollbar = mouse.x >= trackX and mouse.x <= trackX + SCROLLBAR_WIDTH
			if onScrollbar and mouse.y >= thumbBottom and mouse.y <= thumbTop then
				-- Start thumb drag
				scrollZone.isDragging = true
				scrollZone.dragStartY = mouse.y
				scrollZone.dragStartScroll = scrollZone.scrollY
			elseif onScrollbar then
				-- Click on track: jump to that position
				local clickFrac = 1 - (mouse.y - pos.y) / trackHeight
				scrollZone.scrollY = clickFrac * maxScroll
			else
				-- Start content area drag (drag up = scroll down)
				scrollZone.isDragging = true
				scrollZone.dragStartY = mouse.y
				scrollZone.dragStartScroll = scrollZone.scrollY
			end
		end
	end

	-- Clamp scroll
	scrollZone.scrollY = math.clamp(scrollZone.scrollY, 0, maxScroll)

	local yOffset = scrollZone.scrollY
	local translationY = yOffset - contentHeight + size.y
	currentScrollTranslationY = translationY
	Graphics.withTransformation({ translation = V2(0, translationY) }, function()
		drawContent(yOffset)
	end)
	currentScrollTranslationY = 0

	if canScroll then
		local trackX = pos.x + size.x - SCROLLBAR_WIDTH
		local trackHeight = size.y

		Graphics.drawRect(V2(trackX, pos.y), V2(SCROLLBAR_WIDTH, trackHeight), SCROLLBAR_TRACK_COLOR)

		-- Thumb
		local thumbFrac = size.y / contentHeight
		local thumbHeight = thumbFrac * trackHeight
		local scrollFrac = if maxScroll > 0 then scrollZone.scrollY / maxScroll else 0
		local thumbTop = pos.y + size.y - scrollFrac * (trackHeight - thumbHeight)
		local thumbBottom = thumbTop - thumbHeight

		local thumbHovered = mouse.x >= trackX
			and mouse.x <= trackX + SCROLLBAR_WIDTH
			and mouse.y >= thumbBottom
			and mouse.y <= thumbTop
		local thumbColor = if thumbHovered or scrollZone.isDragging
			then SCROLLBAR_THUMB_HOVER_COLOR
			else SCROLLBAR_THUMB_COLOR
		Graphics.drawRect(V2(trackX, thumbBottom), V2(SCROLLBAR_WIDTH, thumbHeight), thumbColor)
	end
end

local function drawUpgradeGrid(
	visibleUpgrades: { { index: number, upgrade: Update } },
	shopScene: ShopScene,
	cardWidth: number,
	contentHeight: number,
	zonePos: Vec.Vec2,
	priceFontSize: number,
	pricePurchasableColor: Vec4.Vec4,
	tierFontSize: number,
	tierColor: Vec4.Vec4,
	deltaTime: number,
	showPurchased: boolean
)
	for vi, entry in ipairs(visibleUpgrades) do
		local i = entry.index
		local upgrade = entry.upgrade
		local col = (vi - 1) % columns
		local row = math.floor((vi - 1) / columns)

		-- Cards laid out top-down from the top of the content area
		local x = zonePos.x + col * (cardWidth + padding)
		local topOfContent = zonePos.y + contentHeight
		local cardTop = topOfContent - row * (cardHeight + padding)
		local cardPos = V2(x, cardTop - cardHeight)
		local cardSize = V2(cardWidth, cardHeight)

		-- Apply shrink for maxed upgrades
		local maxedTimer = shopScene.maxedTimers[i]
		if maxedTimer and not showPurchased then
			local shrinkProgress = math.clamp(maxedTimer / MAXED_SHRINK_DURATION, 0, 1)
			local shrinkScale = 1 - shrinkProgress
			local center = cardPos + cardSize:scale(0.5)
			cardSize = cardSize:scale(shrinkScale)
			cardPos = center - cardSize:scale(0.5)
		end

		local currentTier = shopScene.currentTiers[i]
		local maxTier = #upgrade.values
		local price = shopScene.getPrice(i)
		local canAfford = shopScene.money >= price
		local purchasable = currentTier < maxTier and canAfford

		local response = UiWidgets.drawContainer(
			cardPos,
			cardSize,
			upgrade.name,
			purchasable and not showPurchased,
			currentScrollTranslationY
		)

		if not showPurchased and response.isPressed and purchasable then
			shopScene.money -= price
			shopScene.currentTiers[i] += 1
		end

		-- Use the actual drawn pos/size (accounts for hover/press scaling)
		local drawnPos = response.pos
		local drawnSize = response.size
		local scaleFactor = drawnSize.y / cardHeight

		-- Current tier (below the blue band, which is top 20% of the card)
		local tierText = "Level " .. currentTier .. " / " .. maxTier
		local tierY = drawnPos.y + drawnSize.y * 0.8 - padding * scaleFactor - tierFontSize * scaleFactor
		Text.font:drawText(
			tierText,
			V2(drawnPos.x + padding * scaleFactor, tierY),
			tierFontSize * scaleFactor,
			tierColor
		)

		-- Price (or "MAX" if fully upgraded)
		local priceY = drawnPos.y + padding * 2.5 * scaleFactor

		if currentTier < maxTier then
			local priceText = "$ " .. price
			local priceColor = canAfford and pricePurchasableColor or tierColor
			Text.font:drawText(
				priceText,
				V2(drawnPos.x + padding * scaleFactor, priceY),
				priceFontSize * scaleFactor,
				priceColor
			)
		else
			Text.font:drawText(
				"MAX",
				V2(drawnPos.x + padding * scaleFactor, priceY),
				priceFontSize * scaleFactor,
				tierColor
			)
		end
	end
end

function module.drawShopScene(shopScene: ShopScene, deltaTime: number)
	-- Sub-tab buttons between top menu bar and upgrade list
	local TAB_COLOR = Vec4.WHITE
	local TAB_ACTIVE_COLOR = Vec4.createColor(0.4, 0.4, 0.55, 1)
	local tabFontSize = 0.06
	local tabWidth = 0.4
	local tabHeight = 0.1
	local tabY = 1 - 0.12 - padding - tabHeight -- just below the top menu bar
	local tabPadding = 0.02

	local upgradesTabPos = V2(-1 + padding, tabY)
	local upgradesTabSize = V2(tabWidth, tabHeight)
	local inUpgrades = shopScene.activeShopTab == "upgrades"
	local upgradesColor = if inUpgrades then TAB_ACTIVE_COLOR else TAB_COLOR
	local upgradesResult = UiWidgets.drawPillButton(
		upgradesTabPos,
		upgradesTabSize,
		"Upgrades",
		tabFontSize,
		upgradesColor,
		not inUpgrades
	)

	local purchasedTabPos = V2(-1 + padding + tabWidth + tabPadding, tabY)
	local purchasedTabSize = V2(tabWidth, tabHeight)
	local inPurchased = shopScene.activeShopTab == "purchased"
	local purchasedColor = if inPurchased then TAB_ACTIVE_COLOR else TAB_COLOR
	local purchasedResult = UiWidgets.drawPillButton(
		purchasedTabPos,
		purchasedTabSize,
		"Purchased",
		tabFontSize,
		purchasedColor,
		not inPurchased
	)

	if upgradesResult.isPressed then
		shopScene.activeShopTab = "upgrades"
	elseif purchasedResult.isPressed then
		shopScene.activeShopTab = "purchased"
	end

	-- Scroll zone fills from bottom of screen to just below the sub-tabs
	local zoneTop = tabY - padding
	local zonePos = V2(-1 + padding, -1 + padding)
	local zoneHeight = zoneTop - (-1 + padding)
	local zoneSize = V2(2 - padding * 2, zoneHeight)
	local gridWidth = zoneSize.x - SCROLLBAR_WIDTH - padding
	local cardWidth = (gridWidth - padding * (columns - 1)) / columns

	local rowCount = math.ceil(#shopScene.store / columns)
	local contentHeight = rowCount * cardHeight + (rowCount - 1) * padding

	local priceFontSize = 0.08
	local pricePurchasableColor = Vec4.createColor(0.4, 0.7, 0.4, 1)
	local tierFontSize = 0.08
	local tierColor = Vec4.createColor(0.7, 0.7, 0.7, 1)

	if shopScene.activeShopTab == "upgrades" then
		-- Update maxed timers and build list of visible upgrades
		local visibleUpgrades: { { index: number, upgrade: Update } } = {}
		for i, upgrade in ipairs(shopScene.store) do
			if shopScene.totalMoneyEarned < upgrade.visibilityThreshold then
				continue
			end
			local currentTier = shopScene.currentTiers[i]
			local maxTier = #upgrade.values
			if currentTier >= maxTier then
				shopScene.maxedTimers[i] = (shopScene.maxedTimers[i] or 0) + deltaTime
				if shopScene.maxedTimers[i] >= MAXED_SHRINK_DURATION then
					continue -- fully disappeared, skip
				end
			else
				shopScene.maxedTimers[i] = nil
			end
			table.insert(visibleUpgrades, { index = i, upgrade = upgrade })
		end

		local visibleRowCount = math.ceil(#visibleUpgrades / columns)
		contentHeight = visibleRowCount * cardHeight + math.max(0, visibleRowCount - 1) * padding

		drawScrollableZone(shopScene.scrollZone, function(yOffset)
			drawUpgradeGrid(
				visibleUpgrades,
				shopScene,
				cardWidth,
				contentHeight,
				zonePos,
				priceFontSize,
				pricePurchasableColor,
				tierFontSize,
				tierColor,
				deltaTime,
				false
			)
		end, zonePos, zoneSize, contentHeight)
	elseif shopScene.activeShopTab == "purchased" then
		local purchasedUpgrades: { { index: number, upgrade: Update } } = {}
		for i, upgrade in ipairs(shopScene.store) do
			local currentTier = shopScene.currentTiers[i]
			local maxTier = #upgrade.values
			if currentTier >= maxTier then
				table.insert(purchasedUpgrades, { index = i, upgrade = upgrade })
			end
		end
		local purchasedRowCount = math.ceil(#purchasedUpgrades / columns)
		contentHeight = purchasedRowCount * cardHeight + math.max(0, purchasedRowCount - 1) * padding
		drawScrollableZone(shopScene.scrollZone, function(yOffset)
			drawUpgradeGrid(
				purchasedUpgrades,
				shopScene,
				cardWidth,
				contentHeight,
				zonePos,
				priceFontSize,
				pricePurchasableColor,
				tierFontSize,
				tierColor,
				deltaTime,
				true
			)
		end, zonePos, zoneSize, contentHeight)
	end
end

return module
