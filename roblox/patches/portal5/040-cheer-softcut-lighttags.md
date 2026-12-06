# 040 menu and lobby, points 6-8
6. LIGHTTAGS (NaranxiaWelcome): the 40 room tags show their name only, read from 16 studs; the tag of the plinth he stands by
   (within 9 studs) shows its unlock line too, read from 30.
7. SOFTCUT (NaranxiaTitleScene): no fade to black between the title's views; the last 2.2 s of a view glide (smoothstep) to the next
   view's first frame.
8. CHEER: C (keyboard) or a round "Cheer!" button (touch) in the lobby -> op "hemote" (NaranxiaServer HOPS, NaranxiaBastion: one in
   2 s, attribute Emote +1 on his unit) -> NaranxiaUnitMesh: 2.6 s of the game's cheer pose on every machine.
- Verified in Studio Play: Emote 1 -> 2 after hemote; tags 40, MaxDistance 16, subs hidden while no plinth is near.
- Not done: point 9 (menu list grouped under "More").
