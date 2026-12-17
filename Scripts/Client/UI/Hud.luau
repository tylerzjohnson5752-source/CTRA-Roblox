--!nonstrict
-- Money, needs bars, toasts, and the two always-visible buttons: POCKET and PHONE.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CTRA")
local Format = require(Shared.Util.Format)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local StateController = require(script.Parent.Parent.StateController)
local NetClient = require(script.Parent.Parent.NetClient)

local Hud = {}
local gui, toasts

function Hud.gui()
	return gui
end

function Hud.toast(title, text)
	if not toasts then
		return
	end
	local t = Kit.panel({ Size = UDim2.fromOffset(300, 58), BackgroundColor3 = Theme.panelAlt, Parent = toasts })
	Kit.label({ Text = title, Font = Theme.fontBold, TextSize = 14, TextColor3 = Theme.accent, Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 18), Parent = t })
	Kit.label({ Text = text, TextSize = 14, TextWrapped = true, Position = UDim2.fromOffset(12, 24), Size = UDim2.new(1, -24, 0, 30), TextYAlignment = Enum.TextYAlignment.Top, Parent = t })
	task.delay(4.5, function()
		if t.Parent then
			t:Destroy()
		end
	end)
end

local function bar(parent, label, y)
	Kit.label({ Text = label, TextSize = 12, TextColor3 = Theme.textDim, Position = UDim2.fromOffset(10, y), Size = UDim2.fromOffset(52, 14), Parent = parent })
	local track = Kit.new("Frame", { Position = UDim2.fromOffset(64, y + 3), Size = UDim2.new(1, -76, 0, 8), BackgroundColor3 = Theme.panelAlt, BorderSizePixel = 0, Parent = parent }, { Kit.corner(4) })
	return Kit.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.good, BorderSizePixel = 0, Parent = track }, { Kit.corner(4) })
end

-- callbacks = { togglePocket = fn, togglePhone = fn }
function Hud.init(callbacks)
	gui = Kit.new("ScreenGui", { Name = "CTRAHud", ResetOnSpawn = false, Parent = Players.LocalPlayer:WaitForChild("PlayerGui") })

	local money = Kit.panel({ Size = UDim2.fromOffset(200, 58), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 12), Parent = gui })
	local cash = Kit.label({ Position = UDim2.fromOffset(12, 6), Size = UDim2.new(1, -24, 0, 22), Parent = money })
	local bank = Kit.label({ Position = UDim2.fromOffset(12, 30), Size = UDim2.new(1, -24, 0, 22), TextColor3 = Theme.textDim, Parent = money })
	local function refreshMoney()
		local w = StateController.get("wallet")
		if w then
			cash.Text = "Cash   " .. Format.money(w.cash)
			bank.Text = "Bank   " .. Format.money(w.bank)
		end
	end
	StateController.onChanged("wallet", refreshMoney)
	refreshMoney()

	local needs = Kit.panel({ Size = UDim2.fromOffset(190, 52), AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -12), Parent = gui })
	local hungerFill = bar(needs, "Hunger", 8)
	local thirstFill = bar(needs, "Thirst", 28)
	local function refreshNeeds()
		local n = StateController.get("needs")
		if n then
			hungerFill.Size = UDim2.fromScale(math.clamp(n.hunger / 100, 0, 1), 1)
			thirstFill.Size = UDim2.fromScale(math.clamp(n.thirst / 100, 0, 1), 1)
			hungerFill.BackgroundColor3 = n.hunger < 20 and Theme.bad or Theme.good
			thirstFill.BackgroundColor3 = n.thirst < 20 and Theme.bad or Theme.good
		end
	end
	StateController.onChanged("needs", refreshNeeds)
	refreshNeeds()

	Kit.button({ Text = "PHONE  [P]", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.5, -6, 1, -12), Size = UDim2.fromOffset(120, 44), BackgroundColor3 = Theme.panelAlt, Parent = gui, OnClick = callbacks.togglePhone })
	Kit.button({ Text = "POCKET  [B]", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0.5, 6, 1, -12), Size = UDim2.fromOffset(120, 44), BackgroundColor3 = Theme.panelAlt, Parent = gui, OnClick = callbacks.togglePocket })

	toasts = Kit.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(300, 300), Parent = gui })
	Kit.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = toasts })

	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.B then
			callbacks.togglePocket()
		elseif input.KeyCode == Enum.KeyCode.P then
			callbacks.togglePhone()
		end
	end)

	NetClient.on("Notify", Hud.toast)
end

return Hud
