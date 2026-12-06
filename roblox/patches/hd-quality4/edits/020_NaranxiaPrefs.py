SRC = open('/tmp/claude-0/rpwt/roblox/place_next/NaranxiaPrefs.module.lua').read()
def cut(a, b):
    i = SRC.index(a); j = SRC.index(b, i)
    return SRC[i:j]
SCRIPT = 'NaranxiaPrefs'
WHY = 'The actions a key can be bound to are the hero\'s eight (walk x4, turn the view x2, world map, mute): the settings\' key list and P.act read this list, so no RTS action is listed, rebound or fired any more. The saved options and the default keys keep their names (old saves still load).'
TEST = 'Settings > Controls lists eight keys. M opens the map in a battle, O mutes.'
EDITS = [
 (cut('-- the order of the game\'s list\n', 'local KC = Enum.KeyCode\n'),
  '-- hd-quality4: the actions of the heroes\' game, in the order of the settings\' list (KDEF above keeps every old default: a saved binding\n'
  '-- of an action that is gone is simply never read)\n'
  'P.KORD = { "up", "down", "left", "right", "rotL", "rotR", "map", "sound" }\n'
  'P.ACTL = {\n'
  '\tup = "Walk forward", down = "Walk back", left = "Walk left", right = "Walk right", rotL = "Turn the view left", rotR = "Turn the view right",\n'
  '\tmap = "World map", sound = "Mute sound",\n'
  '}\n'),
]
