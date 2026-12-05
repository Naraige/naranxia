# Naranxia on Roblox: experience page kit (draft, nothing published)

By hd-community, 2026-12-05. Sources: `game/NOTES.md` (v109), the game's title menu and `docs/store/itch.md` (v107 kit, checked against the code),
and what the port already has (`roblox/FIDELITY.md`, `roblox/place/*.lua` snapshot of 2026-12-05).
Rule used: the page only promises what the Roblox place already does. Things the browser game has but the port does not yet
(difficulties, peaceful mode, 9 languages, mages / healers / dogs, Colossus at wave 50, room-code co-op) are left out until FIDELITY.md marks them done.
**[KING]** = only the King can decide or do it. Nothing here is posted anywhere by an agent.

---

## 1. Title

`Naranxia` (same name as the game and the clan; matches the title screen logo "NARANXIA").
Optional with a short hook, if the King wants one for search **[KING]**: `Naranxia: Last Bastion` (the game's own phrase: "the last bastion").
Avoid words in caps, emoji, "[UPDATE]" or "free" tags in the title.

## 2. Description (the Roblox "Description" field, max 1000 characters)

Roblox has one description field (1000 characters). This text is 948 characters, English, no links.

```
Raise a kingdom of blocks on a wild island and hold the last bastion when night falls and the dead come.

BUILD a living town: farms, houses, a market, an academy, all in your kingdom's colours. Peasants gather wood, stone and gold on their own.

PLAY THE KING: walk him in third person, strike, and lead with skills like War Cry and Royal Charge. He gains talents, and an heir takes the crown if he falls.

HOLD THE WALLS: walls, towers and gates, spikes, tar and nets. Train peasants, spearmen, knights, archers, bannermen and captains.

FACE THE HORDE: wave after wave, a named boss each season, winter and night where the unlit ground turns into a dark veil.

TOGETHER: invite friends to your server and defend one kingdom side by side, or ride the dragon over the horde.

Quests guide your first game. Your kingdom stays on the server when you come back.

The Roblox edition of Naranxia, the browser game by King Naraige and Hammerdawn Studio.
```

Checks before posting:
- "Your kingdom stays on the server" is the port's own Load game text; confirm it survives a server shutdown (DataStore) before keeping that line **[KING / hd-roblox-qa]**.
- "named boss each season", "dark veil", "talents", "heir" are in the port's scripts but FIDELITY.md still says "Wave / night / boss: not checked". Drop the line if QA finds them missing.

## 3. Longer description (group wall, clan post, DevForum "Creations" thread)

Not for the 1000-character field. For the Roblox group "About" box (also limited, use the first two paragraphs) or a longer post.

> **Naranxia** is a strategy and tower defence game. You found the last bastion of a fallen land on a large island of cliffs and wild woods, linked to the rest of the world by a single stone bridge. Beyond it, the horde gathers every night.
>
> **A living town.** Farms, houses, a market, an academy and more, built block by block from the original game's own models and wearing your kingdom's colours. Peasants gather wood, stone and gold on their own, research makes your soldiers stronger, and quests guide your first steps.
>
> **Play the King.** Walk your King in a third-person view and fight in the front line. His skills (War Cry, Royal Charge and more) turn a battle; he earns experience and talents, and if he falls an heir takes the crown.
>
> **Hold the walls.** Walls, towers and gates, spike traps, tar pits and nets. Train peasants, spearmen, knights, archers, bannermen and captains, and call the next wave early for a bigger reward.
>
> **Face the horde.** The dead come in waves, a named boss leads them each season, winter slows the land and at night the unlit ground becomes a dark veil that only your light bearers can cross.
>
> **Together.** Everyone on a server defends the same kingdom. Invite your friends, share the work, or take to the sky on the dragon.
>
> Naranxia started as a browser game by King Naraige and Hammerdawn Studio. This is its Roblox edition, made to match the original as closely as possible, and it is still growing.

## 4. Genre and tags

Roblox no longer takes free tags: the creator picks a genre and a subgenre in the Creator Hub (Experience > Questionnaire / Basic settings). Suggestions:

| Field | Suggestion | Why |
|---|---|---|
| Genre | Strategy | city building, army, research |
| Subgenre | Tower Defense | waves against a fortified town is the core loop |
| If Tower Defense is missing from the list | keep Strategy alone; avoid Tycoon (no idle income loop) |
| Devices | Computer first (keyboard and mouse controls). Phone and tablet only after a touch test **[KING]** |
| Max players per server | small (4 to 8): one shared kingdom per server; more players crowd the castle **[KING]** |
| Chat | default Roblox settings |

Words for search and for social posts (if a free keyword box appears): tower defense, strategy, zombies, medieval, kingdom, castle, city builder, co-op, king, dragon, blocky.

## 5. Maturity and compliance questionnaire (what can be inferred)

The King fills the real form; answers below come from what the game shows. Re-read each question on the day: the form changes.

| Topic | Answer | Basis |
|---|---|---|
| Violence | Yes, mild: fantasy combat, blocky soldiers and zombies hit each other; units fall and vanish; no realistic weapons beyond swords, bows and catapults | units, horde, effects |
| Blood | No (hit flashes and sparks, no blood or gore) | v109 effects: flash, sparks, smoke |
| Fear / horror | Mild at most: zombies ("the dead"), night with a dark veil, a boss; no jump scares, no gore | horde, night |
| Crude humour | No | |
| Strong language | No | all texts are the game's own |
| Romance | No | |
| Alcohol, drugs, tobacco | A tavern building exists, nobody drinks on screen: answer No unless the form asks about references in names **[KING]** | tavern model |
| Gambling / paid random items | No (no loot boxes, no paid random rewards) | |
| Purchases | None today (no game passes, no developer products in the place) | snapshot has no MarketplaceService |
| Social hangout / free-form user creation | No: players build only from the game's building menu | |
| Real-world places, politics, religion | No | |

Expected label: Mild (fantasy violence, mild fear). Disclose nothing as AI-generated unless the form asks; if it asks, answer honestly (the game was made with AI assistance) **[KING]**.
Page rules to keep: no off-Roblox links in the description (Discord only through the official social links field, if the account qualifies **[KING]**), no misleading pictures, no promises of features the place does not have.

## 6. Thumbnails to take (5, 1920x1080, real Roblox place, no mock-ups)

Roblox shows the first one most. No text over the picture except the logo on number 1 (Roblox rejects misleading thumbnails; keep them real gameplay).

| # | Moment | Camera |
|---|---|---|
| 1 | Title cinematic: the army in front of the castle facing the horde, sun low, logo "NARANXIA" visible | the title scene's own wide shot, low angle toward the army, HUD hidden except the logo |
| 2 | A spring town at about wave 10: castle with banners, farms, market, houses in the kingdom's blue and gold, roads | top-down strategy camera, pitched about 50 degrees, castle at one third of the frame, minimap off |
| 3 | The King in the front line with knights, archers and a bannerman, a wave coming through a gate | King's view (7.5 tiles back, pitch 0.3, look 2.6 tiles up), towers firing in the background |
| 4 | Night battle: lamps and torches lighting the walls, the dark veil beyond, the horde at the gate (only once night and lights pass QA) | strategy camera, closer zoom on one gate, lit area filling half the frame |
| 5 | Two or three players together: the dragon flying over the town in winter, players' Kings on the wall | wide shot from behind the dragon, snow on roofs, a boss visible at the edge if possible |

Also: one square icon 512x512 (the castle with the kingdom's banner on a plain sky, or the game's logo mark); no Roblox logo, no text beyond "Naranxia".
If a picture shows something FIDELITY.md marks "different" next to the browser game, retake it after the fix.

## 7. Clan Discord announcement (draft, post only when the King says so, no emoji)

### English

```
Naranxia is coming to Roblox

The Roblox edition of Naranxia is on its way: the same island, the same castle, the same horde, rebuilt block by block from the game's own models.

- Build your town, train your army and hold the walls, wave after wave.
- Walk the King in third person and lead with his skills.
- Everyone on a server defends one kingdom: bring your friends.
- Ride the dragon over the horde.

The browser game stays and keeps its updates. The Roblox edition is still growing; tell us here what you find.

Link: [Roblox experience link]
```

### Français

```
Naranxia arrive sur Roblox

L'édition Roblox de Naranxia arrive : la même île, le même château, la même horde, reconstruits bloc par bloc à partir des modèles du jeu.

- Bâtissez votre ville, formez votre armée et tenez les murs, vague après vague.
- Dirigez le Roi à la troisième personne et menez vos hommes avec ses compétences.
- Tous les joueurs d'un serveur défendent le même royaume : venez avec vos amis.
- Chevauchez le dragon au-dessus de la horde.

Le jeu navigateur reste et continue d'être mis à jour. L'édition Roblox grandit encore : dites-nous ici ce que vous trouvez.

Lien : [lien de l'expérience Roblox]
```

Notes: the King confirms the date and the link; the post goes in the clan Discord by hand or through the announcement path he chooses. No webhook use by agents.
If posted outside the clan (Roblox groups, DevForum, other servers), read that venue's rules first and say it comes from the game's own studio.
