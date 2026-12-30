local ROOT = "https://raw.githubusercontent.com/t0x1c-dev/Proton-Services/refs/heads/main/UI/"
local ASSETS = "https://raw.githubusercontent.com/silencedevs/SilenceScripts/c2c0b5cde488ef275d6999ab301e855be786019c/libraries/silenceui/"
local FILES = {
	["protonui.luau"] = {"4cabeebf63", 170617},
	["icons.luau"] = {"be8fd72fa2", 86928},
	["assets/brand-discord.png"] = {"fc7c8a0369", 1222},
	["assets/brand-github.png"] = {"fa29921715", 1465},
	["assets/resize-handle.png"] = {"4f160f4a00", 826},
	["assets/resize-handle-hover.png"] = {"be7e0ae838", 844},
	["assets/squircle-large.png"] = {"f509492f16", 2502},
	["assets/squircle-small.png"] = {"4bf2f18a78", 572},
	["assets/window-close.png"] = {"93d64fa5ec", 518},
	["assets/window-expand.png"] = {"98fc48ad94", 528},
	["assets/window-minimize.png"] = {"1a9d8872a5", 345},
	["assets/window-shrink.png"] = {"2aae2b694c", 475},
}
local HttpService = game:GetService("HttpService")
local canCache = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
	and type(isfolder) == "function" and type(makefolder) == "function"
if canCache then
	canCache = pcall(function()
		for _, folder in ipairs({"ProtonUI", "ProtonUI/assets"}) do
			if not isfolder(folder) then makefolder(folder) end
		end
		writefile("ProtonUI/test.txt", "ok")
		assert(readfile("ProtonUI/test.txt") == "ok")
	end)
end
if not canCache then
	FILES = {["protonui.luau"] = FILES["protonui.luau"]}
end
local RECORD = "ProtonUI/versions.json"
local MAIN = "protonui.luau"
local installed = {}
pcall(function()
	local data = HttpService:JSONDecode(readfile(RECORD))
	if type(data) == "table" then installed = data end
end)
local function pathOf(name)
	return "ProtonUI/" .. string.gsub(name, "%.luau$", ".txt")
end
local function isIntact(name, data)
	if type(data) ~= "string" then return false end
	if #data == FILES[name][2] then return true end
	if string.find(name, "%.png$") then return string.sub(data, 2, 4) == "PNG" and string.sub(data, -8, -5) == "IEND" end
	return #data > 1000 and loadstring(data) ~= nil
end
local function read(name)
	local ok, data = pcall(function()
		local path = pathOf(name)
		return isfile(path) and readfile(path)
	end)
	return ok and isIntact(name, data) and data or nil
end
local function isInstalled(name)
	local data = read(name)
	if not data then return false end
	if installed[name] == nil then return #data == FILES[name][2] end
	return installed[name] == FILES[name][1]
end
local changed = false
local function saveRecord()
	if changed then pcall(function() writefile(RECORD, HttpService:JSONEncode(installed)) end) end
	changed = false
end
local function download(name, attempts)
	local problem
	for attempt = 1, attempts do
		local ok, data = pcall(function() return game:HttpGet((string.find(name, "%.png$") and ASSETS or ROOT) .. name) end)
		if ok and isIntact(name, data) then
			local isCurrent = #data == FILES[name][2]
			if (isCurrent or not read(name)) and pcall(writefile, pathOf(name), data) and isCurrent then
				installed[name] = FILES[name][1]
				changed = true
			end
			return data
		end
		problem = tostring(data)
		if attempt < attempts then task.wait(attempt) end
	end
	return nil, problem
end
local ASSET_SECONDS = 3
local waiting, isLate = 0, false
for name in pairs(FILES) do
	if name ~= MAIN and not isInstalled(name) then
		waiting += 1
		task.spawn(function()
			download(name, 1)
			waiting -= 1
			if isLate then saveRecord() end
		end)
	end
end
local main, problem = read(MAIN), nil
if not main or installed[MAIN] ~= FILES[MAIN][1] then
	local fresh
	fresh, problem = download(MAIN, 4)
	if fresh and (not main or #fresh == FILES[MAIN][2]) then main = fresh end
end
local deadline = os.clock() + ASSET_SECONDS
while waiting > 0 and os.clock() < deadline do task.wait() end
isLate = true
saveRecord()
local run = main and loadstring(main, "=ProtonUI")
if not run then
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = "Proton Services", Text = "Download failed. Check your connection and execute again.", Duration = 10,
		})
	end)
	error("[ProtonUI] could not be downloaded: " .. string.sub(tostring(problem or main), 1, 200), 0)
end
return run()
