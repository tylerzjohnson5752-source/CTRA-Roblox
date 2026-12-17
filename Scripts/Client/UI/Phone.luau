--!nonstrict
-- Phone shell + apps. Add an app by adding one entry to APPS (id, label, builder). State comes from StateController only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CTRA")
local Vehicles = require(Shared.Config.Vehicles)
local Format = require(Shared.Util.Format)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local StateController = require(script.Parent.Parent.StateController)
local NetClient = require(script.Parent.Parent.NetClient)

local Phone = {}
local frame, body, titleLabel, backBtn
local current = "home"
local openThread = nil
local toast = function() end

local function hasPhone()
	local inv = StateController.get("inventory")
	if inv then
		for _, s in inv.items do
			if s.id == "phone" then
				return true
			end
		end
	end
	return false
end

local function nameFor(number)
	local p = StateController.get("phone")
	if p then
		for _, c in p.contacts do
			if c.number == number then
				return c.name
			end
		end
	end
	return number
end

local function call(name, ...)
	local res = NetClient.invoke(name, ...)
	if not res.ok then
		toast("Phone", res.err or "Failed.")
	end
	return res
end

local function row(parent, height)
	local r = Kit.new("Frame", { BackgroundColor3 = Theme.panelAlt, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, height or 44), Parent = parent }, { Kit.corner() })
	return r
end

local render
local APPS = {}

-- ===== Contacts =====
APPS.contacts = { label = "Contacts", build = function(parent)
	local p = StateController.get("phone")
	local nameBox = Kit.input({ PlaceholderText = "Name", Parent = parent })
	local numBox = Kit.input({ PlaceholderText = "404-555-0123", Parent = parent })
	Kit.button({ Text = "Add / Update Contact", Parent = parent, OnClick = function()
		if call("Phone_AddContact", nameBox.Text, numBox.Text).ok then
			nameBox.Text, numBox.Text = "", ""
		end
	end })
	for _, c in p.contacts do
		local r = row(parent, 50)
		Kit.label({ Text = c.name, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -130, 0, 22), Parent = r })
		Kit.label({ Text = c.number, TextSize = 12, TextColor3 = Theme.textDim, Position = UDim2.fromOffset(10, 25), Size = UDim2.new(1, -130, 0, 18), Parent = r })
		Kit.button({ Text = "Msg", Size = UDim2.fromOffset(46, 30), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -62, 0.5, 0), Parent = r, OnClick = function()
			openThread = c.number
			current = "messages"
			render()
		end })
		Kit.button({ Text = "X", Size = UDim2.fromOffset(40, 30), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -8, 0.5, 0), BackgroundColor3 = Theme.bad, Parent = r, OnClick = function()
			call("Phone_RemoveContact", c.number)
		end })
	end
end }

-- ===== Messages =====
APPS.messages = { label = "Messages", build = function(parent)
	local p = StateController.get("phone")
	if not openThread then
		local numBox = Kit.input({ PlaceholderText = "New message to: 404-555-0123", Parent = parent })
		Kit.button({ Text = "Start Conversation", Parent = parent, OnClick = function()
			if numBox.Text:match("^%d%d%d%-%d%d%d%-%d%d%d%d$") then
				openThread = numBox.Text
				render()
			else
				toast("Phone", "Enter a number like 404-555-0123.")
			end
		end })
		local keys = {}
		for number in p.threads do
			table.insert(keys, number)
		end
		table.sort(keys, function(a, b)
			local ma, mb = p.threads[a].messages, p.threads[b].messages
			return (ma[#ma] and ma[#ma].t or 0) > (mb[#mb] and mb[#mb].t or 0)
		end)
		for _, number in keys do
			local th = p.threads[number]
			local last = th.messages[#th.messages]
			local r = row(parent, 54)
			Kit.label({ Text = nameFor(number) .. (th.unread > 0 and ("  (" .. th.unread .. ")") or ""), Font = Theme.fontBold, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 22), Parent = r })
			Kit.label({ Text = last and last.text or "", TextSize = 13, TextColor3 = Theme.textDim, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(10, 28), Size = UDim2.new(1, -20, 0, 20), Parent = r })
			local hit = Kit.button({ Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = r, OnClick = function()
				openThread = number
				if th.unread > 0 then
					NetClient.invoke("Phone_MarkRead", number)
				end
				render()
			end })
			hit.AutoButtonColor = false
		end
		return
	end

	Kit.label({ Text = nameFor(openThread), Font = Theme.fontBold, Parent = parent })
	local th = p.threads[openThread]
	if th and th.unread > 0 then
		task.spawn(NetClient.invoke, "Phone_MarkRead", openThread) -- don't yield mid-render
	end
	for _, m in (th and th.messages or {}) do
		local mine = m.from == "me"
		local holder = Kit.new("Frame", { BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), Parent = parent })
		Kit.new("TextLabel", {
			Text = m.text, TextWrapped = true, Font = Theme.font, TextSize = 14, TextColor3 = Theme.text,
			BackgroundColor3 = mine and Theme.accent or Theme.panelAlt, BorderSizePixel = 0,
			AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(0.8, 0, 0, 0),
			AnchorPoint = Vector2.new(mine and 1 or 0, 0), Position = UDim2.fromScale(mine and 1 or 0, 0),
			Parent = holder,
		}, { Kit.corner(10), Kit.padding(8) })
	end
	local input = Kit.input({ PlaceholderText = "Message...", Parent = parent })
	Kit.button({ Text = "Send", Parent = parent, OnClick = function()
		local text = input.Text
		if text ~= "" and call("Phone_SendMessage", openThread, text).ok then
			input.Text = ""
		end
	end })
end }

-- ===== Bank =====
APPS.bank = { label = "Bank", build = function(parent)
	local w = StateController.get("wallet")
	Kit.label({ Text = "Checking  " .. Format.money(w.bank), Font = Theme.fontBold, TextSize = 20, Size = UDim2.new(1, 0, 0, 28), Parent = parent })
	Kit.label({ Text = "Cash on hand  " .. Format.money(w.cash), TextColor3 = Theme.textDim, Parent = parent })
	local numBox = Kit.input({ PlaceholderText = "Send to: 404-555-0123", Parent = parent })
	local amtBox = Kit.input({ PlaceholderText = "Amount", Parent = parent })
	Kit.button({ Text = "Send Money", Parent = parent, OnClick = function()
		local amount = tonumber(amtBox.Text)
		if call("Economy_Transfer", numBox.Text, amount or 0).ok then
			toast("Bank", "Transfer sent.")
			amtBox.Text = ""
		end
	end })
	Kit.label({ Text = "RECENT ACTIVITY", Font = Theme.fontBold, TextSize = 12, TextColor3 = Theme.accent, Parent = parent })
	for _, e in w.ledger do
		local r = row(parent, 40)
		Kit.label({ Text = e.note ~= "" and e.note or e.kind, TextSize = 13, Position = UDim2.fromOffset(10, 3), Size = UDim2.new(1, -110, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, Parent = r })
		Kit.label({ Text = Format.time(e.t), TextSize = 11, TextColor3 = Theme.textDim, Position = UDim2.fromOffset(10, 21), Size = UDim2.new(1, -110, 0, 14), Parent = r })
		Kit.label({ Text = Format.money(e.amount), TextColor3 = e.amount < 0 and Theme.bad or Theme.good, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(90, 22), Parent = r })
	end
end }

-- ===== Garage =====
APPS.garage = { label = "Garage", build = function(parent)
	local garage = StateController.get("garage")
	if #garage == 0 then
		Kit.label({ Text = "No vehicles yet. Visit a dealership.", TextColor3 = Theme.textDim, Parent = parent })
	end
	for i, v in garage do
		local def = Vehicles.byId[v.id]
		local r = row(parent, 74)
		Kit.label({ Text = def and (def.make .. " " .. def.model) or v.id, Font = Theme.fontBold, Position = UDim2.fromOffset(10, 4), Size = UDim2.new(1, -20, 0, 22), Parent = r })
		Kit.label({ Text = "Plate " .. v.plate, TextSize = 12, TextColor3 = Theme.textDim, Position = UDim2.fromOffset(10, 24), Size = UDim2.new(1, -20, 0, 16), Parent = r })
		Kit.button({ Text = "Spawn", Size = UDim2.new(0.5, -14, 0, 26), Position = UDim2.fromOffset(10, 42), BackgroundColor3 = Theme.good, Parent = r, OnClick = function()
			call("Vehicle_Spawn", i)
		end })
		Kit.button({ Text = "Lock/Unlock", Size = UDim2.new(0.5, -14, 0, 26), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 42), BackgroundColor3 = Theme.panel, Parent = r, OnClick = function()
			local res = call("Vehicle_ToggleLock")
			if res.ok then
				toast("Vehicle", res.locked and "Locked." or "Unlocked.")
			end
		end })
	end
	if #garage > 0 then
		Kit.button({ Text = "Put Vehicle Away", BackgroundColor3 = Theme.panelAlt, Parent = parent, OnClick = function()
			call("Vehicle_Despawn")
		end })
	end
end }

-- ===== 911 =====
APPS.emergency = { label = "911", build = function(parent)
	Kit.label({ Text = "Describe your emergency (optional):", TextColor3 = Theme.textDim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 36), Parent = parent })
	local box = Kit.input({ PlaceholderText = "What's happening?", Size = UDim2.new(1, 0, 0, 80), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, MultiLine = true, Parent = parent })
	Kit.button({ Text = "CALL 911", BackgroundColor3 = Theme.bad, Size = UDim2.new(1, 0, 0, 50), TextSize = 18, Parent = parent, OnClick = function()
		if call("Phone_Call911", box.Text).ok then
			toast("911", "Your call was sent. Stay where you are.")
			box.Text = ""
		end
	end })
	Kit.label({ Text = "Prototype: calls are emitted to the dispatch bridge; ClearLine hookup is pending.", TextSize = 11, TextColor3 = Theme.textDim, TextWrapped = true, Size = UDim2.new(1, 0, 0, 30), Parent = parent })
end }

local ORDER = { "contacts", "messages", "bank", "garage", "emergency" }

render = function()
	if not frame or not frame.Visible then
		return
	end
	Kit.clear(body)
	local p = StateController.get("phone")
	if not p or not StateController.get("wallet") or not StateController.get("garage") then
		return
	end
	if current == "home" then
		titleLabel.Text = p.number ~= "" and p.number or "Phone"
		backBtn.Visible = false
		local gridHolder = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = body })
		Kit.new("UIGridLayout", { CellSize = UDim2.fromOffset(94, 80), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = gridHolder })
		local unread = 0
		for _, th in p.threads do
			unread += th.unread
		end
		for i, id in ORDER do
			local label = APPS[id].label
			if id == "messages" and unread > 0 then
				label ..= " (" .. unread .. ")"
			end
			Kit.button({ Text = label, TextSize = 14, BackgroundColor3 = id == "emergency" and Theme.bad or Theme.panelAlt, LayoutOrder = i, Parent = gridHolder, OnClick = function()
				current = id
				openThread = nil
				render()
			end })
		end
	else
		titleLabel.Text = APPS[current].label
		backBtn.Visible = true
		APPS[current].build(body)
	end
end

function Phone.toggle()
	if not frame.Visible and not hasPhone() then
		toast("Phone", "You don't have a phone. Buy one at an electronics store.")
		return
	end
	frame.Visible = not frame.Visible
	current = "home"
	openThread = nil
	render()
end

function Phone.isOpen()
	return frame and frame.Visible
end

function Phone.init(parentGui, callbacks)
	toast = callbacks.toast
	frame = Kit.panel({
		Size = UDim2.fromOffset(330, 560), AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -70),
		BackgroundColor3 = Theme.bg, Visible = false, Parent = parentGui,
	})
	Kit.new("UIStroke", { Color = Theme.panelAlt, Thickness = 3, Parent = frame })
	titleLabel = Kit.label({ Text = "Phone", Font = Theme.fontBold, TextSize = 17, Position = UDim2.fromOffset(60, 12), Size = UDim2.new(1, -120, 0, 28), TextXAlignment = Enum.TextXAlignment.Center, Parent = frame })
	backBtn = Kit.button({ Text = "<", Size = UDim2.fromOffset(40, 30), Position = UDim2.fromOffset(10, 11), BackgroundColor3 = Theme.panelAlt, Visible = false, Parent = frame, OnClick = function()
		if current == "messages" and openThread then
			openThread = nil
		else
			current = "home"
		end
		render()
	end })
	Kit.button({ Text = "X", Size = UDim2.fromOffset(40, 30), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 11), BackgroundColor3 = Theme.panelAlt, Parent = frame, OnClick = function()
		frame.Visible = false
	end })
	local scroll = Kit.scroll({ Position = UDim2.fromOffset(12, 52), Size = UDim2.new(1, -24, 1, -64), Parent = frame })
	body = Kit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -4, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = scroll })
	Kit.list(body, 8)

	for _, slice in { "phone", "wallet", "garage", "inventory" } do
		StateController.onChanged(slice, render)
	end
	NetClient.on("Phone_Incoming", function(fromNumber, text)
		toast("Message from " .. nameFor(fromNumber), text)
	end)
end

return Phone
