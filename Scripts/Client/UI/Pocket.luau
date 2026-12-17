--!nonstrict
-- Custom inventory ("Pocket"): replaces Roblox's static hotbar. Tap a slot to select, tap another to move/swap/merge.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CTRA")
local Items = require(Shared.Config.Items)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local StateController = require(script.Parent.Parent.StateController)
local NetClient = require(script.Parent.Parent.NetClient)

local Pocket = {}
local frame, grid, detail
local selected = nil
local toast = function() end
local onUsePhone = function() end

local function stackAt(slot)
	local inv = StateController.get("inventory")
	if inv then
		for _, s in inv.items do
			if s.slot == slot then
				return s
			end
		end
	end
	return nil
end

local renderDetail
local render

local function showIdCard(card)
	toast("State ID", ("%s %s  |  Age %d"):format(card.firstName, card.lastName, card.age))
end

renderDetail = function()
	Kit.clear(detail)
	local stack = selected and stackAt(selected)
	if not stack then
		selected = nil
		Kit.label({ Text = "Select an item.", TextColor3 = Theme.textDim, Parent = detail })
		return
	end
	local def = Items.get(stack.id)
	Kit.label({ Text = def.name .. (stack.qty > 1 and ("  x" .. stack.qty) or ""), Font = Theme.fontBold, Parent = detail })
	Kit.label({ Text = def.desc, TextSize = 13, TextColor3 = Theme.textDim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 32), TextYAlignment = Enum.TextYAlignment.Top, Parent = detail })
	local row = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38), Parent = detail })
	Kit.list(row, 8, true)
	local useText = (def.kind == "consumable") and "Use" or (def.kind == "phone" and "Open" or "Show")
	Kit.button({ Text = useText, Size = UDim2.new(0.5, -4, 1, 0), BackgroundColor3 = Theme.good, Parent = row, OnClick = function()
		local res = NetClient.invoke("Inventory_Use", stack.slot)
		if not res.ok then
			toast("Pocket", res.err)
		elseif res.payload and res.payload.type == "phone" then
			onUsePhone()
		elseif res.payload and res.payload.type == "id" then
			showIdCard(res.payload.card)
		end
	end })
	Kit.button({ Text = "Discard 1", Size = UDim2.new(0.5, -4, 1, 0), BackgroundColor3 = Theme.bad, Parent = row, OnClick = function()
		local res = NetClient.invoke("Inventory_Discard", stack.slot, 1)
		if not res.ok then
			toast("Pocket", res.err)
		end
	end })
end

render = function()
	local inv = StateController.get("inventory")
	if not inv then
		return
	end
	Kit.clear(grid)
	for i = 1, inv.slots do
		local stack = stackAt(i)
		local def = stack and Items.get(stack.id)
		local b = Kit.button({
			Text = def and (def.name .. (stack.qty > 1 and ("\nx" .. stack.qty) or "")) or "",
			TextSize = 12, TextWrapped = true, LayoutOrder = i, Parent = grid,
			BackgroundColor3 = (selected == i) and Theme.accent or Theme.panelAlt,
			OnClick = function()
				if selected == nil then
					if stackAt(i) then
						selected = i
					end
				elseif selected == i then
					selected = nil
				else
					local from = selected
					selected = nil
					local res = NetClient.invoke("Inventory_Move", from, i)
					if not res.ok then
						toast("Pocket", res.err)
					end
				end
				render()
			end,
		})
		if def and def.icon ~= "" then
			b.Text = ""
			Kit.new("ImageLabel", { BackgroundTransparency = 1, Image = def.icon, Size = UDim2.fromScale(1, 1), Parent = b })
		end
	end
	renderDetail()
end

function Pocket.toggle()
	frame.Visible = not frame.Visible
	if frame.Visible then
		render()
	end
end

function Pocket.isOpen()
	return frame and frame.Visible
end

function Pocket.init(parentGui, callbacks)
	toast = callbacks.toast
	onUsePhone = callbacks.openPhone
	frame = Kit.panel({ Size = UDim2.fromOffset(440, 480), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false, Parent = parentGui })
	Kit.label({ Text = "POCKET", Font = Theme.fontBold, TextSize = 18, Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -80, 0, 26), Parent = frame })
	Kit.button({ Text = "X", Size = UDim2.fromOffset(34, 30), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), BackgroundColor3 = Theme.panelAlt, Parent = frame, OnClick = function()
		frame.Visible = false
	end })
	local scroll = Kit.scroll({ Position = UDim2.fromOffset(16, 48), Size = UDim2.new(1, -32, 1, -190), Parent = frame })
	grid = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = scroll })
	Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(76, 76), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = grid })
	detail = Kit.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -12), Size = UDim2.new(1, -32, 0, 120), Parent = frame })
	Kit.list(detail, 4)
	StateController.onChanged("inventory", function()
		if frame.Visible then
			render()
		end
	end)
end

return Pocket
