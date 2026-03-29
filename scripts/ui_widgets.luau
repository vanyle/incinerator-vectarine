local Io = require("@vectarine/io")
local Loader = require("@vectarine/loader")
local Res = require("@vectarine/resource")
local Text = require("@vectarine/text")
local Vec = require("@vectarine/vec")
local Vec4 = require("@vectarine/vec4")
local V2 = Vec.V2

local module = {}

local TEXT_COLOR = Vec4.createColor(0.9, 0.9, 0.9, 1)

local requiredResources: { Res.Resource } = {}

local blueButtonImage = Loader.loadImage("textures/blue_button.png", true)
table.insert(requiredResources, blueButtonImage)

local containerImage = Loader.loadImage("textures/gray_ui_container.png", true)
table.insert(requiredResources, containerImage)

local function isMouseInRect(pos: Vec.Vec2, size: Vec.Vec2, mouseYOffset: number?): boolean
	local mouse = Io.getMouse()
	local my = mouse.y - (mouseYOffset or 0)
	return mouse.x >= pos.x and mouse.x <= pos.x + size.x and my >= pos.y and my <= pos.y + size.y
end

function module.drawPillButton(
	pos: Vec.Vec2,
	size: Vec.Vec2,
	label: string,
	fontSize: number,
	color: Vec4.Vec4,
	interactive: boolean
): { isPressed: boolean, isHovered: boolean }
	local windowRatio = Io.getWindowSize().y / Io.getWindowSize().x

	local isHovered = interactive and isMouseInRect(pos, size)
	local mouseState = Io.getMouseState()
	local isPressed = interactive and isHovered and mouseState.isLeftJustPressed
	local isDown = interactive and isHovered and mouseState.isLeftDown

	-- Scale the button around its center
	local scale = if isDown then 0.9 elseif isHovered then 1.05 else 1.0
	local center = pos + size:scale(0.5)
	local scaledSize = size:scale(scale)
	local scaledPos = center - scaledSize:scale(0.5)
	local scaledFontSize = fontSize * scale

	local buttonRatio = scaledSize.y / scaledSize.x
	local imgSize = blueButtonImage:getSize()
	local imageRatio = imgSize.y / imgSize.x
	local ratioDiff = buttonRatio / imageRatio

	local xBoundary = 0.2 * scaledSize.x * windowRatio

	blueButtonImage:drawPart(
		scaledPos,
		scaledPos + V2(xBoundary, 0),
		scaledPos + V2(xBoundary, scaledSize.y),
		scaledPos + V2(0, scaledSize.y),
		Vec.ZERO2,
		Vec.V2(0.2 * ratioDiff, 1),
		color
	)
	blueButtonImage:drawPart(
		scaledPos + V2(xBoundary, 0),
		scaledPos + V2(scaledSize.x - xBoundary, 0),
		scaledPos + V2(scaledSize.x - xBoundary, scaledSize.y),
		scaledPos + V2(xBoundary, scaledSize.y),
		Vec.V2(0.2 * ratioDiff, 0.0),
		Vec.V2(1 - 0.4 * ratioDiff, 1),
		color
	)
	blueButtonImage:drawPart(
		scaledPos + V2(scaledSize.x - xBoundary, 0),
		scaledPos + V2(scaledSize.x, 0),
		scaledPos + V2(scaledSize.x, scaledSize.y),
		scaledPos + V2(scaledSize.x - xBoundary, scaledSize.y),
		Vec.V2(1 - 0.2 * ratioDiff, 0.0),
		Vec.V2(0.2 * ratioDiff, 1),
		color
	)

	local measure = Text.font:measureText(label, scaledFontSize)
	Text.font:drawText(
		label,
		V2(scaledPos.x + scaledSize.x / 2 - measure.width / 2, scaledPos.y + scaledSize.y / 2 - scaledFontSize / 3),
		scaledFontSize,
		TEXT_COLOR
	)

	return { isPressed = isPressed, isHovered = isHovered }
end

--- Draw a 9-slice container image at the given position and size.
--- The image is split into a 3x3 grid so corners and edges are not distorted.
local titleFontSize = 0.07
local titleColor = Vec4.createColor(0.9, 0.9, 0.9, 1)

function module.drawContainer(
	pos: Vec.Vec2,
	size: Vec.Vec2,
	title: string?,
	interactive: boolean?,
	mouseYOffset: number?
): { isPressed: boolean, isHovered: boolean, pos: Vec.Vec2, size: Vec.Vec2 }
	local isHovered = false
	local isPressed = false
	local windowSize = Io.getWindowSize()
	local windowRatio = windowSize.x / windowSize.y

	-- If interactive, apply hover/press scale around the card center
	if interactive then
		isHovered = isMouseInRect(pos, size, mouseYOffset)
		local mouseState = Io.getMouseState()
		isPressed = isHovered and mouseState.isLeftJustPressed
		local isDown = isHovered and mouseState.isLeftDown

		local scale = if isDown then 0.9 elseif isHovered then 1.05 else 1.0
		local center = pos + size:scale(0.5)
		local scaledSize = size:scale(scale)
		pos = center - scaledSize:scale(0.5)
		size = scaledSize
	end

	local imgSize = containerImage:getSize()
	local imageRatio = imgSize.x / imgSize.y
	local sx = 0.2
	local sy = 0.2

	local borderH = math.min(sy * size.y, sx * size.x / imageRatio)
	local borderW = borderH * imageRatio / windowRatio
	local bx = borderW / size.x
	local by = borderH / size.y

	local x0 = pos.x
	local x1 = pos.x + size.x * bx
	local x2 = pos.x + size.x * (1 - bx)
	local x3 = pos.x + size.x

	local y0 = pos.y
	local y1 = pos.y + size.y * by
	local y2 = pos.y + size.y * (1 - by)
	local y3 = pos.y + size.y

	local su0 = 0
	local su1 = sx
	local su2 = 1 - sx

	local sv0 = 0
	local sv1 = sy
	local sv2 = 1 - sy

	local sw_left = sx
	local sw_mid = su2 - su1
	local sw_right = sx
	local sh_top = sy
	local sh_mid = sv2 - sv1
	local sh_bottom = sy

	-- Row 0 (screen bottom): y0 -> y1, source bottom (sv2)
	containerImage:drawPart(V2(x0, y0), V2(x1, y0), V2(x1, y1), V2(x0, y1), V2(su0, sv2), V2(sw_left, sh_bottom))
	containerImage:drawPart(V2(x1, y0), V2(x2, y0), V2(x2, y1), V2(x1, y1), V2(su1, sv2), V2(sw_mid, sh_bottom))
	containerImage:drawPart(V2(x2, y0), V2(x3, y0), V2(x3, y1), V2(x2, y1), V2(su2, sv2), V2(sw_right, sh_bottom))

	-- Row 1 (screen middle): y1 -> y2, source middle (sv1)
	containerImage:drawPart(V2(x0, y1), V2(x1, y1), V2(x1, y2), V2(x0, y2), V2(su0, sv1), V2(sw_left, sh_mid))
	containerImage:drawPart(V2(x1, y1), V2(x2, y1), V2(x2, y2), V2(x1, y2), V2(su1, sv1), V2(sw_mid, sh_mid))
	containerImage:drawPart(V2(x2, y1), V2(x3, y1), V2(x3, y2), V2(x2, y2), V2(su2, sv1), V2(sw_right, sh_mid))

	-- Row 2 (screen top): y2 -> y3, source top (sv0)
	containerImage:drawPart(V2(x0, y2), V2(x1, y2), V2(x1, y3), V2(x0, y3), V2(su0, sv0), V2(sw_left, sh_top))
	containerImage:drawPart(V2(x1, y2), V2(x2, y2), V2(x2, y3), V2(x1, y3), V2(su1, sv0), V2(sw_mid, sh_top))
	containerImage:drawPart(V2(x2, y2), V2(x3, y2), V2(x3, y3), V2(x2, y3), V2(su2, sv0), V2(sw_right, sh_top))

	-- Draw title centered in the blue top band (~top 20% of the container)
	if title then
		local scaledFontSize = titleFontSize * (size.y / 0.5)
		local bandTop = y3
		local bandBottom = y3 - size.y * 0.2
		local textWidth = Text.font:measureText(title, scaledFontSize)
		local textX = pos.x + (size.x - textWidth.width) / 2
		local textY = bandBottom + (bandTop - bandBottom - scaledFontSize) / 1.1
		Text.font:drawText(title, V2(textX, textY), scaledFontSize, titleColor)
	end

	return { isPressed = isPressed, isHovered = isHovered, pos = pos, size = size }
end

return module
