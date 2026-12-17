--!nonstrict
-- STATUS: PROPOSED option lists. Gold edits; Gemini fills every assetId (0 = "not supplied yet").
-- Hair assets should be authored as untextured, tintable meshes so hairColor can be applied (see Contracts/AvatarAssetSpec.md).
local C = {}

C.name = { minLen = 2, maxLen = 20 }
C.age = { min = 18, max = 80 }
C.genders = { "Male", "Female", "Non-binary" }
C.ethnicities = {
	"Black / African American",
	"White",
	"Hispanic / Latino",
	"Asian",
	"Middle Eastern / North African",
	"Native American / Alaska Native",
	"Native Hawaiian / Pacific Islander",
	"Multiracial",
	"Other",
}

C.skinTones = {
	"#FDE7D6", "#F5CFB1", "#E8B58D", "#D79C71", "#C08457",
	"#A66A42", "#8A5330", "#6E3F25", "#55301D", "#3F2416",
}
C.hairColors = {
	"#0B0B0B", "#2A1B12", "#4A3022", "#7A5230", "#B58A52",
	"#D9B66E", "#A33B22", "#7C7C7C", "#D8D8D8", "#2F5FA8",
}

C.hairStyles = {
	{ id = 1, name = "Bald", assetId = 0 },
	{ id = 2, name = "Buzz Cut", assetId = 0 },
	{ id = 3, name = "Short Fade", assetId = 0 },
	{ id = 4, name = "Curly Top", assetId = 0 },
	{ id = 5, name = "Braids", assetId = 0 },
	{ id = 6, name = "Afro", assetId = 0 },
	{ id = 7, name = "Long Straight", assetId = 0 },
	{ id = 8, name = "Ponytail", assetId = 0 },
}
C.faces = {
	{ id = 1, name = "Neutral", assetId = 0 },
	{ id = 2, name = "Friendly", assetId = 0 },
	{ id = 3, name = "Serious", assetId = 0 },
	{ id = 4, name = "Smirk", assetId = 0 },
}
C.shirts = {
	{ id = 1, name = "White Tee", assetId = 0 },
	{ id = 2, name = "Black Tee", assetId = 0 },
	{ id = 3, name = "Hoodie", assetId = 0 },
	{ id = 4, name = "Button-Up", assetId = 0 },
}
C.pants = {
	{ id = 1, name = "Jeans", assetId = 0 },
	{ id = 2, name = "Khakis", assetId = 0 },
	{ id = 3, name = "Joggers", assetId = 0 },
	{ id = 4, name = "Shorts", assetId = 0 },
}

-- Roblox avatar scale limits (R15 classic).
C.build = {
	height = { min = 0.9, max = 1.05, default = 1.0 },
	width = { min = 0.7, max = 1.0, default = 0.9 },
}

return C
