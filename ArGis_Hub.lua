-- AEGIS · Auto Roll / Parry / Attack · Custom Settings | StarterPlayer > StarterPlayerScripts (LocalScript)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer

local camp = {
	name      = "AEGIS",
	tagline   = "AUTO DEFENSE",
	iconText  = "🛡",
	iconImage = "",
	accent    = Color3.fromRGB(120, 220, 150),
}

local L = {
	th = {
		title="AEGIS", active="ทำงาน", idle="ว่าง",
		roll="กลิ้ง", parry="ป้องกัน", attack="โจมตี",
		rollSub="คลิกขวา · พลาด 3%", parrySub="คลิกขวา · พลาด 3%",
		attackSub="ตีเมื่อศัตรูไม่ป้องกัน",
		listening="— กำลังเฝ้าดู —", idleStat="— ว่าง —", noChar="— ไม่มีตัวละคร —",
		skipSpawn="ข้าม: เพิ่งเกิด", skipCombat="ข้าม: ยังไม่ต่อสู้",
		missedRoll="พลาด (กลิ้ง): ", missedParry="พลาด (ป้องกัน): ",
		rolled="กลิ้งแล้ว: ", parried="ป้องกันแล้ว: ", attacked="โจมตี!: ",
		flashRoll="⚠  กลิ้ง  ⚠", flashParry="⚠  ป้องกัน  ⚠", flashAttack="⚔  โจมตี!  ⚔",
		anim="อนิเมชัน: ", lang="EN", hint="แตะเพื่อเปิด",
		settings="ตั้งค่า", back="ย้อนกลับ", reset="รีเซ็ต",
		setRange="ระยะตี", setSpeed="ดีเลย์ตี", setRMiss="พลาด(กลิ้ง)", setPMiss="พลาด(กัน)"
	},
	en = {
		title="AEGIS", active="active", idle="idle",
		roll="Roll", parry="Parry", attack="Attack",
		rollSub="Right-click · 3% miss", parrySub="Right-click · 3% miss",
		attackSub="Hit when enemy is open",
		listening="— listening —", idleStat="— idle —", noChar="— no character —",
		skipSpawn="skip: spawn-grace", skipCombat="skip: not-in-combat",
		missedRoll="missed (roll): ", missedParry="missed (parry): ",
		rolled="rolled: ", parried="parried: ", attacked="attacked!: ",
		flashRoll="⚠  ROLL  ⚠", flashParry="⚠  PARRY  ⚠", flashAttack="⚔  ATTACK!  ⚔",
		anim="anim: ", lang="TH", hint="tap to open",
		settings="Settings", back="Back", reset="Reset",
		setRange="Atk Range", setSpeed="Atk Speed", setRMiss="Roll Miss", setPMiss="Parry Miss"
	},
}
local lang = "th"
local T = L[lang]

local DEFAULTS = {
	attackRange = 13,
	attackCooldown = 0.38,
	rollMiss = 0.03,
	parryMiss = 0.03,
}

local config = {
	range=25, spawnGrace=2.5, burstWindow=8, bothMode="random",
	roll={enabled=false, missChance=DEFAULTS.rollMiss, cooldown=0.35},
	parry={enabled=false, missChance=DEFAULTS.parryMiss, cooldown=0.25},
	attack={enabled=false, cooldown=DEFAULTS.attackCooldown, range=DEFAULTS.attackRange},
	ignoreAnims={
		"idle","walk","run","sprint","jump","fall","freefall","land","swim",
		"climb","sit","crouch","emote","dance","wave","toolnone","tool",
		"r15","r6","movement","default","pose","preview","lobby","spawn",
		"intro",
	},
	defendKeywords={"roll", "dodge", "parry", "block", "guard", "evade", "deflect"},
	debug=true,
}

local C = {
	bg=Color3.fromRGB(14,14,18), bgLight=Color3.fromRGB(22,22,28),
	card=Color3.fromRGB(26,26,34), cardHover=Color3.fromRGB(34,34,44),
	border=Color3.fromRGB(45,45,58), text=Color3.fromRGB(230,230,240),
	textDim=Color3.fromRGB(120,120,140),
	roll=Color3.fromRGB(120,220,150), parry=Color3.fromRGB(150,180,255), attack=Color3.fromRGB(255,200,100),
	warn=Color3.fromRGB(255,200,100), off=Color3.fromRGB(50,50,62),
	icon=Color3.fromRGB(170,170,185), iconBorder=Color3.fromRGB(55,55,68),
}

local rollLast, parryLast, attackLast = 0, 0, 0
local rollLastMiss, parryLastMiss = 0, 0
local spawnTime = 0
local animHooks, animatorHooks = {}, {}
local incombatPrev = {}
local playerAnims = {}
local playerAnimConns = {}
local cardOpen = true
local ready = false
local settingsOpen = false

local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local old = playerGui:FindFirstChild("AutoRollGUI")
if old then old:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "AutoRollGUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 2147483647
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

task.spawn(function()
	while task.wait(2) do
		if gui.Parent ~= playerGui then gui.Parent = playerGui end
	end
end)

-- ═══ SPLASH ═══
local splash = Instance.new("Frame")
splash.Size = UDim2.new(1,0,1,0)
splash.BackgroundColor3 = C.bg
splash.BackgroundTransparency = 0
splash.BorderSizePixel = 0
splash.ZIndex = 200
splash.Parent = gui

local splashGrad = Instance.new("UIGradient")
splashGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(20,20,28)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(8,8,12)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(20,20,28)),
})
splashGrad.Rotation = 90
splashGrad.Parent = splash

local splashGlow = Instance.new("Frame")
splashGlow.Size = UDim2.new(0,220,0,220)
splashGlow.Position = UDim2.new(0.5,-110,0.5,-160)
splashGlow.BackgroundColor3 = camp.accent
splashGlow.BackgroundTransparency = 1
splashGlow.BorderSizePixel = 0
splashGlow.ZIndex = 201
splashGlow.Parent = splash
Instance.new("UICorner", splashGlow).CornerRadius = UDim.new(1,0)

local splashIconHolder = Instance.new("Frame")
splashIconHolder.Size = UDim2.new(0,140,0,140)
splashIconHolder.Position = UDim2.new(0.5,-70,0.5,-130)
splashIconHolder.BackgroundColor3 = C.bgLight
splashIconHolder.BackgroundTransparency = 0.2
splashIconHolder.BorderSizePixel = 0
splashIconHolder.ZIndex = 202
splashIconHolder.Parent = splash
Instance.new("UICorner", splashIconHolder).CornerRadius = UDim.new(0,24)

local splashIconStroke = Instance.new("UIStroke")
splashIconStroke.Color = camp.accent
splashIconStroke.Thickness = 2
splashIconStroke.Transparency = 0
splashIconStroke.Parent = splashIconHolder

local splashIcon
if camp.iconImage ~= "" then
	splashIcon = Instance.new("ImageLabel")
	splashIcon.Size = UDim2.new(1,-32,1,-32)
	splashIcon.Position = UDim2.new(0,16,0,16)
	splashIcon.BackgroundTransparency = 1
	splashIcon.Image = camp.iconImage
	splashIcon.ImageTransparency = 0
	splashIcon.ScaleType = Enum.ScaleType.Fit
else
	splashIcon = Instance.new("TextLabel")
	splashIcon.Size = UDim2.new(1,0,1,0)
	splashIcon.BackgroundTransparency = 1
	splashIcon.Text = camp.iconText
	splashIcon.TextColor3 = camp.accent
	splashIcon.Font = Enum.Font.GothamBlack
	splashIcon.TextSize = 72
	splashIcon.TextTransparency = 0
end
splashIcon.ZIndex = 203
splashIcon.Parent = splashIconHolder

local splashName = Instance.new("TextLabel")
splashName.Size = UDim2.new(1,-40,0,60)
splashName.Position = UDim2.new(0,20,0.5,40)
splashName.BackgroundTransparency = 1
splashName.Text = camp.name
splashName.TextColor3 = C.text
splashName.Font = Enum.Font.GothamBlack
splashName.TextSize = 46
splashName.TextTransparency = 0
splashName.ZIndex = 202
splashName.Parent = splash

local splashTag = Instance.new("TextLabel")
splashTag.Size = UDim2.new(1,-40,0,24)
splashTag.Position = UDim2.new(0,20,0.5,100)
splashTag.BackgroundTransparency = 1
splashTag.Text = camp.tagline
splashTag.TextColor3 = camp.accent
splashTag.Font = Enum.Font.GothamSemibold
splashTag.TextSize = 14
splashTag.TextTransparency = 0
splashTag.ZIndex = 202
splashTag.Parent = splash

local splashLine = Instance.new("Frame")
splashLine.Size = UDim2.new(0,160,0,2)
splashLine.Position = UDim2.new(0.5,-80,0.5,96)
splashLine.AnchorPoint = Vector2.new(0.5,0)
splashLine.BackgroundColor3 = camp.accent
splashLine.BackgroundTransparency = 0
splashLine.BorderSizePixel = 0
splashLine.ZIndex = 202
splashLine.Parent = splash

-- ═══ TOGGLE ICON ═══
local toggle = Instance.new("TextButton")
toggle.Size = UDim2.new(0, 50, 0, 50)
toggle.AnchorPoint = Vector2.new(1, 0)
toggle.Position = UDim2.new(1, -16, 0, 55)
toggle.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
toggle.BackgroundTransparency = 0
toggle.Text = (camp.iconImage ~= "") and "" or camp.iconText
toggle.TextColor3 = camp.accent
toggle.TextTransparency = 0
toggle.Font = Enum.Font.GothamBold
toggle.TextSize = 22
toggle.BorderSizePixel = 0
toggle.AutoButtonColor = false
toggle.ZIndex = 150
toggle.Parent = gui
Instance.new("UICorner", toggle).CornerRadius = UDim.new(0, 10)

local toggleStroke = Instance.new("UIStroke")
toggleStroke.Color = camp.accent
toggleStroke.Thickness = 1.5
toggleStroke.Transparency = 0
toggleStroke.Parent = toggle

if camp.iconImage ~= "" then
	local img = Instance.new("ImageLabel")
	img.Size = UDim2.new(1, -14, 1, -14)
	img.Position = UDim2.new(0, 7, 0, 7)
	img.BackgroundTransparency = 1
	img.Image = camp.iconImage
	img.ImageTransparency = 0
	img.ImageColor3 = camp.accent
	img.ScaleType = Enum.ScaleType.Fit
	img.ZIndex = 151
	img.Parent = toggle
	toggle._iconImg = img
end

local toggleActiveDot = Instance.new("Frame")
toggleActiveDot.Size = UDim2.new(0, 8, 0, 8)
toggleActiveDot.AnchorPoint = Vector2.new(1, 0)
toggleActiveDot.Position = UDim2.new(1, -4, 0, 4)
toggleActiveDot.BackgroundColor3 = C.off
toggleActiveDot.BackgroundTransparency = 0
toggleActiveDot.BorderSizePixel = 0
toggleActiveDot.ZIndex = 152
toggleActiveDot.Parent = toggle
Instance.new("UICorner", toggleActiveDot).CornerRadius = UDim.new(1, 0)

-- ═══ HINT ═══
local hint = Instance.new("Frame")
hint.Size = UDim2.new(0, 130, 0, 28)
hint.AnchorPoint = Vector2.new(1, 0)
hint.Position = UDim2.new(1, -72, 0, 66)
hint.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
hint.BackgroundTransparency = 0.15
hint.BorderSizePixel = 0
hint.ZIndex = 151
hint.Parent = gui
Instance.new("UICorner", hint).CornerRadius = UDim.new(0, 8)

local hintStroke = Instance.new("UIStroke")
hintStroke.Color = Color3.fromRGB(60, 60, 74)
hintStroke.Thickness = 1
hintStroke.Transparency = 0
hintStroke.Parent = hint

local hintLbl = Instance.new("TextLabel")
hintLbl.Size = UDim2.new(1, -20, 1, 0)
hintLbl.Position = UDim2.new(0, 8, 0, 0)
hintLbl.BackgroundTransparency = 1
hintLbl.Text = T.hint
hintLbl.TextColor3 = Color3.fromRGB(190, 190, 205)
hintLbl.Font = Enum.Font.Gotham
hintLbl.TextSize = 11
hintLbl.TextXAlignment = Enum.TextXAlignment.Center
hintLbl.TextTransparency = 0
hintLbl.ZIndex = 152
hintLbl.Parent = hint

local hintArrow = Instance.new("TextLabel")
hintArrow.Size = UDim2.new(0, 14, 1, 0)
hintArrow.Position = UDim2.new(1, -4, 0, 0)
hintArrow.BackgroundTransparency = 1
hintArrow.Text = "›"
hintArrow.TextColor3 = Color3.fromRGB(190, 190, 205)
hintArrow.Font = Enum.Font.GothamBold
hintArrow.TextSize = 16
hintArrow.TextTransparency = 0
hintArrow.ZIndex = 152
hintArrow.Parent = hint

-- ═══ CARD ═══
local card = Instance.new("Frame")
card.Size = UDim2.new(0,260,0,270)
card.AnchorPoint = Vector2.new(0,0.5)
card.Position = UDim2.new(0,-300,0.5,0)
card.BackgroundColor3 = C.bg
card.BackgroundTransparency = 0
card.BorderSizePixel = 0
card.ZIndex = 2
card.Parent = gui
Instance.new("UICorner", card).CornerRadius = UDim.new(0,12)

local cardStroke = Instance.new("UIStroke")
cardStroke.Color = C.border
cardStroke.Thickness = 1
cardStroke.Transparency = 0
cardStroke.Parent = card

local cardGrad = Instance.new("UIGradient")
cardGrad.Color = ColorSequence.new(C.bgLight, C.bg)
cardGrad.Rotation = 135
cardGrad.Parent = card

local header = Instance.new("Frame")
header.Size = UDim2.new(1,0,0,44)
header.BackgroundTransparency = 1
header.ZIndex = 3
header.Parent = card

local dot = Instance.new("Frame")
dot.Size = UDim2.new(0,8,0,8)
dot.Position = UDim2.new(0,16,0,18)
dot.BackgroundColor3 = C.off
dot.BorderSizePixel = 0
dot.ZIndex = 4
dot.Parent = header
Instance.new("UICorner", dot).CornerRadius = UDim.new(1,0)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1,-120,0,20)
title.Position = UDim2.new(0,30,0,12)
title.BackgroundTransparency = 1
title.Text = T.title
title.TextColor3 = C.text
title.Font = Enum.Font.GothamBold
title.TextSize = 14
title.TextXAlignment = Enum.TextXAlignment.Left
title.ZIndex = 4
title.Parent = header

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(1,-120,0,14)
subtitle.Position = UDim2.new(0,30,0,28)
subtitle.BackgroundTransparency = 1
subtitle.Text = T.idle
subtitle.TextColor3 = C.textDim
subtitle.Font = Enum.Font.Gotham
subtitle.TextSize = 10
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.ZIndex = 4
subtitle.Parent = header

local settingsBtn = Instance.new("TextButton")
settingsBtn.Size = UDim2.new(0,22,0,22)
settingsBtn.Position = UDim2.new(1,-80,0,11)
settingsBtn.BackgroundColor3 = C.bgLight
settingsBtn.Text = "⚙"
settingsBtn.TextColor3 = C.textDim
settingsBtn.Font = Enum.Font.GothamBold
settingsBtn.TextSize = 14
settingsBtn.BorderSizePixel = 0
settingsBtn.AutoButtonColor = false
settingsBtn.ZIndex = 4
settingsBtn.Parent = header
Instance.new("UICorner", settingsBtn).CornerRadius = UDim.new(0,6)

local setStroke = Instance.new("UIStroke")
setStroke.Color = C.border
setStroke.Thickness = 1
setStroke.Parent = settingsBtn

local langBtn = Instance.new("TextButton")
langBtn.Size = UDim2.new(0,40,0,22)
langBtn.Position = UDim2.new(1,-52,0,11)
langBtn.BackgroundColor3 = C.bgLight
langBtn.Text = T.lang
langBtn.TextColor3 = C.textDim
langBtn.Font = Enum.Font.GothamBold
langBtn.TextSize = 11
langBtn.BorderSizePixel = 0
langBtn.AutoButtonColor = false
langBtn.ZIndex = 4
langBtn.Parent = header
Instance.new("UICorner", langBtn).CornerRadius = UDim.new(0,6)

local langStroke = Instance.new("UIStroke")
langStroke.Color = C.border
langStroke.Thickness = 1
langStroke.Parent = langBtn

local divider = Instance.new("Frame")
divider.Size = UDim2.new(1,-32,0,1)
divider.Position = UDim2.new(0,16,0,44)
divider.BackgroundColor3 = C.border
divider.BorderSizePixel = 0
divider.ZIndex = 3
divider.Parent = card

-- ═══ MAIN MENU ═══
local mainMenu = Instance.new("Frame")
mainMenu.Size = UDim2.new(1,0,1,0)
mainMenu.BackgroundTransparency = 1
mainMenu.ZIndex = 3
mainMenu.Parent = card

local function makeToggleRow(yPos, label, accent, sub)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1,-32,0,50)
	row.Position = UDim2.new(0,16,0,yPos)
	row.BackgroundColor3 = C.card
	row.BorderSizePixel = 0
	row.ZIndex = 3
	row.Parent = mainMenu
	Instance.new("UICorner", row).CornerRadius = UDim.new(0,8)

	local rowStroke = Instance.new("UIStroke")
	rowStroke.Color = C.border
	rowStroke.Thickness = 1
	rowStroke.Parent = row

	local icon = Instance.new("Frame")
	icon.Size = UDim2.new(0,32,0,32)
	icon.Position = UDim2.new(0,10,0.5,-16)
	icon.BackgroundColor3 = C.bgLight
	icon.BorderSizePixel = 0
	icon.ZIndex = 4
	icon.Parent = row
	Instance.new("UICorner", icon).CornerRadius = UDim.new(0,8)

	local iconLbl = Instance.new("TextLabel")
	iconLbl.Size = UDim2.new(1,0,1,0)
	iconLbl.BackgroundTransparency = 1
	iconLbl.Text = label:sub(1,1)
	iconLbl.TextColor3 = accent
	iconLbl.Font = Enum.Font.GothamBold
	iconLbl.TextSize = 16
	iconLbl.ZIndex = 5
	iconLbl.Parent = icon

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1,-160,0,18)
	nameLbl.Position = UDim2.new(0,52,0,8)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = label
	nameLbl.TextColor3 = C.text
	nameLbl.Font = Enum.Font.GothamSemibold
	nameLbl.TextSize = 13
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.ZIndex = 4
	nameLbl.Parent = row

	local subLbl = Instance.new("TextLabel")
	subLbl.Size = UDim2.new(1,-160,0,14)
	subLbl.Position = UDim2.new(0,52,0,26)
	subLbl.BackgroundTransparency = 1
	subLbl.Text = sub
	subLbl.TextColor3 = C.textDim
	subLbl.Font = Enum.Font.Gotham
	subLbl.TextSize = 10
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.ZIndex = 4
	subLbl.Parent = row

	local track = Instance.new("Frame")
	track.Size = UDim2.new(0,44,0,24)
	track.Position = UDim2.new(1,-54,0.5,-12)
	track.BackgroundColor3 = C.off
	track.BorderSizePixel = 0
	track.ZIndex = 4
	track.Parent = row
	Instance.new("UICorner", track).CornerRadius = UDim.new(1,0)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0,18,0,18)
	knob.Position = UDim2.new(0,3,0.5,-9)
	knob.BackgroundColor3 = Color3.fromRGB(200,200,210)
	knob.BorderSizePixel = 0
	knob.ZIndex = 5
	knob.Parent = track
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1,0)

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1,0,1,0)
	btn.BackgroundTransparency = 1
	btn.Text = ""
	btn.ZIndex = 6
	btn.Parent = row

	return {
		row=row, rowStroke=rowStroke, track=track, knob=knob, btn=btn,
		icon=icon, iconLbl=iconLbl, nameLbl=nameLbl, subLbl=subLbl, accent=accent,
	}
end

local rollRow = makeToggleRow(58, T.roll, C.roll, T.rollSub)
local parryRow = makeToggleRow(114, T.parry, C.parry, T.parrySub)
local attackRow = makeToggleRow(170, T.attack, C.attack, T.attackSub)

local statusBar = Instance.new("Frame")
statusBar.Size = UDim2.new(1,-32,0,32)
statusBar.Position = UDim2.new(0,16,1,-42)
statusBar.BackgroundColor3 = C.bgLight
statusBar.BorderSizePixel = 0
statusBar.ZIndex = 3
statusBar.Parent = mainMenu
Instance.new("UICorner", statusBar).CornerRadius = UDim.new(0,8)

local statusLbl = Instance.new("TextLabel")
statusLbl.Size = UDim2.new(1,-16,1,0)
statusLbl.Position = UDim2.new(0,8,0,0)
statusLbl.BackgroundTransparency = 1
statusLbl.Text = T.listening
statusLbl.TextColor3 = C.textDim
statusLbl.Font = Enum.Font.Gotham
statusLbl.TextSize = 11
statusLbl.TextXAlignment = Enum.TextXAlignment.Left
statusLbl.TextTruncate = Enum.TextTruncate.AtEnd
statusLbl.ZIndex = 4
statusLbl.Parent = statusBar

local debugLbl = Instance.new("TextLabel")
debugLbl.Size = UDim2.new(1,-16,0,14)
debugLbl.Position = UDim2.new(0,8,0,4)
debugLbl.BackgroundTransparency = 1
debugLbl.Text = T.anim .. "—"
debugLbl.TextColor3 = Color3.fromRGB(80,110,150)
debugLbl.Font = Enum.Font.Code
debugLbl.TextSize = 9
debugLbl.TextXAlignment = Enum.TextXAlignment.Left
debugLbl.TextTruncate = Enum.TextTruncate.AtEnd
debugLbl.ZIndex = 4
debugLbl.Parent = statusBar

-- ═══ SETTINGS MENU ═══
local settingsMenu = Instance.new("Frame")
settingsMenu.Size = UDim2.new(1,0,1,0)
settingsMenu.BackgroundTransparency = 1
settingsMenu.ZIndex = 7
settingsMenu.Visible = false
settingsMenu.Parent = card

local function makeSettingRow(yPos, label, get, set, min, max, step, isPct)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1,-32,0,36)
	row.Position = UDim2.new(0,16,0,yPos)
	row.BackgroundColor3 = C.card
	row.BorderSizePixel = 0
	row.ZIndex = 8
	row.Parent = settingsMenu
	Instance.new("UICorner", row).CornerRadius = UDim.new(0,6)
	
	local rowStroke = Instance.new("UIStroke")
	rowStroke.Color = C.border
	rowStroke.Thickness = 1
	rowStroke.Parent = row

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1,-100,1,0)
	nameLbl.Position = UDim2.new(0,10,0,0)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = label
	nameLbl.TextColor3 = C.text
	nameLbl.Font = Enum.Font.GothamSemibold
	nameLbl.TextSize = 11
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.ZIndex = 9
	nameLbl.Parent = row

	local leftBtn = Instance.new("TextButton")
	leftBtn.Size = UDim2.new(0,20,0,20)
	leftBtn.Position = UDim2.new(1,-80,0.5,-10)
	leftBtn.BackgroundColor3 = C.bgLight
	leftBtn.Text = "<"
	leftBtn.TextColor3 = C.textDim
	leftBtn.Font = Enum.Font.GothamBold
	leftBtn.TextSize = 12
	leftBtn.BorderSizePixel = 0
	leftBtn.ZIndex = 9
	leftBtn.Parent = row
	Instance.new("UICorner", leftBtn).CornerRadius = UDim.new(0,4)

	local valLbl = Instance.new("TextLabel")
	valLbl.Size = UDim2.new(0,36,1,0)
	valLbl.Position = UDim2.new(1,-58,0,0)
	valLbl.BackgroundTransparency = 1
	valLbl.TextColor3 = C.text
	valLbl.Font = Enum.Font.Code
	valLbl.TextSize = 11
	valLbl.ZIndex = 9
	valLbl.Parent = row

	local rightBtn = Instance.new("TextButton")
	rightBtn.Size = UDim2.new(0,20,0,20)
	rightBtn.Position = UDim2.new(1,-20,0.5,-10)
	rightBtn.BackgroundColor3 = C.bgLight
	rightBtn.Text = ">"
	rightBtn.TextColor3 = C.textDim
	rightBtn.Font = Enum.Font.GothamBold
	rightBtn.TextSize = 12
	rightBtn.BorderSizePixel = 0
	rightBtn.ZIndex = 9
	rightBtn.Parent = row
	Instance.new("UICorner", rightBtn).CornerRadius = UDim.new(0,4)
	
	local function updateText()
		local v = get()
		if isPct then
			valLbl.Text = string.format("%d%%", math.floor(v * 100))
		else
			valLbl.Text = string.format("%.2f", v):gsub("%.?0+$", "")
		end
	end
	
	leftBtn.MouseButton1Click:Connect(function()
		local v = get() - step
		if v < min then v = max end
		set(v)
		updateText()
	end)
	rightBtn.MouseButton1Click:Connect(function()
		local v = get() + step
		if v > max then v = min end
		set(v)
		updateText()
	end)
	
	updateText()
	return {row=row, nameLbl=nameLbl, updateText=updateText}
end

local setRangeRow = makeSettingRow(10, T.setRange, 
	function() return config.attack.range end, 
	function(v) config.attack.range = v end, 
	5, 30, 1, false)
	
local setSpeedRow = makeSettingRow(54, T.setSpeed, 
	function() return config.attack.cooldown end, 
	function(v) config.attack.cooldown = v end, 
	0.1, 1.0, 0.02, false)

local setRMissRow = makeSettingRow(98, T.setRMiss, 
	function() return config.roll.missChance end, 
	function(v) config.roll.missChance = v end, 
	0, 0.5, 0.01, true)

local setPMissRow = makeSettingRow(142, T.setPMiss, 
	function() return config.parry.missChance end, 
	function(v) config.parry.missChance = v end, 
	0, 0.5, 0.01, true)

local backBtn = Instance.new("TextButton")
backBtn.Size = UDim2.new(1,-32,0,28)
backBtn.Position = UDim2.new(0,16,1,-42)
backBtn.BackgroundColor3 = C.bgLight
backBtn.Text = T.back
backBtn.TextColor3 = C.text
backBtn.Font = Enum.Font.GothamBold
backBtn.TextSize = 11
backBtn.BorderSizePixel = 0
backBtn.ZIndex = 8
backBtn.Parent = settingsMenu
Instance.new("UICorner", backBtn).CornerRadius = UDim.new(0,6)

local resetBtn = Instance.new("TextButton")
resetBtn.Size = UDim2.new(1,-32,0,28)
resetBtn.Position = UDim2.new(0,16,1,-76)
resetBtn.BackgroundColor3 = C.bgLight
resetBtn.Text = T.reset
resetBtn.TextColor3 = C.warn
resetBtn.Font = Enum.Font.GothamBold
resetBtn.TextSize = 11
resetBtn.BorderSizePixel = 0
resetBtn.ZIndex = 8
resetBtn.Parent = settingsMenu
Instance.new("UICorner", resetBtn).CornerRadius = UDim.new(0,6)

resetBtn.MouseButton1Click:Connect(function()
	config.attack.range = DEFAULTS.attackRange
	config.attack.cooldown = DEFAULTS.attackCooldown
	config.roll.missChance = DEFAULTS.rollMiss
	config.parry.missChance = DEFAULTS.parryMiss
	setRangeRow.updateText()
	setSpeedRow.updateText()
	setRMissRow.updateText()
	setPMissRow.updateText()
end)

local function toggleSettings()
	settingsOpen = not settingsOpen
	if settingsOpen then
		mainMenu.Visible = false
		settingsMenu.Visible = true
		title.Text = T.settings
		subtitle.Text = "Custom"
	else
		mainMenu.Visible = true
		settingsMenu.Visible = false
		title.Text = T.title
		subtitle.Text = (config.roll.enabled or config.parry.enabled or config.attack.enabled) and T.active or T.idle
	end
end

settingsBtn.MouseButton1Click:Connect(toggleSettings)
backBtn.MouseButton1Click:Connect(toggleSettings)

-- ═══ WARN EFFECT ═══
local warn = Instance.new("Frame")
warn.Size = UDim2.new(1,0,1,0)
warn.BackgroundColor3 = Color3.fromRGB(255,40,40)
warn.BackgroundTransparency = 1
warn.BorderSizePixel = 0
warn.ZIndex = 99
warn.Parent = gui

local warnLbl = Instance.new("TextLabel")
warnLbl.Size = UDim2.new(0,500,0,70)
warnLbl.Position = UDim2.new(0.5,-250,0.12,0)
warnLbl.BackgroundTransparency = 1
warnLbl.Text = ""
warnLbl.TextColor3 = Color3.fromRGB(255,255,255)
warnLbl.TextStrokeTransparency = 0
warnLbl.TextStrokeColor3 = Color3.fromRGB(0,0,0)
warnLbl.Font = Enum.Font.GothamBlack
warnLbl.TextSize = 42
warnLbl.TextTransparency = 1
warnLbl.TextStrokeTransparency = 1
warnLbl.ZIndex = 100
warnLbl.Parent = gui

local function flashWarn(text, color)
	warnLbl.Text = text
	warn.BackgroundColor3 = color or Color3.fromRGB(255,40,40)
	warn.BackgroundTransparency = 0.82
	warnLbl.TextTransparency = 0
	warnLbl.TextStrokeTransparency = 0
	TweenService:Create(warn, TweenInfo.new(0.35), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(warnLbl, TweenInfo.new(0.35), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
end

local function setStatus(text, color)
	statusLbl.Text = text
	TweenService:Create(statusLbl, TweenInfo.new(0.15), { TextColor3 = color or C.textDim }):Play()
end

local function animateToggle(rowData, on)
	local accent = on and rowData.accent or C.off
	local knobPos = on and UDim2.new(0,23,0.5,-9) or UDim2.new(0,3,0.5,-9)
	TweenService:Create(rowData.track, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { BackgroundColor3 = accent }):Play()
	TweenService:Create(rowData.knob, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
		Position = knobPos,
		BackgroundColor3 = on and Color3.fromRGB(255,255,255) or Color3.fromRGB(200,200,210),
	}):Play()
	TweenService:Create(rowData.rowStroke, TweenInfo.new(0.2), { Color = on and accent or C.border }):Play()
end

local function updateUI()
	animateToggle(rollRow, config.roll.enabled)
	animateToggle(parryRow, config.parry.enabled)
	animateToggle(attackRow, config.attack.enabled)
	local any = config.roll.enabled or config.parry.enabled or config.attack.enabled
	TweenService:Create(dot, TweenInfo.new(0.2), { BackgroundColor3 = any and C.roll or C.off }):Play()
	TweenService:Create(toggleActiveDot, TweenInfo.new(0.2), { BackgroundColor3 = any and C.roll or C.off }):Play()
	TweenService:Create(cardStroke, TweenInfo.new(0.2), { Color = any and C.roll or C.border }):Play()
	if not settingsOpen then
		subtitle.Text = any and T.active or T.idle
		subtitle.TextColor3 = any and C.roll or C.textDim
	end
end

local function updateLanguage()
	T = L[lang]
	if not settingsOpen then
		title.Text = T.title
		subtitle.Text = (config.roll.enabled or config.parry.enabled or config.attack.enabled) and T.active or T.idle
	else
		title.Text = T.settings
	end
	rollRow.nameLbl.Text = T.roll
	rollRow.subLbl.Text = T.rollSub
	rollRow.iconLbl.Text = T.roll:sub(1,1)
	parryRow.nameLbl.Text = T.parry
	parryRow.subLbl.Text = T.parrySub
	parryRow.iconLbl.Text = T.parry:sub(1,1)
	attackRow.nameLbl.Text = T.attack
	attackRow.subLbl.Text = T.attackSub
	attackRow.iconLbl.Text = T.attack:sub(1,1)
	
	setRangeRow.nameLbl.Text = T.setRange
	setSpeedRow.nameLbl.Text = T.setSpeed
	setRMissRow.nameLbl.Text = T.setRMiss
	setPMissRow.nameLbl.Text = T.setPMiss
	backBtn.Text = T.back
	resetBtn.Text = T.reset

	langBtn.Text = T.lang
	hintLbl.Text = T.hint
	if not (config.roll.enabled or config.parry.enabled or config.attack.enabled) then
		setStatus(T.idleStat, C.textDim)
	end
end

langBtn.MouseButton1Click:Connect(function()
	lang = (lang == "th") and "en" or "th"
	updateLanguage()
end)
rollRow.btn.MouseButton1Click:Connect(function()
	config.roll.enabled = not config.roll.enabled
	updateUI()
end)
parryRow.btn.MouseButton1Click:Connect(function()
	config.parry.enabled = not config.parry.enabled
	updateUI()
end)
attackRow.btn.MouseButton1Click:Connect(function()
	config.attack.enabled = not config.attack.enabled
	updateUI()
end)

local function addHover(rowData)
	rowData.btn.MouseEnter:Connect(function()
		TweenService:Create(rowData.row, TweenInfo.new(0.15), { BackgroundColor3 = C.cardHover }):Play()
	end)
	rowData.btn.MouseLeave:Connect(function()
		TweenService:Create(rowData.row, TweenInfo.new(0.15), { BackgroundColor3 = C.card }):Play()
	end)
end
addHover(rollRow)
addHover(parryRow)
addHover(attackRow)

-- drag
local dragging, dragStart, startPos
card.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = i.Position
		startPos = card.Position
	end
end)
UserInputService.InputChanged:Connect(function(i)
	if not dragging then return end
	if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
		local d = i.Position - dragStart
		card.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging = false
	end
end)

local function hideHint()
	TweenService:Create(hint, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(hintStroke, TweenInfo.new(0.3), { Transparency = 1 }):Play()
	TweenService:Create(hintLbl, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
	TweenService:Create(hintArrow, TweenInfo.new(0.3), { TextTransparency = 1 }):Play()
end

local function toggleCard()
	if not ready then return end
	hideHint()
	cardOpen = not cardOpen
	local target = cardOpen and UDim2.new(0,20,0.5,0) or UDim2.new(0,-300,0.5,0)
	TweenService:Create(card, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = target,
	}):Play()
	TweenService:Create(toggle, TweenInfo.new(0.12, Enum.EasingStyle.Back), { Size = UDim2.new(0,56,0,56) }):Play()
	task.delay(0.12, function()
		TweenService:Create(toggle, TweenInfo.new(0.15, Enum.EasingStyle.Quad), { Size = UDim2.new(0,50,0,50) }):Play()
	end)
end

toggle.Activated:Connect(toggleCard)

-- ═══ LOGIC ═══
local function getRoot(c) return c and c:FindFirstChild("HumanoidRootPart") end
local function getHum(c) return c and c:FindFirstChildOfClass("Humanoid") end

local function inCombat()
	local myChar = LocalPlayer.Character
	if myChar and myChar:GetAttribute("Incombat") ~= nil then return true end
	if LocalPlayer:GetAttribute("Arena") ~= nil and myChar ~= nil then return true end
	return false
end

local function canAct()
	if tick() - spawnTime < config.spawnGrace then return false, "spawn" end
	if not inCombat() then return false, "combat" end
	return true
end

local function rollMiss(cfg, which)
	local now = tick()
	local ref = which == "roll" and rollLastMiss or parryLastMiss
	if now - ref < config.burstWindow then return false end
	if math.random() < cfg.missChance then
		if which == "roll" then rollLastMiss = now else parryLastMiss = now end
		return true
	end
	return false
end

local function clickAt(targetPos, isRight)
	local button = isRight and 1 or 0
	local cam = workspace.CurrentCamera
	local screenPos, onScreen = cam:WorldToViewportPoint(targetPos)
	
	if not onScreen then
		local vp = cam.ViewportSize
		screenPos = Vector3.new(vp.X/2, vp.Y/2, 0)
	end
	
	task.spawn(function()
		task.wait(math.random(2, 8) / 100)
		VirtualInputManager:SendMouseButtonEvent(math.floor(screenPos.X), math.floor(screenPos.Y), button, true, game, 0)
		task.wait(0.03)
		VirtualInputManager:SendMouseButtonEvent(math.floor(screenPos.X), math.floor(screenPos.Y), button, false, game, 0)
	end)
end

local function fireRoll(reason)
	local ok, why = canAct()
	if not ok then
		if config.debug then setStatus(why == "spawn" and T.skipSpawn or T.skipCombat, C.textDim) end
		return false
	end
	if tick() - rollLast < config.roll.cooldown then return false end
	rollLast = tick()
	if rollMiss(config.roll, "roll") then
		setStatus(T.missedRoll .. tostring(reason or "?"), C.warn)
		return true
	end
	clickAt(workspace.CurrentCamera.CFrame.LookVector * 10 + workspace.CurrentCamera.CFrame.Position, true)
	setStatus(T.rolled .. tostring(reason or "?"), C.roll)
	flashWarn(T.flashRoll, Color3.fromRGB(255,40,40))
	return true
end

local function fireParry(reason)
	local ok, why = canAct()
	if not ok then
		if config.debug then setStatus(why == "spawn" and T.skipSpawn or T.skipCombat, C.textDim) end
		return false
	end
	if tick() - parryLast < config.parry.cooldown then return false end
	parryLast = tick()
	if rollMiss(config.parry, "parry") then
		setStatus(T.missedParry .. tostring(reason or "?"), C.warn)
		return true
	end
	clickAt(workspace.CurrentCamera.CFrame.LookVector * 10 + workspace.CurrentCamera.CFrame.Position, true)
	setStatus(T.parried .. tostring(reason or "?"), C.parry)
	flashWarn(T.flashParry, Color3.fromRGB(255,40,40))
	return true
end

local function fireAttack(targetRoot)
	local ok = canAct()
	if not ok then return false end
	if tick() - attackLast < config.attack.cooldown then return false end
	attackLast = tick()
	
	if targetRoot then
		clickAt(targetRoot.Position, false)
	else
		clickAt(workspace.CurrentCamera.CFrame.LookVector * 10 + workspace.CurrentCamera.CFrame.Position, false)
	end
	
	setStatus(T.attacked .. "Auto", C.attack)
	flashWarn(T.flashAttack, Color3.fromRGB(255,200,100))
	return true
end

local function onAttack(reason)
	local r, p = config.roll.enabled, config.parry.enabled
	if not r and not p then return end
	if r and not p then fireRoll(reason); return end
	if p and not r then fireParry(reason); return end
	if r and p then
		if math.random() < 0.5 then fireRoll(reason) else fireParry(reason) end
	end
end

local function isIgnoredAnim(name)
	local lower = string.lower(name)
	for _, kw in ipairs(config.ignoreAnims) do
		if string.find(lower, kw, 1, true) then return true end
	end
	return false
end

local function hookAnimator(player, animator)
	if animatorHooks[player] == animator then return end
	animatorHooks[player] = animator
	if animHooks[player] then
		for _, c in ipairs(animHooks[player]) do c:Disconnect() end
	end
	animHooks[player] = {}
	
	local conn = animator.AnimationPlayed:Connect(function(track)
		local animName = track.Animation and track.Animation.Name or "?"
		playerAnims[player] = animName
		
		if playerAnimConns[player] then playerAnimConns[player]:Disconnect() end
		playerAnimConns[player] = track.Stopped:Connect(function()
			if playerAnims[player] == animName then playerAnims[player] = nil end
		end)

		if not (config.roll.enabled or config.parry.enabled) then return end
		if player == LocalPlayer then return end
		local char = player.Character
		if not char then return end
		local myChar = LocalPlayer.Character
		if not myChar then return end
		local myRoot = getRoot(myChar)
		local theirRoot = getRoot(char)
		local theirHum = getHum(char)
		if not myRoot or not theirRoot or not theirHum then return end
		if theirHum.Health <= 0 then return end
		
		local dist = (theirRoot.Position - myRoot.Position).Magnitude
		if dist > config.range then return end

		local toMe = (myRoot.Position - theirRoot.Position) * Vector3.new(1,0,1)
		if toMe.Magnitude < 0.01 then return end
		toMe = toMe.Unit
		local facing = theirRoot.CFrame.LookVector * Vector3.new(1,0,1)
		facing = facing.Magnitude > 0.01 and facing.Unit or Vector3.new(0,0,-1)
		if facing:Dot(toMe) < 0.2 then return end

		if config.debug then
			debugLbl.Text = T.anim .. animName .. "  (" .. player.Name .. ")"
		end
		if isIgnoredAnim(animName) then return end
		onAttack(animName)
	end)
	table.insert(animHooks[player], conn)
end

local function watchPlayer(player)
	if player == LocalPlayer then return end
	local function attach(char)
		if not char then return end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		local animator = hum:FindFirstChildOfClass("Animator")
		if animator then
			hookAnimator(player, animator)
		else
			hum.ChildAdded:Connect(function(c)
				if c:IsA("Animator") then hookAnimator(player, c) end
			end)
		end
	end
	if player.Character then attach(player.Character) end
	player.CharacterAdded:Connect(attach)
end

for _, p in ipairs(Players:GetPlayers()) do task.spawn(watchPlayer, p) end
Players.PlayerAdded:Connect(watchPlayer)
Players.PlayerRemoving:Connect(function(p) playerAnims[p] = nil end)

local function onChar() spawnTime = tick() end
LocalPlayer.CharacterAdded:Connect(onChar)
if LocalPlayer.Character then spawnTime = tick() end

RunService.Heartbeat:Connect(function()
	if not (config.roll.enabled or config.parry.enabled or config.attack.enabled) then
		setStatus(T.idleStat, C.textDim)
		return
	end
	local myChar = LocalPlayer.Character
	local myRoot = getRoot(myChar)
	if not myRoot then
		setStatus(T.noChar, C.textDim)
		return
	end
	
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			local char = p.Character
			if char then
				local hum = getHum(char)
				local root = getRoot(char)
				if hum and root and hum.Health > 0 then
					local dist = (root.Position - myRoot.Position).Magnitude
					
					-- ⚔️ AUTO ATTACK
					if config.attack.enabled and dist <= config.attack.range then
						local currentAnim = playerAnims[p]
						local isDefending = false
						if currentAnim then
							local lower = string.lower(currentAnim)
							for _, kw in ipairs(config.defendKeywords) do
								if string.find(lower, kw, 1, true) then
									isDefending = true
									break
								end
							end
						end
						
						if not isDefending then
							fireAttack(root)
						end
					end
					
					-- 🛡️ AUTO DEF
					if (config.roll.enabled or config.parry.enabled) and dist <= config.range then
						local incombatNow = char:GetAttribute("Incombat") ~= nil
						local prev = incombatPrev[p]
						incombatPrev[p] = incombatNow
						if incombatNow and not prev then
							local toMe = (myRoot.Position - root.Position) * Vector3.new(1,0,1)
							if toMe.Magnitude > 0.01 then
								local facing = root.CFrame.LookVector * Vector3.new(1,0,1)
								facing = facing.Magnitude > 0.01 and facing.Unit or Vector3.new(0,0,-1)
								if facing:Dot(toMe.Unit) > 0.2 then
									onAttack("combat@" .. p.Name)
								end
							end
						end
					end
				end
			end
		end
	end
end)

updateUI()
updateLanguage()

-- ═══ ENTRY ═══
task.spawn(function()
	task.wait(0.2)
	TweenService:Create(card, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Position = UDim2.new(0, 20, 0.5, 0)
	}):Play()
end)

task.spawn(function()
	task.wait(2)
	local tweenInfo = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(splash, tweenInfo, {BackgroundTransparency = 1}):Play()
	TweenService:Create(splashIconHolder, tweenInfo, {BackgroundTransparency = 1}):Play()
	TweenService:Create(splashIconStroke, tweenInfo, {Transparency = 1}):Play()
	if splashIcon:IsA("TextLabel") then
		TweenService:Create(splashIcon, tweenInfo, {TextTransparency = 1}):Play()
	else
		TweenService:Create(splashIcon, tweenInfo, {ImageTransparency = 1}):Play()
	end
	TweenService:Create(splashName, tweenInfo, {TextTransparency = 1}):Play()
	TweenService:Create(splashTag, tweenInfo, {TextTransparency = 1}):Play()
	TweenService:Create(splashLine, tweenInfo, {BackgroundTransparency = 1}):Play()
	task.wait(0.5)
	splash:Destroy()
end)

task.spawn(function()
	task.wait(10)
	hideHint()
end)

task.wait(0.5)
ready = true