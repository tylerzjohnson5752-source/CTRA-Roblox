--!nonstrict
-- Tiny UI toolkit so every screen is built the same way (and Gemini can restyle via Theme).
local UserInputService = game:GetService("UserInputService")
local Theme = require(script.Parent.Theme)

local Kit = {}

local function merge(base, extra)
	for k, v in extra or {} do
		base[k] = v
	end
	return base
end

function Kit.new(class, props, children)
	local inst = Instance.new(class)
	local parent = props and props.Parent
	for k, v in props or {} do
		if k ~= "Parent" then
			inst[k] = v
		end
	end
	for _, c in children or {} do
		c.Parent = inst
	end
	inst.Parent = parent
	return inst
end

function Kit.corner(r)
	return Kit.new("UICorner", { CornerRadius = UDim.new(0, r or Theme.radius) })
end

function Kit.padding(px)
	return Kit.new("UIPadding", {
		PaddingTop = UDim.new(0, px), PaddingBottom = UDim.new(0, px),
		PaddingLeft = UDim.new(0, px), PaddingRight = UDim.new(0, px),
	})
end

-- Vertical (or horizontal) list that auto-numbers LayoutOrder in creation order.
function Kit.list(parent, padding, horizontal)
	local layout = Kit.new("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, padding or 6),
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		Parent = parent,
	})
	local n = 0
	parent.ChildAdded:Connect(function(child)
		if child:IsA("GuiObject") and child.LayoutOrder == 0 then
			n += 1
			child.LayoutOrder = n
		end
	end)
	return layout
end

function Kit.panel(props)
	return Kit.new("Frame", merge({ BackgroundColor3 = Theme.panel, BorderSizePixel = 0 }, props), { Kit.corner() })
end

function Kit.label(props)
	return Kit.new("TextLabel", merge({
		BackgroundTransparency = 1, Font = Theme.font, TextColor3 = Theme.text, TextSize = 16,
		TextXAlignment = Enum.TextXAlignment.Left, Text = "", Size = UDim2.new(1, 0, 0, 22),
	}, props))
end

function Kit.button(props)
	props = merge({}, props)
	local onClick = props.OnClick
	props.OnClick = nil
	local btn = Kit.new("TextButton", merge({
		BackgroundColor3 = Theme.accent, BorderSizePixel = 0, Font = Theme.fontBold, TextColor3 = Theme.text,
		TextSize = 15, AutoButtonColor = true, Size = UDim2.new(1, 0, 0, 38), Text = "",
	}, props), { Kit.corner() })
	if onClick then
		btn.Activated:Connect(onClick)
	end
	return btn
end

function Kit.input(props)
	return Kit.new("TextBox", merge({
		BackgroundColor3 = Theme.panelAlt, BorderSizePixel = 0, Font = Theme.font, TextColor3 = Theme.text,
		PlaceholderColor3 = Theme.textDim, TextSize = 15, ClearTextOnFocus = false, Text = "",
		Size = UDim2.new(1, 0, 0, 36), TextXAlignment = Enum.TextXAlignment.Left,
	}, props), { Kit.corner(), Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
end

function Kit.scroll(props)
	return Kit.new("ScrollingFrame", merge({
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
		Size = UDim2.fromScale(1, 1),
	}, props))
end

function Kit.clear(container)
	for _, c in container:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

-- Wrapping row of selectable chips. Returns { set = function(index) }.
function Kit.chips(parent, options, selected, onSelect)
	local row = Kit.new("Frame", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), Parent = parent })
	Kit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	local buttons = {}
	local function paint(index)
		for i, b in buttons do
			b.BackgroundColor3 = (i == index) and Theme.accent or Theme.panelAlt
		end
	end
	for i, text in options do
		local b = Kit.button({
			Text = text, TextSize = 13, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 30),
			LayoutOrder = i, Parent = row,
			OnClick = function()
				paint(i)
				onSelect(i)
			end,
		})
		Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), Parent = b })
		buttons[i] = b
	end
	paint(selected)
	return { set = paint }
end

function Kit.swatches(parent, hexList, selected, onSelect)
	local row = Kit.new("Frame", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), Parent = parent })
	Kit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Wraps = true, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	local buttons = {}
	local function paint(index)
		for i, b in buttons do
			b.UIStroke.Thickness = (i == index) and 3 or 0
		end
	end
	for i, hex in hexList do
		local b = Kit.button({
			BackgroundColor3 = Color3.fromHex(hex), Size = UDim2.fromOffset(34, 34), LayoutOrder = i, Parent = row,
			OnClick = function()
				paint(i)
				onSelect(i)
			end,
		})
		Kit.new("UIStroke", { Color = Theme.text, Thickness = 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = b })
		buttons[i] = b
	end
	paint(selected)
	return { set = paint }
end

function Kit.slider(props)
	local frame = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 26), Parent = props.Parent })
	local track = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(1, 0, 0, 6),
		BackgroundColor3 = Theme.panelAlt, BorderSizePixel = 0, Parent = frame,
	}, { Kit.corner(3) })
	local fill = Kit.new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = Theme.accent, BorderSizePixel = 0, Parent = track }, { Kit.corner(3) })
	local knob = Kit.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(18, 18), Position = UDim2.new(0, 0, 0.5, 0),
		BackgroundColor3 = Theme.text, BorderSizePixel = 0, Parent = track,
	}, { Kit.corner(9) })

	local function setAlpha(a, silent)
		a = math.clamp(a, 0, 1)
		fill.Size = UDim2.new(a, 0, 1, 0)
		knob.Position = UDim2.new(a, 0, 0.5, 0)
		if not silent and props.onChanged then
			props.onChanged(props.min + (props.max - props.min) * a)
		end
	end
	setAlpha((props.value - props.min) / (props.max - props.min), true)

	local dragging = false
	local function fromInput(input)
		setAlpha((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1))
	end
	frame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromInput(input)
		end
	end)
	local c1 = UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			fromInput(input)
		end
	end)
	local c2 = UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	frame.Destroying:Connect(function()
		c1:Disconnect()
		c2:Disconnect()
	end)
	return frame
end

return Kit
