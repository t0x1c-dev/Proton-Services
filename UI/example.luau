local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/t0x1c-dev/Proton-Services/refs/heads/main/UI/loader.luau"))()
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
local Window = Library:CreateWindow({
	Title = "My Script",
	Description = "Proton UI Example",
	Folder = "ProtonExample",
	Icon = "sparkles",
	Theme = "Proton",
	LiquidGlass = false,
	Quality = "Auto",
	ToggleKey = Enum.KeyCode.RightShift,
	Keywords = {
		["Auto Farm"] = "grind, afk",
	},
})
shared.ProtonExample = Window
Window:AddButton({
	Icon = "discord",
	Title = "Discord",
	Link = "https://discord.gg/yourinvite",
})
local mainTab = Window:Tab({
	Title = "Main",
	Icon = "house",
	Color = Color3.fromHex("0088FF"),
})
local farmSection = mainTab:Section({
	Title = "Farming",
	Description = "These controls only print to the console",
})
local autoFarm = farmSection:Switch({
	Title = "Auto Farm",
	Description = "Runs until you turn it off",
	Default = false,
	Callback = function(enabled)
		print("Auto Farm:", enabled)
	end,
})
local speedSlider = farmSection:Slider({
	Title = "Speed",
	Min = 16,
	Max = 200,
	Step = 1,
	Default = 50,
	Callback = function(value)
		print("Speed:", value)
	end,
})
farmSection:Textbox({
	Title = "Player Name",
	Placeholder = "Username",
	Callback = function(text)
		print("Player Name:", text)
	end,
})
local clicks = 0
local counter
counter = farmSection:Button({
	Title = "Click Me",
	Callback = function()
		clicks += 1
		counter:SetTitle("Clicked " .. clicks .. " times")
	end,
})
local listsTab = Window:Tab({
	Title = "Lists",
	Icon = "list",
	Color = Color3.fromHex("34C759"),
})
local listSection = listsTab:Section({Title = "Dropdowns"})
listSection:Dropdown({
	Title = "Pick One",
	Values = {"Small", "Medium", "Large"},
	Default = "Medium",
	Callback = function(value)
		print("Picked:", value)
	end,
})
listSection:Dropdown({
	Title = "Pick Several",
	Multi = true,
	Values = {"Red", "Green", "Blue"},
	Default = {"Red"},
	Callback = function(values)
		print("Picked:", table.concat(values, ", "))
	end,
})
local items = {}
for index = 1, 100 do
	items[index] = "Item " .. index
end
local longList = listSection:Dropdown({
	Title = "Long List",
	Description = "Lists with more than 12 entries get a search box",
	Values = items,
	Default = items[1],
	Callback = function(value)
		print("Item:", value)
	end,
})
listSection:Button({
	Title = "Shorten Long List",
	Callback = function()
		longList:Refresh({"Item 1", "Item 2", "Item 3"})
	end,
})
local infoTab = Window:Tab({
	Title = "Info",
	Icon = "info",
	Color = Color3.fromHex("FF8D28"),
})
local infoSection = infoTab:Section({Title = "Live Text"})
local status = infoSection:Label({Title = "Status", Value = "Ready"})
local timer = infoSection:Paragraph({Text = "Open for 0 seconds"})
infoSection:Button({
	Title = "Show Notification",
	Callback = function()
		Window:Notify({
			Title = "Reset everything?",
			Text = "This turns Auto Farm off and sets Speed back to 50.",
			Icon = "bell",
			Duration = 8,
			Buttons = {
				{Title = "Cancel"},
				{
					Title = "Reset",
					Callback = function()
						autoFarm:Set(false)
						speedSlider:Set(50)
						status:SetValue("Reset")
					end,
				},
			},
		})
	end,
})
infoSection:Button({
	Title = "Close Menu",
	Destructive = true,
	Callback = function()
		Window:Destroy()
	end,
})
Window:AddConfigTab()
Window:AddAppearanceTab()
Window.OnDestroy = function()
	autoFarm:Set(false)
	print("Menu closed")
end
local started = os.clock()
while not Window.Destroyed do
	timer:Set("Open for " .. math.floor(os.clock() - started) .. " seconds")
	task.wait(1)
end
