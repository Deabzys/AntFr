--!strict
-- The logo, a white ant on Anthill red.
local AssetService = game:GetService("AssetService")

local Base64 = require("../App/Base64")
local pixels = require("./LogoPixels")

local Logo = {
	-- assets/icon-plugin.png. Studio's toolbar only accepts images hosted on Roblox.
	ASSET = "rbxassetid://92763004245333",
}

-- For the plugin window, painted from its pixels so it needs no download.
-- Returns nil when it can't be drawn: the window still works, it only shows the name.
function Logo.paint(): Content?
	local painted, result = pcall(function()
		local image = AssetService:CreateEditableImage({ Size = Vector2.new(pixels.size, pixels.size) })
		image:WritePixelsBuffer(Vector2.zero, image.Size, Base64.decode(pixels.rgba))
		return Content.fromObject(image)
	end)
	if not painted then
		warn("AntFr: could not draw the logo:", result)
		return nil
	end
	return result
end

return Logo
