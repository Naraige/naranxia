# 044 lobby, 5000 simulated wishes: rooms that do things, solid props, the King speaks
- ROOMUSE (NaranxiaWelcome; NaranxiaLobby ClassId on the Armoury's mannequins, PassTier on the Pass plinths; NaranxiaLobbyUI
  OpenAltar): by a class of the Armoury "[E] Choose the Archer" (op "class"; "Your class" / "opens at account level n" otherwise);
  by a Pass plinth "[E] Claim tier n (free|premium)" (op "passclaim"; reasons otherwise); in the Skill wheel's room "[E] Open the
  Skill wheel" (the altar's screen, not closed for being far from the altar).
- SOLIDYARD (NaranxiaLobby M.OBST + attribute Obstacles; NaranxiaLobbyWalk.clamp pushes out of circles and boxes, then back into the
  walk): the King's dais and throne (r 7.4), the chest (r 3.1), the heroes' board (box), every Armoury / Wardrobe / Pass plinth.
  Same function on the server's check and the player's own walk.
- KINGTALK (NaranxiaWelcome): within 18 studs of the seated King a speech bubble, a line every 6 s: welcome steps, chest ready,
  wave on, then the bastion's lines.
- Verified in Studio Play: King's first line; "Choose the Archer" -> class archer; tier 1 "play battles to reach it"; wheel opened
  from its room; server clamp pushes (-20,-20) to (-20,-14.6), the chest and the board likewise; 56 obstacles.
- Not done this lot: training dummies with damage numbers, ambient music, global leaderboard, more emotes, 7th-day chest item.
