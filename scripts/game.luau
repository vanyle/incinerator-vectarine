local Debug = require("@vectarine/debug")
local Graphics = require("@vectarine/graphics")
local Io = require("@vectarine/io")
local Loader = require("@vectarine/loader")
local Persist = require("@vectarine/persist")
local Res = require("@vectarine/resource")
local Vec = require("@vectarine/vec")
local Vec4 = require("@vectarine/vec4")

Io.setWindowSize(1280, 720)

local uiWidgetsResource = Loader.loadScript("scripts/ui_widgets.luau", require("ui_widgets.luau"))
local shopResource, shopModule = Loader.loadScript("scripts/scene_shop.luau", require("scene_shop.luau"))
local landfillResource, landfillModule =
	Loader.loadScript("scripts/scene_landfill.luau", require("scene_landfill.luau"))
local topMenuResource, topMenuModule = Loader.loadScript("scripts/top_menu.luau", require("top_menu.luau"))

local backgroundImage = Loader.loadImage("textures/background.png", false)

local requiredResources: { Res.Resource } =
	{ uiWidgetsResource, shopResource, landfillResource, topMenuResource, backgroundImage }
local everythingLoaded = false

local shopScene = nil
local landfillScene = nil
local topMenuScene = nil

Io.setResizeable(true)

Debug.fprint("Ok")

function runPostInitFunctions()
	shopScene = Persist.onReload(shopModule.newShopScene(), "shopScene")
	landfillScene = landfillModule.newLandfillScene()
	topMenuScene = Persist.onReload(topMenuModule.newTopMenuScene(), "topMenuScene")
end

function Update(deltaTime: number)
	if Graphics.drawSplashScreenIfNeeded(requiredResources, "Incinerator") then
		return
	end
	if not everythingLoaded then
		everythingLoaded = true
		runPostInitFunctions()
	end
	if Io.isWindowMinimized() then
		return
	end

	Graphics.clear(Vec4.createColor(0.1, 0.1, 0.1, 1))
	backgroundImage:draw(Vec.V2(-1, -1), Vec.V2(2, 2), Vec4.V4(0.6, 0.6, 0.6, 1))

	-- Always draw the landfill. Draw the other layers are overlays.
	landfillModule.drawLandfill(landfillScene, deltaTime)

	if topMenuScene.activeTab == "landfill" then
		landfillModule.updateLandfill(landfillScene, shopScene, deltaTime)
	elseif topMenuScene.activeTab == "shop" then
		shopModule.drawShopScene(shopScene, deltaTime)
	end

	topMenuModule.drawTopMenuScene(topMenuScene, shopScene, deltaTime)
end
