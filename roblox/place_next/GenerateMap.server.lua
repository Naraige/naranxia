-- Genere une nouvelle carte aleatoire a chaque demarrage du serveur.
-- Mettre GenerateOnStart a false (attribut du script) pour garder la carte deja posee dans Studio.
local Players = game:GetService("Players")
local ServerScriptService = game:GetService("ServerScriptService")
local MapGenerator = require(ServerScriptService:WaitForChild("MapGenerator"))

if script:GetAttribute("GenerateOnStart") == false then
	return
end

Players.CharacterAutoLoads = false
MapGenerator.generate()
Players.CharacterAutoLoads = true
for _, player in Players:GetPlayers() do
	player:LoadCharacter()
end
