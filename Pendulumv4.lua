if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/its-asia/pendulumUI/main/library.lua"))()

local Pendulum = Library.CreateLib("Pendulum Hub")
local UserInputService = game:GetService("UserInputService")

local ScriptsTab = Pendulum:NewTab("Scripts",false)
local CreditsTab = Pendulum:NewTab("Credits",true)
local Settings = Pendulum:NewTab("Settings",false)

local Players = game:GetService("Players")

-- Settings

Settings:NewButton("Fling", "Flings people.", function()
	loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/melanie198686-tech/PendulumHubV5/refs/heads/main/Touchfling.lua"))()
end)

-- Script Buttons

ScriptsTab:NewSearchBar()
ScriptsTab:NewButton("Neko", "Yesirrr.", function()
	loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/melanie198686-tech/Fe-Pendulum-Hub-JUST-A-BASEPLATE/refs/heads/main/Neko.lua"))()
end)

ScriptsTab:NewButton("Killbot V2", "boom kablow.", function()
	loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/melanie198686-tech/Fe-Pendulum-Hub-JUST-A-BASEPLATE/refs/heads/main/killbotv2.lua"))()
end)

ScriptsTab:NewButton("Vape", "the vape itself aint fe.", function()
	loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/melanie198686-tech/Fe-Pendulum-Hub-JUST-A-BASEPLATE/refs/heads/main/vape.lua"))()
end)

ScriptsTab:NewButton("Cadacus", "the vape itself aint fe.", function()
	loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/melanie198686-tech/Fe-Pendulum-Hub-JUST-A-BASEPLATE/refs/heads/main/vape.lua"))()
end)

ScriptsTab:NewButton("Joy", "so tuff.", function()
	loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/melanie198686-tech/Fe-Pendulum-Hub-JUST-A-BASEPLATE/refs/heads/main/joy.lua"))()
end)

ScriptsTab:NewButton("Grab knife v3", "get own knife hat.", function()
	loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/melanie198686-tech/Fe-Pendulum-Hub-JUST-A-BASEPLATE/refs/heads/main/Grab%20knife%20v3.lua"))()
end)

ScriptsTab:NewButton("Darht vader", "get self laser hat.", function()
	loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/melanie198686-tech/Fe-Pendulum-Hub-JUST-A-BASEPLATE/refs/heads/main/darth%20vader.lua"))()
end)

ScriptsTab:NewButton("Xester", "yea card master.", function()
	loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/melanie198686-tech/Fe-Pendulum-Hub-JUST-A-BASEPLATE/refs/heads/main/xester.lua"))()
end)

ScriptsTab:NewButton("Master chief", "ratattaa.", function()
	loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/melanie198686-tech/Fe-Pendulum-Hub-JUST-A-BASEPLATE/refs/heads/main/masterchief.lua"))()
end)

ScriptsTab:NewButton("sans", "sigma boy.", function()
	loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/melanie198686-tech/Fe-Pendulum-Hub-JUST-A-BASEPLATE/refs/heads/main/sans.lua"))()
end)

ScriptsTab:NewButton("chips", "hit people with chips.", function()
	loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/melanie198686-tech/Fe-Pendulum-Hub-JUST-A-BASEPLATE/refs/heads/main/chips.lua"))()
end)

ScriptsTab:NewButton("Bat", "hit people with a bat.", function()
	loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/melanie198686-tech/Fe-Pendulum-Hub-JUST-A-BASEPLATE/refs/heads/main/bat.lua"))()
end)

ScriptsTab:NewButton("Gentleman killbot", "ye sigma.", function()
	loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/melanie198686-tech/Fe-Pendulum-Hub-JUST-A-BASEPLATE/refs/heads/main/gentleman%20killbot.lua"))()
end)

ScriptsTab:NewButton("Pushup", "strong boi.", function()
	loadstring(game:HttpGetAsync("https://raw.githubusercontent.com/melanie198686-tech/Fe-Pendulum-Hub-JUST-A-BASEPLATE/refs/heads/main/pushup.lua"))()
end)

-- Credits

CreditsTab:NewLabel("Credits to Tescalus#3758 for making the entire hub")
CreditsTab:NewLabel("Pendulum hubs very own UI was made by charli#4616")
CreditsTab:NewLabel("Credits to pandora.lol for remaking it")
CreditsTab:NewLabel("All script creators go to their original owners.")

CreditsTab:NewButton("\67\111\112\121\32\68\105\115\99\111\114\100\32\73\110\118\105\116\101", "\67\111\112\105\101\115\32\116\104\101\32\105\110\118\105\116\101\46.", function()
	if setclipboard then
		setclipboard("https://discord.gg/2aBNXD9Cz")
	end
end)

-- Shift + L Hides Gui

local Enabled = true
UserInputService.InputBegan:Connect(function(Input,Typing)
	if Input.KeyCode == Enum.KeyCode.L and not Typing and UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
		Enabled = not Enabled
		
		if Enabled == false then
			Pendulum:Hide()
		elseif Enabled == true then
			Pendulum:Show()
		end
	end
end)
