-- LocalScript: Sandi masuk + expired, lalu menu Auto TP (poin1, poin2, salju, Tes) + View See + Speed
-- Simpan di StarterPlayer > StarterPlayerScripts
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ================= SANDI & EXPIRED =================
local PASSWORD = "KHUSUSGRUBSCRIPTCOMUNITTY"
-- Expired: 21 Desember 2026 pukul 01.00 WIB (UTC+7) = 20 Desember 2026 pukul 18.00 UTC
local EXPIRE_UNIX = 1797789600

local function isExpired()
	return os.time() >= EXPIRE_UNIX
end

-- ================= PENGATURAN =================
local STEP_DELAY = 0.5                       -- jeda antar teleport (detik)
local MAX_TRIES = 5                          -- jumlah cek sebelum item dianggap selesai (5 x 0.5 = 2.5 detik)
local VIEW_KEYWORDS = { "gold", "emas" }     -- item yang selalu dilihat pemain saat View See ON
local SPEEDS = { 1, 2, 3, 4, 5, 7, 10, 12, 15, 20 } -- urutan kecepatan (1 = normal)

-- Warna
local RED     = Color3.fromRGB(170, 40, 40)   -- auto TP OFF
local GREEN   = Color3.fromRGB(40, 160, 60)   -- auto TP ON
local BLUE    = Color3.fromRGB(50, 90, 160)   -- manual OFF / speed
local BLUE_ON = Color3.fromRGB(80, 140, 230)  -- manual ON

-- Konfigurasi toggle (urutan tampil di menu)
-- keywords: nama item yang dicari. Cocok jika nama item MENGANDUNG salah satu kata ini
-- (tidak peka huruf besar/kecil, spasi dan simbol diabaikan)
local CONFIG = {
	{ key = "Gold",    label = "poin1",       keywords = { "gold", "emas" },        manual = false },
	{ key = "Emerald", label = "poin2",       keywords = { "emerald", "zamrud" },   manual = false },
	{ key = "Snow",    label = "salju",       keywords = { "snoworb", "salju" },    manual = false },
	{ key = "Tes",     label = "Auto TP Tes", keywords = { "spawnlocation" },       manual = false },
	{ key = "ViewSee", label = "View See",    keywords = nil,                       manual = true },
}

-- Urutan prioritas teleport jika beberapa toggle ON
local PRIORITY = { "Emerald", "Gold", "Snow", "Tes" }

-- ================= STATUS =================
local states = {}
local keywordsByKey = {}
for _, c in ipairs(CONFIG) do
	states[c.key] = false
	keywordsByKey[c.key] = c.keywords
end

local visited = setmetatable({}, { __mode = "k" }) -- item yang sudah selesai didatangi
local tries = setmetatable({}, { __mode = "k" })   -- jumlah percobaan per item

local speedIndex = 1
local baseWalkSpeed = 16

-- ================= FUNGSI =================
-- Ubah nama jadi huruf kecil dan buang simbol/spasi, supaya "Gold ", "gold", "GOLD" dianggap sama
local function normalize(s)
	return (string.lower(s):gsub("[^%w]", ""))
end

-- Cek apakah nama item mengandung salah satu kata kunci
local function matchesAny(objName, keywords)
	if not keywords then return false end
	local n = normalize(objName)
	for _, kw in ipairs(keywords) do
		if string.find(n, normalize(kw), 1, true) then
			return true
		end
	end
	return false
end

-- Cari item terdekat yang cocok (ignoreVisited = true untuk View See)
local function findNearest(keywords, ignoreVisited)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root or not keywords then return nil end

	local best, bestDist = nil, math.huge

	for _, obj in ipairs(workspace:GetDescendants()) do
		if (obj:IsA("BasePart") or obj:IsA("Model"))
			and matchesAny(obj.Name, keywords)
			and (ignoreVisited or not visited[obj])
			and not obj:IsDescendantOf(char) then

			local dist = (obj:GetPivot().Position - root.Position).Magnitude
			if dist < bestDist then
				best, bestDist = obj, dist
			end
		end
	end

	return best
end

-- Teleport karakter ke item
local function teleportTo(obj)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if root then
		root.CFrame = obj:GetPivot() * CFrame.new(0, 3, 0)
	end
end

local function getHumanoid()
	local char = player.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local function captureBaseSpeed(char)
	local hum = char:WaitForChild("Humanoid")
	baseWalkSpeed = hum.WalkSpeed
end

player.CharacterAdded:Connect(captureBaseSpeed)
if player.Character then
	task.spawn(captureBaseSpeed, player.Character)
end

-- ================= VIEW SEE =================
-- Badan pemain diputar menghadap item Gold terdekat, dan kamera mengikuti arah itu.
-- Kamera tetap di mode normal supaya kontrol mouse/joystick tetap berfungsi.
local function setViewSee(on)
	local hum = getHumanoid()
	if hum then
		hum.AutoRotate = not on
	end
end

-- ================= MENU UTAMA =================
local function initMain()
	-- Loop auto TP
	task.spawn(function()
		while true do
			task.wait(STEP_DELAY)
			for _, key in ipairs(PRIORITY) do
				if states[key] then
					local item = findNearest(keywordsByKey[key], false)
					if item then
						teleportTo(item)

						tries[item] = (tries[item] or 0) + 1
						if tries[item] >= MAX_TRIES then
							visited[item] = true -- item tidak hilang setelah disentuh, lewati
						end
						break
					end
				end
			end
		end
	end)

	-- View See
	RunService.RenderStepped:Connect(function()
		if not states.ViewSee then return end

		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local hum = getHumanoid()
		if not root then return end

		-- Pastikan badan tidak ikut diputar otomatis oleh game
		if hum and hum.AutoRotate then
			hum.AutoRotate = false
		end

		local item = findNearest(VIEW_KEYWORDS, true)
		if not item then return end

		local itemPos = item:GetPivot().Position
		local flat = Vector3.new(itemPos.X, root.Position.Y, itemPos.Z)
		if (flat - root.Position).Magnitude > 0.1 then
			root.CFrame = CFrame.lookAt(root.Position, flat)
		end
	end)

	-- Speed
	RunService.Heartbeat:Connect(function()
		local mult = SPEEDS[speedIndex]
		if mult == 1 then return end
		local hum = getHumanoid()
		local want = baseWalkSpeed * mult
		if hum and hum.WalkSpeed ~= want then
			hum.WalkSpeed = want -- jaga supaya tidak di-reset game
		end
	end)

	-- ================= UI =================
	local gui = Instance.new("ScreenGui")
	gui.Name = "AutoTPMenu"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	-- Tombol buka/tutup menu
	local openBtn = Instance.new("TextButton")
	openBtn.Size = UDim2.fromOffset(110, 30)
	openBtn.Position = UDim2.fromOffset(10, 10)
	openBtn.Text = "Menu"
	openBtn.Font = Enum.Font.GothamBold
	openBtn.TextSize = 12
	openBtn.TextColor3 = Color3.new(1, 1, 1)
	openBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 70)
	openBtn.Parent = gui

	-- Panel utama (kecil, bisa digeser lewat header)
	local main = Instance.new("Frame")
	main.Size = UDim2.fromOffset(200, 280)
	main.Position = UDim2.fromOffset(10, 48)
	main.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	main.BorderSizePixel = 0
	main.Visible = true
	main.Parent = gui

	-- Header untuk menggeser menu
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 26)
	header.BackgroundColor3 = Color3.fromRGB(45, 45, 60)
	header.BorderSizePixel = 0
	header.Parent = main

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -10, 1, 0)
	title.Position = UDim2.fromOffset(8, 0)
	title.BackgroundTransparency = 1
	title.Text = "Auto TP Menu (geser di sini)"
	title.Font = Enum.Font.GothamBold
	title.TextSize = 11
	title.TextColor3 = Color3.new(1, 1, 1)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Parent = header

	-- Area daftar tombol (bisa di-scroll)
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, 0, 1, -26 - 76)
	scroll.Position = UDim2.fromOffset(0, 26)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 4
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = main

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll

	local padding = Instance.new("UIPadding")
	padding.PaddingTop = UDim.new(0, 6)
	padding.PaddingBottom = UDim.new(0, 6)
	padding.PaddingLeft = UDim.new(0, 8)
	padding.PaddingRight = UDim.new(0, 8)
	padding.Parent = scroll

	-- Buat tombol toggle
	local function makeToggle(order, key, label, offColor, onColor, onChange)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, 0, 0, 32)
		btn.LayoutOrder = order
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.TextColor3 = Color3.new(1, 1, 1)
		btn.Text = label .. ": OFF"
		btn.BackgroundColor3 = offColor
		btn.Parent = scroll

		btn.MouseButton1Click:Connect(function()
			states[key] = not states[key]
			btn.Text = label .. (states[key] and ": ON" or ": OFF")
			btn.BackgroundColor3 = states[key] and onColor or offColor
			if onChange then
				onChange(states[key])
			end
		end)
	end

	for i, c in ipairs(CONFIG) do
		if c.manual then
			makeToggle(i, c.key, c.label, BLUE, BLUE_ON, c.key == "ViewSee" and setViewSee or nil)
		else
			makeToggle(i, c.key, c.label, RED, GREEN, nil)
		end
	end

	-- Tombol speed (klik untuk pindah ke kecepatan berikutnya, lalu kembali ke normal)
	local speedBtn = Instance.new("TextButton")
	speedBtn.Size = UDim2.new(1, 0, 0, 32)
	speedBtn.LayoutOrder = #CONFIG + 1
	speedBtn.Font = Enum.Font.GothamBold
	speedBtn.TextSize = 12
	speedBtn.TextColor3 = Color3.new(1, 1, 1)
	speedBtn.Text = "Speed: Normal"
	speedBtn.BackgroundColor3 = BLUE
	speedBtn.Parent = scroll

	speedBtn.MouseButton1Click:Connect(function()
		speedIndex = speedIndex % #SPEEDS + 1
		local mult = SPEEDS[speedIndex]
		speedBtn.Text = "Speed: " .. (mult == 1 and "Normal" or (mult .. "x"))
		local hum = getHumanoid()
		if hum then
			hum.WalkSpeed = baseWalkSpeed * mult
		end
	end)

	-- Catatan di bagian bawah menu
	local note = Instance.new("TextLabel")
	note.Size = UDim2.new(1, -16, 0, 70)
	note.Position = UDim2.new(0, 8, 1, -74)
	note.BackgroundTransparency = 1
	note.Font = Enum.Font.Gotham
	note.TextSize = 11
	note.TextWrapped = true
	note.TextColor3 = Color3.fromRGB(220, 220, 220)
	note.TextXAlignment = Enum.TextXAlignment.Left
	note.TextYAlignment = Enum.TextYAlignment.Top
	note.Text = "Gunakan salah satu yang berwarna merah atau yang berwarna biru\n\nMerah: auto tp\nBiru buat: manual"
	note.Parent = main

	-- ================= GESER MENU =================
	local dragging = false
	local dragStart = nil
	local startPos = nil

	header.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = main.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
			or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			main.Position = UDim2.new(
				startPos.X.Scale, startPos.X.Offset + delta.X,
				startPos.Y.Scale, startPos.Y.Offset + delta.Y
			)
		end
	end)

	openBtn.MouseButton1Click:Connect(function()
		main.Visible = not main.Visible
	end)
end

-- ================= LAYAR SANDI =================
local function buildPasswordScreen(onSuccess)
	local gui = Instance.new("ScreenGui")
	gui.Name = "PasswordGui"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	local box = Instance.new("Frame")
	box.Size = UDim2.fromOffset(260, 170)
	box.AnchorPoint = Vector2.new(0.5, 0.5)
	box.Position = UDim2.new(0.5, 0, 0.5, 0)
	box.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	box.BorderSizePixel = 0
	box.Parent = gui

	local heading = Instance.new("TextLabel")
	heading.Size = UDim2.new(1, -20, 0, 30)
	heading.Position = UDim2.fromOffset(10, 8)
	heading.BackgroundTransparency = 1
	heading.Text = "Masukkan Sandi"
	heading.Font = Enum.Font.GothamBold
	heading.TextSize = 15
	heading.TextColor3 = Color3.new(1, 1, 1)
	heading.Parent = box

	local input = Instance.new("TextBox")
	input.Size = UDim2.new(1, -20, 0, 36)
	input.Position = UDim2.fromOffset(10, 44)
	input.PlaceholderText = "Sandi..."
	input.Text = ""
	input.ClearTextOnFocus = false
	input.Font = Enum.Font.Gotham
	input.TextSize = 13
	input.TextColor3 = Color3.new(1, 1, 1)
	input.BackgroundColor3 = Color3.fromRGB(45, 45, 45)
	input.Parent = box

	-- Tombol Batal (tutup layar sandi tanpa masuk)
	local cancelBtn = Instance.new("TextButton")
	cancelBtn.Size = UDim2.new(0.5, -15, 0, 34)
	cancelBtn.Position = UDim2.fromOffset(10, 90)
	cancelBtn.Text = "Batal"
	cancelBtn.Font = Enum.Font.GothamBold
	cancelBtn.TextSize = 13
	cancelBtn.TextColor3 = Color3.new(1, 1, 1)
	cancelBtn.BackgroundColor3 = RED
	cancelBtn.Parent = box

	-- Tombol OK (cek sandi)
	local submit = Instance.new("TextButton")
	submit.Size = UDim2.new(0.5, -15, 0, 34)
	submit.Position = UDim2.new(0.5, 5, 0, 90)
	submit.Text = "OK"
	submit.Font = Enum.Font.GothamBold
	submit.TextSize = 13
	submit.TextColor3 = Color3.new(1, 1, 1)
	submit.BackgroundColor3 = BLUE
	submit.Parent = box

	cancelBtn.MouseButton1Click:Connect(function()
		gui:Destroy()
	end)

	local msg = Instance.new("TextLabel")
	msg.Size = UDim2.new(1, -20, 0, 22)
	msg.Position = UDim2.fromOffset(10, 132)
	msg.BackgroundTransparency = 1
	msg.Font = Enum.Font.Gotham
	msg.TextSize = 12
	msg.TextColor3 = Color3.fromRGB(255, 120, 120)
	msg.Text = ""
	msg.Parent = box

	-- Kode sudah expired: tidak bisa dipakai sama sekali
	if isExpired() then
		msg.Text = "Kode ini sudah expired"
		submit.Active = false
		submit.AutoButtonColor = false
		submit.BackgroundColor3 = Color3.fromRGB(80, 80, 80)
		input.TextEditable = false
		return
	end

	local function tryLogin()
		if isExpired() then
			msg.Text = "Kode ini sudah expired"
			return
		end
		local typed = input.Text:match("^%s*(.-)%s*$")
		if typed == PASSWORD then
			gui:Destroy()
			onSuccess()
		else
			msg.Text = "Sandi salah"
		end
	end

	submit.MouseButton1Click:Connect(tryLogin)
	input.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			tryLogin()
		end
	end)
end

-- ================= MULAI =================
buildPasswordScreen(initMain)
