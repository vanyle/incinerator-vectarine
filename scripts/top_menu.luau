local Graphics = require("@vectarine/graphics")
local Loader = require("@vectarine/loader")
local Shop = require("scene_shop.luau")
local Text = require("@vectarine/text")
local Vec = require("@vectarine/vec")
local Vec4 = require("@vectarine/vec4")
local V2 = Vec.V2

local _, UiWidgets = Loader.loadScript("scripts/ui_widgets.luau", require("ui_widgets.luau"))

local module = {}

local BAR_HEIGHT = 0.12
local BAR_COLOR = Vec4.DARK_GRAY
local TAB_COLOR = Vec4.WHITE
local TAB_ACTIVE_COLOR = Vec4.createColor(0.4, 0.4, 0.55, 1)
local MONEY_COLOR = Vec4.createColor(1, 0.85, 0.2, 1)

export type TopMenuScene = {
	activeTab: string,
}

function module.newTopMenuScene(): TopMenuScene
	return {
		activeTab = "landfill",
	}
end

function module.drawTopMenuScene(topMenuScene: TopMenuScene, shopScene: Shop.ShopScene, deltaTime: number)
	local barTop = 1 - BAR_HEIGHT

	-- Background bar
	Graphics.drawRect(V2(-1, barTop), V2(2, BAR_HEIGHT), BAR_COLOR)

	-- Money display (right side)
	local moneyText = "$ " .. shopScene.money
	local moneyFontSize = 0.09
	local measurements = Text.font:measureText(moneyText, moneyFontSize)
	Text.font:drawText(
		moneyText,
		V2(0.95 - measurements.width, barTop + BAR_HEIGHT / 2 - moneyFontSize / 3),
		moneyFontSize,
		MONEY_COLOR
	)
	local fontSize = 0.07

	-- Tab layout
	local tabWidth = 0.35
	local tabPadding = 0.02
	local tabY = barTop + 0.01
	local tabH = BAR_HEIGHT - 0.02

	-- Landfill tab
	local landfillTabPos = V2(-1 + tabPadding, tabY)
	local landfillTabSize = V2(tabWidth, tabH)
	local landfillColor = if topMenuScene.activeTab == "landfill" then TAB_ACTIVE_COLOR else TAB_COLOR

	local inLandfill = topMenuScene.activeTab == "landfill"
	local landfillResult =
		UiWidgets.drawPillButton(landfillTabPos, landfillTabSize, "Landfill", fontSize, landfillColor, not inLandfill)

	-- Shop tab
	local shopTabPos = V2(-1 + tabPadding * 2 + tabWidth, tabY)
	local shopTabSize = V2(tabWidth, tabH)
	local shopColor = if topMenuScene.activeTab == "shop" then TAB_ACTIVE_COLOR else TAB_COLOR
	local inShop = topMenuScene.activeTab == "shop"
	local shopResult = UiWidgets.drawPillButton(shopTabPos, shopTabSize, "Shop", fontSize, shopColor, not inShop)

	-- Handle tab clicks
	if landfillResult.isPressed then
		topMenuScene.activeTab = "landfill"
	elseif shopResult.isPressed then
		topMenuScene.activeTab = "shop"
	end
end

return module
