# Proton UI

A Roblox UI library with Liquid Glass controls, keybinds, a Dynamic Island, auto save and shareable setups. It is based on [SilenceUI](https://github.com/silencedevs/SilenceScripts) by xyzhenrik (MIT).

```lua
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/t0x1c-dev/Proton-Services/refs/heads/main/UI/loader.luau"))()
```

Try the full example:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/t0x1c-dev/Proton-Services/refs/heads/main/UI/example.luau"))()
```

## Quick start

```lua
local Window = Library:CreateWindow({
	Title = "My Script",
	Folder = "MyScript",
	AutoSave = true,
})
local tab = Window:Tab({Title = "Main", Icon = "house"})
local section = tab:Section({Title = "Farming"})
section:Switch({
	Title = "Auto Farm",
	Callback = function(enabled)
		print(enabled)
	end,
})
Window:AddConfigTab()
Window:AddAppearanceTab()
```

## Icons

Every `Icon` takes a [Lucide](https://lucide.dev) name or a Solar name:

```lua
Icon = "house"
Icon = "solar:home-smile-bold"
Icon = "solar:home-smile-linear"
```

Solar has six styles: `bold`, `bold-duotone`, `broken`, `line-duotone`, `linear` and `outline`. Without a style it uses `bold`. Find names on [Icônes](https://icones.js.org/collection/solar). Icons are drawn in one color, so duotone shows two strengths of it. The Solar list is only downloaded when a script uses it.

`discord`, `github` and asset ids work too.

## Window

`Library:CreateWindow(options)`

| Option | What it does | Default |
|---|---|---|
| `Title`, `Description` | Text at the top left | `"SilenceUI"`, none |
| `Folder` | Where settings are saved. Use a different one for each script | `"SilenceUI"` |
| `Logo` | Asset id, image link (PNG or JPEG) or workspace file | none |
| `Icon` | Icon when minimized without a logo | `"sparkles"` |
| `Theme` | `"Auto"`, `"Light"`, `"Dark"` or your own | `"Auto"` |
| `Accent` | A `Color3` | theme color |
| `LiquidGlass` | `false` for the light version | `true` |
| `Quality` | `"Auto"`, `"High"` or `"Low"` | `"Auto"` |
| `AutoSave` | Remembers what the player changes | `false` |
| `StatusPill` | `false` turns the Dynamic Island off | `true` |
| `ToggleKey` | Key that minimizes the menu, or `false` | `RightShift` |
| `Size`, `Scale` | `Vector2` size and a fixed scale | fits the screen |
| `Keywords` | Extra search words by title | none |
| `Greetings` | Texts for the profile corner, `{name}` is the player | built in |

| Function | What it does |
|---|---|
| `Window:Tab(options)` | Adds a tab |
| `Window:AddButton({Icon, Title, Link, Callback})` | Round button at the top right. A `Link` is copied |
| `Window:Notify(options)` | Shows a notification |
| `Window:SetStatus(id, options)` | Shows or removes a Dynamic Island entry |
| `Window:SelectTab(tab)` | Opens a tab |
| `Window:Minimize(boolean)` | Minimizes or opens the menu |
| `Window:SetTheme(name)`, `SetAccent(color)` | Changes the look |
| `Window:SetLiquidGlass(boolean)`, `SetTinted(boolean)`, `SetQuality(name)` | Changes the effects |
| `Window:AddConfigTab()` | Adds auto save, configs, sharing, macros and island options to the Settings tab |
| `Window:AddAppearanceTab()` | Adds theme, accent, language and effects to the Settings tab |
| `Window:Destroy()` | Closes the menu |

`Window.OnDestroy` can be set to a function that runs when the menu closes. `Window.Destroyed` and `Window.Minimized` tell you its state. `Window.Flags` holds every control by its flag.

Switches are not turned off when the menu closes. Stop your loops in `Window.OnDestroy` or check `Window.Destroyed`.

## Tabs and sections

```lua
local tab = Window:Tab({Title = "Main", Icon = "house", Color = Color3.fromHex("0088FF")})
local section = tab:Section({
	Title = "Farming",
	Description = "Small text below the section",
})
```

Tabs are built when they are opened. Controls in unopened tabs still work, so you can read `Value` and call `Set` at any time.

## Controls

Every control takes `Title`, `Description`, `Icon`, `Color` and `Callback`.

| Option | What it does |
|---|---|
| `Flag` | The name used for saving. It is `Tab/Section/Title` by default. `false` leaves the control out of configs |
| `Save` | `true` always remembers it by itself, outside of configs |

`element.Value` is the current value. `element:Set(value)` changes it and runs the callback. `element:Set(value, true)` changes it without the callback.

### Switch

```lua
local farm = section:Switch({
	Title = "Auto Farm",
	Default = false,
	Status = true,
	Keybind = Enum.KeyCode.F,
	KeyMode = "Toggle",
	Callback = function(enabled) end,
})
```

`Status = true` shows it in the Dynamic Island while it is on. Use a text instead to show another name.

### Slider

```lua
section:Slider({
	Title = "Speed",
	Min = 16,
	Max = 200,
	Step = 1,
	Default = 50,
	Suffix = "%",
	Left = "turtle",
	Right = "rabbit",
	Callback = function(value) end,
})
```

`Left` and `Right` take an icon or a short text. `Fine = {Min = 450, Max = 460, Step = 1}` uses smaller steps between two values.

### Dropdown

```lua
local rocks = section:Dropdown({
	Title = "Rock",
	Values = {"Tiny", "Large"},
	Default = "Tiny",
	Multi = false,
	Callback = function(value) end,
})
rocks:Refresh({"Tiny", "Large", "Golden"})
```

With `Multi = true`, the default and the value are lists. Lists with more than 12 entries get a search box.

### Button

```lua
local button = section:Button({
	Title = "Collect",
	Destructive = false,
	Callback = function() end,
})
button:SetTitle("Collected")
```

`Destructive = true` makes it red. `Link = "https://..."` copies a link.

### Textbox

```lua
section:Textbox({
	Title = "Player",
	Placeholder = "Username",
	Callback = function(text) end,
})
```

### Color picker

```lua
local color = section:ColorPicker({
	Title = "ESP Color",
	Default = Color3.fromHex("FF2D55"),
	Callback = function(color) end,
})
```

`element.Color` is the `Color3`. `element.Value` is a text such as `"#FF2D55"`.

### Keybind

```lua
section:Keybind({
	Title = "Panic",
	Default = Enum.KeyCode.P,
	Mode = "Press",
	Callback = function(state) end,
})
```

| Mode | What `state` is |
|---|---|
| `"Press"` | `nil`, runs once for each press |
| `"Toggle"` | `true` or `false`, changes with each press |
| `"Hold"` | `true` while held, `false` when released |

### Label and paragraph

```lua
local label = section:Label({Title = "Coins", Value = "0"})
label:SetTitle("Gems")
label:SetValue("25")
label:SetVisible(true)
local text = section:Paragraph({Text = "Hello"})
text:Set("Goodbye")
```

## Keybinds

Players can right-click any switch, button or dropdown and press a key. Backspace removes it and Escape cancels. Tapping a key opens a menu to change it, remove it or switch between toggle and hold. Keys are remembered.

You can set one in code with `Window:SetKeybind(element, "F", "Toggle")`. Use `nil` as the key to remove it.

## Notifications

```lua
local banner = Window:Notify({
	Type = "Success",
	Title = "Saved",
	Text = "Your settings are safe.",
	Duration = 5,
})
banner.Dismiss()
```

`Type` can be `"Success"`, `"Warning"`, `"Error"` or `"Info"`. You can use your own `Icon` and `Color` instead. The same message sent again counts up.

```lua
Window:Notify({
	Title = "Sell everything?",
	Duration = 0,
	Buttons = {
		{Title = "Cancel"},
		{Title = "Sell", Callback = function() end},
	},
})
```

`Duration = 0` keeps it open until it is answered.

## Dynamic Island

```lua
Window:SetStatus("kills", {
	Title = "Kills",
	Text = "12",
	Icon = "sword",
	Color = Color3.fromHex("FF383C"),
	Stop = function() end,
})
Window:SetStatus("kills", nil)
```

Without `Text` it shows how long it has been running. `Stop` adds an X button to the opened list. Call it again with the same id to update it.

Tap the island to open it. A second running item sits in a small bubble beside it. Switches with `Status` get a pause button that turns them off but keeps them in the list so they can be resumed, and a star button that pins them as the top priority. Paused items show `Paused` instead of counting up.

Under Settings, Dynamic Island, turn on **Only When Minimized** to hide the island while the menu is open. All settings, configs, sharing, macros and appearance live together in the Settings tab.

## Saving and sharing

| Function | What it does |
|---|---|
| `Window:SetAutoSave(boolean)` | Turns auto save on or off |
| `Window:SaveConfig(name)`, `LoadConfig(name)`, `DeleteConfig(name)`, `ListConfigs()` | Named configs |
| `Window:ExportCode()` | Returns a code with the changed settings, and how many there are |
| `Window:ImportCode(code)` | Checks a code, then asks the player before loading it |
| `Window:StartRecording()`, `StopRecording(name)`, `PlayMacro(name, loop)`, `StopMacro()` | Macros |

Auto save brings back switches that were on. Codes only load settings that exist in your script.

## Key screen

```lua
Library:CreateKeyPrompt({
	Title = "My Script",
	Description = "Enter your key to continue",
	Folder = "MyScript",
	SaveKey = true,
	Button = "Continue",
	Link = {Title = "Get Key", Icon = "discord", Link = "https://discord.gg/yourinvite"},
	Validate = function(key)
		return key == "KEY"
	end,
	Callback = function(key) end,
	OnClose = function() end,
})
```

With `SaveKey = true` a correct key is remembered and the screen is skipped next time. If the key stops working, the player is asked again. `Theme`, `LiquidGlass` and `Logo` work like they do for windows.

A key written inside a script can be read by anyone who opens it. Check keys on a server if that matters to you.

## Themes

```lua
Library:AddTheme("Midnight", {
	Base = "Dark",
	Window = Color3.fromHex("10131F"),
	Sidebar = Color3.fromHex("171B2B"),
	Card = Color3.fromHex("1B2033"),
	Accent = Color3.fromHex("5E5CE6"),
})
```

Colors: `Window`, `Sidebar`, `Card`, `Glass`, `Label`, `Secondary`, `Tertiary`, `Separator`, `Fill`, `Hover`, `SwitchOff`, `SwitchOn`, `Accent`, `Rim`. Anything you leave out comes from `Base`.

`Accent` colors switches, sliders, buttons, the selected tab, checkmarks, the text box in use and tabs without their own `Color`. Set `SwitchOn` in a theme for a different switch color, which is used until the player picks an accent. `OnAccent` is chosen for you, so text on the accent stays readable.

## Translations

```lua
Library:AddTranslations({
	de = {["Auto Farm"] = "Automatisch farmen"},
	es = {["Auto Farm"] = "Granja automática"},
})
```

The text in your script is the key. The language follows Roblox, and players can change it under Appearance.

## Performance tips

- Use `LiquidGlass = false` for weak phones.
- Check `Window.Minimized` before updating text nobody can see.
- Update text a few times a second at most.

## License

MIT. Keep the three `LICENSE` files with the code. Icons are from [Lucide](https://github.com/lucide-icons/lucide) (ISC) and [Solar](https://icones.js.org/collection/solar) by 480 Design (CC BY 4.0), uploaded to Roblox by [Footagesus/Icons](https://github.com/Footagesus/Icons) (MIT).
