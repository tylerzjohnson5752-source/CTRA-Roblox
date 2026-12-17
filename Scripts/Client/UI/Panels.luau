--!nonstrict
-- World-triggered panels (opened by the server via UI_Open): shop, ATM, job center, dealership.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CTRA")
local Shops = require(Shared.Config.Shops)
local Items = require(Shared.Config.Items)
local Jobs = require(Shared.Config.Jobs)
local Vehicles = require(Shared.Config.Vehicles)
local Format = require(Shared.Util.Format)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local StateController = require(script.Parent.Parent.StateController)
local NetClient = require(script.Parent.Parent.NetClient)

local Panels = {}
local frame, titleLabel, content
local toast = function() end
local method = "cash"
local rebuild = nil

local function open(title, builder)
	titleLabel.Text = title
	rebuild = function()
		Kit.clear(content)
		builder(content)
	end
	frame.Visible = true
	rebuild()
end

local function payToggle(parent)
	local row = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), Parent = parent })
	Kit.list(row, 8, true)
	for _, m in { "cash", "bank" } do
		Kit.button({
			Text = (m == "cash") and "Pay with Cash" or "Pay with Card", Size = UDim2.new(0.5, -4, 1, 0),
			BackgroundColor3 = (method == m) and Theme.accent or Theme.panelAlt, Parent = row,
			OnClick = function()
				method = m
				rebuild()
			end,
		})
	end
end

local function itemRow(parent, title, subtitle, price, buttonText, onClick)
	local r = Kit.new("Frame", { BackgroundColor3 = Theme.panelAlt, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 54), Parent = parent }, { Kit.corner() })
	Kit.label({ Text = title, Font = Theme.fontBold, Position = UDim2.fromOffset(10, 5), Size = UDim2.new(1, -120, 0, 22), Parent = r })
	Kit.label({ Text = subtitle, TextSize = 12, TextColor3 = Theme.textDim, Position = UDim2.fromOffset(10, 28), Size = UDim2.new(1, -120, 0, 18), Parent = r })
	Kit.button({ Text = buttonText .. "  " .. Format.money(price), TextSize = 13, Size = UDim2.fromOffset(104, 34), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), BackgroundColor3 = Theme.good, Parent = r, OnClick = onClick })
end

local function showShop(payload)
	local shop = payload and Shops.shops[payload.shopId]
	if not shop then
		toast("Shop", "This shop isn't set up yet.")
		return
	end
	open(shop.name, function(parent)
		payToggle(parent)
		for _, entry in shop.stock do
			local def = Items.get(entry.item)
			itemRow(parent, def.name, def.desc, entry.price, "Buy", function()
				local res = NetClient.invoke("Shop_Buy", payload.shopId, entry.item, 1, method)
				toast("Shop", res.ok and ("Bought " .. def.name .. ".") or res.err)
			end)
		end
	end)
end

local function showAtm()
	open("ATM", function(parent)
		local w = StateController.get("wallet")
		Kit.label({ Text = "Bank  " .. Format.money(w.bank), Font = Theme.fontBold, TextSize = 20, Size = UDim2.new(1, 0, 0, 28), Parent = parent })
		Kit.label({ Text = "Cash  " .. Format.money(w.cash), TextColor3 = Theme.textDim, Parent = parent })
		local box = Kit.input({ PlaceholderText = "Amount", Parent = parent })
		local function act(remote, verb)
			local n = tonumber(box.Text)
			if not n then
				toast("ATM", "Enter an amount.")
				return
			end
			local res = NetClient.invoke(remote, n)
			toast("ATM", res.ok and (verb .. " complete.") or res.err)
			if res.ok then
				box.Text = ""
			end
		end
		Kit.button({ Text = "Deposit", BackgroundColor3 = Theme.good, Parent = parent, OnClick = function() act("Economy_Deposit", "Deposit") end })
		Kit.button({ Text = "Withdraw", Parent = parent, OnClick = function() act("Economy_Withdraw", "Withdrawal") end })
	end)
end

local function showJobs()
	open("Job Center", function(parent)
		local jobState = StateController.get("job")
		Kit.label({ Text = "Paycheck-only placeholder jobs until job gameplay is built.", TextSize = 12, TextColor3 = Theme.textDim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 30), Parent = parent })
		for _, id in Jobs.order do
			local j = Jobs.jobs[id]
			local active = jobState and jobState.current == id
			itemRow(parent, j.name .. (active and "  (current)" or ""), "Paid every 5 minutes", j.payPerPaycheck, active and "Active" or "Take", function()
				if not active then
					local res = NetClient.invoke("Job_Select", id)
					toast("Jobs", res.ok and ("You are now a " .. j.name .. ".") or res.err)
					rebuild()
				end
			end)
		end
		Kit.button({ Text = "Quit Current Job", BackgroundColor3 = Theme.bad, Parent = parent, OnClick = function()
			NetClient.invoke("Job_Quit")
			rebuild()
		end })
	end)
end

local function showDealership()
	open("Dealership", function(parent)
		payToggle(parent)
		for _, v in Vehicles.civilian do
			itemRow(parent, v.make .. " " .. v.model, v.class, v.price, "Buy", function()
				local res = NetClient.invoke("Vehicle_Buy", v.id, method)
				toast("Dealership", res.ok and ("Purchased " .. v.make .. " " .. v.model .. ". Find it in your phone's Garage.") or res.err)
			end)
		end
	end)
end

local KINDS = { shop = showShop, atm = showAtm, job = showJobs, dealership = showDealership }

function Panels.show(kind, payload)
	local fn = KINDS[kind]
	if fn then
		fn(payload)
	end
end

function Panels.init(parentGui, callbacks)
	toast = callbacks.toast
	frame = Kit.panel({ Size = UDim2.fromOffset(440, 500), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false, Parent = parentGui })
	titleLabel = Kit.label({ Font = Theme.fontBold, TextSize = 18, Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -80, 0, 26), Parent = frame })
	Kit.button({ Text = "X", Size = UDim2.fromOffset(34, 30), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 10), BackgroundColor3 = Theme.panelAlt, Parent = frame, OnClick = function()
		frame.Visible = false
	end })
	local scroll = Kit.scroll({ Position = UDim2.fromOffset(16, 48), Size = UDim2.new(1, -32, 1, -62), Parent = frame })
	content = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = scroll })
	Kit.list(content, 8)
	-- keep balances fresh while an ATM/shop panel is open
	StateController.onChanged("wallet", function()
		if frame.Visible and rebuild then
			rebuild()
		end
	end)
end

return Panels
