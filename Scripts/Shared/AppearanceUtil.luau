--!nonstrict
local Customization = require(script.Parent.Config.Customization)

local AppearanceUtil = {}

function AppearanceUtil.default()
	return {
		firstName = "",
		lastName = "",
		age = 25,
		gender = Customization.genders[1],
		ethnicity = Customization.ethnicities[1],
		skinTone = 3,
		hairStyle = 2,
		hairColor = 2,
		face = 1,
		shirt = 1,
		pants = 1,
		height = Customization.build.height.default,
		width = Customization.build.width.default,
	}
end

local function assetOf(list, index)
	local entry = list[index]
	return entry and entry.assetId or 0
end

-- Builds a HumanoidDescription from an appearance table. Entries with assetId 0 are skipped (assets not supplied yet).
function AppearanceUtil.buildDescription(a)
	local d = Instance.new("HumanoidDescription")
	local skin = Color3.fromHex(Customization.skinTones[a.skinTone] or Customization.skinTones[1])
	d.HeadColor = skin
	d.TorsoColor = skin
	d.LeftArmColor = skin
	d.RightArmColor = skin
	d.LeftLegColor = skin
	d.RightLegColor = skin

	d.HeightScale = a.height
	d.WidthScale = a.width
	d.DepthScale = a.width
	d.HeadScale = 1
	d.BodyTypeScale = 0
	d.ProportionScale = 0

	local hair = assetOf(Customization.hairStyles, a.hairStyle)
	if hair ~= 0 then
		d.HairAccessory = tostring(hair)
	end
	local face = assetOf(Customization.faces, a.face)
	if face ~= 0 then
		d.Face = face
	end
	local shirt = assetOf(Customization.shirts, a.shirt)
	if shirt ~= 0 then
		d.Shirt = shirt
	end
	local pants = assetOf(Customization.pants, a.pants)
	if pants ~= 0 then
		d.Pants = pants
	end
	return d
end

-- Tints hair accessories. Requires hair meshes authored untextured (see Contracts/AvatarAssetSpec.md).
function AppearanceUtil.applyHairColor(character, a)
	local hex = Customization.hairColors[a.hairColor]
	if not hex then
		return
	end
	local color = Color3.fromHex(hex)
	for _, child in character:GetChildren() do
		if child:IsA("Accessory") and child.AccessoryType == Enum.AccessoryType.Hair then
			local handle = child:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") then
				handle.Color = color
			end
		end
	end
end

return AppearanceUtil
