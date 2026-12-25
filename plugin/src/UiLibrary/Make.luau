--!strict
local Theme = require("./Theme")

type Options = {
	theme: { [string]: string }?,
	corner: number?,
	stroke: string?,
	padding: { number }?, -- top, right, bottom, left
	[string]: any,
}

-- make("Frame", { Size = ..., theme = { BackgroundColor3 = "ForegroundColor" }, Parent = x })
return function(className: string, options: Options): any
	local instance: any = Instance.new(className)
	if instance:IsA("GuiObject") then
		instance.BorderSizePixel = 0
	end
	if instance:IsA("GuiButton") then
		instance.AutoButtonColor = false
	end

	for key, value in options :: any do
		if key == "theme" or key == "corner" or key == "stroke" or key == "padding" or key == "Parent" then
			continue
		end
		instance[key] = value
	end

	if options.theme then
		Theme.bind(instance, options.theme)
	end
	if options.corner then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, options.corner)
		corner.Parent = instance
	end
	if options.stroke then
		local stroke = Instance.new("UIStroke")
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		Theme.bind(stroke, { Color = options.stroke })
		stroke.Parent = instance
	end
	local padding = options.padding
	if padding then
		local ui = Instance.new("UIPadding")
		ui.PaddingTop = UDim.new(0, padding[1])
		ui.PaddingRight = UDim.new(0, padding[2])
		ui.PaddingBottom = UDim.new(0, padding[3])
		ui.PaddingLeft = UDim.new(0, padding[4])
		ui.Parent = instance
	end

	if options.Parent then
		instance.Parent = options.Parent
	end
	return instance
end
