--!nonstrict
-- Full-screen character creation: identity + looks + outfit with a live 3D preview. Server validates everything again.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("CTRA")
local C = require(Shared.Config.Customization)
local AppearanceUtil = require(Shared.AppearanceUtil)
local Signal = require(Shared.Signal)
local Theme = require(script.Parent.Theme)
local Kit = require(script.Parent.Kit)
local NetClient = require(script.Parent.Parent.NetClient)

local CharacterCreator = {}

local function names(list)
	local out = {}
	for i, e in list do
		out[i] = type(e) == "table" and e.name or e
	end
	return out
end

-- Yields until the character has been created successfully.
function CharacterCreator.run()
	local done = Signal.new()
	local state = AppearanceUtil.default()

	local gui = Kit.new("ScreenGui", {
		Name = "CTRACreator", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50,
		Parent = Players.LocalPlayer:WaitForChild("PlayerGui"),
	})
	local bg = Kit.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Theme.bg, BorderSizePixel = 0, Parent = gui })

	-- ===== Preview (right) =====
	local viewport = Kit.new("ViewportFrame", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -24, 0, 24), Size = UDim2.new(1, -520, 1, -48),
		BackgroundColor3 = Theme.panel, BorderSizePixel = 0, Ambient = Color3.fromRGB(150, 150, 160),
		LightColor = Color3.fromRGB(255, 255, 255), Parent = bg,
	}, { Kit.corner(12) })
	local world = Kit.new("WorldModel", { Parent = viewport })
	local cam = Kit.new("Camera", { Parent = viewport })
	viewport.CurrentCamera = cam
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 1.2, 8.5), Vector3.new(0, 0.3, 0))
	cam.FieldOfView = 35
	Kit.label({
		Text = "Drag to rotate", TextColor3 = Theme.textDim, TextSize = 13, AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -8), TextXAlignment = Enum.TextXAlignment.Center, Parent = viewport,
	})

	local preview, rotation, version = nil, 160, 0
	local function applyRotation()
		if preview then
			preview:PivotTo(CFrame.Angles(0, math.rad(rotation), 0))
		end
	end
	local function refreshPreview()
		version += 1
		local mine = version
		task.delay(0.25, function()
			if mine ~= version then
				return
			end
			local ok, model = pcall(function()
				return Players:CreateHumanoidModelFromDescription(AppearanceUtil.buildDescription(state), Enum.HumanoidRigType.R15)
			end)
			if not ok or not model then
				return
			end
			if mine ~= version then
				model:Destroy()
				return
			end
			if preview then
				preview:Destroy()
			end
			preview = model
			model.Parent = world
			AppearanceUtil.applyHairColor(model, state)
			applyRotation()
		end)
	end

	local dragging, lastX = false, 0
	viewport.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, lastX = true, input.Position.X
		end
	end)
	viewport.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			rotation += (input.Position.X - lastX) * 0.8
			lastX = input.Position.X
			applyRotation()
		end
	end)
	viewport.InputEnded:Connect(function()
		dragging = false
	end)

	-- ===== Form (left) =====
	local form = Kit.panel({ Position = UDim2.fromOffset(24, 24), Size = UDim2.new(0, 470, 1, -48), Parent = bg })
	Kit.label({ Text = "CREATE YOUR CHARACTER", Font = Theme.fontBold, TextSize = 20, Position = UDim2.fromOffset(18, 14), Size = UDim2.new(1, -36, 0, 28), Parent = form })
	local scroll = Kit.scroll({ Position = UDim2.fromOffset(18, 52), Size = UDim2.new(1, -36, 1, -150), Parent = form })
	Kit.list(scroll, 8)

	local function section(title)
		Kit.label({ Text = title, Font = Theme.fontBold, TextSize = 13, TextColor3 = Theme.accent, Parent = scroll })
	end
	local function field(title)
		Kit.label({ Text = title, TextSize = 13, TextColor3 = Theme.textDim, Size = UDim2.new(1, 0, 0, 16), Parent = scroll })
	end

	section("IDENTITY")
	field("First name")
	local firstBox = Kit.input({ PlaceholderText = "First name", Parent = scroll })
	field("Last name")
	local lastBox = Kit.input({ PlaceholderText = "Last name", Parent = scroll })
	field(("Age (%d-%d)"):format(C.age.min, C.age.max))
	local ageBox = Kit.input({ Text = tostring(state.age), PlaceholderText = "Age", Parent = scroll })
	firstBox.FocusLost:Connect(function()
		state.firstName = firstBox.Text
	end)
	lastBox.FocusLost:Connect(function()
		state.lastName = lastBox.Text
	end)
	ageBox.FocusLost:Connect(function()
		local n = tonumber(ageBox.Text)
		state.age = n and math.clamp(math.floor(n), C.age.min, C.age.max) or state.age
		ageBox.Text = tostring(state.age)
	end)
	field("Gender")
	Kit.chips(scroll, C.genders, 1, function(i)
		state.gender = C.genders[i]
	end)
	field("Ethnicity")
	Kit.chips(scroll, C.ethnicities, 1, function(i)
		state.ethnicity = C.ethnicities[i]
	end)

	section("LOOKS")
	field("Skin tone")
	Kit.swatches(scroll, C.skinTones, state.skinTone, function(i)
		state.skinTone = i
		refreshPreview()
	end)
	field("Hair style")
	Kit.chips(scroll, names(C.hairStyles), state.hairStyle, function(i)
		state.hairStyle = i
		refreshPreview()
	end)
	field("Hair color")
	Kit.swatches(scroll, C.hairColors, state.hairColor, function(i)
		state.hairColor = i
		refreshPreview()
	end)
	field("Face")
	Kit.chips(scroll, names(C.faces), state.face, function(i)
		state.face = i
		refreshPreview()
	end)
	field("Height")
	Kit.slider({ Parent = scroll, min = C.build.height.min, max = C.build.height.max, value = state.height, onChanged = function(v)
		state.height = v
		refreshPreview()
	end })
	field("Build")
	Kit.slider({ Parent = scroll, min = C.build.width.min, max = C.build.width.max, value = state.width, onChanged = function(v)
		state.width = v
		refreshPreview()
	end })

	section("OUTFIT")
	field("Top")
	Kit.chips(scroll, names(C.shirts), state.shirt, function(i)
		state.shirt = i
		refreshPreview()
	end)
	field("Bottom")
	Kit.chips(scroll, names(C.pants), state.pants, function(i)
		state.pants = i
		refreshPreview()
	end)

	local errorLabel = Kit.label({
		Text = "", TextColor3 = Theme.bad, TextSize = 14, TextWrapped = true, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 18, 1, -66), Size = UDim2.new(1, -36, 0, 36), Parent = form,
	})
	local submitting = false
	local createBtn
	createBtn = Kit.button({
		Text = "CREATE CHARACTER", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 18, 1, -18),
		Size = UDim2.new(1, -36, 0, 44), BackgroundColor3 = Theme.good, Parent = form,
		OnClick = function()
			if submitting then
				return
			end
			-- commit any text still focused
			state.firstName, state.lastName = firstBox.Text, lastBox.Text
			submitting = true
			createBtn.Text = "CREATING..."
			errorLabel.Text = ""
			local res = NetClient.invoke("Character_Submit", state)
			submitting = false
			if res.ok then
				done:Fire()
			else
				createBtn.Text = "CREATE CHARACTER"
				errorLabel.Text = res.err or "Something went wrong."
			end
		end,
	})

	refreshPreview()
	done:Wait()
	gui:Destroy()
end

return CharacterCreator
