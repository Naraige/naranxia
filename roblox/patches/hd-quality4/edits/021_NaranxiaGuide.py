SRC = open('/tmp/claude-0/rpwt/roblox/place_next/NaranxiaGuide.client.lua').read()
def cut(a, b):
    i = SRC.index(a); j = SRC.index(b, i)
    return SRC[i:j]
SCRIPT = 'NaranxiaGuide'
WHY = 'The guide taught the RTS (gather, build, train, market, co-op...). Twelve chapters for the heroes\' game, same screen and same player: your hero, the lobby, the Armoury, the battle, waves, abilities, falling, levels and the Skill wheel, the kingdom, the castle\'s fall, Wardrobe and Pass, the Dragon.'
TEST = 'Game menu > Guide: 12 chapters, none about building or training.'
EDITS = [
 ('-- NaranxiaGuide: the game\'s video guide (ui/video-guide.js): 14 chapters, timed captions, play / prev / next, a live scene per chapter', '-- NaranxiaGuide: the guide of the heroes\' game on the game\'s video guide screen (ui/video-guide.js): 12 chapters, timed captions, play / prev / next, a live scene per chapter'),
 (cut('local CH = {\n', '\nlocal gui = Instance.new("ScreenGui")'),
  'local CH = {\n'
  '\t{ "Your hero", 15, { { 0, "You play one hero. Walk with W A S D" }, { 4, "Hold the left click to strike the zombies" }, { 9, "A quick right click parries a blow" } }, { "knight" } },\n'
  '\t{ "The lobby", 15, { { 0, "The lobby is safe: nobody fights here" }, { 4, "Four altars stand along the walls: walk up to one and press E" }, { 9, "PLAY or the portal takes you to the battle" } }, { "knight", "archer", "spearman" } },\n'
  '\t{ "The Armoury", 15, { { 0, "Choose your class at the Armoury" }, { 4, "Knight, Archer and Spearman are open from the start" }, { 9, "The others open with your account level, two with a game pass" } }, { "knight", "archer", "spearman" } },\n'
  '\t{ "The battle", 16, { { 0, "Everyone defends the same castle" }, { 4, "The bar at the top is the castle\'s health: keep it green" }, { 10, "When no zombie is in sight, the gold arrow shows the way" } }, { "castle", "knight" } },\n'
  '\t{ "Waves", 15, { { 0, "The zombies come in waves, each one stronger than the last" }, { 5, "Between two waves the clock counts down: catch your breath" }, { 10, "Every tenth wave brings a boss" } }, { "zombie", "zombie", "wall" } },\n'
  '\t{ "Abilities", 15, { { 0, "Your abilities sit at the bottom of the screen: keys 1 to 4" }, { 5, "A dark button is resting: the number is the seconds left" }, { 10, "Learn new abilities at the Skill wheel" } }, { "bannerman", "captain" } },\n'
  '\t{ "If you fall", 15, { { 0, "A fallen hero comes back at the castle after a few seconds" }, { 5, "The wait grows a little with each wave" }, { 10, "A Priest can raise you where you fell" } }, { "knight", "zombie" } },\n'
  '\t{ "Levels and the Skill wheel", 18, { { 0, "Zombies, waves and bosses give xp to the class you play" }, { 5, "Each level gives one point for the Skill wheel" }, { 9, "Click a glowing skill to learn it, or press Auto" }, { 14, "Resetting the wheel is free in the lobby" } }, { "knight" } },\n'
  '\t{ "The kingdom fights with you", 15, { { 0, "Soldiers, villagers and the King fight beside you" }, { 5, "They raise and mend the walls by themselves: you only fight" }, { 10, "At night, stay near the lights" } }, { "king", "guard", "knight" } },\n'
  '\t{ "When the castle falls", 15, { { 0, "The battle ends when the castle falls" }, { 4, "The results show your waves, your xp and your coins" }, { 9, "Everyone goes back to the lobby, and a new world rises" } }, { "castle" } },\n'
  '\t{ "Wardrobe and Pass", 15, { { 0, "Spend coins on looks at the Wardrobe: helmets, capes, colours" }, { 5, "Looks never change a fight" }, { 9, "Playing fills the Pass: claim its rewards at the Pass altar" } }, { "captain", "bannerman" } },\n'
  '\t{ "The Dragon", 15, { { 0, "The Dragon class flies: Space goes up, Left Ctrl goes down" }, { 5, "Hold the left click to breathe fire" }, { 9, "Keys 1 to 3: dive, fireball and roar" } }, { "castle" } },\n'
  '}\n'),
 ('{ title = "Video guide", close = function()', '{ title = "Guide", close = function()'),
]
