SRC = open('/tmp/claude-0/rpwt/roblox/place_next/NaranxiaGameMenu.client.lua').read()
def cut(a, b):
    i = SRC.index(a); j = SRC.index(b, i)
    return SRC[i:j]
SCRIPT = 'NaranxiaGameMenu'
WHY = 'A way out of the battle that is not the title: "Back to the lobby" (shown in the battle). The Sound switch really mutes now (it set the volume of Sound objects, which the next sound undid): it writes the one mute state everything reads. Rows named like the screens they open: Settings (was Options), Guide.'
TEST = 'In a battle: Backspace > Back to the lobby -> the hero stands in the lobby, PLAY is there. Sound: Off -> silence that lasts; the top bar\'s speaker shows muted.'
EDITS = [
 ('-- NaranxiaGameMenu: the game\'s "Menu du jeu" (ui/title-menu.js game menu): back, options, guide, sound, quit to title', '-- NaranxiaGameMenu: the game menu (ui/title-menu.js game menu): back, settings, guide, sound, back to the lobby, quit to title'),
 (cut('local function setSound(on)\n', 'local function quit()\n'),
  'local function setSound(on)\n'
  '\t-- hd-quality4: one mute state for the whole game: SoundService\'s attribute Muted (the title, the top bar) and the player\'s attribute\n'
  '\t-- Sound (NaranxiaSound reads it for every sound and for the music). The old loop over the Sound objects was undone by the next sound.\n'
  '\tgame:GetService("SoundService"):SetAttribute("Muted", not on)\n'
  '\tlp:SetAttribute("Sound", on)\n'
  'end\n'),
 ('{ title = "Game Menu", close = hide,', '{ title = "Game menu", close = hide,'),
 ('\trow({ label = "Back to Game", fn = hide })\n\trow({ label = "Options", fn = function()', '\trow({ label = "Back to the game", fn = hide })\n\trow({ label = "Settings", fn = function()'),
 ('\tsection("Session")\n',
  '\tsection("Session")\n'
  '\t-- hd-quality4: out of the battle without leaving the game: the hero goes back to the lobby (the title\'s own two steps, "hleave" then\n'
  '\t-- "play": the server takes his hero out of the battle, then gives him one in the lobby)\n'
  '\tif lp:GetAttribute("InGame") == true then\n'
  '\t\trow({ label = "Back to the lobby", fn = function() hide() Cmd:FireServer("hleave") Cmd:FireServer("play") end })\n'
  '\tend\n'),
 ('{ "Bksp", "Back to Game" } })', '{ "Bksp", "Back to the game" } })'),
]
