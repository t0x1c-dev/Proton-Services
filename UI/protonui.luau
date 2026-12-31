local cloneref = cloneref or function(value) return value end
local function service(name) return cloneref(game:GetService(name)) end
local Players = service("Players")
local RunService = service("RunService")
local UserInputService = service("UserInputService")
local HttpService = service("HttpService")
local GuiService = service("GuiService")
local TextService = service("TextService")
local ContentProvider = service("ContentProvider")
local LocalizationService = service("LocalizationService")
local Library = {Version = "2.5.0", Windows = {}, Icons = {}, Themes = {}}
local setRights = setthreadidentity or setidentity or setthreadcontext
local known, RIGHTS = pcall(getthreadidentity or getidentity or getthreadcontext)
local canRegain = known and type(RIGHTS) == "number" and RIGHTS >= 3 and pcall(setRights, RIGHTS)
local function regainRights()
	if canRegain then setRights(RIGHTS) end
end
local function create(class, props, parent)
	regainRights()
	local object = Instance.new(class)
	if object:IsA("GuiObject") then object.BorderSizePixel = 0 end
	for key, value in pairs(props or {}) do object[key] = value end
	if parent then object.Parent = parent end
	return object
end
local function hex(value) return Color3.fromHex(value) end
local function lerp(a, b, t) return a + (b - a) * t end
local function font(weight) return Font.new("rbxassetid://12187365364", weight or Enum.FontWeight.Regular) end
local REGULAR, MEDIUM, SEMIBOLD, BOLD = Enum.FontWeight.Regular, Enum.FontWeight.Medium, Enum.FontWeight.SemiBold, Enum.FontWeight.Bold
local function corner(parent, radius)
	return create("UICorner", {CornerRadius = radius and UDim.new(0, radius) or UDim.new(1, 0)}, parent)
end
local function measureText(text, size, width, weight)
	local params = create("GetTextBoundsParams", {Text = text, Font = font(weight), Size = size, Width = width})
	local bounds = TextService:GetTextBoundsAsync(params)
	params:Destroy()
	return bounds
end
local textWidths = {}
local function textWidth(text, size, weight)
	local key = size .. (weight and weight.Name or "") .. text
	if not textWidths[key] then
		local ok, bounds = pcall(function()
			return measureText(text, size, 2000, weight)
		end)
		if not ok then return (utf8.len(text) or #text) * size * 0.57 end
		textWidths[key] = bounds.X
	end
	return textWidths[key]
end
local function fire(callback, ...)
	if type(callback) ~= "function" then return end
	task.spawn(function(...)
		local ok, message = pcall(callback, ...)
		if not ok then warn("[SilenceUI] callback error: " .. tostring(message)) end
	end, ...)
end
local function isTouch() return UserInputService:GetLastInputType() == Enum.UserInputType.Touch end
local PHONE_SCALE = 0.624
local function isPhone()
	local viewport = workspace.CurrentCamera.ViewportSize
	return math.min(viewport.X, viewport.Y) < 600
end
local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
local ASSET_URL = "https://raw.githubusercontent.com/silencedevs/SilenceScripts/c2c0b5cde488ef275d6999ab301e855be786019c/libraries/silenceui/assets/"
local function isPicture(data)
	return string.sub(data, 2, 4) == "PNG" and string.sub(data, -8, -5) == "IEND" or string.sub(data, 1, 2) == "\255\216"
end
local function cachedImage(url, file)
	for _, folder in ipairs({"ProtonUI", "ProtonUI/assets"}) do
		if not isfolder(folder) then makefolder(folder) end
	end
	local path = "ProtonUI/assets/" .. file
	if not isfile(path) or not isPicture(readfile(path)) then
		local data = game:HttpGet(url)
		assert(isPicture(data), "not a PNG or JPEG image")
		writefile(path, data)
	end
	return getcustomasset(path)
end
local function squircleShape(file, slice, radius)
	local ok, asset = pcall(cachedImage, ASSET_URL .. file, file)
	if ok and type(asset) == "string" then return {Image = asset, Slice = slice, Radius = radius} end
	return {Image = "rbxassetid://89641024074289", Slice = Rect.new(460, 460, 460, 460), Radius = 310}
end
local SQUIRCLE_SMALL = squircleShape("squircle-small.png", Rect.new(24, 24, 40, 40), 14)
local SQUIRCLE_LARGE = squircleShape("squircle-large.png", Rect.new(100, 100, 108, 108), 64)
local function squircle(radius, props, parent)
	local shape = radius <= 16 and SQUIRCLE_SMALL or SQUIRCLE_LARGE
	local image = create("ImageLabel", {
		Name = "Squircle", BackgroundTransparency = 1, Image = shape.Image,
		ScaleType = Enum.ScaleType.Slice, SliceCenter = shape.Slice, SliceScale = radius / shape.Radius,
	})
	image:SetAttribute("Radius", radius)
	for key, value in pairs(props) do image[key] = value end
	image.Parent = parent
	return image
end
local pixelRatio = 1
local function updatePixelRatio()
	local view, mouse = workspace.CurrentCamera.ViewportSize, UserInputService:GetMouseLocation()
	local function fits(ratio)
		for _, value in ipairs({view.X, view.Y, mouse.X, mouse.Y}) do
			local pixels = value * ratio
			if math.abs(pixels - math.floor(pixels + 0.5)) > 0.02 then return false end
		end
		return true
	end
	if fits(pixelRatio) then return false end
	for _, ratio in ipairs({1, 1.25, 1.5, 1.75, 2, 2.25, 2.5, 3, 3.5}) do
		if fits(ratio) then
			pixelRatio = ratio
			return true
		end
	end
	return false
end
updatePixelRatio()
local springs = {}
local pendingLenses = {}
local stepper
local slowFrames = {count = 0, time = 0}
local active = {}
local function watchSpeed(dt)
	slowFrames.count += 1
	slowFrames.time += math.min(dt, 0.25)
	if slowFrames.count < 60 then return end
	local slow = slowFrames.time / slowFrames.count > 1 / 40
	slowFrames.count, slowFrames.time = 0, 0
	if not slow then return end
	for _, window in ipairs(Library.Windows) do
		if window.Quality == "Auto" and not window.Reduced then window:_reduce(true) end
	end
end
local function stepSprings(dt)
	watchSpeed(dt)
	dt = math.min(dt, 1 / 20)
	table.clear(active)
	for spring in pairs(springs) do table.insert(active, spring) end
	for _, spring in ipairs(active) do
		if not springs[spring] then continue end
		local steps = math.max(1, math.ceil(dt * 240))
		local h = dt / steps
		local omega = 2 * math.pi / spring.response
		for _ = 1, steps do
			spring.velocity += (omega * omega * (spring.target - spring.value) - 2 * spring.damping * omega * spring.velocity) * h
			spring.value += spring.velocity * h
		end
		if math.abs(spring.target - spring.value) < spring.epsilon and math.abs(spring.velocity) < spring.epsilon * 20 then
			spring.value, spring.velocity = spring.target, 0
			springs[spring] = nil
		end
		local ok, message = pcall(spring.update, spring.value, spring.velocity)
		if not ok then
			springs[spring] = nil
			warn("[SilenceUI] animation error: " .. tostring(message))
		elseif springs[spring] == nil and spring.done then
			local done = spring.done
			spring.done = nil
			done()
		end
	end
	for thumb in pairs(pendingLenses) do
		pendingLenses[thumb] = nil
		local ok, message = pcall(thumb.refract)
		if not ok then warn("[SilenceUI] lens error: " .. tostring(message)) end
	end
	if next(springs) == nil and stepper then
		stepper:Disconnect()
		stepper = nil
		table.clear(active)
	end
end
local Lazy = {}
local Glass = {Unit = 64 / 174, Steps = {}, Files = {Toggle = "glass-toggle.png", Slider = "glass-slider.png", Light = "glass-light.png", Round = "glass-round.png"}}
function Glass.decode(text)
	local values = {}
	for index = 1, 64 do values[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", index)] = index - 1 end
	local pieces = {}
	for index = 1, #text, 4 do
		local a, b, c, d = string.byte(text, index, index + 3)
		local number = values[a] * 262144 + values[b] * 4096 + (values[c] or 0) * 64 + (values[d] or 0)
		local piece = string.char(number // 65536, number // 256 % 256, number % 256)
		table.insert(pieces, values[d] and piece or string.sub(piece, 1, values[c] and 2 or 1))
	end
	return table.concat(pieces)
end
function Glass.load()
	if Glass.Loading then return end
	Glass.Loading = true
	task.spawn(function()
		local ok, message = pcall(function()
			local images, pack = {}, nil
			for _, folder in ipairs({"ProtonUI", "ProtonUI/assets"}) do
				if not isfolder(folder) then makefolder(folder) end
			end
			for name, file in pairs(Glass.Files) do
				local path = "ProtonUI/assets/" .. file
				if not isfile(path) or not isPicture(readfile(path)) then
					pack = pack or loadstring(game:HttpGet("https://raw.githubusercontent.com/t0x1c-dev/Proton-Services/refs/heads/main/UI/glass.luau"))()
					writefile(path, Glass.decode(pack[file]))
				end
				images[name] = getcustomasset(path)
			end
			local labels = {}
			for _, image in pairs(images) do table.insert(labels, create("ImageLabel", {Image = image})) end
			pcall(function() ContentProvider:PreloadAsync(labels) end)
			for _, label in ipairs(labels) do label:Destroy() end
			Glass.Images = images
		end)
		Glass.Loading = false
		if not ok then return warn("[SilenceUI] could not load the glass images: " .. tostring(message)) end
		regainRights()
		for _, window in ipairs(Library.Windows) do window:_repaint() end
	end)
end
function Glass.ready(window) return not window.Flat and Glass.Images ~= nil end
function Glass.run(step)
	Glass.Steps[step] = true
	if Glass.Connection then return end
	Glass.Connection = RunService.RenderStepped:Connect(function(dt)
		dt = math.min(dt, 0.064)
		for current in pairs(table.clone(Glass.Steps)) do
			local ok, moving = pcall(current, dt)
			if not ok then warn("[SilenceUI] glass error: " .. tostring(moving)) end
			if not ok or not moving then Glass.Steps[current] = nil end
		end
		if next(Glass.Steps) == nil then
			Glass.Connection:Disconnect()
			Glass.Connection = nil
		end
	end)
end
function Glass.ease(state, key, target, seconds, dt, epsilon)
	local value = state[key] + (target - state[key]) * (1 - math.exp(-dt / seconds))
	if math.abs(target - value) < (epsilon or 0.0006) then
		state[key] = target
		return false
	end
	state[key] = value
	return true
end
function Glass.brightness(color)
	return math.clamp(((color.R + color.G + color.B) * 85 - 39) / 216, 0, 1)
end
function Glass.oval(window, holder)
	local rim, body = holder:FindFirstChild("Rim"), nil
	for _, child in ipairs(holder:GetChildren()) do
		if child:FindFirstChild("Tint") then body = child end
	end
	if not rim or not body then return nil end
	local function picture(tile, order)
		return create("ImageLabel", {
			Name = "Oval", BackgroundTransparency = 1, Image = Glass.Images.Round, ImageRectOffset = Vector2.new(tile * 128, 0), ImageRectSize = Vector2.new(128, 128),
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Visible = false, ZIndex = order,
		}, holder)
	end
	local face, rings = picture(0, 3), {}
	for index, stroke in ipairs(rim:GetChildren()) do
		if stroke:IsA("UIStroke") then table.insert(rings, {image = picture(1, 4), stroke = stroke, light = stroke:FindFirstChildOfClass("UIGradient")}) end
	end
	for _, ring in ipairs(rings) do ring.gradient = create("UIGradient", {}, ring.image) end
	local oval = {}
	function oval.hide()
		face.Visible, rim.Visible, body.Visible = false, true, true
		for _, ring in ipairs(rings) do ring.image.Visible = false end
	end
	function oval.draw(size, along, across, angle, glow)
		local tint = body.Tint
		rim.Visible, body.Visible, face.Visible = false, false, true
		face.ImageColor3 = body.BackgroundColor3:Lerp(tint.BackgroundColor3, 1 - tint.BackgroundTransparency):Lerp(window.Theme.Hover, glow)
		local area = UDim2.fromScale(along / size * 128 / 120, across / size * 128 / 120)
		face.Size, face.Rotation = area, angle
		for _, ring in ipairs(rings) do
			ring.image.Visible, ring.image.Size, ring.image.Rotation, ring.image.ImageColor3 = true, area, angle, ring.stroke.Color
			ring.gradient.Transparency, ring.gradient.Offset, ring.gradient.Rotation = ring.light.Transparency, ring.light.Offset, ring.light.Rotation - angle
		end
	end
	return oval
end
function Glass.view(parent, isToggle)
	local fullWidth, fullHeight = isToggle and 81.6 or 80.8, isToggle and 53.9 or 52.15
	local holder = create("Frame", {Name = "Lens", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(100, 100), ZIndex = 20}, parent)
	local middle = {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)}
	local function capsule(order)
		local frame = create("Frame", middle, holder)
		frame.ZIndex = order
		corner(frame)
		return frame
	end
	local function picture(image, order)
		local label = create("ImageLabel", middle, holder)
		label.BackgroundTransparency, label.Image, label.ZIndex = 1, image, order
		return label
	end
	local function crop(label, index, columns, width, height, mirrored)
		local x, y = index % columns * width, index // columns * height
		label.ImageRectOffset = Vector2.new(mirrored and x + width or x, y)
		label.ImageRectSize = Vector2.new(mirrored and -width or width, height)
	end
	local surface = capsule(1)
	local masks = {}
	for index = 1, isToggle and 1 or 2 do masks[index] = picture(isToggle and Glass.Images.Toggle or Glass.Images.Slider, 1 + index) end
	local lights = {}
	for index, tile in ipairs(isToggle and {0, 1, 2} or {3, 4}) do
		lights[index] = picture(Glass.Images.Light, 3 + index)
		crop(lights[index], tile, 3, 176, 132)
	end
	local dark = lights[#lights]
	dark.ImageColor3 = Color3.new(1, 1, 1)
	local white = capsule(8)
	white.BackgroundColor3 = Color3.new(1, 1, 1)
	local view = {Holder = holder}
	function view.mask(index, frame, mirrored, color, visible)
		local label = masks[index]
		crop(label, frame, 8, 128, 84, mirrored)
		label.ImageColor3, label.Visible = color, visible ~= false
	end
	function view.draw(position, amount, surfaceColor, light, rim)
		local shown = math.clamp(amount, 0, 1)
		local width, height = lerp(51, fullWidth, shown), lerp(33, fullHeight, shown)
		local function scaled(across, down) return UDim2.fromScale(across * Glass.Unit / 100, down * Glass.Unit / 100) end
		holder.Position = position
		surface.Size, white.Size = scaled(width * 2, height * 2), scaled(width * 2, height * 2)
		surface.BackgroundColor3 = surfaceColor
		local maskSize = scaled(128 / 0.75 * width / fullWidth, 112 * height / fullHeight)
		for _, label in ipairs(masks) do label.Size = maskSize end
		local lightSize, alpha = scaled(176 / 0.75 * width / fullWidth, 176 * height / fullHeight), math.min(shown / 0.04, 1)
		for _, label in ipairs(lights) do label.Size, label.ImageTransparency = lightSize, 1 - alpha end
		dark.ImageTransparency = 1 - alpha * light
		if rim then lights[2].ImageColor3 = rim end
		white.BackgroundTransparency = 1 - math.clamp(1 - (amount - 0.07) * 2.2, 0, 1)
		return width * Glass.Unit
	end
	function view.destroy() holder:Destroy() end
	return view
end
local Spring = {}
Spring.__index = Spring
local function newSpring(value, response, damping, update, epsilon)
	return setmetatable({
		value = value, target = value, velocity = 0, response = response, damping = damping,
		update = update, epsilon = epsilon or 0.001,
	}, Spring)
end
function Spring:To(target, response, damping, done)
	regainRights()
	self.target = target
	self.response = response or self.response
	self.damping = damping or self.damping
	self.done = done
	springs[self] = true
	if not stepper then stepper = RunService.RenderStepped:Connect(stepSprings) end
end
function Spring:Hold(value)
	self.value, self.target, self.velocity, self.done = value, value, 0, nil
	springs[self] = nil
end
function Spring:Snap(value)
	self:Hold(value)
	self.update(value, 0)
end
function Spring:Stop() springs[self] = nil end
Library.Themes.Light = {
	Dark = false,
	Window = hex("F2F2F7"), Card = hex("FFFFFF"), Sidebar = hex("FAFAFC"), Glass = hex("F8F8FA"),
	Label = hex("000000"), Secondary = hex("85858B"), Tertiary = hex("BFBFC4"),
	Separator = hex("E3E3E6"), Fill = hex("DEDEE3"), Hover = hex("000000"),
	SwitchOff = hex("C5C5C9"), Accent = hex("0088FF"),
	Rim = hex("FFFFFF"),
}
Library.Themes.Dark = {
	Dark = true,
	Window = hex("1C1C1E"), Card = hex("2C2C2E"), Sidebar = hex("262628"), Glass = hex("2A2A2D"),
	Label = hex("FFFFFF"), Secondary = hex("A0A0A7"), Tertiary = hex("68686E"),
	Separator = hex("3D3D40"), Fill = hex("48484C"), Hover = hex("FFFFFF"),
	SwitchOff = hex("5A5A5F"), Accent = hex("0091FF"),
	Rim = hex("FFFFFF"),
}
Library.Accents = {
	Blue = hex("0088FF"), Purple = hex("CB30E0"), Pink = hex("FF2D55"), Red = hex("FF383C"),
	Orange = hex("FF8D28"), Yellow = hex("FFCC00"), Green = hex("34C759"), Mint = hex("00C8B3"), Indigo = hex("6155F5"),
}
Library.GlassOpacity = 0.75
function Library:AddTheme(name, tokens)
	assert(type(name) == "string" and type(tokens) == "table", "AddTheme(name, tokens)")
	local base = self.Themes[tokens.Base or "Light"] or self.Themes.Light
	self.Themes[name] = setmetatable(tokens, {__index = base})
end
function Library:AddAccent(name, color) self.Accents[name] = color end
local Window = {}
Window.__index = Window
Library.Translations = {}
Library._patterns, Library._finished = {}, {}
local OWN_TEXTS = {
	de = {
		["Search"] = "Suchen", ["No results for “{}”"] = "Keine Ergebnisse für „{}“", ["None"] = "Keine", ["now"] = "jetzt",
		["Good Morning"] = "Guten Morgen", ["Good Afternoon"] = "Guten Tag", ["Good Evening"] = "Guten Abend", ["Good Night"] = "Gute Nacht",
		["Mon"] = "Mo", ["Tue"] = "Di", ["Wed"] = "Mi", ["Thu"] = "Do", ["Fri"] = "Fr", ["Sat"] = "Sa", ["Sun"] = "So",
		["Mar"] = "Mär", ["May"] = "Mai", ["Oct"] = "Okt", ["Dec"] = "Dez",
		["Enter your key to continue."] = "Gib deinen Key ein, um fortzufahren.", ["Key"] = "Key", ["Continue"] = "Weiter", ["Get Key"] = "Key holen",
		["Please enter a key."] = "Bitte gib einen Key ein.", ["Invalid key. Try again."] = "Ungültiger Key. Versuch es nochmal.",
		["Too fast. Slow down."] = "Zu schnell. Warte kurz.", ["Checking…"] = "Wird geprüft …", ["Access Granted"] = "Zugriff gewährt",
		["Link copied. Paste it into your browser."] = "Link kopiert. Füge ihn in deinem Browser ein.",
		["Appearance"] = "Darstellung", ["Theme"] = "Design", ["Accent"] = "Akzentfarbe", ["Effects"] = "Effekte", ["Tinted Glass"] = "Getöntes Glas", ["Tinted Elements"] = "Getönte Elemente", ["Language"] = "Sprache", ["Time Format"] = "Uhrzeit", ["12-Hour"] = "12 Stunden", ["24-Hour"] = "24 Stunden",
		["Light"] = "Hell", ["Dark"] = "Dunkel", ["Auto"] = "Automatisch", ["High"] = "Hoch", ["Low"] = "Niedrig", ["Off"] = "Aus",
		["Blue"] = "Blau", ["Purple"] = "Lila", ["Red"] = "Rot", ["Yellow"] = "Gelb", ["Green"] = "Grün",
		["Configs & Macros"] = "Configs & Makros", ["Macros"] = "Makros", ["Macro"] = "Makro",
		["This executor cannot save files."] = "Dieser Executor kann keine Dateien speichern.",
		["My Config"] = "Meine Config", ["My Macro"] = "Mein Makro", ["Saved Config"] = "Gespeicherte Config", ["Saved Macro"] = "Gespeichertes Makro",
		["Ready"] = "Bereit", ["Save"] = "Speichern", ["Delete"] = "Löschen", ["Deleted"] = "Gelöscht", ["Tap again to delete"] = "Zum Löschen nochmal tippen", ["Load"] = "Laden", ["Saved"] = "Gespeichert", ["Loaded"] = "Geladen", ["Not found"] = "Nicht gefunden",
		["Enter a valid name"] = "Gültigen Namen eingeben", ["Load on Start"] = "Beim Start laden", ["Play on Start"] = "Beim Start abspielen",
		["Repeat"] = "Wiederholen", ["Start Recording"] = "Aufnahme starten", ["Stop and Save"] = "Stoppen und speichern", ["Play"] = "Abspielen", ["Stop Playback"] = "Wiedergabe stoppen", ["Stop"] = "Stopp",
		["Recording…"] = "Nimmt auf …", ["Playing…"] = "Läuft …", ["Finished"] = "Fertig", ["Stopped"] = "Gestoppt", ["Stop recording first"] = "Erst Aufnahme stoppen",
		["Nothing recorded"] = "Nichts aufgenommen", ["{} steps saved"] = "{} Schritte gespeichert",
		["{} loaded."] = "{} geladen.", ["{} was not found."] = "{} wurde nicht gefunden.", ["{} is playing."] = "{} läuft.",
	},
}
local OWN_KEYWORDS = {
	["Appearance"] = "look, style, design, customize",
	["Theme"] = "dark mode, light mode, design, color, colour, background",
	["Accent"] = "color, colour, highlight",
	["Effects"] = "blur, glass, lag, anti lag, fps, performance, quality, graphics",
	["Liquid Glass"] = "flat, blur, transparent, lag, fps, performance, ios, apple",
	["Tinted Glass"] = "color, colour, transparent",
	["Tinted Elements"] = "color, colour, glass",
	["Time Format"] = "clock, am pm, 24h, 12h",
	["Language"] = "translate, translation, sprache, idioma, langue, lingua, taal, język, dil, язык, мова, bahasa, ngôn ngữ, ภาษา, 言語, 언어, 语言, 語言, اللغة, språk, sprog, kieli, keel, valoda, kalba, jazyk, nyelv, limbă, език, jezik, језик, gjuha, γλώσσα, भाषा, ভাষা, භාෂාව, ဘာသာစကား, ភាសា, ენა, тіл, lugha, wika",
	["Configs"] = "save, load, settings, profile, preset, backup",
	["Load on Start"] = "auto load, autoload, automatic",
	["Macros"] = "record, recorder, replay, repeat, loop",
}
local LANGUAGE_NAMES = {
	en = "English", de = "Deutsch", fr = "Français", es = "Español", pt = "Português", it = "Italiano", nl = "Nederlands", pl = "Polski",
	tr = "Türkçe", ru = "Русский", uk = "Українська", id = "Bahasa Indonesia", vi = "Tiếng Việt", th = "ไทย", ja = "日本語", ko = "한국어", zh = "简体中文", ["zh-tw"] = "繁體中文", ar = "العربية",
	fil = "Filipino", sv = "Svenska", da = "Dansk", nb = "Norsk", fi = "Suomi", et = "Eesti", lv = "Latviešu", lt = "Lietuvių", cs = "Čeština",
	sk = "Slovenčina", hu = "Magyar", ro = "Română", bg = "Български", hr = "Hrvatski", bs = "Bosanski", sr = "Srpski", sl = "Slovenščina",
	sq = "Shqip", el = "Ελληνικά", ms = "Bahasa Melayu", hi = "हिन्दी", bn = "বাংলা", si = "සිංහල", my = "မြန်မာ", km = "ខ្មែរ", ka = "ქართული", kk = "Қазақша", sw = "Kiswahili",
}
local LANGUAGE_ALIASES = {tl = "fil", no = "nb", ["zh-hk"] = "zh-tw", ["zh-mo"] = "zh-tw", ["zh-hant"] = "zh-tw"}
local DEVICE_LANGUAGES = {sw = true}
local RIGHT_TO_LEFT = {ar = true, he = true, fa = true, ur = true}
local function mirror(root)
	local alignment, side = Enum.TextXAlignment, Enum.HorizontalAlignment
	for _, object in ipairs(root:GetDescendants()) do
		if object:IsA("GuiObject") then
			local anchor, position = object.AnchorPoint, object.Position
			object.AnchorPoint = Vector2.new(1 - anchor.X, anchor.Y)
			object.Position = UDim2.new(1 - position.X.Scale, -position.X.Offset, position.Y.Scale, position.Y.Offset)
			if object:IsA("TextLabel") or object:IsA("TextBox") or object:IsA("TextButton") then
				local current = object.TextXAlignment
				object.TextXAlignment = current == alignment.Left and alignment.Right or current == alignment.Right and alignment.Left or current
			end
		elseif object:IsA("UIListLayout") and object.FillDirection == Enum.FillDirection.Horizontal then
			local current = object.HorizontalAlignment
			object.HorizontalAlignment = current == side.Left and side.Right or current == side.Right and side.Left or current
			for _, item in ipairs(object.Parent:GetChildren()) do
				if item:IsA("GuiObject") then item.LayoutOrder = -item.LayoutOrder end
			end
		elseif object:IsA("UIPadding") then
			object.PaddingLeft, object.PaddingRight = object.PaddingRight, object.PaddingLeft
		end
	end
end
local function mergeTranslations(dictionaries)
	for language, texts in pairs(dictionaries) do
		if type(texts) == "table" then
			language = string.lower(language)
			local known = Library.Translations[language] or {}
			Library.Translations[language] = known
			for key, text in pairs(texts) do
				if type(text) == "string" and text ~= "" then known[key] = text end
			end
		end
	end
	Library._foreign, Library._patterns, Library._finished = {}, {}, {}
	for _, window in ipairs(Library.Windows) do
		if window.LanguagePicker then window.LanguagePicker:Refresh(window:_languageNames()) end
		window:SetLanguage(window.Language)
	end
end
local function fetchDictionary(source, apply)
	local function decode(text)
		local ok, data = pcall(function() return HttpService:JSONDecode(text) end)
		return ok and type(data) == "table" and data or nil
	end
	local path = "ProtonUI/translations/" .. string.sub(string.gsub(source, "[^%w]", "_"), -80) .. ".json"
	local ok, cached = pcall(function() return isfile(path) and readfile(path) or nil end)
	cached = ok and cached or nil
	local function download()
		local loaded, text = pcall(function() return game:HttpGet(source) end)
		local data = loaded and text ~= cached and decode(text)
		if not data then return false end
		pcall(function()
			for _, folder in ipairs({"ProtonUI", "ProtonUI/translations"}) do
				if not isfolder(folder) then makefolder(folder) end
			end
			writefile(path, text)
		end)
		apply(data)
		return true
	end
	local data = cached and decode(cached)
	if not data then
		cached = nil
		local done = download()
		if not done then warn("[SilenceUI] could not load translations from " .. source) end
		return done
	end
	apply(data)
	task.spawn(download)
	return true
end
local fetchedLanguages = {}
function Library:AddTranslations(source)
	if type(source) == "table" then
		mergeTranslations(source)
		return true
	end
	if not string.find(source, "{}", 1, true) then return fetchDictionary(source, mergeTranslations) end
	self.LanguageFiles, fetchedLanguages = source, {}
	mergeTranslations({})
	return true
end
local function isAvailable(code)
	return Library.Translations[code] ~= nil or Library.LanguageFiles ~= nil and LANGUAGE_NAMES[code] ~= nil
end
local function fetchLanguage(code)
	if not Library.LanguageFiles or code == "en" or fetchedLanguages[code] or not LANGUAGE_NAMES[code] then return end
	fetchedLanguages[code] = true
	local source = string.gsub(Library.LanguageFiles, "{}", code)
	if not fetchDictionary(source, function(texts) mergeTranslations({[code] = texts}) end) then
		fetchedLanguages[code] = nil
	end
end
local function fill(text, ...)
	local values, index = {...}, 0
	if #values == 0 then return text end
	return (string.gsub(text, "{(%d*)}", function(number)
		index += 1
		return tostring(values[tonumber(number) or index])
	end))
end
local LIST_SEPARATORS = {"\n", "  ·  ", ", "}
local function patternsOf(language)
	local patterns = Library._patterns[language]
	if patterns then return patterns end
	patterns = {}
	for key, text in pairs(Library.Translations[language] or {}) do
		if string.find(key, "{}", 1, true) then
			local escaped = string.gsub(key, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
			table.insert(patterns, {Match = "^" .. string.gsub(escaped, "{}", "(.+)") .. "$", Text = text, Length = #string.gsub(key, "{}", "")})
		end
	end
	table.sort(patterns, function(a, b) return a.Length > b.Length end)
	Library._patterns[language] = patterns
	return patterns
end
local function translateFinished(language, text)
	local known = Library.Translations[language]
	if not known then return text end
	if known[text] then return known[text] end
	for _, pattern in ipairs(patternsOf(language)) do
		local values = {string.match(text, pattern.Match)}
		if #values > 0 then
			for index, value in ipairs(values) do values[index] = translateFinished(language, value) end
			return fill(pattern.Text, table.unpack(values))
		end
	end
	for _, separator in ipairs(LIST_SEPARATORS) do
		if string.find(text, separator, 1, true) then
			local parts = string.split(text, separator)
			for index, part in ipairs(parts) do parts[index] = translateFinished(language, part) end
			return table.concat(parts, separator)
		end
	end
	return text
end
function Window:Translate(text, ...)
	text = tostring(text)
	local language = self.LanguageCode
	local script, own = Library.Translations[language], OWN_TEXTS[language]
	local known = script and script[text] or own and own[text]
	if known or not script or select("#", ...) > 0 or not string.find(text, "%a") then return fill(known or text, ...) end
	local finished = Library._finished[language] or {}
	Library._finished[language] = finished
	if finished[text] then return finished[text] end
	local result = translateFinished(language, text)
	if not string.find(text, "%d") then finished[text] = result end
	return result
end
function Window:_say(object, property, text, ...)
	local values = {...}
	self:_bind(object, property, function() return self:Translate(text, table.unpack(values)) end)
end
function Window:_resolveLanguage(language)
	if language ~= "Auto" then return string.lower(language) end
	local locale = "en"
	for _, read in ipairs({
		function() return Players.LocalPlayer.LocaleId end,
		function() return LocalizationService.RobloxLocaleId end,
	}) do
		local ok, found = pcall(read)
		if ok and type(found) == "string" and found ~= "" and not string.match(string.lower(found), "^en") then
			locale = found
			break
		end
	end
	if string.match(string.lower(locale), "^en") then
		local read, device = pcall(function() return LocalizationService.SystemLocaleId end)
		device = read and string.match(string.lower(device), "^%a+")
		if device and DEVICE_LANGUAGES[device] and isAvailable(device) then return device end
	end
	locale = string.gsub(string.lower(locale), "_", "-")
	locale = LANGUAGE_ALIASES[locale] or locale
	if isAvailable(locale) then return locale end
	local short = string.match(locale, "^%a+") or "en"
	short = LANGUAGE_ALIASES[short] or short
	return isAvailable(short) and short or "en"
end
function Window:_languageName()
	if self.Language == "Auto" then return "Auto" end
	local code = string.lower(self.Language)
	return LANGUAGE_NAMES[code] or code
end
function Window:SetLanguage(language)
	self.Language = language
	local code = self:_resolveLanguage(language)
	self.LanguageCode = code
	if self.Destroyed then return end
	if not self.PageTitle then return fetchLanguage(code) end
	task.spawn(fetchLanguage, code)
	if self.LanguagePicker then self.LanguagePicker:Set(self:_languageName(), true) end
	self:_closeMenu()
	self:_repaint()
	self:_setPageTitle(self.PageTitleText or "")
	if self._greet then self._greet() end
	if self.Searching then self:_filter(self.SearchBox.Text) end
end
Library.Icons = {
	["search"] = "rbxassetid://121018724060431",
	["x"] = "rbxassetid://110786993356448",
	["minus"] = "rbxassetid://118026365011536",
	["maximize-2"] = "rbxassetid://73085922906397",
	["chevrons-up-down"] = "rbxassetid://131833120209646",
	["check"] = "rbxassetid://93898873302694",
	["panel-left"] = "rbxassetid://97419752870313",
	["palette"] = "rbxassetid://86350350950064",
	["folder"] = "rbxassetid://80846616596607",
	["circle"] = "rbxassetid://130359823580534",
	["circle-x"] = "rbxassetid://76821953846248",
	["sparkles"] = "rbxassetid://138635884129147",
}
local ICON_PACK = "https://raw.githubusercontent.com/t0x1c-dev/Proton-Services/refs/heads/main/UI/icons.luau"
local iconPack
function Library:AddIcon(name, image)
	if type(image) == "number" then image = "rbxassetid://" .. image end
	self.Icons[name] = image
end
function Library:AddIcons(icons)
	for name, image in pairs(icons) do self:AddIcon(name, image) end
end
local function readPack(source)
	local function load(read)
		return pcall(function() return loadstring(read(), "=SilenceUI.Icons")() end)
	end
	local ok, icons = load(function() return source or readfile("ProtonUI/icons.txt") end)
	if not source and (not ok or type(icons) ~= "table") then
		ok, icons = load(function()
			local text = game:HttpGet(ICON_PACK)
			if loadstring(text) then pcall(writefile, "ProtonUI/icons.txt", text) end
			return text
		end)
	end
	if not ok or type(icons) ~= "table" then
		warn("[SilenceUI] could not load the icon pack: " .. tostring(icons))
		return nil
	end
	return icons
end
function Library:LoadIcons(source)
	local icons = readPack(source)
	for name, image in pairs(icons or {}) do
		if not self.Icons[name] then self.Icons[name] = image end
	end
	return icons ~= nil
end
local BRANDS = {discord = "brand-discord.png", github = "brand-github.png"}
local SOLAR_PACK = "https://raw.githubusercontent.com/t0x1c-dev/Proton-Services/refs/heads/main/UI/solar.txt"
local SOLAR_STYLES = {"bold", "bold-duotone", "broken", "line-duotone", "linear", "outline"}
local solarPack
function Library:_findSolar(name)
	if not solarPack then
		local ok, text = pcall(function() return isfile("ProtonUI/solar.txt") and readfile("ProtonUI/solar.txt") end)
		if not ok or not text or #text < 100000 then
			ok, text = pcall(function() return game:HttpGet(SOLAR_PACK) end)
			if not ok or #text < 100000 then
				warn("[SilenceUI] could not load the Solar icons")
				return nil
			end
			pcall(writefile, "ProtonUI/solar.txt", text)
		end
		solarPack = text
	end
	local base, style = name, 1
	for index, ending in ipairs(SOLAR_STYLES) do
		if string.sub(name, -#ending - 1) == "-" .. ending then base, style = string.sub(name, 1, -#ending - 2), index end
	end
	local _, last = string.find(solarPack, "\n" .. base .. "=", 1, true)
	if not last then return nil end
	local ids = string.split(string.sub(solarPack, last + 1, string.find(solarPack, "\n", last, true) - 1), ",")
	local id = ids[style] ~= "" and ids[style] or ids[1]
	return id and id ~= "" and "rbxassetid://" .. id or nil
end
function Library:_findIcon(name)
	if string.sub(name, 1, 6) == "solar:" then
		self.Icons[name] = self.Icons[name] or self:_findSolar(string.sub(name, 7))
		return self.Icons[name]
	end
	if BRANDS[name] then
		local ok, image = pcall(cachedImage, ASSET_URL .. BRANDS[name], BRANDS[name])
		BRANDS[name] = nil
		if ok then self.Icons[name] = image end
	end
	if not self.Icons[name] then
		iconPack = iconPack or readPack() or {}
		self.Icons[name] = iconPack[name] or name == "discord" and iconPack["message-circle"] or nil
	end
	return self.Icons[name]
end
function Library:GetIcon(name)
	if name == nil or name == "" then return nil end
	if type(name) == "number" then return "rbxassetid://" .. name end
	if string.find(name, "://", 1, true) then return name end
	name = string.gsub(name, "^lucide:", "")
	local image = self:_findIcon(name)
	if not image then
		local kebab = string.gsub(name, "(%l)([%u%d])", "%1-%2")
		kebab = string.gsub(kebab, "(%d)(%u)", "%1-%2")
		image = self:_findIcon(string.lower(kebab))
	end
	if not image then warn("[SilenceUI] unknown icon: " .. name) end
	return image
end
function Library:GetImage(source)
	if source == nil or source == "" then return nil end
	if type(source) == "number" then return "rbxassetid://" .. source end
	local ok, image = pcall(function()
		if string.find(source, "^https?://") then
			return cachedImage(source, string.sub(string.gsub(source, "[^%w%.]", "_"), -80))
		end
		if string.find(source, "://", 1, true) then return source end
		return getcustomasset(source)
	end)
	if ok then return image end
	warn("[SilenceUI] could not load image: " .. tostring(image))
	return nil
end
local Tab = {}
Tab.__index = Tab
local Section = {}
Section.__index = Section
local SIDEBAR, INSET, ROW, HEADER = 280, 8, 52, 60
local RADIUS = 32
local EDGE = 7
local MIN_SIZE, MAX_SIZE = Vector2.new(480, 360), Vector2.new(1300, 900)
function Window:_connect(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(self.Connections, connection)
	return connection
end
function Window:_bind(object, property, token)
	regainRights()
	local list = self.Bindings[object]
	if not list then
		list = {}
		self.Bindings[object] = list
	end
	list[property] = token
	object[property] = type(token) == "function" and token(self.Theme) or self.Theme[token]
	return object
end
function Window:_text(props, token, parent)
	local label = create("TextLabel", {
		Text = "", BackgroundTransparency = 1, FontFace = font(), TextSize = 17,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	for key, value in pairs(props) do label[key] = value end
	if props.Text and props.Text ~= "" then self:_say(label, "Text", props.Text) end
	self:_bind(label, "TextColor3", token)
	label.Parent = parent
	return label
end
function Window:_icon(name, size, token, props, parent)
	local image = create("ImageLabel", {
		BackgroundTransparency = 1, Image = Library:GetIcon(name) or "", Size = UDim2.fromOffset(size, size),
	})
	for key, value in pairs(props or {}) do image[key] = value end
	self:_bind(image, "ImageColor3", token)
	image.Parent = parent
	return image
end
local function cornerLight(position)
	local t = math.clamp((position - 0.15) / 0.85, 0, 1)
	return 1 - t * t * (3 - 2 * t)
end
function Window:_tile(name, color, size, props, parent)
	local white = Color3.new(1, 1, 1)
	local edge = math.max(1, math.floor(size / 28 + 0.5))
	local tile = squircle(size * 0.25, {Size = UDim2.fromOffset(size, size), ImageColor3 = white})
	for key, value in pairs(props or {}) do tile[key] = value end
	local face = squircle(size * 0.25 - edge, {
		Position = UDim2.fromOffset(edge, edge), Size = UDim2.new(1, -edge * 2, 1, -edge * 2), ImageColor3 = white, ZIndex = 2,
	}, tile)
	local function base(theme) return (not self.Tinted or not self.Flat) and color or theme.Accent end
	self:_bind(create("UIGradient", {Rotation = 45}, tile), "Color", function(theme)
		local tone = base(theme)
		tile:SetAttribute("Tone", tone)
		face:SetAttribute("Tone", tone)
		if self.Flat then return ColorSequence.new(tone) end
		local keys = {}
		for step = 0, 19 do
			local position = step / 19
			local light = math.max(cornerLight((position - 0.07) / 0.24), cornerLight((0.93 - position) / 0.18) * 0.6)
			keys[step + 1] = ColorSequenceKeypoint.new(position, tone:Lerp(white, lerp(0.12, 0.45, light)))
		end
		return ColorSequence.new(keys)
	end)
	self:_bind(create("UIGradient", {Rotation = 90}, face), "Color", function(theme)
		local tone = base(theme)
		if self.Flat then return ColorSequence.new(tone) end
		return ColorSequence.new(tone:Lerp(white, 0.05), tone:Lerp(Color3.new(), 0.04))
	end)
	local glyph = math.floor(size * 0.31 + 0.5) * 2
	local symbol = create("ImageLabel", {
		BackgroundTransparency = 1, Image = Library:GetIcon(name) or "", ZIndex = 3,
		AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(glyph, glyph),
	}, tile)
	if not color then self:_bind(symbol, "ImageColor3", "OnAccent") end
	tile.Parent = parent
	return tile
end
local COLORED = {Search = true, SidebarButton = true, HeaderButton = true}
local function edgeStroke(window, glass, shape, color, position, spec)
	local stroke = create("UIStroke", {Thickness = 0.6, Color = color, BorderStrokePosition = position}, shape)
	window:_bind(stroke, "Enabled", function() return not window.Flat end)
	window:_bind(create("UIGradient", {Rotation = 90}, stroke), "Transparency", function(theme)
		local colored = glass and glass.color(theme)
		local ends, middle = table.unpack(colored and spec.colored or theme.Dark and spec.dark or spec.light)
		stroke.Thickness = colored and 1 or 0.6
		local key = NumberSequenceKeypoint.new
		return NumberSequence.new({key(0, ends), key(0.3, middle), key(0.7, middle), key(1, ends)})
	end)
	return stroke
end
function Window:_edge(shape, even, glass)
	local place = Enum.BorderStrokePosition
	return {
		edgeStroke(self, glass, shape, Color3.new(1, 1, 1), place.Inner, {colored = {0.55, 0.8}, dark = {0.8, even and 0.86 or 0.97}, light = {0, even and 0.4 or 0.9}}),
		edgeStroke(self, glass, shape, Color3.new(), place.Outer, {colored = {0.8, 0.65}, dark = {even and 0.5 or 1, 0.5}, light = {0.89, even and 0.89 or 0.7}}),
	}
end
function Window:_glassColor(theme, floats)
	local color = theme.Glass
	if self.Flat then color = (floats or not theme.Dark) and theme.Card or theme.Window:Lerp(theme.Fill, 0.7) end
	return self.Tinted and color:Lerp(theme.Accent, theme.Dark and 0.22 or 0.14) or color
end
function Window:_lensColor()
	return self.Tinted and self.Theme.Card:Lerp(self.Theme.Accent, 0.22) or self.Theme.Card
end
function Window:_isSolid() return self.Reduced or self.Flat end
function Window:_glass(props, radius, parent, flat, plain)
	local glass = {}
	local holder = create("Frame", {BackgroundTransparency = 1})
	for key, value in pairs(props) do holder[key] = value end
	corner(holder, radius)
	glass.Shadow = create("UIShadow", {
		BlurRadius = UDim.new(0, 24), Offset = UDim2.fromOffset(0, 7), Color = Color3.new(), Transparency = 0.9,
	}, holder)
	local group = create(flat and "Frame" or "CanvasGroup", {Size = UDim2.fromScale(1, 1)}, holder)
	self:_bind(group, "BackgroundColor3", "Window")
	corner(group, radius)
	glass.Backdrop = create("Frame", {Name = "Backdrop", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)}, group)
	local tint = create("Frame", {Name = "Tint", Size = UDim2.fromScale(1, 1), ZIndex = 2}, group)
	local floats = props.Name == "Menu"
	local sheen = not floats and not plain
	function glass.color(theme) return self.Tinted and COLORED[props.Name] and theme.Accent or nil end
	function glass.clear() return self:_isSolid() and 0 or 0.12 end
	function glass.tone(theme, gain)
		local color, clear = glass.color(theme), glass.clear()
		local function channel(value, behind) return math.clamp((math.min(value * gain, 1) - behind * clear) / (1 - clear), 0, 1) end
		return Color3.new(channel(color.R, theme.Window.R), channel(color.G, theme.Window.G), channel(color.B, theme.Window.B))
	end
	self:_bind(tint, "BackgroundColor3", function(theme)
		if glass.color(theme) then return glass.tone(theme, 1) end
		local color = self:_glassColor(theme, floats)
		return sheen and theme.Dark and not self.Flat and color:Lerp(Color3.new(1, 1, 1), 0.06) or color
	end)
	if sheen then
		local gradient = create("UIGradient", {Rotation = 90}, tint)
		self:_bind(gradient, "Enabled", function() return not self.Flat end)
		self:_bind(gradient, "Color", function(theme)
			local function key(position, value) return ColorSequenceKeypoint.new(position, Color3.new(value, value, value)) end
			if glass.color(theme) then return ColorSequence.new({key(0, 1), key(1, 0.96)}) end
			if theme.Dark then return ColorSequence.new({key(0, 1), key(0.13, 0.82), key(0.88, 0.82), key(1, 1)}) end
			return ColorSequence.new({key(0, 1), key(0.2, 0.975), key(0.5, 0.99), key(1, 1)})
		end)
	end
	if flat then corner(tint, radius) end
	self:_bind(tint, "BackgroundTransparency", function(theme)
		if glass.color(theme) then return glass.clear() end
		return self:_isSolid() and 0 or 1 - Library.GlassOpacity
	end)
	local clip = create("Frame", {Name = "Clip", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 5}, holder)
	glass.Content = create("Frame", {Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)}, clip)
	local rim = create("Frame", {Name = "Rim", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4}, holder)
	corner(rim, radius)
	glass.Strokes = self:_edge(rim, floats, glass)
	glass.Shadow.Enabled = floats or not self:_isSolid()
	glass.Holder, glass.Group, glass.Tint, glass.Rim = holder, group, tint, rim
	holder.Parent = parent
	self.Glasses = self.Glasses or setmetatable({}, {__mode = "k"})
	self.Glasses[holder] = glass
	return glass
end
local IMAGE_COPIES, IMAGE_ALPHA, GOLDEN_ANGLE = 16, 0.17, 2.39996
local IMAGE_PROPERTIES = {"Image", "ImageColor3", "ImageRectOffset", "ImageRectSize", "ScaleType", "SliceCenter", "SliceScale", "TileSize", "Rotation"}
local FRAME_PROPERTIES = {"BackgroundColor3", "Rotation"}
local UNSTYLED = Color3.fromRGB(163, 162, 165)
function Window:_capture(backdrop, source, origin, size, blur, scale, foreign)
	backdrop:ClearAllChildren()
	if self:_isSolid() then return end
	scale = scale or self:_scale()
	local low, high = origin - Vector2.one * blur * 2, origin + size * scale + Vector2.one * blur * 2
	local order = 0
	local function shadow(target, color, transparency, mode)
		create("UIShadow", {
			BlurRadius = UDim.new(0, blur), Offset = UDim2.new(), Color = color, Transparency = transparency,
			ShowBehindParent = true, Mode = mode or Enum.ApplyShadowMode.Shape,
		}, target)
	end
	local function visit(object, clipLow, clipHigh)
		if not object:IsA("GuiObject") or not object.Visible or object.Name == "Lens" then return end
		local position, extent = object.AbsolutePosition, object.AbsoluteSize
		local far = position + extent
		local inside = far.X > clipLow.X and far.Y > clipLow.Y and position.X < clipHigh.X and position.Y < clipHigh.Y
		if inside and extent.X > 0 and extent.Y > 0 then
			local place = {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset((position.X - origin.X) / scale, (position.Y - origin.Y) / scale),
				Size = UDim2.fromOffset(extent.X / scale, extent.Y / scale),
			}
			local function proxy(class)
				order += 1
				local item = create(class, place, backdrop)
				item.ZIndex = order
				return item
			end
			local function smear(class, transparency, properties)
				local gradient = object:FindFirstChildOfClass("UIGradient")
				for copy = 1, IMAGE_COPIES do
					local item = proxy(class)
					for _, property in ipairs(properties) do item[property] = object[property] end
					local distance, angle = blur * math.sqrt(copy / IMAGE_COPIES), copy * GOLDEN_ANGLE
					item.Position += UDim2.fromOffset(math.cos(angle) * distance, math.sin(angle) * distance)
					item[transparency] = 1 - (1 - object[transparency]) * IMAGE_ALPHA
					if gradient then gradient:Clone().Parent = item end
				end
			end
			local ours = not foreign or object:IsDescendantOf(self.Root)
			if object.BackgroundTransparency < 0.85 and (ours or object.BackgroundColor3 ~= UNSTYLED) then
				if not ours and object:FindFirstChildOfClass("UIGradient") then
					smear("Frame", "BackgroundTransparency", FRAME_PROPERTIES)
				else
					local item = proxy("Frame")
					local rounding = object:FindFirstChildOfClass("UICorner")
					if rounding then rounding:Clone().Parent = item end
					shadow(item, object.BackgroundColor3, object.BackgroundTransparency)
				end
			end
			local isImage = object:IsA("ImageLabel") or object:IsA("ImageButton")
			if not ours and isImage and object.Image ~= "" and object.ImageTransparency < 0.9 then
				smear("ImageLabel", "ImageTransparency", IMAGE_PROPERTIES)
			elseif ours and object:IsA("ImageLabel") and object.Image ~= "" and object.ImageTransparency < 0.9 then
				local item = proxy("Frame")
				local shaped = object.Name == "Squircle"
				corner(item, shaped and object:GetAttribute("Radius") or nil)
				shadow(item, object:GetAttribute("Tone") or object.ImageColor3, shaped and object.ImageTransparency or 0.6)
			elseif (object:IsA("TextLabel") or object:IsA("TextBox")) and object.Text ~= "" and object.TextTransparency < 0.9 then
				local item = proxy("TextLabel")
				item.Text, item.TextSize, item.FontFace = object.Text, object.TextSize, object.FontFace
				item.TextXAlignment, item.TextYAlignment = object.TextXAlignment, object.TextYAlignment
				item.TextWrapped, item.TextTransparency = object.TextWrapped, 1
				item.TextScaled, item.RichText = object.TextScaled, object.RichText
				shadow(item, object.TextColor3, 0.35, Enum.ApplyShadowMode.Text)
			end
		end
		if object.ClipsDescendants then
			clipLow = clipLow:Max(position)
			clipHigh = clipHigh:Min(far)
			if clipLow.X >= clipHigh.X or clipLow.Y >= clipHigh.Y then return end
		end
		local children = object:GetChildren()
		table.sort(children, function(a, b)
			return (a:IsA("GuiObject") and a.ZIndex or 0) < (b:IsA("GuiObject") and b.ZIndex or 0)
		end)
		for _, child in ipairs(children) do visit(child, clipLow, clipHigh) end
	end
	if typeof(source) == "Instance" then source = {source} end
	for _, object in ipairs(source) do visit(object, low, high) end
end
function Window:_gameInterface()
	local layers = {}
	local function add(parent)
		for _, layer in ipairs(parent and parent:GetChildren() or {}) do
			if layer:IsA("ScreenGui") and layer.Enabled and layer ~= self.Gui then table.insert(layers, layer) end
		end
	end
	pcall(function() add(Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")) end)
	table.sort(layers, function(a, b) return a.DisplayOrder < b.DisplayOrder end)
	pcall(function()
		local list = service("CoreGui"):FindFirstChild("PlayerList")
		if list and list:IsA("ScreenGui") and list.Enabled then table.insert(layers, list) end
	end)
	local objects = {}
	for _, layer in ipairs(layers) do
		pcall(function() table.move(layer:GetChildren(), 1, #layer:GetChildren(), #objects + 1, objects) end)
	end
	return objects
end
local DAY_SKY, NIGHT_SKY = Color3.fromRGB(110, 195, 235), Color3.fromRGB(18, 24, 44)
local Lighting = service("Lighting")
local worldRay = RaycastParams.new()
worldRay.FilterType = Enum.RaycastFilterType.Exclude
local function worldColor(x, y)
	local time = Lighting.ClockTime
	local night = time < 6 or time > 18
	local ray = workspace.CurrentCamera:ViewportPointToRay(x, y)
	worldRay.FilterDescendantsInstances = {}
	for _ = 1, 4 do
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 2000, worldRay)
		if not hit then break end
		if hit.Instance:IsA("Terrain") or hit.Instance.Transparency < 0.7 then
			local ok, color = pcall(function()
				return hit.Instance:IsA("Terrain") and hit.Instance:GetMaterialColor(hit.Material) or hit.Instance.Color
			end)
			if not ok then break end
			return night and color:Lerp(Color3.new(), 0.6) or color
		end
		worldRay:AddToFilter(hit.Instance)
	end
	return night and NIGHT_SKY or DAY_SKY
end
local WORLD_COLUMNS, WORLD_ROWS = 6, 2
function Window:_worldBlur(base, size, scale)
	local patches = {}
	local step = Vector2.new(size.X / WORLD_COLUMNS, size.Y / WORLD_ROWS)
	for row = 0, WORLD_ROWS - 1 do
		for column = 0, WORLD_COLUMNS - 1 do
			local patch = create("Frame", {BackgroundTransparency = 1, Position = UDim2.fromOffset(column * step.X, row * step.Y), Size = UDim2.fromOffset(step.X, step.Y)}, base)
			table.insert(patches, {
				shadow = create("UIShadow", {BlurRadius = UDim.new(0, 28), Offset = UDim2.new(), Transparency = 0.15, ShowBehindParent = true}, patch),
				middle = Vector2.new((column + 0.5) * step.X - size.X / 2, (row + 0.5) * step.Y) * scale,
			})
		end
	end
	return function(center, blend)
		local red, green, blue = 0, 0, 0
		for _, patch in ipairs(patches) do
			local color = patch.shadow.Color:Lerp(worldColor(center.X + patch.middle.X, center.Y + patch.middle.Y), blend)
			patch.shadow.Color = color
			red, green, blue = red + color.R, green + color.G, blue + color.B
		end
		base.BackgroundColor3 = Color3.new(red / #patches, green / #patches, blue / #patches)
	end
end
local THUMB_W, THUMB_H = 38, 24
function Window:_thumb(parent, describe, switch)
	local thumb = {x = 0}
	local width, height = THUMB_W, THUMB_H
	local holder = create("Frame", {
		Name = "Thumb", BackgroundColor3 = Color3.new(1, 1, 1), AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(THUMB_W, THUMB_H), ZIndex = 5,
	}, parent)
	corner(holder)
	self:_bind(create("UIShadow", {Name = "ThumbShadow", BlurRadius = UDim.new(0, 8), Offset = UDim2.fromOffset(0, switch and 0 or 1), Color = Color3.new(), Transparency = 0.82}, holder), "Enabled", function(theme)
		return not (theme.Dark and self:_isSolid())
	end)
	function thumb.render()
		if not switch then
			holder.Position = UDim2.fromScale(thumb.x / describe(), 0.5)
			return
		end
		local scale = pixelRatio * self.BaseScale
		local function snap(value) return math.max(1, math.floor(value * scale + 0.5)) / scale end
		local gap = snap(2)
		local trackWidth, trackHeight = snap(64), snap(28)
		width, height = snap(THUMB_W), trackHeight - gap * 2
		switch.track.Size = UDim2.fromScale(trackWidth / 64, trackHeight / 28)
		thumb.x = gap + width / 2 + (thumb.progress or 0) * (trackWidth - gap * 2 - width)
		local left, right = math.max(thumb.x - width / 2, 0), math.min(thumb.x + width / 2, trackWidth)
		holder.Position = UDim2.fromScale((left + right) / 2 / 64, trackHeight / 2 / 28)
		holder.Size = UDim2.fromScale((right - left) / 64, height / 28)
	end
	function thumb.move(x)
		if switch then thumb.progress = (x - switch.low) / (switch.high - switch.low) else thumb.x = x end
		thumb.render()
	end
	thumb.Holder = holder
	return thumb
end
function Window:_scale() return self.Zoom.Scale end
function Window:_drag(handle, begin, move, finish, sideways)
	self:_connect(handle.InputBegan, function(input)
		if not isPress(input) or self.ActiveInput then return end
		local start = input.Position
		local undecided = sideways and input.UserInputType == Enum.UserInputType.Touch
		local ignored = false
		if not undecided and begin(input) == false then return end
		self.ActiveInput = input
		local moving = UserInputService.InputChanged:Connect(function(changed)
			if ignored or self.Destroyed then return end
			if changed == input or (input.UserInputType == Enum.UserInputType.MouseButton1 and changed.UserInputType == Enum.UserInputType.MouseMovement) then
				local delta = changed.Position - start
				if undecided then
					if math.max(math.abs(delta.X), math.abs(delta.Y)) < 8 then return end
					undecided = false
					ignored = math.abs(delta.Y) >= math.abs(delta.X)
					if ignored then return end
					start, delta = changed.Position, Vector3.zero
					begin(changed)
				end
				move(delta, changed)
			end
		end)
		local ending
		ending = UserInputService.InputEnded:Connect(function(ended)
			if ended ~= input and not (input.UserInputType == Enum.UserInputType.MouseButton1 and ended.UserInputType == input.UserInputType) then return end
			moving:Disconnect()
			ending:Disconnect()
			self.ActiveInput, self.DragConnections = nil, nil
			if ignored or self.Destroyed then return end
			if undecided then begin(input) end
			if finish then finish() end
		end)
		self.DragConnections = {moving, ending}
	end)
end
function Window:_disconnect()
	for _, connection in ipairs(self.Connections) do connection:Disconnect() end
	for _, connection in ipairs(self.DragConnections or {}) do connection:Disconnect() end
	self.Connections, self.DragConnections = {}, nil
end
local MODE_FILE = "ProtonUI/theme.txt"
local function robloxTheme()
	local found = "Light"
	pcall(function()
		for _, folder in ipairs(game:GetService("CoreGui"):GetChildren()) do
			if string.find(folder.Name, "^FoundationStyleSheets") then
				for _, sheet in ipairs(folder:GetChildren()) do
					if string.find(sheet.Name, "Light", 1, true) then found = "Light" return end
					if string.find(sheet.Name, "Dark", 1, true) then found = "Dark" end
				end
			end
		end
	end)
	return found
end
local function automaticTheme()
	local ok, saved = pcall(function() return isfile(MODE_FILE) and readfile(MODE_FILE) end)
	if ok and (saved == "Light" or saved == "Dark") then return saved end
	return robloxTheme()
end
local function rememberMode(name)
	pcall(function()
		if name == robloxTheme() then
			if isfile(MODE_FILE) then delfile(MODE_FILE) end
			return
		end
		if not isfolder("ProtonUI") then makefolder("ProtonUI") end
		writefile(MODE_FILE, name)
	end)
end
local function brightness(color) return color.R * 0.299 + color.G * 0.587 + color.B * 0.114 end
local function newBase(options)
	local base = setmetatable({
		Title = options.Title or "SilenceUI", Folder = options.Folder or "SilenceUI",
		Connections = {}, Bindings = {}, Flat = options.LiquidGlass == false,
		Accent = options.Accent, Tinted = false, Greetings = options.Greetings, Banners = {},
		Quality = options.Quality or "Auto", Reduced = options.Quality == "Low",
		Logo = Library:GetImage(options.Logo), LogoColor = options.LogoBackground or Color3.new(),
	}, Window)
	base.Theme = setmetatable({}, {__index = function(_, token)
		if token == "Accent" and base.Accent then return base.Accent end
		if token == "SwitchOn" and (base.Accent or not (Library.Themes[base.ThemeName] or {}).SwitchOn) then
			local accent = base.Theme.Accent
			return accent:Lerp(Color3.new(), brightness(accent) > 0.8 and 0.25 or 0)
		end
		if token == "OnAccent" then return brightness(base.Theme.Accent) > 0.72 and Color3.new() or Color3.new(1, 1, 1) end
		return (Library.Themes[base.ThemeName] or Library.Themes.Light)[token]
	end})
	base:SetTheme(options.Theme or "Auto")
	if not base.ThemeName then base:SetTheme("Auto") end
	return base
end
local GUI_PARENTS = {
	function() return gethui() end,
	function() return service("CoreGui") end,
	function() return Players.LocalPlayer:WaitForChild("PlayerGui", 10) end,
}
local function newGui()
	local gui = create("ScreenGui", {
		AutoLocalize = false,
		Name = HttpService:GenerateGUID(false), IgnoreGuiInset = true, ResetOnSpawn = false,
		DisplayOrder = 1000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	for _, find in ipairs(GUI_PARENTS) do
		local placed = pcall(function() gui.Parent = find() end)
		if placed and gui.Parent then return gui end
	end
	error("[SilenceUI] this executor offers no place for the window")
end
function Library:CreateWindow(options)
	options = options or {}
	local window = newBase(options)
	window:_moveSaves()
	window.Tabs, window.Flags, window.FlagOrder, window.HeaderButtons, window.SwitchThumbs = {}, {}, {}, {}, {}
	if not window.Flat then Glass.load() end
	window.SidebarOpen, window.PageTitleWidth = true, 0
	window.Keywords = options.Keywords or {}
	local chosen = window:_savedValues()
	if chosen["SilenceUI/Theme"] then window:SetTheme(chosen["SilenceUI/Theme"]) end
	if chosen["SilenceUI/LiquidGlass"] ~= nil then window.Flat = chosen["SilenceUI/LiquidGlass"] == false end
	if options.Translations then Library:AddTranslations(options.Translations) end
	window.Clock = window:GetStart().clock or options.Clock or "Auto"
	window:SetLanguage(window:GetStart().language or options.Language or "Auto")
	window.Preferred, window.Scale = options.Size or Vector2.new(860, 580), options.Scale
	local size = window:_fit()
	window.Position = window:_inside(workspace.CurrentCamera.ViewportSize / 2, size)
	window.Size = size
	local gui = newGui()
	window.Gui = gui
	local holder = create("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size.X, size.Y)}, gui)
	corner(holder, RADIUS * 1.4)
	create("UIShadow", {BlurRadius = UDim.new(0, 50), Offset = UDim2.fromOffset(0, 18), Color = Color3.new(), Transparency = 0.6, Spread = UDim2.fromOffset(-4, -4), ShowBehindParent = true, ZIndex = -1}, holder)
	window.Holder = holder
	window.Zoom = create("UIScale", {}, holder)
	local root = create("Frame", {Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, Active = true}, holder)
	window.Root = root
	window:_bind(squircle(RADIUS, {Size = UDim2.fromScale(1, 1), ZIndex = 0}, root), "ImageColor3", "Window")
	window:_buildDetail()
	window:_buildSidebar(options)
	window:_buildControls()
	window:_buildResize()
	window:_buildHomeBar()
	window:_buildIcon(options)
	window:_showShadows()
	window.Overlay = create("Frame", {Name = "Overlay", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 80}, root)
	window.PositionX = newSpring(window.Position.X, 0.12, 1, function() window:_place() end, 0.05)
	window.PositionY = newSpring(window.Position.Y, 0.12, 1, function() window:_place() end, 0.05)
	window.SizeX = newSpring(size.X, 0.12, 1, function() window:_layout() end, 0.05)
	window.SizeY = newSpring(size.Y, 0.12, 1, function() window:_layout() end, 0.05)
	window.SidebarOpen = size.X >= 640
	window.SidebarSpring = newSpring(window.SidebarOpen and 1 or 0, 0.45, 1, function() window:_layout() end)
	window.Open = newSpring(0, 0.4, 0.85, function(value)
		window.Zoom.Scale = window.BaseScale * math.max(lerp(0.9, 1, value), 0.01)
	end)
	window:_place()
	window:_layout()
	window.Open.update(0)
	window.Open:To(1)
	window:_connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function() window:_refit() end)
	local checked = 0
	window:_connect(UserInputService.InputChanged, function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseMovement or os.clock() - checked < 0.5 then return end
		checked = os.clock()
		if updatePixelRatio() then window:_alignThumbs() end
	end)
	if options.ToggleKey ~= false then
		local toggleKey = options.ToggleKey or Enum.KeyCode.RightShift
		window:_connect(UserInputService.InputBegan, function(input, processed)
			if not processed and input.KeyCode == toggleKey then window:Minimize(not window.Minimized) end
		end)
	end
	table.insert(Library.Windows, window)
	if not window.Flat then Glass.load() end
	window.AutoSave = options.AutoSave
	window.IslandOff = options.StatusPill == false
	window.MenuKey = options.ToggleKey ~= false and (options.ToggleKey or Enum.KeyCode.RightShift) or nil
	window:_startKeys()
	window:_startAutoSave()
	Library:_startCleaner()
	return window
end
local function barHeight() return GuiService:GetGuiInset().Y end
function Library:_compactSize(viewport)
	local phone = isPhone()
	if not phone and not (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) then return nil end
	local scale, share = phone and PHONE_SCALE or 0.85, phone and 0.23 or 0.33
	local width = math.min(math.sqrt(viewport.X * viewport.Y * share * 1.35), viewport.X - 24)
	local height = math.min(viewport.X * viewport.Y * share / width, viewport.Y - barHeight() - 24)
	width = math.min(math.max(width / scale, 700), (viewport.X - 16) / scale)
	height = math.min(math.max(height / scale, 330), (viewport.Y - barHeight() - 16) / scale)
	return Vector2.new(math.floor(width), math.floor(height)), scale
end
function Window:_fit()
	local viewport = workspace.CurrentCamera.ViewportSize
	local wanted = self.Preferred
	local compact, scale = Library:_compactSize(viewport)
	if compact and not self.Scale then
		self.BaseScale = scale
		if not self.Resized then return compact end
	else
		self.BaseScale = self.Scale or math.clamp(math.min(viewport.X / (wanted.X + 40), viewport.Y / (wanted.Y + 40)), 0.8, 1)
	end
	local room = (viewport - Vector2.new(24, barHeight() + 24)) / self.BaseScale
	return Vector2.new(math.min(wanted.X, room.X), math.min(wanted.Y, room.Y))
end
function Window:_inside(position, size)
	local viewport, bar = workspace.CurrentCamera.ViewportSize, barHeight()
	local half, middle = size * self.BaseScale / 2, (viewport.Y + bar) / 2
	return Vector2.new(
		math.clamp(position.X, math.min(half.X, viewport.X / 2), math.max(viewport.X - half.X, viewport.X / 2)),
		math.clamp(position.Y, math.min(bar + half.Y, middle), math.max(viewport.Y - half.Y, middle))
	)
end
function Window:_isMobile()
	return UserInputService.TouchEnabled and (isPhone() or not UserInputService.KeyboardEnabled)
end
function Window:_alignThumbs()
	for thumb in pairs(self.SwitchThumbs) do thumb.render() end
end
function Window:_refit()
	if self.Destroyed then return end
	local viewport = workspace.CurrentCamera.ViewportSize
	if viewport.X < 50 or viewport.Y < 50 then return end
	local size = self:_fit()
	if not self.Morphing and not self.Minimized then self.Zoom.Scale = self.BaseScale end
	self:_setRestore(nil)
	updatePixelRatio()
	self:_alignThumbs()
	self:_showHomeBar()
	self.Held = nil
	self.Size = size
	self.SizeX:Snap(size.X)
	self.SizeY:Snap(size.Y)
	local position = self:_inside(self.Position, size)
	self.PositionX:Snap(position.X)
	self.PositionY:Snap(position.Y)
	self.IconSpot = Vector2.new(math.clamp(self.IconSpot.X, 40, viewport.X - 40), math.clamp(self.IconSpot.Y, barHeight() + 34, viewport.Y - 40))
	self:_morph()
end
local GRAB = {Left = 160, Right = 130, Height = 26}
local HOME_BAR = {Width = 130, Height = 4, Gap = 9, Touch = Vector2.new(240, 56)}
function Window:_reachable(left, top, width, height)
	local viewport, scale = workspace.CurrentCamera.ViewportSize, self.BaseScale
	left = math.clamp(left, GRAB.Left * scale - width, viewport.X - GRAB.Right * scale)
	local ok, buttons = pcall(function() return GuiService.TopbarInset.Min.X end)
	local isCovered = left + width < (ok and buttons or 0) + GRAB.Left * scale
	local highest = (isCovered and barHeight() or 0) + (GRAB.Height - HEADER) * scale
	local middle, reach = left + width / 2, HOME_BAR.Width * scale / 2
	if self.HomeBar.Visible and middle > reach and middle < viewport.X - reach then
		local isBarCovered = middle - reach < (ok and buttons or 0)
		highest = math.min(highest, (isBarCovered and barHeight() or 0) + 8 - height)
	end
	return left, math.clamp(top, highest, viewport.Y - GRAB.Height * scale)
end
local function even(value) return math.floor(value / 2 + 0.5) * 2 end
function Window:_onScreen(x, y)
	local screen = self.Gui.AbsoluteSize
	return UDim2.fromScale(x / math.max(screen.X, 1), y / math.max(screen.Y, 1))
end
function Window:_place()
	if self.Held then
		local width, height = self.SizeX.value * self.BaseScale, self.SizeY.value * self.BaseScale
		local left, top = self:_reachable(self.Held.X - width * self.Held.Share, self.Held.Top, width, height)
		self.PositionX:Hold(left + width / 2)
		self.PositionY:Hold(top + height / 2)
	end
	self.Position = Vector2.new(self.PositionX.value, self.PositionY.value)
	local half = Vector2.new(even(self.SizeX.value), even(self.SizeY.value)) * self.BaseScale / 2
	local left = math.floor((self.Position.X - half.X) * pixelRatio + 0.5) / pixelRatio
	local top = math.floor((self.Position.Y - half.Y) * pixelRatio + 0.5) / pixelRatio
	self.Holder.Position = self:_onScreen(left + half.X, top + half.Y)
end
function Window:_layout()
	local width, height = even(self.SizeX.value), even(self.SizeY.value)
	local open = self.SidebarSpring.value
	self.Holder.Size = UDim2.fromOffset(width, height)
	self:_place()
	self.Narrow = width < 640
	self.Scrim.Visible = self.Narrow and self.SidebarOpen
	self.Sidebar.Position = UDim2.fromOffset(lerp(-SIDEBAR - 24, INSET, open), INSET)
	local left = self.Narrow and 0 or math.floor((SIDEBAR + INSET) * math.max(open, 0) + 0.5)
	self.Detail.Position = UDim2.fromOffset(left, 0)
	self.Detail.Size = UDim2.new(1, -left, 1, 0)
	self:_header()
end
function Window:_setPageTitle(text)
	self.PageTitleText = text
	text = self:Translate(text)
	self.PageTitle.Text = text
	task.spawn(function()
		local width = textWidth(text, 17, SEMIBOLD)
		if self.Destroyed or self.PageTitle.Text ~= text then return end
		self.PageTitleWidth = width
		self:_header()
	end)
end
local function controlScale() return isPhone() and 1.4 or 1 end
local function controlSize(grown) return lerp(41, 92, grown) * controlScale(), lerp(22, 36, grown) * controlScale() end
function Window:_header()
	if not self.TitleBlock or not self.SidebarSpring then return end
	local open, grown = math.clamp(self.SidebarSpring.value, 0, 1), self.ControlSpring.value
	local closed = self.Narrow and 1 or 1 - open
	local controls = lerp(39, 26, grown) + controlSize(grown)
	local button = lerp(16, controls, closed)
	local shift = self.Narrow and math.max(SIDEBAR + INSET + 4 - button, 0) * open or 0
	self.SidebarButton.Holder.Position = UDim2.fromOffset(button + shift + 19, 31)
	local inSidebar = open > 0.5
	local x, room
	if inSidebar then
		x = INSET + controls - lerp(4, 0, grown)
		room = SIDEBAR + INSET - x - 10
	else
		x = controls + 50
		room = self.SizeX.value / 2 - self.PageTitleWidth / 2 - x - 16
	end
	local block, gap = self.TitleBlock, self.LogoImage and 40 or 0
	block.Position, block.Size = UDim2.fromOffset(x, 12), UDim2.fromOffset(math.max(room, gap), 40)
	local width = self.Detail.AbsoluteSize.X / math.max(self:_scale(), 0.01)
	local right = #self.HeaderButtons > 0 and #self.HeaderButtons * 46 + 16 or 14
	local left = button + 48 + (closed > 0.5 and self.LogoImage and 40 or 0)
	local inset = math.max(left, right)
	if (width - self.PageTitleWidth) / 2 >= inset then
		self.PageTitle.Position, self.PageTitle.Size = UDim2.fromOffset(inset, 0), UDim2.new(1, -inset * 2, 0, HEADER)
	else
		self.PageTitle.Position, self.PageTitle.Size = UDim2.fromOffset(left, 0), UDim2.new(1, -left - right, 0, HEADER)
	end
	self.PageTitle.TextTransparency = self.Narrow and math.min(open * 2, 1) or 0
	local hidden = 1 - math.clamp(math.abs(open - 0.5) * 2, 0, 1)
	for _, label in ipairs(self.TitleLabels) do label.TextTransparency = room - gap < 44 and 1 or hidden end
	if self.LogoImage then self.LogoImage.ImageTransparency, self.LogoImage.BackgroundTransparency = hidden, hidden end
end
function Window:_buildDetail()
	local detail = create("Frame", {Name = "Detail", BackgroundTransparency = 1, ZIndex = 2}, self.Root)
	self.Detail = detail
	self.Pages = create("Frame", {Name = "Pages", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, EDGE), Size = UDim2.new(1, 0, 1, -EDGE - 4)}, detail)
	local cover = create("Frame", {Name = "Cover", Position = UDim2.fromOffset(16, EDGE), Size = UDim2.new(1, -32, 0, HEADER + 14 - EDGE), ZIndex = 5}, detail)
	self:_bind(cover, "BackgroundColor3", "Window")
	create("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.55, 0.02), NumberSequenceKeypoint.new(1, 1),
	})}, cover)
	self.PageTitle = self:_text({
		Name = "PageTitle", Text = "", FontFace = font(SEMIBOLD), TextXAlignment = Enum.TextXAlignment.Center,
		Position = UDim2.fromOffset(120, 0), Size = UDim2.new(1, -240, 0, HEADER), ZIndex = 7,
	}, "Label", detail)
	self.Indicator = create("Frame", {Name = "Lens", AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(3, 40), BackgroundTransparency = 1, ZIndex = 4}, detail)
	corner(self.Indicator)
	self:_bind(self.Indicator, "BackgroundColor3", "Tertiary")
	self.IndicatorFade = newSpring(0, 0.3, 1, function(value) self.Indicator.BackgroundTransparency = 1 - math.clamp(value, 0, 1) end)
	local grip = create("Frame", {Name = "Grip", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, HEADER), ZIndex = 6, Active = true}, detail)
	self:_moveHandle(grip)
	local button = self:_glass({Name = "SidebarButton", Size = UDim2.fromOffset(38, 38), ZIndex = 8}, nil, detail, true)
	self:_icon("panel-left", 19, "Label", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)}, button.Content)
	self.SidebarButton = button
	self:_pressable(button.Holder, 0.14, function() self:SetSidebar(not self.SidebarOpen) end)
end
function Window:_moveHandle(handle, pressed)
	local pointer, share, top
	self:_drag(handle, function(input)
		self:_closeMenu()
		self:_removeFadingMenu()
		local size = Vector2.new(self.SizeX.value, self.SizeY.value) * self.BaseScale
		pointer = input.Position.X
		share = (pointer - self.Position.X) / size.X + 0.5
		top = self.Position.Y - size.Y / 2
		if pressed then pressed(true) end
	end, function(delta)
		if self.Restore then
			if delta.Magnitude < 6 then return end
			self.Size = self.Restore.size
			self:_setRestore(nil)
			self.SizeX:To(self.Size.X, 0.35, 1)
			self.SizeY:To(self.Size.Y, 0.35, 1)
		end
		self.Held = {X = pointer + delta.X, Share = share, Top = top + delta.Y}
		self:_place()
	end, function()
		if pressed then pressed(false) end
	end)
end
local function handleColor(theme) return theme.Dark and hex("C8C8CC") or hex("454545") end
function Window:_buildHomeBar()
	local touch = create("Frame", {
		Name = "HomeBar", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 1),
		Size = UDim2.fromOffset(HOME_BAR.Touch.X, HOME_BAR.Touch.Y), ZIndex = 90, Active = true,
	}, self.Holder)
	local bar = self:_bind(create("Frame", {AnchorPoint = Vector2.new(0.5, 0.5)}, touch), "BackgroundColor3", handleColor)
	corner(bar)
	local swell = newSpring(0, 0.3, 0.7, function(value)
		bar.Size = UDim2.fromOffset(lerp(HOME_BAR.Width, HOME_BAR.Width + 12, value), lerp(HOME_BAR.Height, HOME_BAR.Height + 1, value))
		bar.Position = UDim2.new(0.5, 0, 0, HOME_BAR.Gap + HOME_BAR.Height / 2)
	end)
	swell.update(0)
	self.HomeBar = touch
	self:_moveHandle(touch, function(isPressed) swell:To(isPressed and 1 or 0) end)
	self:_showHomeBar()
end
function Window:_showHomeBar()
	self.HomeBar.Visible = self.Restore == nil and self:_isMobile()
end
local PRESS = {
	Growth = 16, MaxGrowth = 0.36, Reach = 280, Shift = 0.24, Stretch = 0.165, Sideways = 1.6,
	Down = {0.2, 0.7}, Pull = {0.12, 1}, Release = {0.38, 0.375},
}
local Elastic = {Assets = "https://raw.githubusercontent.com/silencedevs/SilenceScripts/26805a577c59a8775218998223b38b08583f7ff2/libraries/silenceui/assets/"}
local glassFiles = {}
local function glassImage(file, props, parent)
	local image = create("ImageLabel", props, parent)
	image.BackgroundTransparency = 1
	local known = glassFiles[file]
	if not known then
		known = {waiting = {}}
		glassFiles[file] = known
		task.spawn(function()
			local ok, asset = pcall(cachedImage, Elastic.Assets .. file, "su-" .. file)
			known.asset = ok and asset or ""
			for _, waiting in ipairs(known.waiting) do waiting.Image = known.asset end
			known.waiting = {}
		end)
	end
	if known.asset then image.Image = known.asset else table.insert(known.waiting, image) end
	return image
end
local function follow(input, moved, ended)
	local mouse = input.UserInputType == Enum.UserInputType.MouseButton1
	local moving, ending
	moving = UserInputService.InputChanged:Connect(function(changed)
		if changed == input or (mouse and changed.UserInputType == Enum.UserInputType.MouseMovement) then moved(changed) end
	end)
	ending = UserInputService.InputEnded:Connect(function(released)
		if released ~= input and not (mouse and released.UserInputType == input.UserInputType) then return end
		moving:Disconnect()
		ending:Disconnect()
		ended()
	end)
	return {moving, ending}
end
local function newOval(glass, body)
	local fill = glassImage("glass-round.png", {Name = "Lens", Size = UDim2.fromScale(1, 1), Visible = false}, body)
	local images = {fill}
	local sheen = glass.Tint:FindFirstChildOfClass("UIGradient")
	if sheen then sheen:Clone().Parent = fill end
	for index, stroke in ipairs(glass.Strokes) do
		local grow = index == 1 and 0 or 1.2
		local ring = glassImage("glass-ring.png", {
			Name = "Lens", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, grow, 1, grow), ZIndex = 4, Visible = false,
		}, body)
		stroke:FindFirstChildOfClass("UIGradient"):Clone().Parent = ring
		table.insert(images, ring)
	end
	local oval = {shown = false, ready = false, fill = fill}
	task.spawn(function()
		local function loading()
			for _, file in ipairs({"glass-round.png", "glass-ring.png"}) do
				if not glassFiles[file].asset then return true end
			end
		end
		while loading() do task.wait() end
		for _, image in ipairs(images) do
			if image.Image == "" then return end
		end
		pcall(function() service("ContentProvider"):PreloadAsync(images) end)
		oval.ready = true
	end)
	function oval.show(shown)
		shown = shown and oval.ready
		if shown then
			local tint = glass.Tint
			fill.ImageColor3 = glass.Group.BackgroundColor3:Lerp(tint.BackgroundColor3, 1 - tint.BackgroundTransparency)
			for index, stroke in ipairs(glass.Strokes) do
				images[index + 1].ImageColor3 = stroke.Color
				images[index + 1].UIGradient.Transparency = stroke:FindFirstChildOfClass("UIGradient").Transparency
			end
			local gradient = fill:FindFirstChildOfClass("UIGradient")
			if gradient then gradient.Color = sheen.Color end
		end
		if shown == oval.shown then return end
		oval.shown = shown
		for _, image in ipairs(images) do image.Visible = shown end
		glass.Group.Visible, glass.Rim.Visible = not shown, not shown
	end
	return oval
end
local function pulled(distance) return math.sign(distance) * (1 - math.exp(-math.abs(distance))) end
function Window:_elastic(glass, raised)
	local holder = glass.Holder
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	local drawn = holder:GetChildren()
	local body = create("Frame", {
		Name = "Body", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
	}, holder)
	for _, object in ipairs(drawn) do object.Parent = body end
	local zoom = create("UIScale", {}, body)
	local light, direction, press, pullX, pullY
	local growth, slim, sideways, symbols = 0, 1, 1, {}
	local oval, sideX, sideY, strength, stage = nil, 0, 0, 1, nil
	local function raise(active)
		if not active then
			if stage and not self.Destroyed then
				body.Parent = holder
				stage:Destroy()
				stage = nil
			end
			return
		end
		local root = holder:FindFirstAncestor("Root")
		if not root then return end
		local scale = root.AbsoluteSize.X / math.max(root.Parent.Size.X.Offset, 1)
		if scale <= 0 then return end
		local place, size = (holder.AbsolutePosition - root.AbsolutePosition) / scale, holder.AbsoluteSize / scale
		if not stage then
			stage = create("Frame", {Name = "Lens", BackgroundTransparency = 1, ZIndex = 45}, root)
			body.Parent = stage
		end
		stage.Position, stage.Size = UDim2.fromOffset(place.X, place.Y), UDim2.fromOffset(size.X, size.Y)
	end
	local function draw()
		zoom.Scale = 1 + growth * press.value
		local x, y = pullX.value * sideways, pullY.value
		local stretch = math.exp(PRESS.Stretch * math.sqrt(slim) * (x * sideX - y * sideY))
		local active = press.target == 1 or press.value ~= 0 or x ~= 0 or y ~= 0
		if raised then raise(active) end
		if oval then oval.show(active and not self.Flat) end
		body.Size = UDim2.fromScale(stretch, 1 / stretch)
		body.Position = UDim2.fromScale(0.5 + PRESS.Shift * slim * x, 0.5 + PRESS.Shift * slim * y)
		for symbol, size in pairs(symbols) do symbol.Size = UDim2.fromOffset(size.X.Offset * stretch, size.Y.Offset / stretch) end
	end
	press, pullX, pullY = newSpring(0, 0.2, 0.7, draw, 0.004), newSpring(0, 0.12, 1, draw, 0.004), newSpring(0, 0.12, 1, draw, 0.004)
	local glow = newSpring(0, 0.18, 1, function(value)
		value = math.clamp(value, 0, 1)
		local color = glass.color(self.Theme)
		if color then
			local tone = glass.tone(self.Theme, 1 + 0.65 * strength * value)
			glass.Tint.BackgroundColor3 = tone
			if oval then oval.fill.ImageColor3 = self.Theme.Window:Lerp(tone, 1 - glass.clear()) end
		end
		if light then light[light:IsA("ImageLabel") and "ImageTransparency" or "BackgroundTransparency"] = color and 1 or 1 - value end
	end)
	local function aim(input)
		local offset = Vector2.new(input.Position.X, input.Position.Y) - body.AbsolutePosition - body.AbsoluteSize / 2
		local half = body.AbsoluteSize / 2
		local outside = Vector2.new(math.max(math.abs(offset.X) - half.X, 0), math.max(math.abs(offset.Y) - half.Y, 0)).Magnitude
		local away = math.clamp(outside / (150 * self:_scale()), 0, 1)
		if glass.color(self.Theme) then
			strength = 1 - 0.55 * away
			if glow.target == 1 then glow.update(glow.value) end
			return
		end
		if not direction then return end
		direction.Rotation = math.deg(math.atan2(offset.Y, offset.X))
		if not self.Theme.Dark then
			direction.Transparency = NumberSequence.new(0.55)
			return
		end
		local lean = 0.06 * math.clamp(offset.Magnitude / half.Y, 0, 1)
		local middle = 0.71 + 0.12 * away
		direction.Transparency = NumberSequence.new(middle + lean, middle - lean)
	end
	local held
	return body, function(input)
		if not isPress(input) or held then return end
		held = true
		local size, start = holder.AbsoluteSize / self:_scale(), input.Position
		local long = math.max(size.X, size.Y, 1)
		slim = (math.min(size.X, size.Y) / long) ^ 0.4
		sideways = math.min(PRESS.Sideways * size.Y / math.max(size.X, 1), 1)
		growth = math.min(PRESS.Growth / long, PRESS.MaxGrowth)
		if self.Flat then growth = -growth / 5 end
		if next(symbols) == nil then
			for _, object in ipairs(body:GetDescendants()) do
				if object:IsA("ImageLabel") and object.Size.X.Offset > 0 and object.Size.X.Scale == 0 then symbols[object] = object.Size end
			end
		end
		local round = math.abs(size.X - size.Y) < 1
		press:To(1, table.unpack(PRESS.Down))
		if not self.Flat then
			if round and not oval then oval = newOval(glass, body) end
			local missing = round and glassFiles["glass-round.png"].asset == ""
			if missing and light and light:IsA("ImageLabel") then
				light:Destroy()
				light = nil
			end
			if not light and not glass.color(self.Theme) then
				if round and not missing then
					light = glassImage("glass-round.png", {Name = "Lens", ImageTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 15}, body)
				else
					light = create("Frame", {Name = "Lens", BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 15}, body)
					corner(light)
				end
				direction = create("UIGradient", {}, light)
			end
			aim(input)
			glow:To(1, 0.18)
		end
		follow(input, function(changed)
			if self.Destroyed or self.Flat then return end
			local delta = (changed.Position - start) / (PRESS.Reach * self:_scale())
			pullX:To(pulled(delta.X), table.unpack(PRESS.Pull))
			pullY:To(pulled(delta.Y), table.unpack(PRESS.Pull))
			sideX, sideY = pullX.value < 0 and -1 or 1, pullY.value < 0 and -1 or 1
			aim(changed)
		end, function()
			held = false
			if self.Destroyed then return end
			for _, spring in ipairs({press, pullX, pullY}) do spring:To(0, table.unpack(PRESS.Release)) end
			sideX, sideY = pullX.value < 0 and -1 or 1, pullY.value < 0 and -1 or 1
			glow:To(0, 0.45)
		end)
	end
end
local function smooth(value)
	value = math.clamp(value, 0, 1)
	return value * value * (3 - 2 * value)
end
local function rubber(over, limit)
	return math.sign(over) * limit * (1 - 1 / (1 + 0.55 * math.abs(over) / limit))
end
local SLIDER_W, SLIDER_H = 37, 24
local SWITCH_LENS = {width = 58, height = 39, zoomX = 0.88, zoomY = 0.8, wall = {near = 5.9, far = 7.3, top = 0.8, radius = 13}}
local SLIDER_LENS = {width = 60, height = 38, zoomX = 1, zoomY = 1, start = 0.5, curve = 5}
local FILLET_SIZE = Vector2.new(120, 96)
local glassFiles = {}
local function glassImage(file, props, parent)
	local image = create("ImageLabel", props, parent)
	image.BackgroundTransparency = 1
	local known = glassFiles[file]
	if not known then
		known = {waiting = {}}
		glassFiles[file] = known
		task.spawn(function()
			local ok, asset = pcall(cachedImage, ASSET_URL .. file, file)
			known.asset = ok and asset or ""
			for _, waiting in ipairs(known.waiting) do waiting.Image = known.asset end
			known.waiting = {}
		end)
	end
	if known.asset then image.Image = known.asset else table.insert(known.waiting, image) end
	return image
end
local function rubber(over, limit)
	return math.sign(over) * limit * (1 - 1 / (1 + 0.55 * math.abs(over) / limit))
end
function Window:_sliderThumb(parent, describe, switch)
	describe = describe or function()
		return {width = switch.width, height = switch.height, color = switch.track.BackgroundColor3, first = 0, fill = switch.width, last = switch.width}
	end
	local shape = switch and SWITCH_LENS or SLIDER_LENS
	local thumb = {x = 0, stretch = 0}
	local restWidth, restHeight = SLIDER_W, SLIDER_H
	local function measure()
		local scale = pixelRatio * self.BaseScale
		local function snap(value) return math.max(1, math.floor(value * scale + 0.5)) / scale end
		local gap = snap(2)
		switch.width, switch.height = snap(64), snap(28)
		restWidth, restHeight = snap(SLIDER_W), switch.height - gap * 2
		switch.track.Size = UDim2.fromScale(switch.width / 64, switch.height / 28)
		thumb.x = gap + restWidth / 2 + thumb.progress * (switch.width - gap * 2 - restWidth)
	end
	local holder = create("Frame", {
		Name = "Thumb", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(SLIDER_W, SLIDER_H), ZIndex = 5,
	}, parent)
	corner(holder)
	local shadow = create("UIShadow", {Name = "ThumbShadow", Color = Color3.new(), Transparency = 0.82}, holder)
	local solid = create("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), ZIndex = 10}, holder)
	corner(solid)
	local strokes, lens = nil, nil
	local function buildRim()
		strokes = {}
		local key = NumberSequenceKeypoint.new
		for index, spec in ipairs({
			{0, 0.6, Color3.new(), 0, {key(0, 0.55), key(0.3, 0.8), key(0.7, 0.8), key(1, 0.55)}, 0, {key(0, 0.2), key(0.3, 0.35), key(0.7, 0.35), key(1, 0.2)}, 0.9},
			{0.6, 0.8, Color3.new(1, 1, 1), 90, {key(0, 0.4), key(0.1, 0.6), key(0.24, 1), key(0.76, 1), key(1, 0.4)}, 90, {key(0, 0.66), key(0.1, 0.86), key(0.24, 1), key(0.76, 1), key(1, 0.7)}, 0.5},
		}) do
			local frame = create("Frame", {
				Name = "Lens", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -spec[1] * 2, 1, -spec[1] * 2), ZIndex = 6,
			}, holder)
			corner(frame)
			local stroke = create("UIStroke", {Color = spec[3], BorderStrokePosition = Enum.BorderStrokePosition.Inner}, frame)
			self:_bind(stroke, "Thickness", function(theme) return theme.Dark and spec[8] or spec[2] end)
			local gradient = create("UIGradient", {}, stroke)
			self:_bind(gradient, "Rotation", function(theme) return theme.Dark and spec[6] or spec[4] end)
			self:_bind(gradient, "Transparency", function(theme)
				if index == 2 and switch and not theme.Dark then return NumberSequence.new(1) end
				return NumberSequence.new(theme.Dark and spec[7] or spec[5])
			end)
			table.insert(strokes, {stroke = stroke, frame = frame})
		end
	end
	local function buildLens()
		local group = create("CanvasGroup", {Name = "Lens", Size = UDim2.fromScale(1, 1), BackgroundColor3 = self.Theme.Card, ZIndex = 1}, holder)
		corner(group)
		lens = {group = group, funnels = {}}
		if not switch then
			lens.rest = create("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 1}, group)
			corner(lens.rest)
		end
		lens.copy = create("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 2}, group)
		corner(lens.copy)
		lens.haze = create("UIShadow", {Name = "ThumbShadow", Offset = UDim2.new(), Enabled = false}, lens.copy)
		if switch then
			lens.outer = create("Frame", {Size = UDim2.fromScale(1, 1), ZIndex = 1}, group)
			lens.outerLight = create("UIGradient", {}, lens.outer)
			lens.wall = create("Frame", {ZIndex = 2}, group)
			corner(lens.wall, shape.wall.radius)
			lens.copy.ZIndex = 3
		end
		for side = -1, 1, 2 do
			local funnel = {side = side, bites = {}}
			if not switch then funnel.block = create("Frame", {ZIndex = 4}, group) end
			for index, edge in ipairs({"Bottom", "Top"}) do
				if switch then
					local offset, size = Vector2.zero, FILLET_SIZE
					if side > 0 then offset, size = Vector2.new(FILLET_SIZE.X, 0), Vector2.new(-FILLET_SIZE.X, size.Y) end
					if index == 2 then offset, size = Vector2.new(offset.X, FILLET_SIZE.Y), Vector2.new(size.X, -FILLET_SIZE.Y) end
					funnel.bites[index] = {frame = glassImage("glass-fillet.png", {ZIndex = 4, ImageRectOffset = offset, ImageRectSize = size}, group)}
				else
					local bite = create("Frame", {ZIndex = 5}, group)
					funnel.bites[index] = {frame = bite, corner = corner(bite, 0), key = edge .. (side < 0 and "Left" or "Right") .. "Radius"}
				end
			end
			table.insert(lens.funnels, funnel)
		end
		local shade = glassImage("glass-shade.png", {Size = UDim2.fromScale(1, 1), ImageColor3 = Color3.new(), ZIndex = 6}, group)
		self:_bind(shade, "ImageTransparency", function(theme) return theme.Dark and 0.83 or 0.9 end)
	end
	function thumb.refract()
		if not holder.Parent or not lens then return end
		local track = describe()
		local press, glass = math.clamp(thumb.press.value, 0, 1), math.clamp(thumb.glass.value, 0, 1)
		local width, height = thumb.width, thumb.height
		local zoom = lerp(1, shape.zoomX, press)
		local white = Color3.new(1, 1, 1)
		local dark = self.Theme.Dark
		local _, strength = track.color:ToHSV()
		local lift = dark and lerp(0.1, 0.03, strength) or 0.05
		local color = track.color:Lerp(white, lift)
		local rest = not track.rest and color or dark and track.rest:Lerp(white, 0.075 * glass) or track.rest
		local trackHeight = track.height * lerp(1, shape.zoomY, press)
		local function show(frame, from, to)
			frame.Position = UDim2.fromScale(0.5 + ((from + to) / 2 - thumb.x) * zoom / width, 0.5)
			frame.Size = UDim2.fromScale(math.max(to - from, 0) * zoom / width, trackHeight / height)
		end
		local reaches = {thumb.x - track.first - width / 2, track.last - thumb.x - width / 2}
		local function beyond(side) return switch and 5 * math.clamp(reaches[side] / 1.5, 0, 1) or 0 end
		show(lens.copy, track.first - beyond(1), track.fill + beyond(2))
		lens.copy.BackgroundColor3 = color
		local blurred = glass < 0.97 and track.fill > track.first
		lens.copy.BackgroundTransparency = blurred and 1 - glass * glass or 0
		lens.haze.Enabled = blurred
		if blurred then
			lens.haze.Color, lens.haze.Transparency = color, 0.3
			lens.haze.BlurRadius = UDim.new(0, 1 + 9 * (1 - glass))
		end
		if lens.rest then
			show(lens.rest, track.first, track.last)
			lens.rest.BackgroundColor3 = rest
		end
		local card = self.Theme.Card:Lerp(white, dark and 0.088 * glass or 0)
		local gap = (height - trackHeight) / 2
		local function put(funnel, object, from, to, top, bottom)
			if funnel.side > 0 then from, to = width - to, width - from end
			object.Position = UDim2.fromScale(from / width, top / height)
			object.Size = UDim2.fromScale((to - from) / width, (bottom - top) / height)
		end
		if switch then
			local wall = shape.wall
			local covered, sides = {}, {}
			for index, reach in ipairs(reaches) do
				covered[index] = math.clamp((reach + 7) / 3, 0, 1) * glass
				sides[index] = (wall.near * math.clamp((reach + 6) / 6, 0, 1) + (wall.far - wall.near) * math.clamp(reach / 12, 0, 1)) * glass
			end
			lens.outer.BackgroundColor3 = color
			local key = NumberSequenceKeypoint.new
			lens.outerLight.Transparency = NumberSequence.new({
				key(0, 1 - covered[1]), key(0.27, 1 - covered[1]), key(0.42, 1 - math.max(covered[1], covered[2] * 0.7) * 0.6),
				key(0.58, 1 - math.max(covered[2], covered[1] * 0.7) * 0.6), key(0.73, 1 - covered[2]), key(1, 1 - covered[2]),
			})
			lens.wall.BackgroundColor3 = card
			lens.wall.Position = UDim2.fromScale(sides[1] / width, wall.top / height)
			lens.wall.Size = UDim2.fromScale((width - sides[1] - sides[2]) / width, 1 - wall.top * 2 / height)
			for index, funnel in ipairs(lens.funnels) do
				local transparency = 1 - math.clamp(reaches[index] / 1.5, 0, 1) * glass
				local from, size = sides[index] + 0.9, lerp(0.5, 1, math.clamp(reaches[index] / 12, 0, 1))
				for row, fillet in ipairs(funnel.bites) do
					local image = fillet.frame
					image.ImageColor3, image.ImageTransparency = color, transparency
					if row == 1 then put(funnel, image, from, from + 5 * size, gap - 2.2 * size, gap + 1.8 * size) else put(funnel, image, from, from + 5 * size, height - gap - 1.8 * size, height - gap + 2.2 * size) end
				end
			end
		else
			local start, curve = shape.start, shape.curve * height / shape.height
			for index, funnel in ipairs(lens.funnels) do
				local amount = math.clamp((reaches[index] + 2) / 4, 0, 1) * glass
				funnel.block.BackgroundColor3 = index == 1 and track.fill > track.first and color or rest
				funnel.block.BackgroundTransparency = 1 - amount
				put(funnel, funnel.block, 0, start + curve, 0, height)
				local stop = start + curve * 2
				for row, bite in ipairs(funnel.bites) do
					bite.frame.BackgroundColor3 = card
					bite.corner[bite.key] = UDim.new(0, curve)
					if row == 1 then put(funnel, bite.frame, start, stop, gap - 30, gap) else put(funnel, bite.frame, start, stop, height - gap, height - gap + 30) end
				end
			end
		end
		lens.group.BackgroundColor3 = card
	end
	function thumb.render()
		local press = thumb.press.value
		local glass = math.clamp(thumb.glass.value, 0, 1)
		if switch then measure() end
		thumb.width = lerp(restWidth, shape.width, press) * (1 + thumb.stretch)
		thumb.height = lerp(restHeight, shape.height, press) * (1 - thumb.stretch * 0.8)
		if switch then
			local x = thumb.x
			if self.Flat and press < 0.01 then
				local half = restWidth / 2
				local left, right = math.max(x - half, 0), math.min(x + half, switch.width)
				x, thumb.width = (left + right) / 2, right - left
			end
			holder.Position = UDim2.fromScale(x / 64, switch.height / 2 / 28)
			holder.Size = UDim2.fromScale(thumb.width / 64, thumb.height / 28)
		else
			local width, area = describe().width, 36
			holder.Position = UDim2.fromScale(thumb.x / width, 0.5)
			holder.Size = UDim2.fromScale(thumb.width / width, thumb.height / area)
		end
		shadow.BlurRadius = UDim.new(0, lerp(8, 12, glass))
		shadow.Offset = UDim2.fromOffset(0, lerp(switch and 0 or 1, 7, glass))
		solid.BackgroundTransparency = glass
		if glass > 0.01 then
			if not strokes then buildRim() end
			if not lens then buildLens() end
			for _, item in ipairs(strokes) do item.stroke.Transparency = 1 - glass end
			pendingLenses[thumb] = true
		elseif lens and thumb.glass.target == 0 then
			lens.group:Destroy()
			for _, item in ipairs(strokes) do item.frame:Destroy() end
			lens, strokes = nil, nil
		end
	end
	thumb.press = newSpring(0, 0.27, 0.5, function() thumb.render() end)
	thumb.glass = newSpring(0, 0.12, 1, function() thumb.render() end)
	local lastVelocity = 0
	thumb.jelly = newSpring(0, 2 * math.pi / 13.5, 0.45, function(value)
		thumb.stretch = math.clamp(value, -0.16, 0.12) * math.clamp(thumb.press.value, 0, 1)
		thumb.render()
	end)
	function thumb.move(x, velocity)
		if switch then thumb.progress = (x - switch.low) / (switch.high - switch.low) else thumb.x = x end
		if velocity and not self.Flat then
			thumb.jelly.velocity += math.clamp((math.abs(velocity) - math.abs(lastVelocity)) / 260, -1, 1)
			lastVelocity = velocity
			thumb.jelly:To(0)
		end
		thumb.render()
	end
	function thumb.down()
		if self.Flat then return end
		thumb.press:To(1, 0.27, 0.5)
		thumb.glass:To(1, 0.12)
	end
	function thumb.up()
		lastVelocity = 0
		if thumb.press.value == 0 and thumb.press.target == 0 then return end
		thumb.press:To(0, 0.44, 0.68)
		thumb.glass:To(0, 0.24)
	end
	thumb.Holder = holder
	return thumb
end
function Window:_pressable(holder, amount, callback)
	local glass = self.Glasses and self.Glasses[holder]
	if not glass then return self:_pressPlain(holder, amount, callback) end
	local _, down = self:_elastic(glass, true)
	local hit = create("TextButton", {Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20}, glass.Holder)
	self:_connect(hit.InputBegan, down)
	self:_connect(hit.Activated, function() callback() end)
end
function Window:_pressPlain(holder, amount, callback)
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	local zoom = create("UIScale", {}, holder)
	local baseSize, width, height, hidden = holder.Size, 1, 1, false
	local hit = create("TextButton", {Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 20}, holder)
	corner(hit)
	self:_bind(hit, "BackgroundColor3", "Hover")
	local spring = newSpring(1, 0.3, 0.65, function(value)
		zoom.Scale = value
		if not hidden then hit.BackgroundTransparency = 1 - (self.Flat and 0 or math.clamp((value - 1) / amount, 0, 1) * 0.1) end
	end)
	local stretchX, stretchY, oval
	local isRound = baseSize.X == baseSize.Y and baseSize.X.Scale == 0
	local function stretch()
		local x, y = stretchX.value, stretchY.value
		if isRound and Glass.ready(self) then
			oval = oval or Glass.oval(self, holder)
		end
		if isRound and oval then
			local size, pull = baseSize.X.Offset, math.sqrt(x * x + y * y)
			local along, across, angle = size + pull * 0.9, size - pull * 0.35, math.atan2(y, x)
			local shift = y
			if holder.Position.Y.Scale == 0 then
				local half = math.sqrt((along * math.sin(angle)) ^ 2 + (across * math.cos(angle)) ^ 2) / 2 * zoom.Scale
				shift = math.max(y, math.min(half + 3 - holder.Position.Y.Offset, 0))
			end
			holder.AnchorPoint = Vector2.new(0.5 - x / (size * zoom.Scale), 0.5 - shift / (size * zoom.Scale))
			if pull < 0.15 then
				hidden = false
				hit.BackgroundTransparency = 1 - (self.Flat and 0 or math.clamp((zoom.Scale - 1) / amount, 0, 1) * 0.1)
				return oval.hide()
			end
			hidden = true
			hit.BackgroundTransparency = 1
			return oval.draw(size, along, across, math.deg(angle), math.clamp((zoom.Scale - 1) / amount, 0, 1) * 0.1)
		end
		local wide, tall = math.abs(x) * 0.8 - math.abs(y) * 0.35, math.abs(y) * 0.8 - math.abs(x) * 0.35
		holder.Size = baseSize + UDim2.new(wide / width * baseSize.X.Scale, wide / width * baseSize.X.Offset, tall / height * baseSize.Y.Scale, tall / height * baseSize.Y.Offset)
		holder.AnchorPoint = Vector2.new(0.5 - x / ((width + wide) * zoom.Scale), 0.5 - y / ((height + tall) * zoom.Scale))
	end
	stretchX, stretchY = newSpring(0, 0.16, 0.8, stretch, 0.02), newSpring(0, 0.16, 0.8, stretch, 0.02)
	local reach, order, held = Vector2.zero, holder.ZIndex, false
	local function settle()
		if not held and not springs[stretchX] and not springs[stretchY] then holder.ZIndex = order end
	end
	self:_drag(hit, function()
		held, holder.ZIndex = true, order + 30
		if not springs[stretchX] and not springs[stretchY] then
			local size = holder.AbsoluteSize / (self:_scale() * zoom.Scale)
			width, height = math.max(size.X, 1), math.max(size.Y, 1)
			baseSize = holder.Size
		end
		reach = Vector2.zero
		spring:To(self.Flat and 1 - amount / 2 or 1 + amount, 0.3, 0.65)
	end, function(delta)
		reach = Vector2.new(delta.X, delta.Y) / self:_scale()
		if self.Flat then return end
		local stretchLimit = math.min(width, height) * 0.45
		local distance = reach.Magnitude
		local pull = distance > 0 and reach / distance * stretchLimit * (1 - math.exp(-distance / (stretchLimit * 4))) or Vector2.zero
		stretchX:To(pull.X, 0.16, 0.8)
		stretchY:To(pull.Y, 0.16, 0.8)
	end, function()
		spring:To(1, 0.4, 0.5)
		held = false
		stretchX:To(0, 0.42, 0.42, settle)
		stretchY:To(0, 0.42, 0.42, settle)
		if math.abs(reach.X) < width / 2 + 30 and math.abs(reach.Y) < height / 2 + 30 then callback() end
	end)
	self:_connect(hit.Activated, function(input)
		if input and not isPress(input) then callback() end
	end)
end
function Window:_copyLink(options)
	local copy = setclipboard or toclipboard
	local copied = type(copy) == "function" and pcall(copy, options.Link)
	self:Notify({
		Title = options.Title or "Link", Icon = options.Icon or "link", Color = options.Color,
		Text = copied and "Link copied. Paste it into your browser." or options.Link,
	})
end
function Window:AddButton(options)
	local glass = self:_glass({
		Name = "HeaderButton", Size = UDim2.fromOffset(38, 38), ZIndex = 8,
	}, nil, self.Detail, true)
	self:_icon(options.Icon or "link", 19, "Label", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)}, glass.Content)
	self:_pressable(glass.Holder, 0.14, function()
		if options.Link then self:_copyLink(options) end
		fire(options.Callback)
	end)
	table.insert(self.HeaderButtons, glass)
	for place, button in ipairs(self.HeaderButtons) do
		button.Holder.Position = UDim2.new(1, -35 - (#self.HeaderButtons - place) * 46, 0, 31)
	end
	self:_header()
end
function Window:SetSidebar(open)
	self.SidebarOpen = open
	self:_closeMenu()
	self.Scrim.Visible = self.Narrow and open
	self.Sidebar.Parent = self.SidebarStage
	self.SidebarSpring:To(open and 1 or 0, nil, nil, function()
		self.Sidebar.Parent = self.Root
		self._refreshSearch()
	end)
end
local function windowGlyph(file, fallback)
	local ok, image = pcall(cachedImage, ASSET_URL .. file, file)
	return ok and image or Library:GetIcon(fallback)
end
function Window:_setRestore(restore)
	self.Restore = restore
	self:_showHomeBar()
	if self.ZoomGlyph then self.ZoomGlyph.Image = restore and self.ShrinkImage or self.ExpandImage end
end
function Window:_buildControls()
	local glass = self:_glass({Name = "Controls", ZIndex = 40}, nil, self.Root, true)
	local specs = {
		{soft = hex("E07365"), vivid = hex("FB0B18"), glyph = "x", file = "window-close.png", ink = hex("A10000"), run = function() self:Destroy() end},
		{soft = hex("EEC161"), vivid = hex("FDC800"), glyph = "minus", file = "window-minimize.png", ink = hex("A06C07"), run = function() self:Minimize(true) end},
		{soft = hex("79C360"), vivid = hex("01CA48"), glyph = "maximize-2", file = "window-expand.png", ink = hex("006E01"), run = function() self:ToggleMaximize() end},
	}
	for index, spec in ipairs(specs) do
		spec.dot = create("TextButton", {Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5)}, glass.Content)
		corner(spec.dot)
		spec.glow = create("UIShadow", {BlurRadius = UDim.new(0, 12), Offset = UDim2.fromOffset(0, 6), Color = spec.vivid, Transparency = 1}, spec.dot)
		spec.icon = create("ImageLabel", {
			BackgroundTransparency = 1, Image = windowGlyph(spec.file, spec.glyph), ImageColor3 = spec.ink, ImageTransparency = 1,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		}, spec.dot)
		self:_connect(spec.dot.Activated, function()
			if self.ControlSpring.target == 1 and self.ControlSpring.value > 0.7 then spec.run() else self:_expandControls(true) end
		end)
	end
	local AREA = 200
	glass.Holder.Parent = create("Frame", {Name = "ControlArea", BackgroundTransparency = 1, Size = UDim2.fromOffset(AREA, AREA), ZIndex = 40}, self.Root)
	local function place(object, x, y, width, height)
		object.Position, object.Size = UDim2.fromScale(x / AREA, y / AREA), UDim2.fromScale(width / AREA, height / AREA)
	end
	self.ZoomGlyph, self.ExpandImage = specs[3].icon, specs[3].icon.Image
	self.ShrinkImage = windowGlyph("window-shrink.png", "minimize-2")
	self.ControlSpring = newSpring(0, 0.35, 0.8, function(value)
		local scale, width, height = controlScale(), controlSize(value)
		place(glass.Holder, lerp(22, 14, value), 31 - height / 2, width, height)
		local dot = lerp(6, 20, value) * scale
		for index, spec in ipairs(specs) do
			spec.dot.Position = UDim2.fromScale(0.5 + (index - 2) * lerp(10, 28, value) * scale / width, 0.5)
			spec.dot.Size = UDim2.fromScale(dot / width, dot / height)
			spec.dot.BackgroundColor3 = spec.soft:Lerp(spec.vivid, math.clamp(value, 0, 1))
			spec.glow.Transparency = lerp(1, 0.78, math.clamp(value, 0, 1))
			spec.icon.ImageTransparency = 1 - math.clamp((value - 0.6) / 0.4, 0, 1)
		end
		self:_header()
	end)
	self.ControlSpring.update(0)
	local hit = create("TextButton", {Text = "", BackgroundTransparency = 1, Position = UDim2.fromOffset(-12, -12), Size = UDim2.new(1, 24, 1, 24), ZIndex = 3}, glass.Holder)
	self:_connect(hit.Activated, function() self:_expandControls(true) end)
	self:_connect(glass.Holder.MouseEnter, function() if not isTouch() then self:_expandControls(true) end end)
	self:_connect(glass.Holder.MouseLeave, function() if not isTouch() then self:_expandControls(false) end end)
end
function Window:_expandControls(expanded)
	self.ControlToken = (self.ControlToken or 0) + 1
	local token = self.ControlToken
	if expanded then
		self.ControlSpring:To(1, 0.35, 0.8)
		if not isTouch() then return end
	end
	task.delay(expanded and 4 or 0.3, function()
		if not self.Destroyed and self.ControlToken == token then self.ControlSpring:To(0, 0.3, 1) end
	end)
end
function Window:ToggleMaximize()
	self:_closeMenu()
	local viewport = workspace.CurrentCamera.ViewportSize
	if self.Restore then
		local restore = self.Restore
		self:_setRestore(nil)
		self:_animateFrame(restore.position, restore.size)
	else
		self:_setRestore({position = self.Position, size = self.Size})
		local bar = barHeight()
		local margin = isPhone() and Vector2.new(24, 16) or Vector2.new(60, 42)
		local size = (viewport - margin - Vector2.new(0, bar)) / self.BaseScale
		self:_animateFrame(Vector2.new(viewport.X, viewport.Y + bar) / 2, size)
	end
end
function Window:_animateFrame(position, size)
	self.Size, self.Held = size, nil
	self.PositionX:To(position.X, 0.45, 0.9)
	self.PositionY:To(position.Y, 0.45, 0.9)
	self.SizeX:To(size.X, 0.45, 0.9)
	self.SizeY:To(size.Y, 0.45, 0.9)
end
function Window:_buildResize()
	local handle = create("Frame", {
		Name = "ResizeHandle", Size = UDim2.fromOffset(60, 60), Position = UDim2.new(1, 14, 1, 14),
		AnchorPoint = Vector2.new(1, 1), BackgroundTransparency = 1, ZIndex = 99, Active = true,
	}, self.Holder)
	local arcs = {}
	for index, file in ipairs({"resize-handle.png", "resize-handle-hover.png"}) do
		local ok, image = pcall(cachedImage, ASSET_URL .. file, file)
		arcs[index] = self:_bind(create("ImageLabel", {
			Name = "ResizeArc", BackgroundTransparency = 1, Image = ok and image or "", ZIndex = 97 + index,
			Position = UDim2.new(1, -RADIUS, 1, -RADIUS), Size = UDim2.fromOffset(40, 40),
		}, self.Holder), "ImageColor3", handleColor)
	end
	local grow = newSpring(0, 0.2, 1, function(value) arcs[2].ImageTransparency = 1 - math.clamp(value, 0, 1) end)
	grow.update(0)
	local from, top, bottom, resizing, hovering
	self:_drag(handle, function()
		self:_closeMenu()
		from, resizing, self.Held = self.Size, true, nil
		local half = self.Size.Y * self:_scale() / 2
		top, bottom = self.Position.Y - half, self.Position.Y + half
		self:_setRestore(nil)
		grow:To(1)
	end, function(delta)
		local scale = self:_scale()
		local height = (bottom + delta.Y - math.max(top - delta.Y, math.min(top, barHeight()))) / scale
		self.Size = Vector2.new(
			math.clamp(from.X + delta.X * 2 / scale, math.min(MIN_SIZE.X, from.X), MAX_SIZE.X), math.clamp(height, math.min(MIN_SIZE.Y, from.Y), MAX_SIZE.Y))
		self.PositionY:Hold(math.max((top + bottom) / 2, math.min(top, barHeight()) + self.Size.Y * scale / 2))
		self.Preferred, self.Resized = self.Size, true
		self.SizeX:Hold(self.Size.X)
		self.SizeY:Hold(self.Size.Y)
		self:_layout()
	end, function()
		resizing = false
		if not (hovering and UserInputService.MouseEnabled) then grow:To(0) end
	end)
	self:_connect(handle.MouseEnter, function() if isTouch() then return end hovering = true grow:To(1) end)
	self:_connect(handle.MouseLeave, function() hovering = false if not resizing then grow:To(0) end end)
	self._resizeSpring = grow
end
local function iconSize() return isPhone() and 41 or 58 end
function Window:_buildIcon(options)
	self.IconSpot = Vector2.new(workspace.CurrentCamera.ViewportSize.X / 2, barHeight() + 34)
	local shell = create("Frame", {Name = "AppIcon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Visible = false, Active = true}, self.Gui)
	self.Shell, self.ShellCorner = shell, corner(shell, RADIUS)
	create("UIShadow", {BlurRadius = UDim.new(0, 22), Offset = UDim2.fromOffset(0, 8), Color = Color3.new(), Transparency = 0.6}, shell)
	self.ShellZoom = create("UIScale", {}, shell)
	local group = self:_bind(create("CanvasGroup", {Size = UDim2.fromScale(1, 1)}, shell), "BackgroundColor3", "Window")
	self.ShellGroup, self.ShellGroupCorner = group, corner(group, RADIUS)
	self.Canvas = create("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)}, group)
	self.CanvasZoom = create("UIScale", {}, self.Canvas)
	local face = create("CanvasGroup", {Name = "Face", Size = UDim2.fromScale(1, 1), GroupTransparency = 1, ZIndex = 100}, group)
	self.Face = face
	if self.Logo then
		face.BackgroundColor3 = self.LogoColor
		create("ImageLabel", {BackgroundTransparency = 1, Image = self.Logo, ScaleType = Enum.ScaleType.Crop, Size = UDim2.fromScale(1, 1)}, face)
	else
		self:_bind(face, "BackgroundColor3", "Accent")
		create("ImageLabel", {
			BackgroundTransparency = 1, Image = Library:GetIcon(options.Icon or "sparkles") or "", ScaleType = Enum.ScaleType.Fit,
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.6, 0.6),
		}, face)
	end
	local rim = create("Frame", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 5}, shell)
	self.ShellRim = corner(rim, RADIUS)
	self.ShellStrokes = self:_edge(rim)
	for _, stroke in ipairs(self.ShellStrokes) do stroke.Transparency = 1 end
	self.MorphSize = newSpring(0, 0.42, 0.86, function() self:_morph() end)
	self.MorphMove = newSpring(0, 0.5, 0.84, function() self:_morph() end)
	self.IconSpring = newSpring(1, 0.3, 0.6, function(value) self.ShellZoom.Scale = value end)
	local from, moved
	self:_drag(shell, function()
		if not self.Minimized then return false end
		from, moved = self.IconSpot, false
		self.IconSpring:To(0.9, 0.2, 0.8)
	end, function(delta)
		if delta.Magnitude > 6 then moved = true end
		if not moved then return end
		local viewport = workspace.CurrentCamera.ViewportSize
		self.IconSpot = Vector2.new(math.clamp(from.X + delta.X, 40, viewport.X - 40), math.clamp(from.Y + delta.Y, barHeight() + 34, viewport.Y - 40))
		self:_morph()
	end, function()
		self.IconSpring:To(1, 0.35, 0.6)
		if not moved then self:Minimize(false) end
	end)
end
function Window:_morph()
	if not self.Shell or not self.Shell.Visible then return end
	local size, move = self.MorphSize.value, self.MorphMove.value
	local full = self.Size * self.BaseScale
	local icon = iconSize()
	local width, height = full.X * (icon / full.X) ^ size, full.Y * (icon / full.Y) ^ size
	self.Shell.Size = self:_onScreen(width, height)
	self.Shell.Position = self:_onScreen(lerp(self.Position.X, self.IconSpot.X, move), lerp(self.Position.Y, self.IconSpot.Y, move))
	self.CanvasZoom.Scale = math.max(width / self.Size.X, height / self.Size.Y)
	local radius = UDim.new(0, lerp(RADIUS * self.BaseScale, icon * 0.25, math.clamp(size, 0, 1)))
	self.ShellCorner.CornerRadius, self.ShellGroupCorner.CornerRadius, self.ShellRim.CornerRadius = radius, radius, radius
	local fade = math.clamp((size - 0.35) / 0.4, 0, 1)
	fade = fade * fade * (3 - 2 * fade)
	self.Face.GroupTransparency = 1 - fade
	for _, stroke in ipairs(self.ShellStrokes) do stroke.Transparency = 1 - fade end
end
function Window:Minimize(minimized)
	minimized = minimized == true
	if self.Destroyed or (self.Minimized == true) == minimized then return end
	self.Minimized = minimized
	self:_closeMenu()
	if self.Island then self.Island.refresh() end
	if self.Root.Parent ~= self.Canvas then
		self.Open:Snap(1)
		self.Canvas.Size = self.Holder.Size
		self.Root.Parent = self.Canvas
		self.Holder.Visible = false
		self.Shell.Visible = true
	end
	self.Root.Visible = true
	self.Root.Interactable = false
	self.Morphing = true
	local function done()
		if springs[self.MorphSize] or springs[self.MorphMove] then return end
		self.Morphing = false
		if minimized then
			self.Root.Visible = false
		else
			self.Root.Parent = self.Holder
			self.Root.Interactable = true
			self.Holder.Visible = true
			self.Shell.Visible = false
			task.defer(self._refreshSearch)
		end
	end
	self.MorphSize:To(minimized and 1 or 0, minimized and 0.42 or 0.45, minimized and 0.86 or 0.9, done)
	self.MorphMove:To(minimized and 1 or 0, minimized and 0.5 or 0.42, minimized and 0.84 or 0.92, done)
	self:_morph()
end
local WEEKDAYS = {"Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"}
local function formatTime(clock)
	if clock == "24h" then return os.date("%H:%M") end
	if clock == "12h" then return (string.gsub(os.date("%I:%M %p"), "^0", "")) end
	local ok, locale = pcall(function() return LocalizationService.SystemLocaleId end)
	locale = ok and string.gsub(string.lower(locale), "_", "-") or "en-us"
	if not string.find(locale, "-", 1, true) and locale ~= "en" then return os.date("%H:%M") end
	local formatted, text = pcall(function() return DateTime.now():FormatLocalTime("LT", locale) end)
	return formatted and text or os.date("%H:%M")
end
function Window:_pickGreeting(name, room, size)
	local now = os.date("*t")
	local slot = now.hour < 5 and "Night" or now.hour < 12 and "Morning" or now.hour < 18 and "Afternoon" or now.hour < 22 and "Evening" or "Night"
	local custom = self.Greetings
	if type(custom) == "function" then return tostring(custom(now.hour, name)) end
	local key = slot .. self.LanguageCode
	if self.Greeting and self.GreetingKey == key then return self.Greeting end
	local lists = custom and (custom[self.LanguageCode] or custom.en or custom) or {}
	local texts, fitting = {}, {}
	for _, list in ipairs({lists.Any or {}, lists[slot] or {}, lists[WEEKDAYS[now.wday]] or {}}) do
		for _, text in ipairs(type(list) == "table" and list or {list}) do table.insert(texts, text) end
	end
	if #texts == 0 then texts = {self:Translate("Good " .. slot) .. ", {name}"} end
	local shortest, least = nil, math.huge
	for _, text in ipairs(texts) do
		text = string.gsub(text, "{name}", function() return name end)
		local width = textWidth(text, size, SEMIBOLD)
		if width <= room then table.insert(fitting, text) end
		if width < least then shortest, least = text, width end
	end
	self.Greeting, self.GreetingKey = #fitting > 0 and fitting[math.random(#fitting)] or shortest, key
	return self.Greeting
end
function Window:_buildSidebar(options)
	local bar = create("Frame", {Name = "Sidebar", BackgroundTransparency = 1, Size = UDim2.new(0, SIDEBAR, 1, -INSET * 2), ZIndex = 20, Active = true}, self.Root)
	corner(bar, (RADIUS - INSET) * 1.4)
	create("UIShadow", {BlurRadius = UDim.new(0, 18), Offset = UDim2.fromOffset(0, 4), Color = Color3.new(), Transparency = 0.92, Spread = UDim2.fromOffset(-4, -4), ShowBehindParent = true, ZIndex = -1}, bar)
	self.Sidebar = bar
	self.Scrim = create("TextButton", {Name = "Scrim", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 19, Visible = false}, self.Root)
	self:_connect(self.Scrim.Activated, function() self:SetSidebar(false) end)
	self.SidebarStage = create("CanvasGroup", {Name = "SidebarStage", BackgroundTransparency = 1, Size = UDim2.new(0, SIDEBAR + INSET + 30, 1, 0), ZIndex = 20}, self.Root)
	local rounding = corner(self.SidebarStage, 0)
	rounding.TopLeftRadius, rounding.BottomLeftRadius = UDim.new(0, RADIUS), UDim.new(0, RADIUS)
	self:_bind(squircle(RADIUS - INSET, {Size = UDim2.fromScale(1, 1), ZIndex = 0}, bar), "ImageColor3", "Sidebar")
	local grip = create("Frame", {Name = "Grip", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 56), Active = true, ZIndex = 6}, bar)
	self:_moveHandle(grip)
	local block = create("Frame", {Name = "TitleBlock", BackgroundTransparency = 1, ZIndex = 30}, self.Root)
	self.TitleBlock, self.TitleLabels = block, {}
	local indent = 0
	if self.Logo then
		indent = 40
		self.LogoImage = create("ImageLabel", {
			Name = "Logo", Image = self.Logo, ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = self.LogoColor,
			Size = UDim2.fromOffset(32, 32), Position = UDim2.fromOffset(0, 3),
		}, block)
		corner(self.LogoImage, 8)
	end
	local hasDescription = options.Description and options.Description ~= ""
	table.insert(self.TitleLabels, self:_text({
		Text = self.Title, FontFace = font(SEMIBOLD), TextSize = 16, Position = UDim2.fromOffset(indent, 0), Size = UDim2.new(1, -indent, 0, hasDescription and 20 or 38),
	}, "Label", block))
	if hasDescription then
		table.insert(self.TitleLabels, self:_text({
			Text = options.Description, TextSize = 12, Position = UDim2.fromOffset(indent, 20), Size = UDim2.new(1, -indent, 0, 16),
		}, "Secondary", block))
	end
	local searchTop, footer = 60, 74
	local list = create("ScrollingFrame", {
		Name = "TabList", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, searchTop - 4), Size = UDim2.new(1, 0, 1, -searchTop - footer + 4),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 0, ScrollBarImageTransparency = 1, ScrollingDirection = Enum.ScrollingDirection.Y,
	}, bar)
	create("UIPadding", {PaddingTop = UDim.new(0, 56), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 8)}, list)
	create("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2)}, list)
	self.TabList = list
	local edge = create("CanvasGroup", {Name = "SearchEdge", Position = UDim2.fromOffset(4, searchTop - 6), Size = UDim2.new(1, -8, 0, 64), ZIndex = 4}, bar)
	self:_bind(edge, "BackgroundColor3", "Sidebar")
	create("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.7, 0), NumberSequenceKeypoint.new(1, 1),
	})}, edge)
	local edgeScene = create("Frame", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)}, edge)
	local veil = self:_bind(create("Frame", {Size = UDim2.fromScale(1, 1), ZIndex = 2}, edge), "BackgroundColor3", "Sidebar")
	create("UIGradient", {Rotation = 90, Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.15, 0.1), NumberSequenceKeypoint.new(0.8, 0.65), NumberSequenceKeypoint.new(1, 1),
	})}, veil)
	local search = self:_glass({Name = "Search", Position = UDim2.fromOffset(12, searchTop), Size = UDim2.new(1, -24, 0, 42), ZIndex = 5}, nil, bar)
	self:_icon("search", 17, "Secondary", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 15, 0.5, 0)}, search.Content)
	local box = create("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(40, 0), Size = UDim2.new(1, -76, 1, 0), FontFace = font(), TextSize = 16, ClipsDescendants = true,
		Text = "", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
	}, search.Content)
	self:_bind(box, "TextColor3", "Label")
	self:_bind(box, "PlaceholderColor3", "Secondary")
	self:_say(box, "PlaceholderText", "Search")
	local typed = 0
	self:_connect(box:GetPropertyChangedSignal("Text"), function()
		typed += 1
		local current = typed
		if box.Text == "" then return self:_filter("") end
		task.delay(0.12, function()
			if typed ~= current or self.Destroyed then return end
			for _, tab in ipairs(self.Tabs) do
				self:_build(tab)
				while tab.Building do task.wait() end
			end
			if typed == current and not self.Destroyed then self:_filter(box.Text) end
		end)
	end)
	self.SearchBox = box
	local clear = create("ImageButton", {
		BackgroundTransparency = 1, Image = Library:GetIcon("circle-x"), Visible = false, Size = UDim2.fromOffset(17, 17),
		AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 0), ZIndex = 2,
	}, search.Content)
	self:_bind(clear, "ImageColor3", "Secondary")
	self:_connect(box:GetPropertyChangedSignal("Text"), function() clear.Visible = box.Text ~= "" end)
	self:_connect(clear.Activated, function() box.Text = "" end)
	local down = select(2, self:_elastic(search))
	search.Holder.Position = UDim2.new(0.5, 0, 0, searchTop + 21)
	self:_connect(search.Holder.InputBegan, down)
	self:_connect(box.InputBegan, down)
	local scene = create("Frame", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)}, search.Backdrop)
	local captured = 0
	function self._refreshSearch()
		if self.Destroyed then return end
		captured = list.CanvasPosition.Y
		if self.Morphing or self.Minimized then return end
		for _, item in ipairs({{scene, search.Holder}, {edgeScene, edge}}) do
			item[1].Position = UDim2.new()
			self:_capture(item[1], list, item[2].AbsolutePosition, item[2].AbsoluteSize / self:_scale() + Vector2.new(0, 110), 8)
		end
	end
	self:_connect(list:GetPropertyChangedSignal("CanvasPosition"), function()
		local offset = list.CanvasPosition.Y - captured
		if math.abs(offset) > 90 then return self._refreshSearch() end
		local position = UDim2.fromOffset(0, -offset / self:_scale())
		scene.Position, edgeScene.Position = position, position
	end)
	local profile = create("Frame", {Name = "Profile", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, footer)}, bar)
	local line = create("Frame", {Position = UDim2.fromOffset(20, 0), Size = UDim2.new(1, -40, 0, 1)}, profile)
	self:_bind(line, "BackgroundColor3", "Separator")
	local player = Players.LocalPlayer
	local avatar = create("ImageLabel", {
		Position = UDim2.fromOffset(18, 15), Size = UDim2.fromOffset(44, 44),
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. player.UserId .. "&w=150&h=150",
	}, profile)
	corner(avatar)
	self:_bind(avatar, "BackgroundColor3", "Fill")
	local hello = self:_text({FontFace = font(SEMIBOLD), TextSize = 15, Position = UDim2.fromOffset(74, 17), Size = UDim2.new(1, -88, 0, 20)}, "Label", profile)
	local clock = self:_text({TextSize = 13, Position = UDim2.fromOffset(74, 38), Size = UDim2.new(1, -88, 0, 18)}, "Secondary", profile)
	function self._greet()
		task.spawn(function() hello.Text = self:_pickGreeting(player.DisplayName, SIDEBAR - 88, 15) end)
		clock.Text = self:GetTimeText("  ·  ")
	end
	self.ClockThread = task.spawn(function()
		while not self.Destroyed do
			self._greet()
			task.wait(60 - tonumber(os.date("%S")) + 0.05)
		end
	end)
end
function Window:GetTimeText(separator)
	local date = self:Translate(os.date("%a")) .. os.date(", %d ") .. self:Translate(os.date("%b")) .. os.date(" %Y")
	return formatTime(self.Clock) .. (separator or " · ") .. date
end
function Window:SetClock(clock)
	self.Clock = clock
	if self._greet then self._greet() end
end
local PLAIN_LETTERS = {
	[0xDF] = "ss", [0xC6] = "ae", [0xE6] = "ae", [0xD8] = "o", [0xF8] = "o", [0x152] = "oe", [0x153] = "oe",
	[0x141] = "l", [0x142] = "l", [0x110] = "d", [0x111] = "d", [0xD0] = "d", [0xF0] = "d", [0xDE] = "th", [0xFE] = "th",
	[0x131] = "i", [0x3C2] = utf8.char(0x3C3), [0x27] = "", [0x2019] = "",
}
local function fold(text)
	local ok, plain = pcall(utf8.nfdnormalize, text)
	if not ok then return (string.gsub(string.lower(text), "[\128-\255]", " ")) end
	local letters = {}
	for _, code in utf8.codes(plain) do
		local letter = PLAIN_LETTERS[code]
		if not letter then
			if code < 128 then
				letter = string.lower(string.char(code))
				if not string.find(letter, "[%w,]") then letter = " " end
			elseif code >= 0x300 and code <= 0x36F or code >= 0x200B and code <= 0x200F then
				letter = ""
			elseif code >= 0x2000 and code <= 0x206F or code >= 0x3000 and code <= 0x303F or code == 0xB7 or code == 0xA0 then
				letter = " "
			else
				if code >= 0x391 and code <= 0x3A9 or code >= 0x410 and code <= 0x42F then code += 32
				elseif code >= 0x400 and code <= 0x40F then code += 80
				elseif (code >= 0x48A and code <= 0x4BF or code >= 0x4D0 and code <= 0x52F) and code % 2 == 0 then code += 1 end
				letter = utf8.char(code)
			end
		end
		table.insert(letters, letter)
	end
	return table.concat(letters)
end
local function codepoints(text)
	local codes = {}
	for _, code in utf8.codes(text) do table.insert(codes, code) end
	return codes
end
local prepared = {}
local function prepare(text)
	local entry = prepared[text]
	if entry then return entry end
	local folded = fold(text)
	entry = {Words = {}, Phrases = {}, Text = " " .. string.gsub(folded, ",", " ")}
	for word in string.gmatch(entry.Text, "%S+") do table.insert(entry.Words, word) end
	for part in string.gmatch(folded, "[^,]+") do table.insert(entry.Phrases, (string.gsub(part, "%s", ""))) end
	prepared[text] = entry
	return entry
end
local function mistakes(typed, word, limit)
	local before, last, row = {}, {}, {}
	for column = 0, #word do last[column] = column end
	for index = 1, #typed do
		row = {[0] = index}
		local best = index
		for column = 1, #word do
			local same = typed[index] == word[column]
			local cost = math.min(last[column] + 1, row[column - 1] + 1, last[column - 1] + (same and 0 or 1))
			if index > 1 and column > 1 and typed[index] == word[column - 1] and typed[index - 1] == word[column] then
				cost = math.min(cost, before[column - 2] + 1)
			end
			row[column] = cost
			best = math.min(best, cost)
		end
		if best > limit then return math.huge end
		before, last = last, row
	end
	local least = math.huge
	for column = 0, #word do least = math.min(least, last[column]) end
	return least
end
local function tolerance(length) return length < 4 and 0 or length < 6 and 1 or length < 9 and 2 or 3 end
local function term(text)
	local codes = codepoints(text)
	return {Text = text, Codes = codes, Limit = tolerance(#codes), Ascii = not string.find(text, "[\128-\255]"), Known = {}}
end
local function parseQuery(text)
	local folded = string.gsub(fold(text), ",", " ")
	local query = {Words = {}}
	for word in string.gmatch(folded, "%S+") do table.insert(query.Words, term(word)) end
	if #query.Words == 0 then return nil end
	query.Whole = term((string.gsub(folded, "%s", "")))
	return query
end
local wordCodes = {}
local function isClose(typed, word, limit)
	local found = typed.Known[word]
	if not found then
		local codes = wordCodes[word] or codepoints(word)
		wordCodes[word] = codes
		local possible = typed.Limit > 0 and #codes >= #typed.Codes - typed.Limit
		found = possible and mistakes(typed.Codes, codes, typed.Limit) or math.huge
		typed.Known[word] = found
	end
	return found <= limit
end
local function hasWord(entry, typed, step)
	local wanted = step.Foreign and typed.Ascii and " " .. typed.Text or typed.Text
	if string.find(entry.Text, wanted, 1, true) then return true end
	if step.Limit then
		for _, word in ipairs(entry.Words) do if isClose(typed, word, step.Limit) then return true end end
	end
	return false
end
local function hasPhrase(entry, whole, step)
	if #whole.Codes < 3 then return false end
	for _, phrase in ipairs(entry.Phrases) do
		if step.Limit then
			if #phrase <= 40 and isClose(whole, phrase, step.Limit) then return true end
		else
			local at = string.find(phrase, whole.Text, 1, true)
			if at and (at == 1 or not step.Foreign) then return true end
		end
	end
	return false
end
local SEARCH_STEPS = {
	{}, {Foreign = true},
	{Limit = 1}, {Limit = 1, Foreign = true},
	{Limit = 2}, {Limit = 2, Foreign = true},
	{Limit = 3}, {Limit = 3, Foreign = true},
}
Library._foreign = {}
local function inAllLanguages(text)
	local list = Library._foreign[text]
	if list then return list end
	list = {}
	for _, source in ipairs({Library.Translations, OWN_TEXTS}) do
		for _, texts in pairs(source) do
			if texts[text] and not table.find(list, texts[text]) then table.insert(list, texts[text]) end
		end
	end
	Library._foreign[text] = list
	return list
end
function Window:_matches(texts, query, step)
	texts = type(texts) == "table" and texts or {texts}
	local entries = {}
	local function add(text)
		if not text or text == "" then return end
		if step.Foreign then
			for _, other in ipairs(inAllLanguages(text)) do table.insert(entries, prepare(other)) end
		else
			table.insert(entries, prepare(text))
			local shown = self:Translate(text)
			if shown ~= text then table.insert(entries, prepare(shown)) end
		end
	end
	for _, text in ipairs(texts) do add(text) end
	local title = texts[1]
	if title then
		add(self.Keywords[title])
		add(OWN_KEYWORDS[title])
	end
	for _, entry in ipairs(entries) do if hasPhrase(entry, query.Whole, step) then return true end end
	if step.Foreign and query.Whole.Ascii and #query.Whole.Codes < 3 then return false end
	for _, typed in ipairs(query.Words) do
		local found = false
		for _, entry in ipairs(entries) do
			if hasWord(entry, typed, step) then found = true break end
		end
		if not found then return false end
	end
	return true
end
function Window:_scan(query, step, pause)
	local hits = {}
	for _, tab in ipairs(self.Tabs) do
		if self:_matches(tab.Title, query, step) then hits[tab] = true end
		for _, section in ipairs(tab.Sections) do
			local any = false
			for _, row in ipairs(section.Rows) do
				if not row.Hidden and self:_matches(row.Search, query, step) then hits[row], any = true, true end
				if pause and pause() then return nil end
			end
			if not any and self:_matches(section.Title, query, step) then hits[section] = true end
		end
	end
	return hits
end
function Window:_searchFurther(query, text, keepScroll)
	local token = self.SearchToken
	task.delay(0.12, function()
		local most = query.Whole.Limit
		for _, typed in ipairs(query.Words) do most = math.max(most, typed.Limit) end
		local sliceStart = os.clock()
		local function pause()
			if os.clock() - sliceStart > 0.004 then
				task.wait()
				sliceStart = os.clock()
			end
			return self.Destroyed or self.SearchToken ~= token
		end
		if pause() then return end
		for index = 2, #SEARCH_STEPS do
			local step = SEARCH_STEPS[index]
			if not step.Limit or step.Limit <= most then
				local hits = self:_scan(query, step, pause)
				if not hits then return end
				if next(hits) then return self:_showResults(true, hits, text, keepScroll) end
			end
		end
		self:_showResults(true, {}, text, keepScroll)
	end)
end
function Window:_refilter()
	if self.FilterPending then return end
	self.FilterPending = true
	task.defer(function()
		self.FilterPending = false
		if not self.Destroyed and self.Searching then self:_filter(self.SearchBox.Text, true) end
	end)
end
function Window:_newPage(name)
	local page = create("ScrollingFrame", {
		Name = name, BackgroundTransparency = 1, Size = UDim2.new(1, -6, 1, 0), Visible = false, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 0, ScrollBarImageTransparency = 1, ScrollingDirection = Enum.ScrollingDirection.Y,
	}, self.Pages)
	create("UIPadding", {PaddingTop = UDim.new(0, HEADER + 10 - EDGE), PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 14), PaddingBottom = UDim.new(0, 34)}, page)
	create("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 22), HorizontalAlignment = Enum.HorizontalAlignment.Center}, page)
	self:_connect(page:GetPropertyChangedSignal("CanvasPosition"), function()
		self:_closeMenu()
		self:_indicate(page)
	end)
	return page
end
function Window:_indicate(page)
	local view, content = page.AbsoluteWindowSize.Y, page.AbsoluteCanvasSize.Y
	if not page.Visible or content <= view + 1 then return end
	local rail = self.SizeY.value - HEADER - RADIUS - 14
	local length = math.max(rail * view / content, 30)
	self.Indicator.Size = UDim2.fromOffset(3, length)
	self.Indicator.Position = UDim2.new(1, -5, 0, HEADER + 6 + (rail - length) * math.clamp(page.CanvasPosition.Y / (content - view), 0, 1))
	self.IndicatorFade:To(1)
	self.IndicatorToken = (self.IndicatorToken or 0) + 1
	local token = self.IndicatorToken
	task.delay(0.9, function()
		if not self.Destroyed and self.IndicatorToken == token then self.IndicatorFade:To(0, 0.45) end
	end)
end
function Window:_activePage() return self.Searching and self.SearchPage or self.Selected.Page end
function Window:_filter(text, keepScroll)
	local query = parseQuery(text)
	self.SearchToken = (self.SearchToken or 0) + 1
	local hits = query and self:_scan(query, SEARCH_STEPS[1]) or {}
	if query and not next(hits) then return self:_searchFurther(query, text, keepScroll) end
	self:_showResults(query ~= nil, hits, text, keepScroll)
end
function Window:_showResults(searching, hits, text, keepScroll)
	self:_closeMenu()
	if not self.SearchPage then
		self.SearchPage = self:_newPage("SearchPage")
		self.NoResults = self:_text({
			TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(1, 0, 0, 80), LayoutOrder = 0, Visible = false,
		}, "Secondary", self.SearchPage)
	end
	self.Searching = searching
	if not keepScroll then self.SearchPage.CanvasPosition = Vector2.zero end
	local order = 0
	for _, tab in ipairs(self.Tabs) do
		local wholeTab = hits[tab]
		local found = false
		for _, section in ipairs(tab.Sections) do
			local any = false
			for _, row in ipairs(section.Rows) do
				local match = not self.Searching or wholeTab or hits[section] or hits[row]
				row.Frame.Visible = match and not row.Hidden or false
				any = any or row.Frame.Visible
			end
			section:_shape()
			if self.Searching and any then
				order += 1
				self:_say(section.Heading, "Text", tab.Title)
				section.Heading.Visible = not found
				section.Frame.LayoutOrder, section.Frame.Parent = order, self.SearchPage
				found = true
			else
				self:_say(section.Heading, "Text", section.Title or "")
				section.Heading.Visible = section.Title ~= nil
				section.Frame.LayoutOrder, section.Frame.Parent = section.Order, tab.Page
			end
		end
		tab.Row.Visible = not self.Searching or found or wholeTab
		tab._paint()
	end
	self:_say(self.NoResults, "Text", "No results for “{}”", text)
	self.NoResults.Visible = self.Searching and order == 0
	self.SearchPage.Visible = self.Searching
	if self.Selected then
		self.Selected.Page.Visible = not self.Searching
		self:_setPageTitle(self.Searching and "Search" or self.Selected.Title)
	end
	task.defer(self._refreshSearch)
end
function Window:Tab(options)
	local tab = setmetatable({Window = self, Title = options.Title or "Tab", Flag = options.Flag or options.Title or "Tab", Sections = {}, Icon = options.Icon, Color = options.Color}, Tab)
	local row = create("TextButton", {Text = "", AutoButtonColor = false, Size = UDim2.new(1, 0, 0, 46), LayoutOrder = #self.Tabs, BackgroundTransparency = 1}, self.TabList)
	corner(row)
	self:_bind(row, "BackgroundColor3", "Hover")
	self:_tile(options.Icon or "circle", options.Color, 28, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0)}, row)
	tab.Label = self:_text({Text = tab.Title, TextSize = 16, Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -62, 1, 0)}, "Label", row)
	tab.Row = row
	tab.Highlight = newSpring(0, 0.22, 1, function(value) row.BackgroundTransparency = 1 - value end)
	tab.Page = self:_newPage("Page")
	local nudge = self:_nudge(row)
	local hovering, pressing = false, false
	function tab._paint()
		local selected = self.Selected == tab and not self.Searching
		tab.Highlight:To(pressing and 0.06 or hovering and not selected and 0.05 or 0)
		if self.Selected == tab and self.TabPill then self.TabPill.Visible = selected end
		tab.Label.FontFace = font(selected and SEMIBOLD or REGULAR)
	end
	self:_connect(row.MouseEnter, function() hovering = not isTouch() tab._paint() end)
	self:_connect(row.MouseLeave, function() hovering, pressing = false, false nudge(false) tab._paint() end)
	self:_connect(row.InputBegan, function(input) if isPress(input) then pressing = true nudge(true) tab._paint() end end)
	self:_connect(row.InputEnded, function(input) if isPress(input) then pressing = false nudge(false) tab._paint() end end)
	self:_connect(row.Activated, function()
		self:SelectTab(tab)
		if self.Narrow then self:SetSidebar(false) end
	end)
	table.insert(self.Tabs, tab)
	if not self.Selected then self:SelectTab(tab) end
	task.defer(self._refreshSearch)
	return tab
end
function Window:_nudge(frame)
	local padding = create("UIPadding", {}, frame)
	local spring = newSpring(0, 0.2, 0.8, function(value)
		padding.PaddingLeft, padding.PaddingRight = UDim.new(0, value), UDim.new(0, -value)
	end, 0.02)
	return function(pressed)
		if not pressed and spring.target == 0 then return end
		if pressed then spring:To(6, 0.2, 0.8) else spring:To(0, 0.4, self.Flat and 0.9 or 0.38) end
	end
end
function Window:_glide(previous, tab)
	local pill = self.TabPill
	if not pill then
		pill = create("Frame", {Name = "TabPill", BackgroundTransparency = 0.78, Size = UDim2.fromScale(1, 1), ZIndex = 0}, tab.Row)
		corner(pill)
		self:_bind(pill, "BackgroundColor3", "Accent")
		self.TabPill = pill
		self.TabGlide = newSpring(0, 0.38, 0.78, function(value, velocity)
			local stretch = self.Flat and 0 or math.min(math.abs(velocity) * 0.012, 14)
			pill.Position, pill.Size = UDim2.fromOffset(0, value - stretch / 2), UDim2.new(1, 0, 1, stretch)
		end, 0.05)
		self.PageVeil = self:_bind(create("Frame", {Name = "Lens", Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 50}, self.Pages), "BackgroundColor3", "Window")
		self.PageFade = newSpring(0, 0.28, 1, function(value)
			self.PageVeil.BackgroundTransparency, self.PageVeil.Visible = 1 - math.clamp(value, 0, 1), value > 0.01
		end)
		self.PageSlide = newSpring(0, 0.36, 0.86, function(value)
			if self.SlidingPage then self.SlidingPage.Position = UDim2.fromOffset(0, value) end
		end, 0.05)
	end
	if not previous then
		pill.Parent = tab.Row
		return
	end
	local distance = (pill.AbsolutePosition.Y - tab.Row.AbsolutePosition.Y) / math.max(self:_scale(), 0.01)
	pill.Parent = tab.Row
	self.TabGlide:Snap(distance)
	self.TabGlide:To(0)
	if self.SlidingPage then self.SlidingPage.Position = UDim2.new() end
	self.SlidingPage = tab.Page
	self.PageFade:Snap(0.85)
	self.PageFade:To(0)
	self.PageSlide:Snap(distance > 0 and -18 or 18)
	self.PageSlide:To(0)
end
function Window:SelectTab(tab)
	if self.Searching then self.SearchBox.Text = "" if self.Searching then self:_filter("") end end
	local previous = self.Selected
	if previous == tab then return end
	self:_closeMenu()
	self.Selected = tab
	task.spawn(self._build, self, tab)
	if previous then
		previous.Page.Visible = false
		previous._paint()
	end
	tab.Page.Visible = true
	self:_glide(previous, tab)
	tab._paint()
	self:_setPageTitle(tab.Title)
	task.delay(0.3, self._refreshSearch)
end
function Tab:Section(options)
	options = type(options) == "string" and {Title = options} or options or {}
	local window = self.Window
	local order = #self.Sections + 1
	local section = setmetatable({Window = window, Tab = self, Title = options.Title, Order = order, Rows = {}}, Section)
	table.insert(self.Sections, section)
	local frame = create("Frame", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = order}, self.Page)
	section.Frame = frame
	create("UISizeConstraint", {MaxSize = Vector2.new(800, math.huge)}, frame)
	create("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 7)}, frame)
	section.Heading = window:_text({Text = options.Title or "", Visible = options.Title ~= nil, FontFace = font(SEMIBOLD), TextSize = 16, Size = UDim2.new(1, 0, 0, 22), LayoutOrder = 1}, "Secondary", frame)
	create("UIPadding", {PaddingLeft = UDim.new(0, 20)}, section.Heading)
	local card = create("Frame", {Name = "Card", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 2}, frame)
	corner(card, 26)
	window:_bind(card, "BackgroundColor3", "Card")
	create("UIListLayout", {SortOrder = Enum.SortOrder.LayoutOrder}, card)
	section.Card = card
	if options.Description then
		local text = window:_text({
			Text = options.Description, TextSize = 13, TextWrapped = true, TextTruncate = Enum.TextTruncate.None,
			AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromScale(1, 0), LayoutOrder = 3,
		}, "Secondary", frame)
		create("UIPadding", {PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20)}, text)
	end
	return section
end
function Section:_shape()
	local visible = {}
	for _, row in ipairs(self.Rows) do
		if row.Frame.Visible then table.insert(visible, row) end
	end
	for index, row in ipairs(visible) do
		local top, bottom = UDim.new(0, index == 1 and 26 or 0), UDim.new(0, index == #visible and 26 or 0)
		if row.Rounding then
			row.Rounding.TopLeftRadius, row.Rounding.TopRightRadius = top, top
			row.Rounding.BottomLeftRadius, row.Rounding.BottomRightRadius = bottom, bottom
		end
		row.Line.Visible = index > 1
	end
end
local buildStart = 0
local function shareFrame()
	local now = os.clock()
	if Lazy.building then return end
	if now - buildStart > 0.1 then buildStart = now end
	if now - buildStart > 0.008 and coroutine.isyieldable() then
		task.wait()
		buildStart = os.clock()
	end
end
function Section:_row(options, height, interactive)
	shareFrame()
	local window = self.Window
	local count = #self.Rows
	local frame = create(interactive and "TextButton" or "Frame", {Size = UDim2.new(1, 0, 0, height or ROW), BackgroundTransparency = 1, LayoutOrder = count + 1}, self.Card)
	if interactive then frame.Text, frame.AutoButtonColor = "", false end
	local row = {Frame = frame}
	if interactive then
		window:_bind(frame, "BackgroundColor3", "Hover")
		row.Rounding = corner(frame, 0)
	end
	local left = 20
	if options.Icon then
		local tile = window:_tile(options.Icon, options.Color, 28, {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 16, 0.5, 0)}, frame)
		left = 56
		if options.Image then
			task.spawn(function()
				local image = Library:GetImage(options.Image)
				if not image or not tile.Parent then return end
				corner(create("ImageLabel", {BackgroundTransparency = 1, Image = image, ScaleType = Enum.ScaleType.Crop, AnchorPoint = tile.AnchorPoint, Position = tile.Position, Size = tile.Size}, frame))
				tile.Visible = false
			end)
		end
	end
	row.Left = left
	row.Line = create("Frame", {Position = UDim2.fromOffset(left, 0), Size = UDim2.new(1, -left - 20, 0, 1)}, frame)
	window:_bind(row.Line, "BackgroundColor3", "Separator")
	row.Search = {options.Title or "", options.Description or ""}
	table.insert(self.Rows, row)
	self:_shape()
	if options.Title then
		local tall = options.Description ~= nil
		row.Label = window:_text({
			Text = options.Title, TextSize = 16, Position = UDim2.fromOffset(left, tall and 7 or 0), Size = UDim2.new(1, -left - 90, 0, tall and 20 or ROW),
		}, "Label", frame)
		if tall then
			frame.AutomaticSize = Enum.AutomaticSize.Y
			local description = window:_text({
				Text = options.Description, TextSize = 12, TextWrapped = true, TextTruncate = Enum.TextTruncate.None,
				AutomaticSize = Enum.AutomaticSize.Y, Position = UDim2.fromOffset(left, 27), Size = UDim2.new(1, -left - 90, 0, 25), TextYAlignment = Enum.TextYAlignment.Top,
			}, "Secondary", frame)
			create("UIPadding", {PaddingBottom = UDim.new(0, 9)}, description)
		end
	end
	if interactive then
		local highlight = newSpring(0, 0.2, 1, function(value) frame.BackgroundTransparency = 1 - value end)
		local nudge = window:_nudge(frame)
		window:_connect(frame.MouseLeave, function() highlight:To(0) nudge(false) end)
		window:_connect(frame.InputBegan, function(input) if isPress(input) then highlight:To(0.1) nudge(true) end end)
		window:_connect(frame.InputEnded, function(input) if isPress(input) then highlight:To(0) nudge(false) end end)
	end
	return row
end
function Section:_register(options, element, kind)
	if element.Stub == "building" then
		element.Stub, element.Row = nil, self.Rows[#self.Rows]
		if element.Flag then
			Lazy.wrap(self.Window, element, options)
			self.Window:_attach(element)
		end
		return element
	end
	element.Kind = kind
	element.Row, element.Options, element.Section = not element.Stub and self.Rows[#self.Rows] or nil, options, self
	element.Default = type(element.Value) == "table" and table.clone(element.Value) or element.Value
	self.Window.LastElement = os.clock()
	if options.Flag == false then return element end
	local window = self.Window
	Lazy.wrap(window, element, options)
	local base = options.Flag or table.concat({self.Tab.Flag, self.Title or "", options.Title or kind}, "/")
	local flag, index = base, 1
	while window.Flags[flag] do
		index += 1
		flag = base .. "#" .. index
	end
	element.Flag = flag
	window.Flags[flag] = element
	table.insert(window.FlagOrder, flag)
	window:_prepare(element)
	if options.Save then
		element.Save = true
		function element:GetSaved() return window:_savedValues()[self.Flag] end
		function element:SaveNow() if self.Restored then window:_saveValue(self) end end
		window:_restoreSoon()
	end
	return element
end
function Section:Button(options)
	local window = self.Window
	local row = self:_row(options, nil, true)
	if options.Style ~= "Plain" then window:_bind(row.Label, "TextColor3", options.Destructive and function() return hex("FF383C") end or "Accent") end
	local element = Lazy.adopt(options, {})
	function element:Press(silent)
		if not silent then window:_record(element) end
		if options.Link then window:_copyLink(options) end
		fire(options.Callback)
	end
	function element:SetTitle(text, ...)
		row.Search = {text, options.Description or ""}
		window:_say(row.Label, "Text", text, ...)
	end
	window:_connect(row.Frame.Activated, function() element:Press() end)
	return self:_register(options, element, "Button")
end
function Section:_share(row, value, right, inLine)
	local title = row.Label
	title.Size = UDim2.new(1, -row.Left - right - 106, title.Size.Y.Scale, title.Size.Y.Offset)
	create("UISizeConstraint", {MinSize = Vector2.new(90, 0)}, value)
	local function fit()
		local height = inLine and title.Size.Y or UDim.new(1, 0)
		value.Size = UDim2.new(1, -row.Left - math.ceil(textWidth(title.Text, 16)) - 16 - right, height.Scale, height.Offset)
	end
	self.Window:_connect(title:GetPropertyChangedSignal("Text"), fit)
	task.spawn(fit)
end
function Section:Label(options)
	options = type(options) == "string" and {Title = options} or options
	local row = self:_row({
		Title = options.Title, Description = options.Description, Icon = options.Icon, Color = options.Color, Image = options.Image,
	}, nil, options.Callback ~= nil)
	if options.Callback then self.Window:_connect(row.Frame.Activated, function() fire(options.Callback) end) end
	local value = self.Window:_text({
		Text = tostring(options.Value or ""), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 16,
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, options.Description and 7 or 0), Size = UDim2.new(0.5, -20, 1, 0),
	}, "Secondary", row.Frame)
	self:_share(row, value, 20, options.Description ~= nil)
	local function setVisible(visible)
		if row.Hidden == not visible then return end
		regainRights()
		row.Hidden = not visible
		if self.Window.Searching then return self.Window:_refilter() end
		row.Frame.Visible = visible
		self:_shape()
	end
	if options.Visible == false then setVisible(false) end
	return Lazy.adopt(options, {
		SetTitle = function(_, text, ...)
			row.Search = {text, options.Description or ""}
			self.Window:_say(row.Label, "Text", text, ...)
		end,
		SetValue = function(_, text, ...) self.Window:_say(value, "Text", text, ...) end,
		SetVisible = function(_, visible) setVisible(visible == true) end,
	})
end
function Section:Paragraph(options)
	local window = self.Window
	local row = self:_row({})
	row.Search = options.Text
	row.Frame.AutomaticSize = Enum.AutomaticSize.Y
	row.Frame.Size = UDim2.fromScale(1, 0)
	local text = window:_text({
		Text = options.Text or "", TextSize = 15, TextWrapped = true, TextTruncate = Enum.TextTruncate.None,
		AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.fromScale(1, 0),
	}, "Label", row.Frame)
	create("UIPadding", {PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20), PaddingTop = UDim.new(0, 15), PaddingBottom = UDim.new(0, 15)}, text)
	local current = options.Text or ""
	return Lazy.adopt(options, {Set = function(_, value, ...)
		if value == current and select("#", ...) == 0 then return end
		current = value
		row.Search = value
		window:_say(text, "Text", value, ...)
	end})
end
function Section:Switch(options)
	local window = self.Window
	local row = self:_row(options)
	local element = Lazy.adopt(options, {Value = options.Default == true})
	local SIZE, MIN_X, MAX_X = Vector2.new(64, 28), 21, 43
	local area = create("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.fromOffset(SIZE.X, SIZE.Y), Active = true}, row.Frame)
	local track = create("Frame", {Size = UDim2.fromScale(1, 1)}, area)
	corner(track)
	local on = newSpring(element.Value and 1 or 0, 0.25, 1, function(value)
		track.BackgroundColor3 = window.Theme.SwitchOff:Lerp(window.Theme.SwitchOn, math.clamp(value, 0, 1))
	end)
	window:_bind(track, "BackgroundColor3", function(theme) return theme.SwitchOff:Lerp(theme.SwitchOn, math.clamp(on.target, 0, 1)) end)
	local thumb = window:_thumb(area, nil, {track = track, low = MIN_X, high = MAX_X})
	local travel = newSpring(element.Value and MAX_X or MIN_X, 0.42, 1, function(value, velocity) thumb.move(value, velocity) end, 0.02)
	element._thumb = thumb
	thumb.move(travel.value)
	window.SwitchThumbs[thumb] = true
	local liquid
	local MIDDLE = (MIN_X + MAX_X) / 2
	local function rest(value) return value and MAX_X or MIN_X end
	local function liquidColor()
		local theme, amount = window.Theme, liquid.on
		return theme.Card:Lerp(theme.SwitchOff, math.clamp(1 - amount * 2.2, 0, 1)):Lerp(theme.SwitchOn, math.clamp((amount - 0.12) / 0.7, 0, 1))
	end
	local function liquidEnd()
		liquid.view.destroy()
		liquid = nil
		travel:Hold(rest(element.Value))
		on:Snap(element.Value and 1 or 0)
		thumb.move(travel.value)
		thumb.Holder.Visible = true
	end
	local function liquidStep(dt)
		if not liquid then return false end
		if window.Destroyed or not area.Parent then return false end
		local now, moving = os.clock(), liquid.down
		if liquid.hold then
			moving = true
			if not liquid.down and now > liquid.hold then liquid.hold, liquid.pressTo, liquid.to = nil, 0, rest(element.Value) end
		end
		if Glass.ease(liquid, "press", liquid.pressTo, liquid.pressTo > liquid.press and 0.014 or 0.065, dt) then moving = true end
		if Glass.ease(liquid, "x", liquid.to, 0.07, dt, 0.02) then moving = true end
		if Glass.ease(liquid, "on", element.Value and 1 or 0, 0.028, dt) then moving = true end
		local color = liquidColor()
		track.BackgroundColor3 = color
		local shift = (liquid.x - MIDDLE) / Glass.Unit
		liquid.view.mask(1, math.clamp(math.floor(math.abs(shift) / 2 + 0.5), 0, 31), shift < 0, color)
		local rim = Color3.new(math.min(color.R * 0.9 + 30 / 255, 1), math.min(color.G + 48 / 255, 1), math.min(color.B * 0.9 + 30 / 255, 1))
		liquid.view.draw(UDim2.fromScale(liquid.x / SIZE.X, 0.5), liquid.press, window:_lensColor(), Glass.brightness(color), rim)
		if not moving then liquidEnd() end
		return moving
	end
	local function liquidStart()
		if not liquid then
			liquid = {view = Glass.view(area, true), x = math.clamp(travel.value, MIN_X, MAX_X), press = 0, on = element.Value and 1 or 0}
			travel:Stop()
			on:Hold(element.Value and 1 or 0)
			thumb.Holder.Visible = false
		end
		liquid.down, liquid.dragged, liquid.hold, liquid.pressTo, liquid.to = true, false, nil, 1, MIDDLE
		liquidStep(0)
		Glass.run(liquidStep)
	end
	local function show(value)
		if liquid then
			on:Hold(value and 1 or 0)
			if not liquid.down then
				liquid.to = rest(value)
				Glass.run(liquidStep)
			end
			return
		end
		if window:_unseen(self.Tab) then
			on:Snap(value and 1 or 0)
			return travel:Snap(rest(value))
		end
		on:To(value and 1 or 0)
		travel:To(value and MAX_X or MIN_X, window.Flat and 0.34 or 0.42, window.Flat and 0.5 or 1)
	end
	function element:Set(value, silent)
		value = value == true
		local changed = value ~= self.Value
		self.Value = value
		show(value)
		if changed and not silent then fire(options.Callback, value) end
	end
	local function commit(value)
		if value == element.Value then return show(value) end
		element:Set(value)
		window:_record(element)
	end
	function element:Tap(value)
		if not Glass.ready(window) or window:_unseen(self.Section.Tab) then return self:Set(value) end
		liquidStart()
		liquid.down, liquid.hold = false, os.clock() + 0.3
		self:Set(value)
		if liquid then
			liquid.to = rest(value)
			Glass.run(liquidStep)
		end
	end
	local from, moved, shown, began
	window:_drag(area, function()
		from, moved, shown, began = travel.value, false, element.Value, os.clock()
		window:_activePage().ScrollingEnabled = false
		if Glass.ready(window) then return liquidStart() end
	end, function(delta)
		local x = delta.X / window:_scale()
		if liquid then
			if math.abs(x) > 10 * Glass.Unit then liquid.dragged = true end
			if not liquid.dragged then return end
			local wanted, bend = MIDDLE + x, 45 * Glass.Unit
			if wanted < MIN_X then
				liquid.to = MIN_X - 31 * Glass.Unit * (1 - math.exp((wanted - MIN_X) / bend))
			elseif wanted > MAX_X then
				liquid.to = MAX_X + 21 * Glass.Unit * (1 - math.exp((MAX_X - wanted) / bend))
			else
				liquid.to = wanted
			end
			if wanted >= MAX_X and not element.Value then commit(true) elseif wanted <= MIN_X and element.Value then commit(false) end
			return
		end
		if math.abs(x) > 4 then moved = true end
		if not moved then return end
		local wanted = from + x
		local over = wanted < MIN_X and wanted - MIN_X or wanted > MAX_X and wanted - MAX_X or 0
		if over ~= 0 then
			wanted = math.clamp(wanted, MIN_X, MAX_X) + math.sign(over) * 12 * (1 - 1 / (1 + 0.55 * math.abs(over) / 12))
		end
		travel:To(wanted, 0.08, 1)
		shown = wanted > (MIN_X + MAX_X) / 2
		on:To(shown and 1 or 0)
	end, function()
		window:_activePage().ScrollingEnabled = true
		if liquid then
			local value = not element.Value
			if liquid.dragged then value = liquid.to > MIDDLE end
			liquid.down, liquid.hold = false, os.clock() + (liquid.dragged and 0.06 or 0.3)
			commit(value)
			liquid.to = rest(value)
			return Glass.run(liquidStep)
		end
		if moved then commit(shown) else commit(not element.Value) end
	end, true)
	return self:_register(options, element, "Switch")
end
function Section:Slider(options)
	local window = self.Window
	local low, high, step = options.Min or 0, options.Max or 100, options.Step or 1
	local hasTitle = options.Title ~= nil
	local extra = hasTitle and options.Description and 16 or 0
	local fine = options.Fine
	if fine and fine.Min <= low and fine.Max >= high then step, fine = fine.Step or 1, nil end
	local share = fine and (fine.Share or 0.3) or 0
	local unit = high > low and (1 - share) / (high - low - (fine and fine.Max - fine.Min or 0)) or 0
	local fineStart = fine and (fine.Min - low) * unit or 1
	local function quantise(value)
		value = math.clamp(tonumber(value) or low, low, high)
		if fine and (value == fine.Min or value == fine.Max) then return value end
		local from, by = low, step
		if fine and value > fine.Min and value < fine.Max then from, by = fine.Min, fine.Step or 1 end
		value = from + math.floor((value - from) / by + 0.5) * by
		return math.clamp(tonumber(string.format("%.4f", value)), low, high)
	end
	local function toRatio(value)
		if not fine or value <= fine.Min then return (value - low) * unit end
		if value >= fine.Max then return 1 - (high - value) * unit end
		return fineStart + (value - fine.Min) / (fine.Max - fine.Min) * share
	end
	local function fromRatio(ratio)
		if unit == 0 then return low end
		if not fine or ratio <= fineStart then return low + ratio / unit end
		if ratio >= fineStart + share then return high - (1 - ratio) / unit end
		return fine.Min + (ratio - fineStart) / share * (fine.Max - fine.Min)
	end
	local suffix = options.Suffix or ""
	local element = Lazy.adopt(options, {Value = quantise(options.Default or low)})
	local readout, slide
	local function write(value)
		element.Value = value
		if readout then window:_say(readout, "Text", tostring(value) .. suffix) end
	end
	function element:Set(value, silent)
		value = quantise(value)
		local changed = value ~= self.Value
		write(value)
		if slide then slide(toRatio(value), 0.35) end
		if changed and not silent then fire(options.Callback, value) end
	end
	local ends = {[0] = options.Left and Library:_findIcon(options.Left), [1] = options.Right and Library:_findIcon(options.Right)}
	local row = self:_row({Icon = options.Icon, Color = options.Color}, hasTitle and 78 + extra or ROW)
	do
		if hasTitle then
			if options.Description then
				window:_text({Text = options.Description, TextSize = 12, Position = UDim2.fromOffset(row.Left, 30), Size = UDim2.new(1, -row.Left - 20, 0, 16)}, "Secondary", row.Frame)
			end
			window:_text({Text = options.Title, TextSize = 16, Position = UDim2.fromOffset(row.Left, 8), Size = UDim2.new(1, -row.Left - 110, 0, 24)}, "Label", row.Frame)
			readout = window:_text({
				TextSize = 16, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 8), Size = UDim2.fromOffset(90, 24),
			}, "Secondary", row.Frame)
		end
		local left, right = row.Left, 20
		local centre = hasTitle and 54 + extra or ROW / 2
		local caps = {}
		local function cap(value, side)
			if not value then return 0 end
			local anchor = Vector2.new(side, 0.5)
			local position = UDim2.new(side, side == 0 and left or -right, 0, centre)
			if ends[side] then
				caps[side] = {icon = window:_icon(ends[side], 20, "Secondary", {AnchorPoint = anchor, Position = position}, row.Frame), position = position}
				return 30
			end
			window:_text({
				Text = tostring(value), TextSize = 14, AnchorPoint = anchor, Position = position, Size = UDim2.fromOffset(44, 20),
				TextXAlignment = side == 0 and Enum.TextXAlignment.Left or Enum.TextXAlignment.Right,
			}, "Secondary", row.Frame)
			return 52
		end
		left += cap(options.Left, 0)
		right += cap(options.Right, 1)
		local area = create("Frame", {
			BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, left, 0, centre), Size = UDim2.new(1, -left - right, 0, 36), Active = true,
		}, row.Frame)
		local base = create("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.new(1, 0, 0, 6)}, area)
		corner(base)
		window:_bind(base, "BackgroundColor3", "Fill")
		local fill = create("Frame", {Size = UDim2.fromScale(0, 1)}, base)
		corner(fill)
		window:_bind(fill, "BackgroundColor3", "Accent")
		local function trackWidth() return math.max(area.AbsoluteSize.X / window:_scale(), SLIDER_W + 1) end
		local thumb
		local first, filled, last = 0, 0, 0
		thumb = window:_sliderThumb(area, function()
			return {width = trackWidth(), height = 6, color = fill.BackgroundColor3, rest = base.BackgroundColor3, first = first, fill = filled, last = last}
		end)
		local pulled, held = 0, false
		local function place(value, velocity)
			local width = trackWidth()
			local start, stop = SLIDER_W / 2, width - SLIDER_W / 2
			local x = start + value * (stop - start)
			local over = x - math.clamp(x, start, stop)
			first = over * (over < 0 and 0.72 or 0.29)
			last = width + over * (over < 0 and 0.29 or 0.72)
			local toEnd = math.clamp((x - stop) / 7 + 1, 0, 1) - math.clamp((start - x) / 7 + 1, 0, 1)
			filled = math.clamp(x + toEnd * SLIDER_W / 2, first, last)
			base.Position, base.Size = UDim2.new(0, first, 0.5, 0), UDim2.new(1, last - first - width, 0, 6)
			fill.Size = UDim2.new(0, filled - first, 1, 0)
			if over ~= pulled then
				pulled = over
				for side, item in pairs(caps) do
					local pull = (side == 0) == (over < 0) and over or 0
					item.icon.Position = item.position + UDim2.fromOffset(pull * 0.46, 0)
					item.icon.Size = UDim2.fromOffset(20 + math.abs(pull) * 0.28, 20 + math.abs(pull) * 0.28)
				end
			end
			thumb.move(x, velocity)
		end
		local travel = newSpring(0, 0.35, 1, function(value, velocity) place(value, velocity * trackWidth()) end, 0.0005)
		window:_connect(area:GetPropertyChangedSignal("AbsoluteSize"), function() place(travel.value) end)
		function slide(ratio, response)
			if window.Flat then travel:Snap(ratio) else travel:To(ratio, response, 1) end
		end
		write(element.Value)
		travel:Snap(toRatio(element.Value))
		local from, before
		window:_drag(area, function(input)
			window:_activePage().ScrollingEnabled = false
			before = element.Value
			local x = (input.Position.X - area.AbsolutePosition.X) / window:_scale()
			from = math.abs(x - thumb.x) < 26 and math.clamp(travel.value, 0, 1) or math.clamp((x - SLIDER_W / 2) / (trackWidth() - SLIDER_W), 0, 1)
			thumb.down()
			slide(from, 0.12)
			local value = quantise(fromRatio(from))
			if value ~= element.Value then
				write(value)
				fire(options.Callback, value)
			end
		end, function(delta)
			local range = trackWidth() - SLIDER_W
			local wanted = from + delta.X / window:_scale() / range
			local position = math.clamp(wanted, 0, 1)
			slide(window.Flat and position or position + rubber((wanted - position) * range, 18) / range, 0.09)
			local value = quantise(fromRatio(position))
			if value ~= element.Value then
				write(value)
				fire(options.Callback, value)
			end
		end, function()
			window:_activePage().ScrollingEnabled = true
			slide(toRatio(element.Value), 0.3)
			held = false
		thumb.up()
		place(travel.value)
			if element.Value ~= before then window:_record(element) end
		end, true)
	end
	if hasTitle then row.Search = {options.Title, options.Description or ""} end
	return self:_register(options, element, "Slider")
end
function Section:Textbox(options)
	local window = self.Window
	local row = self:_row(options)
	local element = Lazy.adopt(options, {Value = tostring(options.Default or "")})
	local box = create("TextBox", {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 0),
		Size = options.Title and UDim2.new(0.5, -20, 1, 0) or UDim2.new(1, -row.Left - 20, 1, 0),
		Text = element.Value, ClearTextOnFocus = false, ClipsDescendants = true,
		TextXAlignment = options.Title and Enum.TextXAlignment.Right or Enum.TextXAlignment.Left, FontFace = font(), TextSize = 16,
	}, row.Frame)
	window:_bind(box, "TextColor3", "Label")
	window:_bind(box, "PlaceholderColor3", "Tertiary")
	window:_say(box, "PlaceholderText", options.Placeholder or "")
	if row.Label then self:_share(row, box, 20) end
	function element:Set(value, silent)
		value = tostring(value)
		local changed = value ~= self.Value
		self.Value = value
		box.Text = value
		if changed and not silent then fire(options.Callback, value) end
	end
	window:_connect(box.Focused, function() window:_bind(box, "TextColor3", "Accent") end)
	window:_connect(box.FocusLost, function()
		window:_bind(box, "TextColor3", "Label")
		if box.Text ~= element.Value then
			element:Set(box.Text)
			window:_record(element)
		end
	end)
	return self:_register(options, element, "Textbox")
end
function Section:Dropdown(options)
	local window = self.Window
	local row = self:_row(options, nil, true)
	local element = Lazy.adopt(options, {Values = options.Values or {}, Multi = options.Multi == true})
	element.Value = options.Default or (element.Multi and {} or nil)
	element._chevron = window:_icon("chevrons-up-down", 15, "Tertiary", {AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0)}, row.Frame)
	local label = window:_text({
		TextXAlignment = Enum.TextXAlignment.Right, TextSize = 16, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -40, 0, 0), Size = UDim2.new(0.5, -40, 1, 0),
	}, "Secondary", row.Frame)
	if row.Label then self:_share(row, label, 40) end
	element._label = label
	local function write()
		window:_bind(label, "Text", function()
			local chosen = element.Multi and element.Value or {element.Value}
			local names = {}
			for _, value in ipairs(chosen) do table.insert(names, window:Translate(value)) end
			return #names > 0 and table.concat(names, ", ") or window:Translate(options.Placeholder or "None")
		end)
	end
	write()
	function element:Set(value, silent)
		if self.Multi then value = type(value) == "table" and table.clone(value) or {value} end
		local changed = self.Multi or value ~= self.Value
		self.Value = value
		write()
		if changed and not silent then fire(options.Callback, self.Multi and table.clone(value) or value) end
	end
	function element:Refresh(values)
		self.Values = values
		if self._menu and window.Menu == self._menu then window:_closeMenu() end
	end
	function element:_isSelected(value)
		if self.Multi then return table.find(self.Value, value) ~= nil end
		return self.Value == value
	end
	function element:_choose(value)
		if self.Multi then
			local list = table.clone(self.Value)
			local index = table.find(list, value)
			if index then table.remove(list, index) else table.insert(list, value) end
			value = list
		end
		self:Set(value)
		window:_record(self)
	end
	window:_connect(row.Frame.Activated, function() window:_openMenu(element, row.Frame) end)
	return self:_register(options, element, "Dropdown")
end
function Window:_openMenu(element, anchor)
	if self.Menu then return self:_closeMenu() end
	local values = element.Values
	if #values == 0 or self.Morphing or self.Minimized or self.ActiveInput then return end
	local widest = 0
	for _, value in ipairs(values) do
		widest = math.max(widest, textWidth(self:Translate(value), 14))
	end
	if self.Menu or self.Destroyed or self.ActiveInput then return end
	local scale = self:_scale()
	local rootPosition = self.Root.AbsolutePosition
	local rootSize = self.Root.AbsoluteSize / scale
	local rowHeight, padding = 36, 7
	local width = math.clamp(math.ceil(widest) + 64, 120, math.max(math.min(320, rootSize.X - 24), 120))
	local searchHeight = #values > 12 and 44 or 0
	local chrome = padding * 2 + searchHeight
	local height = #values * rowHeight + chrome
	local limit = math.min(330, rootSize.Y - 24)
	if height > limit then
		local rows = math.max(math.floor((limit - chrome) / rowHeight - 0.5), 1) + 0.5
		height = rows * rowHeight + chrome
	end
	local origin = (anchor.AbsolutePosition - rootPosition) / scale
	local extent = anchor.AbsoluteSize / scale
	local x = math.max(origin.X + extent.X - width - 6, 12)
	local y = math.clamp(origin.Y + extent.Y / 2 - 20, 12, math.max(rootSize.Y - height - 12, 12))
	local function trigger()
		local textWidth = math.min(element._label.TextBounds.X, element._label.AbsoluteSize.X) / scale
		return origin.X + extent.X - 52 - textWidth, origin.Y + extent.Y / 2 - 16, textWidth + 44, 32
	end
	element._menu = nil
	local shield = create("TextButton", {Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)}, self.Overlay)
	local glass = self:_glass({Name = "Menu", ZIndex = 2}, 24, self.Overlay)
	glass.Holder.Active = true
	local menu = {glass = glass, shield = shield}
	self.Menu, element._menu = menu, menu
	glass.Backdrop.Size = UDim2.fromOffset(width, height)
	self:_capture(glass.Backdrop, self.Detail, rootPosition + Vector2.new(x, y) * scale, Vector2.new(width, height), 12)
	glass.Content.Size = UDim2.fromOffset(width, height)
	local list = create("ScrollingFrame", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(0, padding + searchHeight), Size = UDim2.new(1, 0, 1, -chrome), CanvasSize = UDim2.fromOffset(0, #values * rowHeight),
		ScrollBarThickness = 0, ScrollBarImageTransparency = 1, ScrollingDirection = Enum.ScrollingDirection.Y,
	}, glass.Content)
	local fades, rows, found = {}, {}, values
	local view = height - chrome
	local bar
	if #values * rowHeight > view + 1 then
		bar = create("Frame", {Name = "Bar", AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(3, 30), ZIndex = 3}, glass.Content)
		corner(bar)
		self:_bind(bar, "BackgroundColor3", "Tertiary")
		table.insert(fades, {bar, "BackgroundTransparency"})
	end
	local function follow()
		if not bar then return end
		local content = #found * rowHeight
		bar.Visible = content > view + 1
		if not bar.Visible then return end
		local top = searchHeight + 20
		local rail = height - top - 20
		local length = math.min(math.max(rail * view / content, 30), rail)
		bar.Size = UDim2.fromOffset(3, length)
		bar.Position = UDim2.new(1, -4, 0, top + (rail - length) * math.clamp(list.CanvasPosition.Y / scale / (content - view), 0, 1))
	end
	function menu.paint()
		local shown = menu.spring and math.clamp((menu.spring.value - 0.4) / 0.4, 0, 1) or 0
		for _, row in pairs(rows) do
			row.item.BackgroundTransparency = 1 - (row.item == menu.hovered and 0.08 * shown or 0)
			row.check.ImageTransparency, row.caption.TextTransparency = 1 - shown, 1 - shown
		end
	end
	local function addRow(index)
		local value = found[index]
		local item = create("TextButton", {
			Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Position = UDim2.fromOffset(7, (index - 1) * rowHeight), Size = UDim2.new(1, -14, 0, rowHeight),
		}, list)
		corner(item, 17)
		self:_bind(item, "BackgroundColor3", "Hover")
		local check = self:_icon("check", 15, "Accent", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 11, 0.5, 0)}, item)
		check.Visible = element:_isSelected(value)
		local caption = self:_text({Text = tostring(value), TextSize = 14, Position = UDim2.fromOffset(34, 0), Size = UDim2.new(1, -40, 1, 0)}, "Label", item)
		item.MouseEnter:Connect(function() if not isTouch() then menu.hovered = item menu.paint() end end)
		item.MouseLeave:Connect(function() if menu.hovered == item then menu.hovered = nil end menu.paint() end)
		item.Activated:Connect(function()
			if menu.closing then return end
			element:_choose(value)
			if element.Multi then check.Visible = element:_isSelected(value) else self:_closeMenu() end
		end)
		rows[index] = {item = item, check = check, caption = caption}
		local pulled, target = 0, nil
		local scrolls = #values * rowHeight > view + 1
		self:_drag(item, function(input)
			if self.Flat or menu.closing or scrolls and input.UserInputType == Enum.UserInputType.Touch then return false end
			pulled, target = 0, nil
			menu.press()
		end, function(delta, changed)
			if menu.closing then return end
			pulled = math.max(pulled, delta.Magnitude)
			menu.pull(delta.X / scale, delta.Y / scale)
			target = nil
			if scrolls or pulled < 10 or not changed then return end
			for place, row in pairs(rows) do
				local low, size = row.item.AbsolutePosition, row.item.AbsoluteSize
				local point = changed.Position
				if point.X > low.X and point.X < low.X + size.X and point.Y > low.Y and point.Y < low.Y + size.Y then
					target, menu.hovered = place, row.item
				end
			end
			menu.paint()
		end, function()
			menu.release()
			if menu.closing or not target or target == index then return end
			element:_choose(found[target])
			if element.Multi then rows[target].check.Visible = element:_isSelected(found[target]) else self:_closeMenu() end
		end)
	end
	local function removeRow(index)
		local row = rows[index]
		rows[index] = nil
		if menu.hovered == row.item then menu.hovered = nil end
		for _, object in ipairs({row.item, row.check, row.caption}) do self.Bindings[object] = nil end
		row.item:Destroy()
	end
	local function showRows()
		local top = list.CanvasPosition.Y / scale
		local first = math.max(math.floor(top / rowHeight) - 1, 1)
		local last = math.min(math.ceil((top + view) / rowHeight) + 2, #found)
		for index in pairs(table.clone(rows)) do
			if index < first or index > last then removeRow(index) end
		end
		for index = first, last do
			if not rows[index] then addRow(index) end
		end
		follow()
		menu.paint()
	end
	if searchHeight > 0 then
		local box = create("TextBox", {
			BackgroundTransparency = 1, Position = UDim2.fromOffset(41, padding), Size = UDim2.new(1, -56, 0, searchHeight - 6), FontFace = font(), TextSize = 15,
			Text = "", ClearTextOnFocus = false, ClipsDescendants = true, TextXAlignment = Enum.TextXAlignment.Left,
		}, glass.Content)
		self:_bind(box, "TextColor3", "Label")
		self:_bind(box, "PlaceholderColor3", "Secondary")
		self:_say(box, "PlaceholderText", "Search")
		local symbol = self:_icon("search", 15, "Secondary", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromOffset(18, padding + (searchHeight - 6) / 2)}, glass.Content)
		local line = self:_bind(create("Frame", {Position = UDim2.fromOffset(16, padding + searchHeight - 5), Size = UDim2.new(1, -32, 0, 1)}, glass.Content), "BackgroundColor3", "Separator")
		table.insert(fades, {box, "TextTransparency"})
		table.insert(fades, {symbol, "ImageTransparency"})
		table.insert(fades, {line, "BackgroundTransparency"})
		box:GetPropertyChangedSignal("Text"):Connect(function()
			if menu.closing then return end
			local query = string.lower(box.Text)
			found = {}
			for _, value in ipairs(values) do
				if string.find(string.lower(tostring(value)), query, 1, true) or string.find(string.lower(self:Translate(value)), query, 1, true) then table.insert(found, value) end
			end
			for index in pairs(table.clone(rows)) do removeRow(index) end
			list.CanvasPosition = Vector2.zero
			list.CanvasSize = UDim2.fromOffset(0, #found * rowHeight)
			showRows()
		end)
	end
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(showRows)
	showRows()
	local pullX, pullY, swell
	local function drawMenu(value)
		local amount = math.max(value, 0)
		local tx, ty, tw, th = trigger()
		local w, h = lerp(tw, width, amount), lerp(th, height, amount)
		local px, py = lerp(tx, x, math.clamp(amount, 0, 1)), lerp(ty, y, math.clamp(amount, 0, 1))
		local sx, sy = pullX and pullX.value or 0, pullY and pullY.value or 0
		local grown = swell and swell.value or 0
		local wide, tall = math.abs(sx) * 1.3 - math.abs(sy) * 0.5 + grown * w * 0.07, math.abs(sy) * 1.3 - math.abs(sx) * 0.5 + grown * h * 0.05
		px, py, w, h = px + sx - wide / 2, py + sy - tall / 2, w + wide, h + tall
		glass.Holder.Position = UDim2.fromOffset(px, py)
		glass.Holder.Size = UDim2.fromOffset(w, h)
		glass.Backdrop.Position = UDim2.fromOffset(x - px, y - py)
		glass.Content.Position = UDim2.fromOffset(x - px + sx, y - py + sy)
		local shown = math.clamp(amount / 0.4, 0, 1)
		shown = shown * shown * (3 - 2 * shown)
		glass.Group.GroupTransparency = 1 - shown
		for _, stroke in ipairs(glass.Strokes) do stroke.Transparency = 1 - shown end
		glass.Shadow.Transparency = lerp(1, 0.8, shown)
		if element._menu == menu then
			element._label.TextTransparency, element._chevron.ImageTransparency = shown, shown
		end
		local hidden = 1 - math.clamp((amount - 0.4) / 0.4, 0, 1)
		for _, item in ipairs(fades) do item[1][item[2]] = hidden end
		menu.paint()
	end
	menu.spring = newSpring(0, 0.44, 0.6, drawMenu)
	pullX, pullY = newSpring(0, 0.16, 0.8, function() drawMenu(menu.spring.value) end, 0.02), newSpring(0, 0.16, 0.8, function() drawMenu(menu.spring.value) end, 0.02)
	swell = newSpring(0, 0.28, 0.6, function() drawMenu(menu.spring.value) end)
	function menu.press() swell:To(1, 0.28, 0.6) end
	function menu.pull(x, y)
		local distance = math.sqrt(x * x + y * y)
		local reach = distance > 0 and 44 * (1 - math.exp(-distance / 110)) / distance or 0
		pullX:To(x * reach, 0.16, 0.8)
		pullY:To(y * reach, 0.16, 0.8)
	end
	function menu.release()
		swell:To(0, 0.42, 0.42)
		pullX:To(0, 0.46, 0.34)
		pullY:To(0, 0.46, 0.34)
	end
	self:_drag(glass.Holder, function()
		if self.Flat or menu.closing then return false end
		menu.press()
	end, function(delta)
		if not menu.closing then menu.pull(delta.X / scale, delta.Y / scale) end
	end, function() menu.release() end)
	menu.spring.update(0)
	menu.spring:To(1)
	shield.Activated:Connect(function() self:_closeMenu() end)
end
function Window:_closeMenu()
	local menu = self.Menu
	if not menu then return end
	self.Menu = nil
	menu.closing = true
	menu.shield:Destroy()
	self:_removeFadingMenu()
	self.FadingMenu = menu
	menu.spring:To(0, 0.3, 1, function() self:_removeFadingMenu() end)
end
function Window:_removeFadingMenu()
	local menu = self.FadingMenu
	if not menu then return end
	self.FadingMenu = nil
	menu.spring:Snap(0)
	menu.glass.Holder:Destroy()
end
local BANNER, BANNER_GAP, MAX_BANNERS = 350, 10, 3
local BANNER_OPACITY = 0.6
local NOTICE_TYPES = {
	Success = {Icon = "circle-check", Color = hex("34C759")},
	Warning = {Icon = "triangle-alert", Color = hex("FF9F0A")},
	Error = {Icon = "circle-x", Color = hex("FF383C")},
	Info = {Icon = "info", Color = hex("0088FF")},
}
function Window:Notify(options)
	regainRights()
	if type(options) ~= "table" then options = {Text = tostring(options)} end
	local style = NOTICE_TYPES[options.Type]
	if style then
		options = table.clone(options)
		options.Icon, options.Color = options.Icon or style.Icon, options.Color or options.Type ~= "Info" and style.Color or self.Theme.Accent
	end
	local key = table.concat({tostring(options.Type), tostring(options.Title), tostring(options.Text)}, "\n")
	if not options.Buttons then
		for _, open in ipairs(self.Banners) do
			if open.key == key and not open.closing and open.again then
				open.again()
				return open
			end
		end
	end
	local banner = {key = key, asks = options.Buttons ~= nil and #options.Buttons > 0}
	function banner.Dismiss()
		if banner.closing then return end
		banner.closing = true
		local index = table.find(self.Banners, banner)
		if index then table.remove(self.Banners, index) end
		if not banner.holder then return end
		self:_stackBanners()
		banner.shown:To(0, 0.35, 1, function() banner.holder:Destroy() end)
	end
	if not self.Destroyed then task.spawn(function() self:_showBanner(banner, options) end) end
	return banner
end
function Library:Notify(options)
	local window = self.Windows[#self.Windows]
	if not window then return warn("[SilenceUI] Notify needs a window") end
	return window:Notify(options)
end
function Window:_showBanner(banner, options)
	local viewport = workspace.CurrentCamera.ViewportSize
	local phone = isPhone()
	local scale = phone and PHONE_SCALE * 1.1 or 1
	local title, message = options.Title or self.Title, self:Translate(options.Text or "")
	local buttons = options.Buttons or {}
	local textLeft, textRoom = 66, BANNER - 66 - 18
	local lines = 0
	if message ~= "" then
		local ok, bounds = pcall(function()
			return measureText(message, 14, textRoom)
		end)
		lines = math.clamp(math.ceil((ok and bounds.Y or 17) / 17 - 0.2), 1, 9)
	end
	if self.Destroyed or banner.closing then return end
	local bodyHeight = math.max(64, 14 + 20 + lines * 17 + 13)
	local height = bodyHeight + (#buttons > 0 and 46 or 0)
	local holder = create("Frame", {
		Name = "Banner", Size = UDim2.fromOffset(BANNER, height), AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1, ZIndex = 500, Active = true,
	}, self.Gui)
	banner.holder, banner.height, banner.scale, banner.phone = holder, height * scale, scale, phone
	corner(holder, 24)
	local bannerZoom = create("UIScale", {Scale = scale}, holder)
	local group = create("CanvasGroup", {Name = "Glass", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0}, holder)
	corner(group, 24)
	local world = create("Frame", {Name = "World", Size = UDim2.fromScale(1, 1), ZIndex = 0}, group)
	local backdrop = create("Frame", {Name = "Backdrop", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)}, group)
	local tint = create("Frame", {Name = "Tint", Size = UDim2.fromScale(1, 1), ZIndex = 2}, group)
	local paintWorld = self:_worldBlur(world, Vector2.new(BANNER, height), scale)
	self:_bind(tint, "BackgroundColor3", function(theme) return self:_glassColor(theme, true) end)
	self:_bind(tint, "BackgroundTransparency", function() return self:_isSolid() and 0 or self.Tinted and 0.5 or 1 - BANNER_OPACITY end)
	create("UIShadow", {BlurRadius = UDim.new(0, 28), Offset = UDim2.fromOffset(0, 8), Color = Color3.new(), Transparency = 0.72}, holder)
	self:_edge(holder)
	local iconPlace = {Position = UDim2.fromOffset(15, bodyHeight / 2 - 19)}
	if options.Icon or not self.Logo then
		self:_tile(options.Icon or "bell", options.Color, 38, iconPlace, holder)
	else
		corner(create("ImageLabel", {
			Image = self.Logo, ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = self.LogoColor, Size = UDim2.fromOffset(38, 38), Position = iconPlace.Position,
		}, holder), 9.5)
	end
	local top = (bodyHeight - 20 - lines * 17) / 2
	self:_text({Text = title, FontFace = font(SEMIBOLD), TextSize = 15, Position = UDim2.fromOffset(textLeft, top), Size = UDim2.fromOffset(textRoom - 64, 20)}, "Label", holder)
	local count, bounce = 1, newSpring(1, 0.4, 0.4, function(value) bannerZoom.Scale = scale * value end)
	local when
	function banner.again()
		count += 1
		banner.remaining = options.Duration or 5
		when.FontFace = font(SEMIBOLD)
		self:_say(when, "Text", "x" .. count)
		bounce:Hold(1.05)
		bounce:To(1)
	end
	when = self:_text({
		Text = "now", TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -18, 0, top), Size = UDim2.fromOffset(64, 20),
	}, "Secondary", holder)
	if lines > 0 then
		self:_text({
			Text = message, TextSize = 14, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
			Position = UDim2.fromOffset(textLeft, top + 20), Size = UDim2.fromOffset(textRoom, lines * 17 + 2),
		}, "Label", holder)
	end
	for index, spec in ipairs(buttons) do
		local width = (BANNER - 30 - (#buttons - 1) * 8) / #buttons
		local button = create("Frame", {
			Name = "BannerButton", Position = UDim2.fromOffset(15 + (index - 1) * (width + 8) + width / 2, bodyHeight + 15), Size = UDim2.fromOffset(width, 34), ZIndex = 3,
		}, holder)
		corner(button)
		self:_bind(button, "BackgroundColor3", "Fill")
		self:_text({Text = spec.Title or "OK", FontFace = font(MEDIUM), TextSize = 14, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1)}, "Label", button)
		self:_pressable(button, 0.05, function()
			banner.Dismiss()
			fire(spec.Callback)
		end)
	end
	if RIGHT_TO_LEFT[self.LanguageCode] then mirror(holder) end
	local drag = 0
	local restX, captured = phone and viewport.X / 2 or viewport.X - BANNER * scale / 2 - 16, Vector2.zero
	function banner.capture(y)
		captured = Vector2.new(restX, y)
		if self:_isSolid() then return backdrop:ClearAllChildren() end
		local origin = self.Gui.AbsolutePosition + captured - Vector2.new(BANNER * scale / 2, 0)
		local sources = self:_gameInterface()
		if not self.Minimized and not self.Morphing then table.insert(sources, self.Root) end
		self:_capture(backdrop, sources, origin, Vector2.new(BANNER, height), 10, scale, true)
		paintWorld(captured, 1)
	end
	local function place()
		local shown = banner.shown.value
		local x, y = viewport.X - BANNER * scale / 2 - 16, banner.offset.value
		if phone then
			x, y = viewport.X / 2, lerp(-banner.height - 30, y, shown) + drag
		else
			x += (1 - shown) * (BANNER * scale + 50) + drag
		end
		holder.Position = self:_onScreen(x, y)
		backdrop.Position = UDim2.fromOffset((captured.X - x) / scale, (captured.Y - y) / scale)
	end
	banner.shown = newSpring(0, 0.45, 0.82, place)
	banner.offset = newSpring(0, 0.4, 0.9, place, 0.05)
	table.insert(self.Banners, 1, banner)
	self:_stackBanners(banner)
	place()
	banner.shown:To(1)
	for index = #self.Banners, 2, -1 do
		local open = self.Banners[index]
		if #self.Banners > MAX_BANNERS and not open.asks then open.Dismiss() end
	end
	task.spawn(function()
		while task.wait(phone and 0.5 or 0.25) and holder.Parent and not banner.closing and not self.Destroyed do
			if not self:_isSolid() then paintWorld(captured, 0.6) end
		end
	end)
	local hovering, moved = false, false
	holder.MouseEnter:Connect(function() hovering = not isTouch() end)
	holder.MouseLeave:Connect(function() hovering = false end)
	self:_drag(holder, function() moved = false end, function(delta)
		if delta.Magnitude > 6 then moved = true end
		local pull = phone and -delta.Y or delta.X
		pull = pull > 0 and pull or pull * 0.15
		drag = phone and -pull or pull
		place()
	end, function()
		if banner.closing then return end
		if math.abs(drag) > 50 then return banner.Dismiss() end
		if moved then
			local from = drag
			newSpring(1, 0.35, 0.8, function(value) drag = from * value if holder.Parent then place() end end):To(0)
		else
			banner.Dismiss()
			fire(options.Callback)
		end
	end)
	banner.remaining = options.Duration or 5
	if banner.remaining <= 0 then return end
	while banner.remaining > 0 and not banner.closing and not self.Destroyed do
		local passed = task.wait(0.1)
		if not hovering and not self.ActiveInput then banner.remaining -= passed end
	end
	if not self.Destroyed then banner.Dismiss() end
end
function Window:_stackBanners(new)
	local y = GuiService:GetGuiInset().Y + 8
	for _, banner in ipairs(self.Banners) do
		if banner == new then banner.offset:Hold(y) else banner.offset:To(y) end
		banner.capture(y)
		y += banner.height + BANNER_GAP * banner.scale
	end
end
local PROMPT_W, PROMPT_H = 380, 432
function Library:CreateKeyPrompt(options)
	local prompt = newBase(options)
	local remembered = options.SaveKey and prompt:_read("start", "key")
	local expired = false
	if remembered and type(remembered.key) == "string" then
		local ok, valid = pcall(options.Validate, remembered.key)
		if ok and valid then
			prompt.Destroyed = true
			function prompt.Destroy() end
			fire(options.Callback, remembered.key)
			return prompt
		end
		if ok then
			prompt:_delete("start", "key")
			expired = true
		end
	end
	if options.Translations then self:AddTranslations(options.Translations) end
	prompt:SetLanguage(options.Language or "Auto")
	local gui = newGui()
	prompt.Gui = gui
	if not prompt.Flat then Glass.load() end
	local dim = create("Frame", {BackgroundColor3 = Color3.new(), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Active = true}, gui)
	local holder = create("Frame", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(PROMPT_W, PROMPT_H), ZIndex = 2}, gui)
	corner(holder, RADIUS * 1.4)
	create("UIShadow", {BlurRadius = UDim.new(0, 50), Offset = UDim2.fromOffset(0, 18), Color = Color3.new(), Transparency = 0.6, Spread = UDim2.fromOffset(-4, -4), ShowBehindParent = true, ZIndex = -1}, holder)
	prompt.Holder, prompt.Zoom = holder, create("UIScale", {}, holder)
	local root = create("Frame", {Name = "Root", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, Active = true}, holder)
	prompt.Root = root
	prompt:_bind(squircle(RADIUS, {Size = UDim2.fromScale(1, 1), ZIndex = 0}, root), "ImageColor3", "Window")
	local offset = Vector2.zero
	local base, open, shake, lift = 1, nil, nil, nil
	local function place()
		local viewport = workspace.CurrentCamera.ViewportSize
		base = math.min(isPhone() and PHONE_SCALE * 1.3 or 1, (viewport.X - 24) / PROMPT_W, (viewport.Y - 24) / PROMPT_H)
		local half = Vector2.new(PROMPT_W, PROMPT_H) * base / 2
		offset = Vector2.new(math.clamp(offset.X, -viewport.X / 2, viewport.X / 2), math.clamp(offset.Y, half.Y - viewport.Y / 2, viewport.Y / 2))
		local function snap(value) return math.floor(value * pixelRatio + 0.5) / pixelRatio end
		holder.Position = prompt:_onScreen(snap(viewport.X / 2 + offset.X + shake.value - half.X) + half.X, snap(viewport.Y / 2 + offset.Y - lift.value - half.Y) + half.Y)
		prompt.Zoom.Scale = math.max(base * lerp(0.9, 1, open.value), 0.01)
		dim.BackgroundTransparency = 1 - 0.45 * math.clamp(open.value, 0, 1)
	end
	open, shake, lift = newSpring(0, 0.4, 0.85, place), newSpring(0, 0.17, 0.28, place, 0.05), newSpring(0, 0.35, 1, place, 0.05)
	local from
	prompt:_drag(root, function() from = offset end, function(delta)
		offset = from + Vector2.new(delta.X, delta.Y)
		place()
	end)
	local function line(y, height, size, token, props)
		props.Position, props.Size, props.TextSize = UDim2.fromOffset(24, y), UDim2.new(1, -48, 0, height), size
		props.TextXAlignment = Enum.TextXAlignment.Center
		return prompt:_text(props, token, root)
	end
	if prompt.Logo then
		corner(create("ImageLabel", {
			Image = prompt.Logo, ScaleType = Enum.ScaleType.Crop, BackgroundColor3 = prompt.LogoColor, AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.fromOffset(76, 76),
		}, root), 19)
	else
		prompt:_tile("key-round", options.Color, 76, {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 34)}, root)
	end
	local title = line(124, 32, 24, "Label", {Text = not options.Greetings and prompt.Title or nil, FontFace = font(SEMIBOLD)})
	if options.Greetings then
		task.spawn(function() title.Text = prompt:_pickGreeting(Players.LocalPlayer.DisplayName, PROMPT_W - 48, 24) end)
	end
	line(156, 20, 15, "Secondary", {Text = options.Description or "Enter your key to continue."})
	local function glassPanel(props, accent)
		local glass = prompt:_glass(props, nil, root, true)
		if not accent then return glass end
		prompt:_bind(glass.Tint, "BackgroundColor3", "Accent")
		prompt:_bind(glass.Tint, "BackgroundTransparency", function() return 0 end)
		for _, stroke in ipairs(glass.Strokes) do
			prompt:_bind(stroke, "Color", function(theme)
				return theme.Accent:Lerp(Color3.new(1, 1, 1), 0.6)
			end)
		end
		return glass
	end
	local fieldGlass = glassPanel({Name = "Field", Position = UDim2.fromOffset(24, 196), Size = UDim2.new(1, -48, 0, 50)})
	local field = fieldGlass.Content
	prompt:_icon("key-round", 18, "Tertiary", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 19, 0.5, 0)}, field)
	local box = create("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(48, 0), Size = UDim2.new(1, -68, 1, 0), FontFace = font(), TextSize = 16,
		Text = "", ClearTextOnFocus = false, ClipsDescendants = true, TextXAlignment = Enum.TextXAlignment.Left,
	}, field)
	prompt:_bind(box, "TextColor3", "Label")
	prompt:_bind(box, "PlaceholderColor3", "Tertiary")
	prompt:_say(box, "PlaceholderText", "Key")
	local glow = create("Frame", {Name = "Glow", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6}, fieldGlass.Holder)
	corner(glow)
	local ring = prompt:_bind(create("UIStroke", {Thickness = 2, Transparency = 1, BorderStrokePosition = Enum.BorderStrokePosition.Inner}, glow), "Color", "Accent")
	local halo = prompt:_bind(create("UIShadow", {BlurRadius = UDim.new(0, 16), Offset = UDim2.new(), Transparency = 1, ShowBehindParent = true, ZIndex = -1}, glow), "Color", "Accent")
	local lit = newSpring(0, 0.3, 1, function(value)
		ring.Transparency, halo.Transparency = 1 - 0.9 * math.clamp(value, 0, 1), prompt.Flat and 1 or 1 - 0.35 * math.clamp(value, 0, 1)
	end)
	prompt:_connect(box.Focused, function() lit:To(1) end)
	prompt:_connect(box.FocusLost, function() lit:To(0) end)
	local readClipboard = getclipboard or readclipboard or fromclipboard
	if type(readClipboard) == "function" then
		box.Size = UDim2.new(1, -108, 1, 0)
		local paste = create("Frame", {Name = "Paste", BackgroundTransparency = 1, Position = UDim2.new(1, -26, 0.5, 0), Size = UDim2.fromOffset(36, 36), ZIndex = 7}, fieldGlass.Holder)
		prompt:_icon("clipboard-paste", 18, "Secondary", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)}, paste)
		prompt:_pressable(paste, 0.14, function()
			local ok, text = pcall(readClipboard)
			if ok and type(text) == "string" then box.Text = string.match(text, "^%s*(.-)%s*$") end
		end)
	end
	local status = line(252, 20, 13, "Secondary", {})
	local shown = 0
	local function say(text, failed)
		shown += 1
		local current = shown
		prompt:_say(status, "Text", text)
		prompt:_bind(status, "TextColor3", failed and function() return hex("FF383C") end or "Secondary")
		if not failed then return end
		shake.velocity = 900
		shake:To(0)
		task.delay(3, function() if shown == current and not prompt.Destroyed then prompt:_say(status, "Text", "") end end)
	end
	local function button(y, text, icon, filled, callback)
		local glass = glassPanel({Name = "Button", Position = UDim2.new(0.5, 0, 0, y + 25), Size = UDim2.new(1, -48, 0, 50)}, filled)
		local row = create("Frame", {BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)}, glass.Content)
		create("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 9),
		}, row)
		local tone = filled and "OnAccent" or "Label"
		if icon then prompt:_icon(icon, 20, tone, {LayoutOrder = 1}, row) end
		prompt:_text({Text = text, FontFace = font(SEMIBOLD), TextSize = 16, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), LayoutOrder = 2}, tone, row)
		prompt:_pressable(glass.Holder, 0.03, callback)
	end
	local function close(finished)
		if prompt.Destroyed then return end
		prompt.Destroyed = true
		prompt:_disconnect()
		box:ReleaseFocus(false)
		for _, banner in ipairs(prompt.Banners) do banner.holder.Visible = false end
		local from = prompt.Zoom.Scale
		newSpring(1, 0.2, 1, function(value)
			prompt.Zoom.Scale = math.max(from * value, 0.01)
			dim.BackgroundTransparency = 1 - 0.45 * math.clamp(value, 0, 1)
		end):To(0, nil, nil, function()
			gui:Destroy()
			fire(finished)
		end)
	end
	local function succeed(key)
		local cover = squircle(RADIUS, {Size = UDim2.fromScale(1, 1), ImageTransparency = 1, ZIndex = 50, Active = true}, root)
		prompt:_bind(cover, "ImageColor3", "Window")
		local badge = create("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, -22), Size = UDim2.fromOffset(92, 92), ZIndex = 51}, root)
		corner(badge)
		prompt:_bind(badge, "BackgroundColor3", function() return hex("34C759") end)
		prompt:_icon("check", 50, function() return Color3.new(1, 1, 1) end, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)}, badge)
		local zoom = create("UIScale", {Scale = 0.01}, badge)
		local caption = prompt:_text({
			Text = "Access Granted", FontFace = font(SEMIBOLD), TextSize = 20, TextTransparency = 1, TextXAlignment = Enum.TextXAlignment.Center,
			Position = UDim2.new(0, 24, 0.5, 42), Size = UDim2.new(1, -48, 0, 28), ZIndex = 51,
		}, "Label", root)
		newSpring(0, 0.3, 1, function(value) cover.ImageTransparency, caption.TextTransparency = 1 - value, 1 - value end):To(1)
		newSpring(0, 0.45, 0.6, function(value) zoom.Scale = math.max(value, 0.01) end):To(1)
		task.wait(1.3)
		close(function() fire(options.Callback, key) end)
	end
	local busy, last = false, -math.huge
	local function submit()
		if busy or prompt.Destroyed then return end
		if os.clock() - last < 1 then return say("Too fast. Slow down.", true) end
		last = os.clock()
		local key = string.match(box.Text, "^%s*(.-)%s*$")
		if key == "" then return say("Please enter a key.", true) end
		busy = true
		say("Checking…")
		local ok, valid = pcall(options.Validate, key)
		if prompt.Destroyed then return end
		if ok and valid then
			if options.SaveKey then prompt:_write("start", "key", {key = key}) end
			return succeed(key)
		end
		if not ok then warn("[SilenceUI] key check failed: " .. tostring(valid)) end
		busy = false
		box.Text = ""
		say("Invalid key. Try again.", true)
	end
	button(280, options.Button or "Continue", nil, true, submit)
	if options.Link then
		button(340, options.Link.Title or "Get Key", options.Link.Icon, false, function() prompt:_copyLink(options.Link) end)
	end
	if options.Footer then line(401, 18, 12, "Tertiary", {Text = options.Footer}) end
	prompt:_connect(box.FocusLost, function(enter) if enter then submit() end end)
	if expired then say("Your saved key no longer works.", true) end
	local count = 0
	local function round(name, icon, callback)
		local glass = prompt:_glass({Name = name, Size = UDim2.fromOffset(34, 34), Position = UDim2.new(1, -33 - count * 42, 0, 33), ZIndex = 8}, nil, root, true)
		count += 1
		prompt:_pressable(glass.Holder, 0.14, callback)
		return prompt:_icon(icon, 16, "Secondary", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)}, glass.Content)
	end
	function prompt.Destroy() close(options.OnClose) end
	round("Close", "x", prompt.Destroy)
	if options.Source then
		round("Source", options.Source.Icon or "github", function() prompt:_copyLink(options.Source) end)
	end
	local symbol = round("Mode", "moon", function()
		local name = prompt.Theme.Dark and "Light" or "Dark"
		prompt:SetTheme(name)
		rememberMode(name)
	end)
	prompt:_bind(symbol, "Image", function(theme) return Library:GetIcon(theme.Dark and "sun" or "moon") or "" end)
	if RIGHT_TO_LEFT[prompt.LanguageCode] then mirror(root) end
	local function avoidKeyboard()
		local top = UserInputService.OnScreenKeyboardVisible and UserInputService.OnScreenKeyboardPosition.Y or math.huge
		local bottom = workspace.CurrentCamera.ViewportSize.Y / 2 + offset.Y + (262 - PROMPT_H / 2) * base
		lift:To(math.max(0, bottom - top))
	end
	prompt:_connect(UserInputService:GetPropertyChangedSignal("OnScreenKeyboardVisible"), avoidKeyboard)
	prompt:_connect(UserInputService:GetPropertyChangedSignal("OnScreenKeyboardPosition"), avoidKeyboard)
	prompt:_connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), place)
	place()
	open:To(1)
	return prompt
end
function Window:_repaint()
	if self.Fade then self.Fade:Stop() end
	local changes = {}
	for object, list in pairs(self.Bindings) do
		for property, token in pairs(list) do
			local value = type(token) == "function" and token(self.Theme) or self.Theme[token]
			local from = object[property]
			if typeof(value) == "Color3" and typeof(from) == "Color3" and from ~= value then
				table.insert(changes, {object, property, from, value, token})
			else
				object[property] = value
			end
		end
	end
	self.Fade = #changes > 0 and newSpring(0, 0.35, 1, function(amount)
		amount = math.clamp(amount, 0, 1)
		for _, change in ipairs(changes) do
			local object, property, from, value, token = table.unpack(change)
			local list = self.Bindings[object]
			if list and list[property] == token then object[property] = from:Lerp(value, amount) end
		end
	end) or nil
	if self.Fade then self.Fade:To(1, nil, nil, function() self.Fade = nil end) end
	if self._refreshSearch then task.delay(0.5, self._refreshSearch) end
end
function Window:_reduce(reduced)
	if self.Destroyed or self.Reduced == reduced then return end
	self.Reduced = reduced
	self:_closeMenu()
	self:_showShadows()
	self:_repaint()
end
function Window:_showShadows()
	local shown = not self:_isSolid()
	for _, object in ipairs(self.Root:GetDescendants()) do
		if object:IsA("UIShadow") and object.Name ~= "ThumbShadow" then object.Enabled = shown end
	end
end
function Window:SetLiquidGlass(on)
	local flat = on == false
	if self.Destroyed or self.Flat == flat then return end
	self.Flat = flat
	if not flat then Glass.load() end
	self:_closeMenu()
	self:_showShadows()
	if self._nameTint then self._nameTint() end
	self:_repaint()
	self:_stackBanners()
end
function Window:SetQuality(quality)
	assert(quality == "Auto" or quality == "High" or quality == "Low", "SetQuality(\"Auto\" | \"High\" | \"Low\")")
	self.Quality = quality
	self:_reduce(quality == "Low")
end
function Window:SetTheme(name)
	if name ~= "Auto" and not Library.Themes[name] then return false end
	self.ThemeChoice = name
	self.ThemeName = name == "Auto" and automaticTheme() or name
	self:_repaint()
	return true
end
function Window:SetAccent(color)
	if self.Accent == color then return end
	self.Accent = color
	self:_repaint()
end
function Window:SetTinted(tinted)
	if self.Tinted == (tinted == true) then return end
	self.Tinted = tinted == true
	self:_repaint()
end
local canSave = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
	and type(isfolder) == "function" and type(makefolder) == "function" and type(listfiles) == "function"
local function safeName(name)
	name = string.gsub(tostring(name or ""), "[^%w%-_ ]", "")
	name = string.match(name, "^%s*(.-)%s*$")
	return name ~= "" and string.sub(name, 1, 40) or nil
end
function Window:_path(kind, name)
	local path = ""
	for _, part in ipairs({"ProtonUI", safeName(self.Folder) or "Default", kind}) do
		path = path == "" and part or path .. "/" .. part
		if not isfolder(path) then makefolder(path) end
	end
	return name and path .. "/" .. name .. ".json" or path
end
function Window:_moveSaves()
	pcall(function()
		local folder = safeName(self.Folder) or "Default"
		if isfolder("ProtonUI/" .. folder) or not isfolder("SilenceUI/" .. folder) then return end
		for _, kind in ipairs({"configs", "macros", "start"}) do
			local from = "SilenceUI/" .. folder .. "/" .. kind
			if isfolder(from) then
				for _, path in ipairs(listfiles(from)) do
					local name = string.match(path, "([^/\\]+)%.json$")
					if name then writefile(self:_path(kind, name), readfile(path)) end
				end
			end
		end
	end)
end
function Window:_write(kind, name, data)
	name = safeName(name)
	if not canSave or not name then return false end
	return (pcall(function() writefile(self:_path(kind, name), HttpService:JSONEncode(data)) end))
end
function Window:_read(kind, name)
	name = safeName(name)
	if not canSave or not name then return nil end
	local ok, data = pcall(function()
		local path = self:_path(kind, name)
		return isfile(path) and HttpService:JSONDecode(readfile(path)) or nil
	end)
	return ok and type(data) == "table" and data or nil
end
function Window:_delete(kind, name)
	name = safeName(name)
	if not canSave or type(delfile) ~= "function" or not name then return false end
	local ok, deleted = pcall(function()
		local path = self:_path(kind, name)
		if not isfile(path) then return false end
		delfile(path)
		return true
	end)
	return ok and deleted
end
function Window:_list(kind)
	local names = {}
	if canSave then
		pcall(function()
			for _, path in ipairs(listfiles(self:_path(kind))) do
				local name = string.match(path, "([^/\\]+)%.json$")
				if name then table.insert(names, name) end
			end
		end)
	end
	table.sort(names)
	return names
end
function Window:_apply(values, filter)
	for _, switches in ipairs({false, true}) do
		for _, flag in ipairs(self.FlagOrder) do
			local element, value = self.Flags[flag], values[flag]
			if value ~= nil and element.Set and (element.Kind == "Switch") == switches and filter(element) then element:Set(value) end
		end
	end
end
function Window:_configValues()
	local values = {}
	for flag, element in pairs(self.Flags) do
		if element.Kind ~= "Button" and not element.Save then values[flag] = element.Value end
	end
	return values
end
function Window:SaveConfig(name) return self:_write("configs", name, {version = 1, values = self:_configValues()}) end
function Window:LoadConfig(name)
	local data = self:_read("configs", name)
	if not data or type(data.values) ~= "table" then return false end
	self:_apply(data.values, function(element) return not element.Save end)
	return true
end
function Window:DeleteConfig(name) return self:_delete("configs", name) end
function Window:ListConfigs() return self:_list("configs") end
function Window:IsAutoSaving()
	local chosen = self:GetStart().autosave
	if chosen == nil then return self.AutoSave == true end
	return chosen
end
function Window:SetAutoSave(on)
	self.Saving = on == true
	self:SetStart("autosave", self.Saving)
	if self.Saving then self:_writeAutoSave() end
end
function Window:_writeAutoSave()
	self.SavePending = nil
	return self:_write("start", "autosave", {version = 1, values = self:_configValues()})
end
function Window:_autoSave()
	if not self.Saving or not self.SaveReady or self.Destroyed or self.SavePending then return end
	local token = {}
	self.SavePending = token
	task.delay(1, function()
		if self.SavePending == token and not self.Destroyed then self:_writeAutoSave() end
	end)
end
function Window:_startAutoSave()
	self.LastElement = os.clock()
	self.Saving = self:IsAutoSaving()
	task.spawn(function()
		if not self:_waitForStart() then return end
		local data = self.Saving and self:_read("start", "autosave")
		if data and type(data.values) == "table" then
			self:_apply(data.values, function(element) return not element.Save and not element.Touched end)
		end
		self.SaveReady = true
	end)
end
function Window:SaveSession()
	return self:_write("start", "session", {version = 1, user = Players.LocalPlayer.UserId, time = os.time(), values = self:_configValues()})
end
function Window:RestoreSession(seconds)
	local data = self:_read("start", "session")
	self:_delete("start", "session")
	if not data or type(data.values) ~= "table" or data.user ~= Players.LocalPlayer.UserId then return false end
	if type(data.time) ~= "number" or os.time() - data.time > seconds then return false end
	task.spawn(function()
		if not self:_waitForStart() then return end
		task.wait(0.5)
		self:_apply(data.values, function(element) return not element.Save end)
	end)
	return true
end
function Window:_savedValues()
	local data = self:_read("start", "settings")
	return data and type(data.values) == "table" and data.values or {}
end
function Window:_saveValue(element)
	local values = self:_savedValues()
	values[element.Flag] = element.Value
	self:_write("start", "settings", {version = 1, values = values})
end
function Window:_restoreSoon()
	if self.Restoring then return end
	self.Restoring = true
	task.spawn(function()
		repeat task.wait(0.1) until self.Destroyed or os.clock() - self.LastElement > 0.25
		self.Restoring = false
		if self.Destroyed then return end
		self:_apply(self:_savedValues(), function(element)
			local isNew = element.Save and not element.Restored
			element.Restored = true
			return isNew
		end)
	end)
end
function Window:_record(element)
	if element.Save then
		element.Restored = true
		self:_saveValue(element)
	end
	if element.Flag and not element.Save then
		element.Touched = true
		self:_changed(element)
	end
	local recording = self.Recording
	if not recording or not element.Flag then return end
	local now = os.clock()
	local value = element.Value
	if type(value) == "table" then value = table.clone(value) end
	table.insert(recording.steps, {flag = element.Flag, value = value, wait = math.floor((now - recording.last) * 1000) / 1000})
	recording.last = now
end
function Window:StartRecording()
	self:StopMacro()
	self.Recording = {steps = {}, last = os.clock()}
end
function Window:StopRecording(name)
	local recording = self.Recording
	self.Recording = nil
	if not recording or #recording.steps == 0 then return false, 0 end
	return self:_write("macros", name, {version = 1, steps = recording.steps}), #recording.steps
end
function Window:DeleteMacro(name) return self:_delete("macros", name) end
function Window:ListMacros() return self:_list("macros") end
function Window:PlayMacro(name, loop, finished)
	local data = self:_read("macros", name)
	if not data or type(data.steps) ~= "table" or #data.steps == 0 then return false end
	self:StopMacro()
	self.Recording = nil
	self.MacroThread = task.spawn(function()
		local started = false
		repeat
			for index, step in ipairs(data.steps) do
				task.wait(index == 1 and not started and 0.03 or math.clamp(tonumber(step.wait) or 0, 0.03, 600))
				started = true
				local element = self.Flags[step.flag]
				if element and element.Kind == "Button" then element:Press(true) elseif element then element:Set(step.value) end
			end
		until not loop or self.Destroyed
		self.MacroThread = nil
		fire(finished)
	end)
	return true
end
function Window:StopMacro()
	if self.MacroThread then
		pcall(task.cancel, self.MacroThread)
		self.MacroThread = nil
	end
end
function Window:GetStart() return self:_read("start", "start") or {} end
function Window:SetStart(key, value)
	local start = self:GetStart()
	start[key] = value
	return self:_write("start", "start", start)
end
function Window:_waitForStart()
	local deadline = os.clock() + 60
	if not game:IsLoaded() then game.Loaded:Wait() end
	while not self.Destroyed and os.clock() < deadline do
		local character = Players.LocalPlayer.Character
		if character and character:FindFirstChild("HumanoidRootPart") and os.clock() - (self.LastElement or 0) > 1 then break end
		task.wait(0.1)
	end
	return not self.Destroyed
end
local function sortedKeys(map)
	local keys = {}
	for key in pairs(map) do table.insert(keys, key) end
	table.sort(keys)
	return keys
end
local function languageCodes()
	local codes = {Auto = "Auto", English = "en"}
	for _, source in ipairs({Library.Translations, OWN_TEXTS}) do
		for code in pairs(source) do codes[LANGUAGE_NAMES[code] or code] = code end
	end
	for code, name in pairs(Library.LanguageFiles and LANGUAGE_NAMES or {}) do codes[name] = code end
	return codes
end
function Window:_languageNames()
	local names = sortedKeys(languageCodes())
	table.remove(names, table.find(names, "Auto"))
	table.insert(names, 1, "Auto")
	return names
end
function Section:LanguagePicker(options)
	options = options or {}
	local window = self.Window
	window.LanguagePicker = self:Dropdown({
		Title = "Language", Icon = options.Icon, Color = options.Color, Values = window:_languageNames(), Default = window:_languageName(), Flag = false,
		Callback = function(name)
			local code = languageCodes()[name] or "Auto"
			window:SetLanguage(code)
			window:SetStart("language", code)
		end,
	})
	return window.LanguagePicker
end
function Window:AddAppearanceTab()
	local tab = self:_settingsTab()
	local look = tab:Section({Title = "Appearance"})
	local themes = sortedKeys(Library.Themes)
	table.insert(themes, 1, "Auto")
	look:Dropdown({Title = "Theme", Values = themes, Default = self.ThemeChoice, Flag = "SilenceUI/Theme", Save = true, Callback = function(name) self:SetTheme(name) end})
	look:ColorPicker({Title = "Accent", Default = self.Theme.Accent, Flag = "SilenceUI/Accent", Save = true, Callback = function(color) self:SetAccent(color) end})
	if not self.LanguagePicker then look:LanguagePicker() end
	local clocks = {Auto = "Auto", ["12-Hour"] = "12h", ["24-Hour"] = "24h"}
	local shown = "Auto"
	for name, clock in pairs(clocks) do if clock == self.Clock then shown = name end end
	look:Dropdown({Title = "Time Format", Values = {"Auto", "12-Hour", "24-Hour"}, Default = shown, Flag = false, Callback = function(name)
		self:SetClock(clocks[name])
		self:SetStart("clock", clocks[name])
	end})
	look:Dropdown({Title = "Effects", Values = {"Auto", "High", "Low"}, Default = self.Quality, Flag = "SilenceUI/Effects", Save = true, Callback = function(value) self:SetQuality(value) end})
	look:Switch({Title = "Liquid Glass", Default = not self.Flat, Flag = "SilenceUI/LiquidGlass", Save = true, Callback = function(value) self:SetLiquidGlass(value) end})
	local tint = look:Switch({Title = "Tinted Glass", Flag = "SilenceUI/Tinted", Save = true, Callback = function(value) self:SetTinted(value) end})
	function self._nameTint()
		if not tint.Row then return end
		local title = self.Flat and "Tinted Elements" or "Tinted Glass"
		tint.Row.Search = {title, ""}
		self:_say(tint.Row.Label, "Text", title)
	end
	tab.Ready = self._nameTint
	if tab.Built then self._nameTint() end
	return tab
end
function Window:AddConfigTab()
	local tab = self:_settingsTab()
	local configs = tab:Section({Title = "Configs", Description = not canSave and "This executor cannot save files." or nil})
	configs:Switch({Title = "Auto Save", Description = "Remembers everything you change for next time", Default = self:IsAutoSaving(), Flag = false, Callback = function(value) self:SetAutoSave(value) end})
	local configName = configs:Textbox({Title = "Name", Placeholder = "My Config", Flag = false})
	local saved = configs:Dropdown({Title = "Saved Config", Values = self:ListConfigs(), Flag = false, Callback = function(name) configName:Set(name, true) end})
	local configStatus = configs:Label({Title = "Status", Value = "Ready"})
	local function startChoices(names)
		table.insert(names, 1, "Off")
		return names
	end
	local function deleteButton(section, nameBox, status, remove, finish)
		local asked, askedAt = nil, 0
		section:Button({Title = "Delete", Destructive = true, Flag = false, Callback = function()
			local name = safeName(nameBox.Value)
			if not name then return status:SetValue("Enter a valid name") end
			if asked ~= name or os.clock() - askedAt > 3 then
				asked, askedAt = name, os.clock()
				return status:SetValue("Tap again to delete")
			end
			asked = nil
			local deleted = remove(name)
			status:SetValue(deleted and "Deleted" or "Not found")
			if deleted then
				nameBox:Set("", true)
				finish(name)
			end
		end})
	end
	local start = self:GetStart()
	local configStart
	configs:Button({Title = "Save", Flag = false, Callback = function()
		configStatus:SetValue(self:SaveConfig(configName.Value) and "Saved" or "Enter a valid name")
		saved:Refresh(self:ListConfigs())
		configStart:Refresh(startChoices(self:ListConfigs()))
	end})
	configs:Button({Title = "Load", Flag = false, Callback = function()
		configStatus:SetValue(self:LoadConfig(configName.Value) and "Loaded" or "Not found")
	end})
	deleteButton(configs, configName, configStatus, function(name) return self:DeleteConfig(name) end, function(name)
		saved:Refresh(self:ListConfigs())
		saved:Set(nil, true)
		configStart:Refresh(startChoices(self:ListConfigs()))
		if configStart.Value == name then configStart:Set("Off") end
	end)
	configStart = configs:Dropdown({
		Title = "Load on Start", Values = startChoices(self:ListConfigs()), Default = start.config or "Off", Flag = false,
		Callback = function(name) self:SetStart("config", name ~= "Off" and name or nil) end,
	})
	local share = tab:Section({Title = "Share", Description = "The code only holds the settings you changed"})
	share:Button({Title = "Copy My Setup", Flag = false, Callback = function()
		local code, count = self:ExportCode()
		local copy = setclipboard or toclipboard
		if count == 0 then return self:Notify({Type = "Info", Title = "Nothing to share yet", Text = "Change a setting first."}) end
		if type(copy) ~= "function" or not pcall(copy, code) then return self:Notify({Type = "Error", Title = "Could not copy", Text = "This executor cannot copy text."}) end
		self:Notify({Type = "Success", Title = "Setup copied", Text = "Send it to a friend. Settings in it: " .. count})
	end})
	local codeBox = share:Textbox({Title = "Setup Code", Placeholder = "Paste a code", Flag = false})
	share:Button({Title = "Load Setup Code", Flag = false, Callback = function()
		self:ImportCode(codeBox.Value)
		codeBox:Set("", true)
	end})
	local top = tab:Section({Title = "Dynamic Island"})
	top:Switch({Title = "Show Dynamic Island", Description = "Shows what is running at the top of your screen", Default = not self.IslandOff, Flag = "SilenceUI/StatusPill", Save = true, Callback = function(value)
		self.IslandOff = not value
		if self.Island then self.Island.refresh() end
	end})
	top:Switch({Title = "Only When Minimized", Description = "Hides it while the menu is open", Default = false, Flag = "SilenceUI/IslandHidden", Save = true, Callback = function(value)
		self.IslandWhenHidden = value
		if self.Island then self.Island.refresh() end
	end})
	local macros = tab:Section({Title = "Macros"})
	local macroName = macros:Textbox({Title = "Name", Placeholder = "My Macro", Flag = false})
	local savedMacros = macros:Dropdown({Title = "Saved Macro", Values = self:ListMacros(), Flag = false, Callback = function(name) macroName:Set(name, true) end})
	local loop = macros:Switch({Title = "Repeat", Default = start.loop, Flag = false, Callback = function(value) self:SetStart("loop", value) end})
	local macroStatus = macros:Label({Title = "Status", Value = "Ready"})
	local macroStart
	local function play(name)
		if self.Recording then return macroStatus:SetValue("Stop recording first") end
		local ok = self:PlayMacro(name, loop.Value, function() macroStatus:SetValue("Finished") end)
		macroStatus:SetValue(ok and "Playing…" or "Not found")
		return ok
	end
	local function stop()
		self:StopMacro()
		macroStatus:SetValue("Stopped")
	end
	macros:Button({Title = "Start Recording", Flag = false, Callback = function()
		self:StartRecording()
		macroStatus:SetValue("Recording…")
	end})
	macros:Button({Title = "Stop and Save", Flag = false, Callback = function()
		if not safeName(macroName.Value) then return macroStatus:SetValue("Enter a valid name") end
		local ok, count = self:StopRecording(macroName.Value)
		macroStatus:SetValue(ok and "{} steps saved" or "Nothing recorded", count)
		savedMacros:Refresh(self:ListMacros())
		macroStart:Refresh(startChoices(self:ListMacros()))
	end})
	macros:Button({Title = "Play", Flag = false, Callback = function() play(macroName.Value) end})
	macros:Button({Title = "Stop Playback", Destructive = true, Flag = false, Callback = stop})
	deleteButton(macros, macroName, macroStatus, function(name) return self:DeleteMacro(name) end, function(name)
		savedMacros:Refresh(self:ListMacros())
		savedMacros:Set(nil, true)
		macroStart:Refresh(startChoices(self:ListMacros()))
		if macroStart.Value == name then macroStart:Set("Off") end
	end)
	macroStart = macros:Dropdown({
		Title = "Play on Start", Values = startChoices(self:ListMacros()), Default = start.macro or "Off", Flag = false,
		Callback = function(name) self:SetStart("macro", name ~= "Off" and name or nil) end,
	})
	if start.config or start.macro then
		task.spawn(function()
			if not self:_waitForStart() then return end
			if start.config and not (self:IsAutoSaving() and self:_read("start", "autosave")) then
				local ok = self:LoadConfig(start.config)
				configStatus:SetValue(ok and "Loaded" or "Not found")
				self:Notify({Title = "Config", Icon = "folder", Text = self:Translate(ok and "{} loaded." or "{} was not found.", start.config)})
			end
			if start.macro and not self.Recording and not self.MacroThread then
				local ok = play(start.macro)
				self:Notify({
					Title = "Macro", Icon = "play", Text = self:Translate(ok and "{} is playing." or "{} was not found.", start.macro),
					Buttons = ok and {{Title = "Stop", Callback = stop}} or nil,
				})
			end
		end)
	end
	return tab
end
function Window:_changed(element)
	self:_autoSave()
	if element.Kind == "Switch" and element.Options.Status then self:_follow(element) end
end
local Keys = {
	Kinds = {Switch = true, Button = true, Dropdown = true, Keybind = true},
	Names = {LeftControl = "Ctrl", RightControl = "R Ctrl", LeftShift = "Shift", RightShift = "R Shift", LeftAlt = "Alt", RightAlt = "R Alt", Return = "Enter",
		One = "1", Two = "2", Three = "3", Four = "4", Five = "5", Six = "6", Seven = "7", Eight = "8", Nine = "9", Zero = "0"},
}
function Keys.read(key)
	if typeof(key) == "EnumItem" then return key.Name end
	return type(key) == "string" and key ~= "" and key or nil
end
function Window:_startKeys()
	self.Bound = {}
	self.KeyStore = self:_read("start", "keybinds") or {}
	self:_connect(UserInputService.InputBegan, function(input, processed)
		local listening = self.Listening
		local isKey = input.UserInputType == Enum.UserInputType.Keyboard
		if listening then
			if not isKey then
				if isPress(input) and os.clock() - self.ListenStart > 0.2 then self:_listen(nil) end
				return
			end
			local name = input.KeyCode.Name
			self:_listen(nil)
			if name == "Escape" or name == "Unknown" or input.KeyCode == self.MenuKey then return end
			self:SetKeybind(listening, name ~= "Backspace" and name or nil, listening.KeyMode)
			return
		end
		if processed or not isKey or UserInputService:GetFocusedTextBox() then return end
		for _, element in ipairs(self.Bound) do
			if element.Key == input.KeyCode.Name then self:_useKey(element, true) end
		end
	end)
	self:_connect(UserInputService.InputEnded, function(input)
		if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
		for _, element in ipairs(self.Bound) do
			if element.Key == input.KeyCode.Name and element.KeyDown then
				element.KeyDown = nil
				self:_useKey(element, false)
			end
		end
	end)
end
function Window:_useKey(element, down)
	local text
	local hold = element.KeyMode == "Hold" and (element.Kind == "Switch" or element.Kind == "Keybind")
	if hold and down then element.KeyDown = true end
	if element.Kind == "Switch" then
		local value = down
		if not hold then value = not element.Value end
		if element.Tap then element:Tap(value) else element:Set(value) end
		self:_record(element)
		text = value and "On" or "Off"
	elseif element.Kind == "Keybind" then
		if hold then
			element.State = down
		elseif element.KeyMode == "Toggle" then
			element.State = not element.State
		else
			element.State = nil
		end
		fire(element.Options.Callback, element.State)
		text = element.State == nil and "Pressed" or element.State and "On" or "Off"
	elseif element.Kind == "Button" then
		element:Press()
		text = "Pressed"
	elseif not element.Multi and #element.Values > 0 then
		element:_choose(element.Values[(table.find(element.Values, element.Value) or 0) % #element.Values + 1])
		text = tostring(element.Value)
	end
	if text and not element.Options.Status then
		self:_flash({Title = element.Options.Title or element.Kind, Text = text, Icon = element.Options.Icon or element.Section.Tab.Icon, Color = element.Options.Color or element.Section.Tab.Color})
	end
end
function Window:SetKeybind(element, key, mode)
	element.Key, element.KeyMode, element.KeyDown = Keys.read(key), mode or element.KeyMode, nil
	if element.Kind == "Keybind" then element.Value = element.Key or "" end
	self.KeyStore[element.Flag] = {key = element.Key or "", mode = element.KeyMode}
	self:_write("start", "keybinds", self.KeyStore)
	self:_showKey(element)
end
function Window:_listen(element)
	local previous = self.Listening
	self.Listening, self.ListenStart = element, os.clock()
	if previous then self:_showKey(previous) end
	if not element then return end
	self:_showKey(element)
	task.spawn(function()
		local bright = false
		while self.Listening == element and element.Chip and not self.Destroyed do
			bright = not bright
			element.Chip.pulse:To(bright and 0.45 or 0, 0.7, 1)
			task.wait(0.5)
		end
		if element.Chip then element.Chip.pulse:To(0, 0.3, 1) end
	end)
end
function Window:_keyMenu(element)
	if not element.Key then return self:_listen(element) end
	local options = {"Change Key", "Remove Key"}
	if element.Kind == "Switch" or element.Kind == "Keybind" then options = {"Change Key", "Toggle", "Hold", "Remove Key"} end
	if element.Kind == "Keybind" then table.insert(options, 2, "Press") end
	local window = self
	self:_openMenu({
		Values = options, _label = element.Chip.label, _chevron = element.Chip.ghost,
		_isSelected = function(_, value) return value == element.KeyMode end,
		_choose = function(_, value)
			if value == "Change Key" then return window:_listen(element) end
			if value == "Remove Key" then return window:SetKeybind(element, nil, element.KeyMode) end
			window:SetKeybind(element, element.Key, value)
		end,
	}, element.Chip.holder)
end
function Window:_showKey(element)
	if not element.Row then return end
	if not element.Row then return end
	local listening = self.Listening == element
	local visible = (element.Key ~= nil or listening or element.Kind == "Keybind") and UserInputService.KeyboardEnabled
	local chip = element.Chip
	if not chip then
		if not visible then return end
		local glass = self:_glass({Name = "Key", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(31, 30), ZIndex = 6}, nil, element.Row.Frame, true)
		chip = {holder = glass.Holder, tint = glass.Tint}
		chip.label = self:_text({FontFace = font(SEMIBOLD), TextSize = 13, TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.None, Size = UDim2.fromScale(1, 1)}, "Label", glass.Content)
		chip.ghost = create("ImageLabel", {BackgroundTransparency = 1, Visible = false}, glass.Content)
		chip.pulse = newSpring(0, 0.7, 1, function(value) chip.label.TextTransparency = value end)
		chip.width = newSpring(31, 0.38, 0.62, function() self:_placeKey(element) end, 0.05)
		element.Chip = chip
		if element._label then self:_connect(element._label:GetPropertyChangedSignal("TextBounds"), function() self:_placeKey(element) end) end
		self:_pressable(glass.Holder, 0.12, function()
			if self.Listening == element then self:_listen(nil) else self:_keyMenu(element) end
		end)
	end
	chip.holder.Visible = visible
	self:_bind(chip.tint, "BackgroundColor3", function(theme) return listening and theme.Accent or theme.Fill end)
	self:_bind(chip.tint, "BackgroundTransparency", function() return 0 end)
	self:_bind(chip.label, "TextColor3", function(theme) return listening and theme.OnAccent or element.Key and theme.Label or theme.Secondary end)
	local text = listening and "Press a key" or element.Key and (Keys.Names[element.Key] or element.Key) or "Set key"
	if element.Key and not listening and element.KeyMode == "Hold" then text = "Hold " .. text end
	self:_say(chip.label, "Text", text)
	task.spawn(function()
		local width = math.max(textWidth(self:Translate(text), 13, SEMIBOLD) + 20, 31)
		if self.Destroyed then return end
		if chip.placed and not self:_unseen(element.Section.Tab) then chip.width:To(width) else chip.width:Snap(width) end
		chip.placed = true
	end)
end
function Window:_placeKey(element)
	local right, width = 16, element.Chip.width.value
	if element.Kind == "Switch" then
		right = 94
	elseif element._label then
		right = 52 + math.min(element._label.TextBounds.X, element._label.AbsoluteSize.X) / math.max(self:_scale(), 0.01)
	end
	element.Chip.holder.Size = UDim2.fromOffset(width, 30)
	element.Chip.holder.Position = UDim2.new(1, -right - width / 2, 0.5, 0)
end
function Section:Keybind(options)
	local window = self.Window
	local row = self:_row(options, nil, true)
	local element = Lazy.adopt(options, {Value = Keys.read(options.Default) or "", KeyMode = options.Mode or "Press"})
	function element:Set(value) window:SetKeybind(self, value, self.KeyMode) end
	window:_connect(row.Frame.Activated, function() if window.Listening == element then window:_listen(nil) else window:_keyMenu(element) end end)
	return self:_register(options, element, "Keybind")
end
function Window:_prepare(element)
	local row, options = element.Row, element.Options
	local bindable = Keys.Kinds[element.Kind] and not options.Save
	if bindable then
		local saved = self.KeyStore[element.Flag]
		element.KeyMode = saved and saved.mode or options.KeyMode or element.KeyMode or "Toggle"
		element.Key = Keys.read(element.Kind == "Keybind" and options.Default or options.Keybind)
		if saved then element.Key = Keys.read(saved.key) end
		if element.Kind == "Keybind" then element.Value = element.Key or "" end
		table.insert(self.Bound, element)
	end
	if element.Kind == "Switch" and options.Status and element.Value then self:_follow(element) end
	if element.Row then self:_attach(element) end
end
function Window:_attach(element)
	if not Keys.Kinds[element.Kind] or element.Options.Save then return end
	self:_showKey(element)
	self:_connect(element.Row.Frame.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton2 then self:_keyMenu(element) end
	end)
end
local function readColor(value)
	if typeof(value) == "Color3" then return value end
	if type(value) ~= "string" then return nil end
	if Library.Accents[value] then return Library.Accents[value] end
	local digits = string.match(value, "^%s*#?(%x%x%x%x%x%x)%s*$")
	return digits and Color3.fromHex(digits) or nil
end
function Section:ColorPicker(options)
	local window = self.Window
	local row = self:_row(options, nil, true)
	local color = readColor(options.Default) or Color3.new(1, 1, 1)
	local element = Lazy.adopt(options, {Color = color, Value = "#" .. string.upper(color:ToHex())})
	local swatch = create("Frame", {Name = "Swatch", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.fromOffset(46, 28), BackgroundColor3 = color}, row.Frame)
	corner(swatch)
	window:_bind(create("UIStroke", {Thickness = 2, BorderStrokePosition = Enum.BorderStrokePosition.Inner}, swatch), "Color", "Separator")
	function element:Set(value, silent)
		local new = readColor(value)
		if not new then return end
		local code = "#" .. string.upper(new:ToHex())
		local changed = code ~= self.Value
		self.Color, self.Value = new, code
		swatch.BackgroundColor3 = new
		if changed and not silent then fire(options.Callback, new) end
	end
	window:_connect(row.Frame.Activated, function() window:_openPicker(element, row.Frame) end)
	return self:_register(options, element, "ColorPicker")
end
function Window:_openPicker(element, anchor)
	if self.Menu then return self:_closeMenu() end
	if self.Morphing or self.Minimized or self.ActiveInput then return end
	local WIDTH, HEIGHT = 252, 260
	local scale = self:_scale()
	local corner0, room = self.Root.AbsolutePosition, self.Root.AbsoluteSize / scale
	local origin, extent = (anchor.AbsolutePosition - corner0) / scale, anchor.AbsoluteSize / scale
	local middle, right = origin.Y + extent.Y / 2, math.min(origin.X + extent.X - 8, room.X - 12)
	local fit = math.min(1, (room.Y - 24) / HEIGHT)
	local top = math.clamp(middle - HEIGHT * fit / 2, 12, math.max(room.Y - HEIGHT * fit - 12, 12))
	local lean = math.clamp((middle - top) / (HEIGHT * fit), 0, 1)
	local shield = create("TextButton", {Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1)}, self.Overlay)
	local glass = self:_glass({
		Name = "Menu", ZIndex = 2, AnchorPoint = Vector2.new(1, lean), Position = UDim2.fromOffset(right, top + HEIGHT * fit * lean), Size = UDim2.fromOffset(WIDTH, HEIGHT),
	}, 26, self.Overlay)
	glass.Holder.Active = true
	self:_capture(glass.Backdrop, self.Detail, corner0 + Vector2.new(right - WIDTH * fit, top) * scale, Vector2.new(WIDTH, HEIGHT), 12)
	local menu = {glass = glass, shield = shield}
	self.Menu = menu
	local zoom = create("UIScale", {Scale = 0.01}, glass.Holder)
	menu.spring = newSpring(0, 0.4, 0.64, function(value) zoom.Scale = math.max(value * fit, 0.01) end)
	local hue, saturation, bright = element.Color:ToHSV()
	local function round(parent, radius, props)
		local frame = create("Frame", props, parent)
		corner(frame, radius)
		return frame
	end
	local field = round(glass.Content, 14, {Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(220, 142), Active = true})
	create("UIGradient", {Transparency = NumberSequence.new(0, 1)}, round(field, 14, {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1)}))
	create("UIGradient", {Rotation = 90, Transparency = NumberSequence.new(1, 0)}, round(field, 14, {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), ZIndex = 2}))
	local bar = round(glass.Content, nil, {Position = UDim2.fromOffset(16, 172), Size = UDim2.fromOffset(220, 20), BackgroundColor3 = Color3.new(1, 1, 1), Active = true})
	local rainbow = {}
	for step = 0, 6 do rainbow[step + 1] = ColorSequenceKeypoint.new(step / 6, Color3.fromHSV(step % 6 / 6, 1, 1)) end
	create("UIGradient", {Color = ColorSequence.new(rainbow)}, bar)
	local function knob(parent, size)
		local frame = round(parent, nil, {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size), ZIndex = 5})
		create("UIStroke", {Thickness = 3, Color = Color3.new(1, 1, 1), BorderStrokePosition = Enum.BorderStrokePosition.Inner}, frame)
		create("UIShadow", {BlurRadius = UDim.new(0, 8), Offset = UDim2.fromOffset(0, 1), Color = Color3.new(), Transparency = 0.6}, frame)
		local grow = create("UIScale", {}, frame)
		return frame, newSpring(1, 0.25, 0.5, function(value) grow.Scale = value end)
	end
	local dot, dotSpring = knob(field, 24)
	local pin, pinSpring = knob(bar, 26)
	local preview = round(glass.Content, 12, {Position = UDim2.fromOffset(16, 206), Size = UDim2.fromOffset(38, 38)})
	local entry = self:_bind(round(glass.Content, 12, {Position = UDim2.fromOffset(64, 206), Size = UDim2.fromOffset(172, 38)}), "BackgroundColor3", "Fill")
	local box = self:_bind(create("TextBox", {
		BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -28, 1, 0), FontFace = font(MEDIUM), TextSize = 15, Text = "", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left,
	}, entry), "TextColor3", "Label")
	local function paint()
		local color, pure = Color3.fromHSV(hue, saturation, bright), Color3.fromHSV(hue, 1, 1)
		field.BackgroundColor3, pin.BackgroundColor3, dot.BackgroundColor3, preview.BackgroundColor3 = pure, pure, color, color
		dot.Position, pin.Position = UDim2.fromScale(saturation, 1 - bright), UDim2.new(0, 10 + hue * 200, 0.5, 0)
		if not box:IsFocused() then box.Text = "#" .. string.upper(color:ToHex()) end
		return color
	end
	paint()
	local function drag(area, spring, choose)
		local from
		local function move(position)
			local place = (Vector2.new(position.X, position.Y) - area.AbsolutePosition) / area.AbsoluteSize
			choose(math.clamp(place.X, 0, 1), math.clamp(place.Y, 0, 1))
			element:Set(paint())
		end
		self:_drag(area, function(input)
			from = input.Position
			spring:To(1.25)
			move(from)
		end, function(delta)
			if not menu.closing then move(from + delta) end
		end, function()
			spring:To(1)
			self:_record(element)
		end)
	end
	drag(field, dotSpring, function(x, y) saturation, bright = x, 1 - y end)
	drag(bar, pinSpring, function(x) hue = math.clamp((x * 220 - 10) / 200, 0, 0.999) end)
	box.FocusLost:Connect(function()
		local color = readColor(box.Text)
		if color then
			hue, saturation, bright = color:ToHSV()
			element:Set(color)
			self:_record(element)
		end
		paint()
	end)
	menu.spring:To(1)
	shield.Activated:Connect(function() self:_closeMenu() end)
end
function Window:_buildIsland()
	local HEIGHT, LINE, WIDE = 38, 50, 340
	local BLACK = hex("050506")
	local WHITE, GREY = function() return Color3.new(1, 1, 1) end, function() return hex("98989F") end
	local island = {order = {}, views = {}, showing = false, open = false, top = self:GetStart().islandTop}
	local root = create("Frame", {Name = "Island", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(HEIGHT, HEIGHT), BackgroundTransparency = 1, Visible = false, ZIndex = 450}, self.Gui)
	local zoom = create("UIScale", {}, root)
	local function blob()
		local frame = create("TextButton", {Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0), BackgroundColor3 = BLACK, Position = UDim2.fromScale(0.5, 0), Size = UDim2.fromOffset(HEIGHT, HEIGHT)}, root)
		local rounding = corner(frame, HEIGHT / 2)
		create("UIShadow", {BlurRadius = UDim.new(0, 22), Offset = UDim2.fromOffset(0, 6), Color = Color3.new(), Transparency = 0.65}, frame)
		create("UIStroke", {Thickness = 1, Color = hex("2A2A2D"), ApplyStrokeMode = Enum.ApplyStrokeMode.Border, BorderStrokePosition = Enum.BorderStrokePosition.Inner}, frame)
		return frame, rounding
	end
	local pill, rounding = blob()
	local bubble = blob()
	local scale, center, free = 1, 0, nil
	local function measure()
		local viewport = workspace.CurrentCamera.ViewportSize
		scale = math.clamp(math.min(viewport.X / 1100, viewport.Y / 620), 0.72, 1.1)
		center = viewport.X / 2
		local ok, bar = pcall(function() return GuiService.TopbarInset end)
		free = ok and bar.Width > 100 and bar or Rect.new(0, 0, viewport.X, 58)
	end
	measure()
	local shown, wide, tall, split
	local function draw()
		local width, height = math.max(wide.value, HEIGHT), math.max(tall.value, HEIGHT)
		pill.Size, rounding.CornerRadius = UDim2.fromOffset(width, height), UDim.new(0, math.min(height / 2, 28))
		local out = math.clamp(split.value, 0, 1.2)
		bubble.Position = UDim2.new(0.5, width / 2 - HEIGHT / 2 + out * (HEIGHT + 7), 0, 0)
		bubble.Visible = split.value > 0.03
		zoom.Scale = scale
		local half = wide.target * scale / 2 + 8
		local x = center
		if free.Width > half * 2 then x = math.clamp(center, free.Min.X + half, free.Max.X - half) end
		local top = math.max((free.Height - HEIGHT * scale) / 2, 6)
		root.Position = self:_onScreen(x, top - (1 - math.min(shown.value, 1)) * (HEIGHT + top + 30))
		root.Visible = shown.value > 0.02
	end
	shown = newSpring(0, 0.5, 0.72, draw)
	wide, tall = newSpring(HEIGHT, 0.45, 0.72, draw, 0.05), newSpring(HEIGHT, 0.45, 0.76, draw, 0.05)
	split = newSpring(0, 0.45, 0.68, draw)
	self:_connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
		measure()
		draw()
	end)
	local function detailOf(item)
		if item.paused then return "Paused" end
		if item.Text then return self:Translate(item.Text) end
		local passed = math.floor((item.elapsed or 0) + os.clock() - item.started)
		if passed >= 3600 then return string.format("%d:%02d:%02d", passed // 3600, passed // 60 % 60, passed % 60) end
		return string.format("%d:%02d", passed // 60, passed % 60)
	end
	local function isSwitch(id) return type(id) == "table" and id.Kind == "Switch" end
	local function toggle()
		if #island.order == 0 then return end
		island.open = not island.open
		island.refresh()
	end
	local function pause(item)
		local element = item.id
		if item.paused then
			item.paused, item.started = false, os.clock()
			element:Set(true)
		else
			item.paused, item.elapsed = true, (item.elapsed or 0) + os.clock() - item.started
			element.Pausing = true
			element:Set(false)
			element.Pausing = nil
		end
		self:_record(element)
		island.refresh()
	end
	local function newView(item)
		local view = {parts = {}}
		local tile = create("CanvasGroup", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(36, 36), ZIndex = 5}, root)
		local size = create("UIScale", {}, tile)
		self:_tile(item.Icon or "circle", item.Color or self.Theme.Accent, 34, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5)}, tile)
		local title = self:_text({FontFace = font(SEMIBOLD), TextSize = 14, Size = UDim2.fromOffset(150, 18), ZIndex = 4}, WHITE, root)
		local detail = self:_text({FontFace = font(SEMIBOLD), TextSize = 13, Size = UDim2.fromOffset(110, 16), ZIndex = 4}, function() return (item.Color or self.Theme.Accent):Lerp(Color3.new(1, 1, 1), 0.25) end, root)
		local function button(callback)
			local frame = create("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(32, 32), BackgroundColor3 = hex("2C2C2E"), Visible = false, ZIndex = 8}, root)
			corner(frame)
			local icon = create("ImageLabel", {BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(15, 15)}, frame)
			self:_pressable(frame, 0.14, callback)
			return frame, icon
		end
		view.main, view.mainIcon = button(function()
			local current = view.item
			if isSwitch(current.id) then pause(current) else fire(current.Stop) end
		end)
		view.side, view.sideIcon = button(function()
			local current = view.item
			if current.paused then return island.set(current.id, nil) end
			island.top = island.top ~= current.Title and current.Title or nil
			self:SetStart("islandTop", island.top)
			island.refresh()
		end)
		view.tile, view.title, view.detail = tile, title, detail
		local function spring(start, apply)
			local result = newSpring(start, 0.42, 0.78, apply, 0.01)
			apply(start)
			return result
		end
		local at = {ix = 0, iy = HEIGHT / 2, is = 0.3, ia = 0, tx = 0, ty = 10, dx = 0, dy = 10, ta = 0, ba = 0, by = HEIGHT / 2}
		local function place()
			tile.Position, size.Scale = UDim2.new(0.5, at.ix, 0, at.iy), math.max(at.is, 0.01)
			tile.GroupTransparency = 1 - math.clamp(at.ia, 0, 1)
			title.Position, detail.Position = UDim2.new(0.5, at.tx, 0, at.ty), UDim2.new(0.5, at.dx, 0, at.dy)
			title.TextTransparency, detail.TextTransparency = 1 - math.clamp(at.ta, 0, 1), 1 - math.clamp(at.ta, 0, 1)
			view.main.Position, view.side.Position = UDim2.new(0.5, WIDE / 2 - 30, 0, at.by), UDim2.new(0.5, WIDE / 2 - 68, 0, at.by)
			local visible = at.ba > 0.5
			view.main.Visible, view.side.Visible = visible and view.canMain, visible and view.canSide
		end
		view.springs = {}
		for name, value in pairs(at) do
			view.springs[name] = spring(value, function(new)
				at[name] = new
				place()
			end)
		end
		function view.to(goal)
			for name, value in pairs(goal) do view.springs[name]:To(value) end
		end
		function view.destroy()
			for _, object in ipairs({tile, title, detail, view.main, view.side}) do object:Destroy() end
			for _, each in pairs(view.springs) do each:Stop() end
		end
		return view
	end
	local function sorted()
		local list = {}
		for index = #island.order, 1, -1 do
			local item = island.order[index]
			item.rank = (item.Title == island.top and 0 or item.paused and 2 or 1) * 1000 - index
			table.insert(list, item)
		end
		table.sort(list, function(a, b) return a.rank < b.rank end)
		if island.flash and not island.open then table.insert(list, 1, island.flash) end
		return list
	end
	function island.refresh()
		local list = sorted()
		local visible = #list > 0 and not self.IslandOff and not self.Destroyed and (not self.IslandWhenHidden or self.Minimized == true)
		if #island.order == 0 or not visible then island.open = false end
		local seen = {}
		local count = math.min(#list, 5)
		local first = list[1]
		local width = HEIGHT
		if island.open then
			width = WIDE
		elseif first then
			width = math.clamp(math.ceil(textWidth(self:Translate(first.Title), 14, SEMIBOLD) + textWidth(string.gsub(detailOf(first), "%d", "0"), 13, SEMIBOLD)) + 82, 190, 330)
		end
		for index, item in ipairs(list) do
			local view = island.views[item.key]
			if not view then
				view = newView(item)
				island.views[item.key] = view
			end
			view.item, seen[item.key] = item, true
			view.title.Text = self:Translate(item.Title)
			view.detail.Text = detailOf(item)
			view.canMain = isSwitch(item.id) or item.Stop ~= nil
			view.canSide = item.id ~= nil
			view.mainIcon.Image = Library:GetIcon(not isSwitch(item.id) and "x" or item.paused and "play" or "pause") or ""
			view.sideIcon.Image = Library:GetIcon(item.paused and "x" or "star") or ""
			view.sideIcon.ImageColor3 = not item.paused and item.Title == island.top and hex("FFCC00") or Color3.new(1, 1, 1)
			local faded = item.paused and 0.45 or 1
			if island.open and index <= count then
				local y = 8 + (index - 1) * LINE
				view.detail.TextXAlignment = Enum.TextXAlignment.Left
				view.to({ix = -WIDE / 2 + 31, iy = y + LINE / 2, is = 1, ia = faded, tx = -WIDE / 2 + 57, ty = y + 7, dx = -WIDE / 2 + 57, dy = y + 27, ta = 1, ba = 1, by = y + LINE / 2})
			elseif not island.open and index == 1 then
				view.detail.TextXAlignment = Enum.TextXAlignment.Right
				view.to({ix = -width / 2 + 19, iy = HEIGHT / 2, is = 0.74, ia = faded, tx = -width / 2 + 40, ty = 10, dx = width / 2 - 124, dy = 11, ta = 1, ba = 0, by = HEIGHT / 2})
			else
				local beside = not island.open and index == 2 and not island.flash
				view.to({ix = width / 2 + (beside and HEIGHT / 2 + 7 or -HEIGHT / 2), iy = HEIGHT / 2, is = beside and 0.74 or 0.4, ia = beside and faded or 0, ta = 0, ba = 0})
			end
		end
		for key, view in pairs(island.views) do
			if not seen[key] then
				island.views[key] = nil
				view.to({is = 0.2, ia = 0, ta = 0, ba = 0})
				task.delay(0.3, view.destroy)
			end
		end
		if visible then
			if not island.showing then
				wide:Snap(width)
				tall:Snap(HEIGHT)
			end
			wide:To(width)
			tall:To(island.open and 16 + count * LINE or HEIGHT)
			split:To(not island.open and not island.flash and #list > 1 and 1 or 0)
		end
		if visible ~= island.showing then
			island.showing = visible
			if visible then shown:To(1, 0.5, 0.72) else shown:To(0, 0.34, 1) end
		end
		if island.ticking or #island.order == 0 then return end
		island.ticking = true
		task.spawn(function()
			while #island.order > 0 and not self.Destroyed do
				for _, view in pairs(island.views) do view.detail.Text = detailOf(view.item) end
				task.wait(1)
			end
			island.ticking = false
		end)
	end
	local serial = 0
	function island.set(id, item)
		local index
		for spot, current in ipairs(island.order) do if current.id == id then index = spot end end
		if item then
			local old = index and island.order[index]
			serial += 1
			item.id, item.key = id, old and old.key or serial
			item.started = old and not old.paused and old.started or os.clock()
			item.elapsed = old and old.elapsed
			island.order[index or #island.order + 1] = item
		elseif index then
			table.remove(island.order, index)
		else
			return
		end
		island.refresh()
	end
	function island.has(id)
		for _, item in ipairs(island.order) do if item.id == id then return item end end
	end
	function island.say(item)
		item.key, item.started = "flash", os.clock()
		local old = island.views.flash
		if old then
			island.views.flash = nil
			old.destroy()
		end
		island.flash = item
		island.refresh()
		task.delay(1.8, function()
			if island.flash ~= item then return end
			island.flash = nil
			if not self.Destroyed then island.refresh() end
		end)
	end
	self:_connect(pill.Activated, toggle)
	self:_connect(bubble.Activated, toggle)
	self.Island = island
	return island
end
function Window:_settingsTab()
	if not self.SettingsTab then self.SettingsTab = self:Tab({Title = "Settings", Icon = "settings"}) end
	return self.SettingsTab
end
function Window:SetStatus(id, options)
	if self.Destroyed or not self.Island and not options then return end
	regainRights()
	local island = self.Island or self:_buildIsland()
	island.set(id, options and table.clone(options) or nil)
end
function Window:_flash(item)
	if self.Destroyed or self.IslandOff then return end
	regainRights()
	local island = self.Island or self:_buildIsland()
	island.say(item)
end
function Window:_follow(element)
	local options, tab = element.Options, element.Section.Tab
	if element.Value == element.Followed then return end
	element.Followed = element.Value
	if not element.Value then
		if element.Pausing then return end
		return self:SetStatus(element, nil)
	end
	self:SetStatus(element, {Title = type(options.Status) == "string" and options.Status or options.Title, Icon = options.Icon or tab.Icon, Color = options.Color or tab.Color})
end
local Share = {Start = "PROTON1-"}
function Share.encode(text)
	local letters, pieces = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", {}
	for index = 1, #text, 3 do
		local a, b, c = string.byte(text, index, index + 2)
		local number = a * 65536 + (b or 0) * 256 + (c or 0)
		for place = 3, 0, -1 do
			local digit = number // 64 ^ place % 64 + 1
			table.insert(pieces, (place == 1 and not b or place == 0 and not c) and "=" or string.sub(letters, digit, digit))
		end
	end
	return table.concat(pieces)
end
function Share.same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	if #a ~= #b then return false end
	for index, value in ipairs(a) do if b[index] ~= value then return false end end
	return true
end
function Share.fits(element, value)
	local kind = element.Kind
	if kind == "Switch" then return type(value) == "boolean" end
	if kind == "Slider" then return type(value) == "number" and value == value end
	if kind == "Textbox" then return type(value) == "string" and #value <= 200 end
	if kind == "ColorPicker" then return readColor(value) ~= nil end
	if kind ~= "Dropdown" then return false end
	if not element.Multi then return table.find(element.Values, value) ~= nil end
	if type(value) ~= "table" then return false end
	for _, entry in ipairs(value) do if not table.find(element.Values, entry) then return false end end
	return true
end
function Window:ExportCode()
	local values, count = {}, 0
	for flag, element in pairs(self.Flags) do
		if element.Value ~= nil and not element.Save and element.Kind ~= "Button" and element.Kind ~= "Keybind" and not Share.same(element.Value, element.Default) then
			values[flag] = element.Value
			count += 1
		end
	end
	return Share.Start .. Share.encode(HttpService:JSONEncode({script = self.Folder, values = values})), count
end
function Window:ImportCode(code)
	local ok, data = pcall(function()
		code = string.gsub(code, "%s", "")
		assert(#code < 60000 and string.sub(code, 1, #Share.Start) == Share.Start)
		return HttpService:JSONDecode(Glass.decode(string.sub(code, #Share.Start + 1)))
	end)
	if not ok or type(data) ~= "table" or type(data.values) ~= "table" then
		self:Notify({Type = "Error", Title = "That code does not work", Text = "Copy the whole code and try again."})
		return false
	end
	if data.script ~= self.Folder then
		self:Notify({Type = "Error", Title = "Wrong script", Text = "This code was made for another script."})
		return false
	end
	local values, count, starts = {}, 0, {}
	for flag, value in pairs(data.values) do
		local element = self.Flags[flag]
		if element and not element.Save and Share.fits(element, value) then
			values[flag] = value
			count += 1
			if element.Kind == "Switch" and value and not element.Value then table.insert(starts, element.Options.Title or flag) end
		end
	end
	if count == 0 then
		self:Notify({Type = "Warning", Title = "Nothing to load", Text = "None of these settings exist here."})
		return false
	end
	table.sort(starts)
	self:Notify({
		Title = "Load this setup?", Icon = "download", Duration = 0,
		Text = "Settings: " .. count .. (#starts > 0 and "\nTurns on: " .. table.concat(starts, ", ") or ""),
		Buttons = {{Title = "Cancel"}, {Title = "Load", Callback = function()
			self:_apply(values, function(element) return not element.Save end)
			self:Notify({Type = "Success", Title = "Setup loaded"})
		end}},
	})
	return true
end
function Lazy.adopt(options, fields)
	local element = options.Element
	if not element then return fields end
	for key, value in pairs(fields) do element[key] = value end
	return element
end
function Lazy.wrap(window, element, options)
	if not element.Set or options.Save then return end
	local set = element.Set
	function element:Set(...)
		set(self, ...)
		window:_changed(self)
	end
end
function Lazy.clean(kind, options, value)
	if kind == "Switch" then return value == true end
	if kind == "Textbox" then return tostring(value or "") end
	if kind == "ColorPicker" then
		local color = readColor(value)
		return color and "#" .. string.upper(color:ToHex())
	end
	if kind ~= "Slider" then return value end
	local low, high = options.Min or 0, options.Max or 100
	value = math.clamp(tonumber(value) or low, low, high)
	local from, step, fine = low, options.Step or 1, options.Fine
	if fine and value >= fine.Min and value <= fine.Max then from, step = fine.Min, fine.Step or 1 end
	return math.clamp(tonumber(string.format("%.4f", from + math.floor((value - from) / step + 0.5) * step)), low, high)
end
function Lazy.new(section, kind, options)
	local window = section.Window
	local element = {Stub = true, Calls = {}}
	local function later(name)
		element[name] = function(self, ...) self.Calls[name] = table.pack(...) end
	end
	if kind == "Label" or kind == "Paragraph" then
		for _, name in ipairs(kind == "Label" and {"SetTitle", "SetValue", "SetVisible"} or {"Set"}) do later(name) end
		return element
	end
	if kind == "Button" then
		later("SetTitle")
		function element:Press(silent)
			if not silent then window:_record(self) end
			if options.Link then window:_copyLink(options) end
			fire(options.Callback)
		end
		return section:_register(options, element, kind)
	end
	if kind == "Keybind" then
		element.Value, element.KeyMode = Keys.read(options.Default) or "", options.Mode or "Press"
		function element:Set(value) window:SetKeybind(self, value, self.KeyMode) end
		return section:_register(options, element, kind)
	end
	if kind == "Dropdown" then
		element.Values, element.Multi, element.Value = options.Values or {}, options.Multi == true, options.Default
		if element.Multi and element.Value == nil then element.Value = {} end
		function element:Refresh(values) self.Values = values end
		function element:_choose(value)
			self:Set(value)
			window:_record(self)
		end
	else
		local default = options.Default
		if kind == "ColorPicker" and not readColor(default) then default = Color3.new(1, 1, 1) end
		element.Value = Lazy.clean(kind, options, default)
		if kind == "ColorPicker" then element.Color = readColor(element.Value) end
	end
	function element:Set(value, silent)
		if self.Multi then value = type(value) == "table" and table.clone(value) or {value} end
		value = Lazy.clean(kind, options, value)
		if kind == "ColorPicker" then
			if not value then return end
			self.Color = readColor(value)
		end
		local changed = self.Multi or value ~= self.Value
		self.Value = value
		if changed and not silent then fire(options.Callback, kind == "ColorPicker" and self.Color or self.Multi and table.clone(value) or value) end
	end
	return section:_register(options, element, kind)
end
for _, kind in ipairs({"Switch", "Slider", "Textbox", "Dropdown", "ColorPicker", "Button", "Keybind", "Label", "Paragraph"}) do
	local build = Section[kind]
	Section[kind] = function(self, options)
		if type(options) == "string" then options = {Title = options} end
		if self.Tab.Built then return build(self, options) end
		local element = Lazy.new(self, kind, options)
		self.Pending = self.Pending or {}
		table.insert(self.Pending, {element = element, options = options, build = build})
		return element
	end
end
function Window:_buildNext(tab)
	for _, section in ipairs(tab.Sections) do
		local item = section.Pending and table.remove(section.Pending, 1)
		if item then
			local element, options = item.element, table.clone(item.options)
			element.Stub, options.Element = "building", element
			if element.Kind == "ColorPicker" then options.Default = element.Color elseif element.Value ~= nil or element.Kind == "Dropdown" then options.Default = element.Value end
			if element.Values then options.Values = element.Values end
			regainRights()
			Lazy.building = true
			local ok, message = pcall(item.build, section, options)
			Lazy.building = false
			if not ok then warn("[SilenceUI] could not build a control: " .. tostring(message)) end
			element.Stub = nil
			for name, values in pairs(element.Calls) do element[name](element, table.unpack(values, 1, values.n)) end
			element.Calls = nil
			return true
		end
	end
	return false
end
function Window:_build(tab)
	if tab.Built or tab.Building then return end
	tab.Building = true
	local started = os.clock()
	while not self.Destroyed and self:_buildNext(tab) do
		if os.clock() - started > 0.006 and coroutine.isyieldable() then
			task.wait()
			started = os.clock()
		end
	end
	tab.Built, tab.Building = true, nil
	if tab.Ready and not self.Destroyed then tab.Ready() end
end
function Window:_unseen(tab) return self.Minimized or self.Selected ~= tab and not self.Searching end
local CLEAN_SECONDS = 60
function Library:Clean()
	iconPack, solarPack = nil, nil
	table.clear(textWidths)
	self._finished = {}
	local searching = false
	for _, window in ipairs(self.Windows) do
		searching = searching or window.Searching
		local kept = {}
		for _, connection in ipairs(window.Connections) do
			if connection.Connected then table.insert(kept, connection) end
		end
		window.Connections = kept
		for object in pairs(window.Bindings) do
			if not object:IsDescendantOf(window.Gui) then window.Bindings[object] = nil end
		end
	end
	if searching then return end
	table.clear(prepared)
	table.clear(wordCodes)
	self._foreign = {}
end
function Library:_startCleaner()
	if self.Cleaner then return end
	self.Cleaner = task.spawn(function()
		repeat
			task.wait(CLEAN_SECONDS)
			self:Clean()
		until #self.Windows == 0
		self.Cleaner = nil
	end)
end
function Window:Destroy()
	if self.Destroyed then return end
	if self.SavePending then self:_writeAutoSave() end
	self.Destroyed = true
	self:StopMacro()
	self.Recording = nil
	self:_disconnect()
	pcall(task.cancel, self.ClockThread)
	local index = table.find(Library.Windows, self)
	if index then table.remove(Library.Windows, index) end
	self:_closeMenu()
	local gui = self.Gui
	local from = self.Zoom.Scale
	local closing = newSpring(1, 0.2, 1, function(value)
		self.Zoom.Scale = from * math.max(value, 0.01)
		self.ShellZoom.Scale = math.max(value, 0.01)
	end)
	closing:To(0, nil, nil, function() gui:Destroy() end)
	fire(self.OnDestroy)
end
return Library
