local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/t0x1c-dev/Proton-Services/refs/heads/main/UI/loader.luau"))()
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StatsService = game:GetService("Stats")
local shared = getgenv and getgenv() or _G
if shared.ProtonExample and not shared.ProtonExample.Destroyed then
	shared.ProtonExample:Destroy()
end
Library:AddTheme("Proton", {
	Base = "Dark",
	Window = Color3.fromHex("141414"),
	Sidebar = Color3.fromHex("1B1B1B"),
	Card = Color3.fromHex("222222"),
	Glass = Color3.fromHex("262626"),
	Separator = Color3.fromHex("343434"),
	Fill = Color3.fromHex("3D3D3D"),
	SwitchOff = Color3.fromHex("4A4A4A"),
})
local COLORS = {
	Blue = Color3.fromHex("0088FF"),
	Green = Color3.fromHex("34C759"),
	Yellow = Color3.fromHex("FFB800"),
	Pink = Color3.fromHex("FF2D55"),
	Purple = Color3.fromHex("6155F5"),
	Orange = Color3.fromHex("FF8D28"),
}
local DOCS = {
	{"Window", 'Library:CreateWindow({\n    Title = "My Script",\n    Folder = "MyScript",\n    AutoSave = true,\n    LiquidGlass = true,\n})'},
	{"Tab and Section", 'local tab = Window:Tab({Title = "Main", Icon = "house"})\nlocal section = tab:Section({\n    Title = "Farming",\n    Collapsible = true,\n})'},
	{"Switch", 'section:Switch({\n    Title = "Auto Farm",\n    Status = true,\n    Keybind = Enum.KeyCode.F,\n    Callback = function(on) end,\n})'},
	{"Slider", 'section:Slider({\n    Title = "Speed",\n    Min = 16, Max = 200, Step = 1,\n    Default = 50,\n    Callback = function(value) end,\n})'},
	{"Dropdown", 'section:Dropdown({\n    Title = "Rock",\n    Values = {"Tiny", "Large"},\n    Multi = false,\n    Default = "Tiny",\n    Callback = function(value) end,\n})'},
	{"Color Picker", 'section:ColorPicker({\n    Title = "ESP Color",\n    Default = Color3.new(1, 0, 0),\n    Callback = function(color) end,\n})'},
	{"Keybind", 'section:Keybind({\n    Title = "Panic",\n    Default = Enum.KeyCode.P,\n    Mode = "Press",\n    Callback = function(state) end,\n})'},
	{"Notification", 'Window:Notify({\n    Type = "Success",\n    Title = "Done",\n    Text = "Everything worked.",\n})'},
	{"Dynamic Island", 'Window:SetStatus("kills", {\n    Title = "Kills",\n    Text = "12",\n    Icon = "sword",\n})\nWindow:SetStatus("kills", nil)'},
}
local function start()
	local Window = Library:CreateWindow({
		Title = "Proton UI",
		Description = "Advanced Example",
		Folder = "ProtonExample",
		Icon = "sparkles",
		Theme = "Proton",
		LiquidGlass = true,
		Quality = "Auto",
		AutoSave = true,
		ToggleKey = Enum.KeyCode.RightShift,
		Keywords = {
			["Auto Farm"] = "grind, afk",
			["ESP Color"] = "wallhack, highlight",
		},
		Greetings = {
			Any = {"Welcome back, {name}", "Ready, {name}?"},
			Night = {"Still up, {name}?"},
		},
	})
	shared.ProtonExample = Window
	local cleanups = {}
	Window:AddButton({
		Icon = "discord",
		Title = "Discord",
		Link = "https://discord.gg/yourinvite",
	})
	local main = Window:Tab({Title = "Main", Icon = "house", Color = COLORS.Blue})
	local farming = main:Section({
		Title = "Farming",
		Description = "Right-click a row to give it a key. These are demos and do nothing in the game.",
	})
	local earned = 0
	local amount
	local autoFarm = farming:Switch({
		Title = "Auto Farm",
		Description = "Adds coins to the counter below",
		Icon = "zap",
		Color = COLORS.Yellow,
		Status = true,
		Keybind = Enum.KeyCode.F,
	})
	amount = farming:Slider({
		Title = "Coins Per Second",
		Min = 1,
		Max = 100,
		Default = 10,
	})
	local coins = farming:Label({Title = "Coins", Value = "0"})
	farming:Button({
		Title = "Reset Coins",
		Destructive = true,
		Callback = function()
			Window:Notify({
				Title = "Reset your coins?",
				Text = "You have " .. earned .. " coins.",
				Icon = "coins",
				Duration = 0,
				Buttons = {
					{Title = "Cancel"},
					{
						Title = "Reset",
						Callback = function()
							earned = 0
							coins:SetValue("0")
							Window:Notify({Type = "Success", Title = "Coins reset"})
						end,
					},
				},
			})
		end,
	})
	local modes = main:Section({Title = "Key Modes"})
	modes:Switch({
		Title = "Hold To Run",
		Description = "Only on while you hold the key",
		Keybind = Enum.KeyCode.H,
		KeyMode = "Hold",
	})
	modes:Keybind({
		Title = "Say Hi",
		Default = Enum.KeyCode.J,
		Mode = "Press",
		Callback = function()
			Window:Notify({Type = "Info", Title = "Hi, " .. Players.LocalPlayer.DisplayName})
		end,
	})
	local controls = Window:Tab({Title = "Controls", Icon = "sliders-horizontal", Color = COLORS.Green})
	local inputs = controls:Section({Title = "Inputs"})
	inputs:Textbox({
		Title = "Player Name",
		Placeholder = "Username",
		Callback = function(text)
			local found
			for _, player in Players:GetPlayers() do
				if text ~= "" and player.Name:lower():sub(1, #text) == text:lower() then
					found = player
				end
			end
			Window:Notify(found and {Type = "Success", Title = "Found", Text = found.Name} or {Type = "Error", Title = "Not found", Text = "Nobody here has that name."})
		end,
	})
	local preview = inputs:Label({Title = "Selected Color", Value = "#FF2D55"})
	inputs:ColorPicker({
		Title = "ESP Color",
		Default = COLORS.Pink,
		Callback = function(color)
			preview:SetValue("#" .. color:ToHex():upper())
		end,
	})
	inputs:Slider({
		Title = "Volume",
		Min = 0,
		Max = 100,
		Default = 40,
		Suffix = "%",
		Left = "volume-1",
		Right = "volume-2",
	})
	inputs:Slider({
		Title = "Precise Slider",
		Description = "Moves in small steps between 450 and 460",
		Min = 0,
		Max = 1000,
		Step = 50,
		Default = 455,
		Fine = {Min = 450, Max = 460, Step = 1},
	})
	local lists = controls:Section({Title = "Dropdowns"})
	lists:Dropdown({
		Title = "Pick One",
		Values = {"Small", "Medium", "Large"},
		Default = "Medium",
	})
	lists:Dropdown({
		Title = "Pick Several",
		Multi = true,
		Values = {"Common", "Rare", "Epic", "Legendary"},
		Default = {"Common", "Rare"},
	})
	local function getPlayerNames()
		local names = {}
		for _, player in Players:GetPlayers() do
			table.insert(names, player.Name)
		end
		table.sort(names)
		return names
	end
	local playerList = lists:Dropdown({
		Title = "Players",
		Description = "Updates when someone joins or leaves",
		Values = getPlayerNames(),
	})
	for _, signal in {Players.PlayerAdded, Players.PlayerRemoving} do
		table.insert(cleanups, signal:Connect(function()
			task.wait(0.5)
			playerList:Refresh(getPlayerNames())
		end))
	end
	local items = {}
	for index = 1, 150 do
		items[index] = "Item " .. index
	end
	lists:Dropdown({
		Title = "Long List",
		Description = "Long lists get a search box",
		Values = items,
		Default = items[1],
	})
	local feedback = Window:Tab({Title = "Feedback", Icon = "bell", Color = COLORS.Orange})
	local alerts = feedback:Section({Title = "Notifications", Description = "Press one a few times to see it count"})
	for _, kind in {"Success", "Warning", "Error", "Info"} do
		alerts:Button({
			Title = kind,
			Callback = function()
				Window:Notify({Type = kind, Title = kind, Text = "This is what a " .. kind:lower() .. " message looks like."})
			end,
		})
	end
	local island = feedback:Section({Title = "Dynamic Island", Description = "Tap the island to open it"})
	island:Switch({
		Title = "Live FPS",
		Callback = function(enabled)
			if not enabled then
				Window:SetStatus("fps", nil)
				return
			end
			task.spawn(function()
				while not Window.Destroyed and Window.Flags["Feedback/Dynamic Island/Live FPS"].Value do
					local frames, began = 0, os.clock()
					repeat
						RunService.Heartbeat:Wait()
						frames += 1
					until os.clock() - began >= 1
					if Window.Flags["Feedback/Dynamic Island/Live FPS"].Value then
						Window:SetStatus("fps", {Title = "FPS", Text = tostring(math.round(frames / (os.clock() - began))), Icon = "gauge", Color = COLORS.Green})
					end
				end
			end)
		end,
	})
	island:Switch({Title = "Timer", Status = "Running", Icon = "timer", Color = COLORS.Purple})
	local folded = Window:Tab({Title = "Layout", Icon = "layout-list", Color = COLORS.Purple})
	local open = folded:Section({Title = "Tap To Fold", Collapsible = true})
	open:Switch({Title = "First"})
	open:Switch({Title = "Second"})
	folded:Section({Title = "Starts Folded", Collapsible = true, Folded = true}):Paragraph({Text = "You found me!"})
	folded:Section({Title = "Buttons"}):Button({
		Title = "Fold The First Section",
		Callback = function()
			open:SetFolded(true)
		end,
	})
	local live = Window:Tab({Title = "Live Info", Icon = "activity", Color = COLORS.Pink}):Section({Title = "Session"})
	local info = live:Paragraph({Text = "Loading..."})
	local docs = Window:Tab({Title = "Docs", Icon = "book-open", Color = COLORS.Blue})
	docs:Section({Title = "Full Docs"}):Button({
		Title = "Copy Link To The Docs",
		Link = "https://github.com/t0x1c-dev/Proton-Services/tree/main/UI",
	})
	for index, entry in DOCS do
		local section = docs:Section({Title = entry[1], Collapsible = true, Folded = index > 1})
		section:Paragraph({Text = entry[2]})
		section:Button({
			Title = "Copy",
			Callback = function()
				local copied = setclipboard and pcall(setclipboard, entry[2])
				Window:Notify(copied and {Type = "Success", Title = "Copied"} or {Type = "Error", Title = "Could not copy"})
			end,
		})
	end
	Window:AddConfigTab()
	Window:AddAppearanceTab()
	Window.OnDestroy = function()
		for _, connection in cleanups do
			connection:Disconnect()
		end
	end
	local started = os.clock()
	while not Window.Destroyed do
		if autoFarm.Value then
			earned += amount.Value
			coins:SetValue(tostring(earned))
		end
		local passed = math.floor(os.clock() - started)
		info:Set(string.format("Time: %02d:%02d\nPlayers: %d\nPing: %d ms\nCoins: %d", passed // 60, passed % 60, #Players:GetPlayers(), StatsService.Network.ServerStatsItem["Data Ping"]:GetValue(), earned))
		task.wait(1)
	end
end
Library:CreateKeyPrompt({
	Title = "Proton UI",
	Description = "The example key is PROTON",
	Folder = "ProtonExample",
	Theme = "Proton",
	LiquidGlass = true,
	SaveKey = true,
	Button = "Continue",
	Footer = "It will be remembered next time",
	Link = {
		Title = "Get Key",
		Icon = "discord",
		Link = "https://discord.gg/yourinvite",
	},
	Validate = function(key)
		return key:upper() == "PROTON"
	end,
	Callback = start,
})
