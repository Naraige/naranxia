# Naranxia: store page kit (itch.io, then Steam)

Prepared for issue #40. Nothing here is published. Every claim below was checked against the code, `CHANGELOG.md` or `PRIVACY.md` at v107.
Choices the King must make are marked **[CHOICE]**; things only he can do (accounts, money, legal) are marked **[KING]**.

Screenshots: `docs/store/shots/` (1280x720 JPEG, see the list at the end).

---

## 1. itch.io page fields

| Field | Value |
|---|---|
| Title | Naranxia |
| Project URL | `naraige.itch.io/naranxia` (depends on the account name) **[KING]** |
| Short description / tagline (itch: one line under the title) | Build a blocky kingdom, walk your King and hold the last bastion against the night horde, alone or with a friend. |
| Classification | Games |
| Kind of project | HTML (playable in the browser), plus downloads (see 1.4) |
| Release status | In development (the game updates often; "Released" is also fine) **[CHOICE]** |
| Genre | Strategy (secondary feel: tower defence, city builder) |
| Tags (itch allows 10) | `tower-defense`, `strategy`, `base-building`, `city-builder`, `zombies`, `co-op`, `voxel`, `medieval`, `real-time-strategy`, `singleplayer` |
| AI generation disclosure | itch asks whether the project uses AI-generated content. Naranxia's code, models, textures and texts were made with AI assistance (Claude). Answer honestly; the King decides the exact wording **[KING]** |
| Languages | English, French, Spanish, German, Italian, Portuguese, Dutch, Polish, Turkish |
| Inputs | Keyboard, Mouse, Touchscreen (touch controls exist; see 1.4 about the "mobile friendly" box) |
| Multiplayer | Local: no. Online: 2-player co-op (peer to peer), plus a spectator |
| Average session | About an hour or more (a game is a run of waves) |
| Accessibility | Colour-blind mode, reduced motion, rebindable keys, QWERTY / AZERTY / QWERTZ layouts, interface scale |
| Links | GitHub releases: https://github.com/Naraige/naranxia/releases ; Discord: invite link **[KING]** |
| Licence | All rights reserved (see `LICENSE`); do not pick a Creative Commons option |

### 1.1 Pitch (short, for the top of the page)

**EN**
Raise a kingdom of blocks on a wild island, walk your King through it sword in hand, and hold the only bridge when night falls and the dead come. Build, research, train an army, wall the town, and survive wave after wave, alone or with a friend.

**FR**
Bâtissez un royaume de blocs sur une île sauvage, parcourez-le l'épée à la main avec votre Roi, et tenez le seul pont quand la nuit tombe et que les morts arrivent. Construisez, recherchez, levez une armée, fortifiez la ville et survivez vague après vague, seul ou avec un ami.

### 1.2 Long description

**EN**

> Naranxia is a strategy and tower defence game that runs in your browser. You found the last bastion of a fallen land on a large island with cliffs, wild woods and a single stone bridge. Beyond it, the portals of the horde open every night.
>
> **Build a living town.** Farms, wells and bakeries, mills, a forge, a fishing port, a tavern, an academy, a market and much more, all built in blocks and wearing your kingdom's colours and banner. Roads lay themselves from every door to the castle, villagers run errands, mill sails turn and boats sail out. Place a whole district in one click.
>
> **Play the King.** Walk your King in a third-person view, strike with the left mouse button, ride out on horseback, and lead from the front with six skills: war cry, royal charge, heal, iron banner, call to arms and an instant rampart. He earns experience, talents in four branches and gear from fallen bosses, and an heir takes his crown if he falls.
>
> **Hold the walls.** Lay walls, towers, gates and double gates on a grid, add stairs and corner towers, reinforce them in stone, set catapults on the walls, dig tar pits, nets and spikes. Train peasants, spearmen, knights, archers, crossbowmen, mages, healers, war dogs and more, and give them orders: attack-move, retreat, patrols with several stops.
>
> **Face a horde that thinks.** Scouts look for your weakest road, chieftains lead the waves, and the dead change as you last: shield bearers, shamans who raise the fallen, carriers, frost dead in winter, crows that fly over your walls, and a named boss with its own powers every season, up to the Colossus at wave 50.
>
> **A world that changes.** Seasons and weather matter (double harvest in summer, none in winter; rain and fog shorten the reach), and at night the unlit ground becomes a dark veil only your light bearers can cross.
>
> **Together.** Play two-player online co-op from a room code, each with your own castle, colours and banner, or one on the castle while the other rides a dragon over the horde. A third player can watch.
>
> Plus: quests that guide your first game, a video guide, a bestiary, a statistics screen, a daily challenge, achievements, banners to collect, a peaceful mode without waves, and four difficulties from Easy to Legend.
>
> No account, no ads, no analytics. Your saves stay on your device.

**FR**

> Naranxia est un jeu de stratégie et de tower defence qui se joue dans le navigateur. Vous fondez le dernier bastion d'un pays tombé, sur une grande île de falaises et de forêts sauvages reliée au reste du monde par un seul pont de pierre. Au-delà, les portails de la horde s'ouvrent chaque nuit.
>
> **Une ville vivante.** Fermes, puits et boulangeries, moulins, forge, port de pêche, taverne, académie, marché et bien plus, tout en blocs, aux couleurs et à la bannière de votre royaume. Les routes se tracent seules de chaque porte au château, les villageois font leurs courses, les ailes des moulins tournent et les bateaux prennent la mer. Posez un quartier entier en un clic.
>
> **Incarnez le Roi.** Dirigez votre Roi en vue à la troisième personne, frappez au clic gauche, partez à cheval et menez vos hommes avec six compétences: cri de guerre, charge royale, soin, bannière de fer, appel aux armes et rempart instantané. Il gagne de l'expérience, des talents en quatre branches et l'équipement des boss vaincus, et un héritier reprend la couronne s'il tombe.
>
> **Tenez les murs.** Murs, tours, portes et doubles portes posés sur une grille, escaliers et tours d'angle, pierre renforcée, catapultes sur les remparts, mares de goudron, filets et pieux. Formez paysans, lanciers, chevaliers, archers, arbalétriers, mages, soigneurs, chiens de guerre et d'autres, et donnez vos ordres: attaque en marchant, retraite, patrouilles à plusieurs étapes.
>
> **Une horde qui réfléchit.** Ses éclaireurs cherchent votre route la plus faible, des chefs mènent les vagues, et les morts changent à mesure que vous tenez: porte-boucliers, chamans qui relèvent les tombés, porteurs, morts gelés en hiver, corbeaux qui survolent vos murs, et un boss nommé aux pouvoirs propres chaque saison, jusqu'au Colosse de la vague 50.
>
> **Un monde qui change.** Saisons et météo comptent (double récolte en été, aucune en hiver; pluie et brouillard réduisent la portée), et la nuit le sol sans lumière devient un voile sombre que seuls vos porteurs de lumière traversent.
>
> **À deux.** Jouez en coopération en ligne à deux avec un code de salon, chacun avec son château, ses couleurs et sa bannière, ou l'un au château pendant que l'autre chevauche un dragon au-dessus de la horde. Un troisième joueur peut regarder.
>
> Et aussi: des quêtes pour guider la première partie, un guide vidéo, un bestiaire, un écran de statistiques, un défi du jour, des succès, des bannières à collectionner, un mode paisible sans vagues et quatre difficultés, de Facile à Légende.
>
> Pas de compte, pas de publicité, pas de mesure d'audience. Vos sauvegardes restent sur votre appareil.

### 1.3 Feature list (bullets for the page or the sidebar)

- Strategy, city building and tower defence in one, in the browser
- Play your King in third person: six skills, talents in four branches, boss gear, heirs, a horse
- Walls, towers, gates and double gates on a grid; stairs, corner towers, reinforced stone, wall catapults
- Traps: spikes, tar pits (set them on fire with fire arrows) and nets
- A large army: peasants, spearmen, knights and riders, archers, crossbowmen, mages, healers, bannermen, captains, war dogs, mercenaries
- A horde with scouts, chieftains, special dead, crows, seasonal bosses and the Colossus at wave 50
- Seasons, weather, day and night with a dark veil
- 2-player online co-op (room code or public lobby), Castle or Dragon roles, save and resume together, spectator mode
- A dragon to ride: 20 levels, a skill tree, looks and flame colours
- Your own kingdom: name, two colours and a pattern banner, worn by every roof and soldier
- Quests, video guide, bestiary, statistics, daily challenge, achievements, banners to collect
- Easy, Normal, Hard and Legend, plus a peaceful mode
- 9 languages, colour-blind mode, rebindable keys for QWERTY, AZERTY and QWERTZ

### 1.4 Upload and embed settings (itch.io dashboard)

- **Browser build**: zip `dist/naranxia.html` from the latest release renamed to `index.html` (one file, about 1.2 MB). Tick "This file will be played in the browser".
- **Embed**: "Embed in page", viewport 1280 x 720, tick "Fullscreen button", tick "Automatically start on page load" only if the King wants it (off is gentler on slow machines) **[CHOICE]**.
- **Mobile friendly**: leave unticked for now. Touch controls exist, but the game was not checked on phones as an itch embed.
- **Downloads** (optional): the same `naranxia.html` for offline-ish play, and the desktop launchers from the GitHub release (Windows x64, macOS Intel, macOS Apple Silicon, Linux x64). The launchers update themselves from GitHub, so they keep working when itch is not updated.
- **Saves**: in the browser, saves live in the browser storage of the itch page. Clearing site data erases them; the game can copy a progress code. Worth one line on the page.
- **Internet**: the browser build loads Three.js from cdnjs and fonts from Google Fonts at start, so it needs a connection. Co-op uses the public PeerJS broker.
- **Keeping it in step**: itch has no auto-sync with GitHub. Each release means a new upload (by hand, or later with itch's `butler` command-line tool from CI, which needs an API key stored as a GitHub secret) **[CHOICE]**.

### 1.5 Controls (default keys, all can be changed in Settings)

| Action | Key |
|---|---|
| Move the camera / walk the King | W A S D (Z Q S D on AZERTY) |
| Turn the view | Z / X, or right mouse drag |
| Strike with the King (King view) | Left click |
| Run with the King (King view) | Shift |
| Select, place | Left click |
| Order selected units | Right click |
| Patrol / patrol with several stops | Alt + right click / Alt + Shift + right click |
| Zoom | Mouse wheel |
| Rotate a building while placing | R |
| King skills | < > [ ] ` ! |
| King orders: follow me, hold here | F1, F2 |
| Train units | 1 peasant, 2 knight, 3 archer, 4 bannerman, 5 captain, F4 spearman |
| Walls, gate, tower, path | 6, 7, 8, 9 |
| Next wave early (for gold) | N |
| Map | M |
| Back to the castle | H |
| Pause / game speed | Space / F |
| Jump to the last attack | Tab |
| Menu | Esc |

Touch: pinch to zoom, two fingers to move, tap the ground to order.

### 1.6 How to play co-op

1. Both players open the same version of the game (the browser page or the launcher).
2. On the title screen, pick **Co-op (online, 2 players)**.
3. The host chooses **Host a game**, types a room code (or leaves it empty for a random one) and sends the code to the friend.
4. The friend chooses **Join with a code** and types it, or finds the game in **Public games**.
5. Each kingdom keeps its own name, colours and banner. Choose the roles: both on castles, or one on the castle and one on the dragon.
6. To watch a game, a third player uses **Watch** with the room code.
7. The host can save and resume a co-op game later; both machines load it.

The connection is peer to peer (WebRTC). Some strict company or school networks block it.

### 1.7 System requirements

| | Minimum (honest guess, not measured on many machines) |
|---|---|
| Browser | A recent desktop Chrome, Edge, Firefox or Safari with WebGL |
| OS (launcher) | Windows 10/11 x64, macOS (Intel or Apple Silicon), Linux x64 |
| Graphics | Any GPU with WebGL 1; integrated graphics run it, big hordes (thousands of dead) like a real GPU |
| Memory | 4 GB RAM |
| Network | Needed at start (libraries, fonts) and for co-op |
| Disk | Browser: none beyond the page. Launcher: about 250 MB (Electron) |

The King may want to replace the guesses with what his own machines show **[KING]**.

---

## 2. Pricing options **[CHOICE]**

The full game is free on GitHub (releases and launchers), so a paid itch page would sell what is free one click away. Options:

| Option | How it looks on itch | For | Against |
|---|---|---|---|
| A. Free | "Play in browser", no payment box | Most players, no tax paperwork, matches GitHub | No income |
| B. Free, pay what you want (suggested: 3 EUR / 3 USD) | Plays free; a "Support the developer" box after the download | Income from fans, still free for everyone; fits a game under active development | Small sums; itch payouts need a payment account and tax form |
| C. Free browser play, paid "supporter pack" (e.g. 5 EUR) | A second download with wallpapers, the soundtrack or the banner set | Gives buyers something | Needs extra content to make |
| D. Paid (e.g. 4.99 EUR), demo free | Fixed price | Real income | Conflicts with the free GitHub releases; would need the releases to change, a big decision |

Suggestion: **B**, with the itch revenue share at the default or lower (itch lets the developer choose the share it keeps, 10 % by default).
Money needs **[KING]**: an itch.io account, a PayPal or Stripe payout account, and the tax interview (a W-8BEN form for a French resident).

---

## 3. Notes for a later Steam page

Not for now: a list so nothing surprises the King.

- **Cost and accounts [KING]**: a Steamworks partner account, identity and bank details, tax interview, and the Steam Direct fee (100 USD per game, recoupable after 1 000 USD of revenue, last checked by memory: check Steamworks before paying). Steam keeps 30 % of sales.
- **Build**: Steam needs a downloadable game, not a web link. The Electron launcher in `apps/desktop/` is the starting point, but on Steam it should not update itself from GitHub (Steam updates the game); a Steam variant would turn the GitHub check off. The Steamworks SDK (achievements, cloud saves) would be a separate project.
- **Free GitHub releases**: same question as on itch. A paid Steam version beside free GitHub releases needs a clear answer first (free on Steam, or end free releases, or Steam as a "supporter" edition).
- **Page assets** (sizes as known, check the current Steamworks guide): header capsule 920x430, small capsule 462x174, main capsule 1232x706, vertical capsule 748x896, library capsule 600x900, library hero 3840x1240, logo with transparency; at least 5 screenshots (1920x1080 is better than our 1280x720: retake them at that size); a trailer is strongly advised.
- **Coming Soon**: the store page must be public as "Coming Soon" for at least two weeks before the release; wishlists gathered then matter for visibility.
- **Content survey**: Steam asks about mature content (the game has zombies and combat, no gore beyond blocky hits) and about AI-generated content (pre-made and live). Answer honestly **[KING]**.
- **Reviews and promotion**: no keys traded for reviews, no fake reviews; when the studio posts about the game in communities it does not run, it says it is the developer.

---

## 4. Screenshots (`docs/store/shots/`)

Pictures from the game at v107, taken with `tools/announce_shots.py` and `tools/qa_shots.py` (seeded scenes, real renderer, 1280x720, JPEG).
Put the best first: it is the one most people see.

| File | What it shows | Use |
|---|---|---|
| `01-town.jpg` | A spring town from above: castle with banners, farms, market, houses in the kingdom's blue | Cover picture / first screenshot |
| `02-winter-dragon.jpg` | The same kind of town under snow, wave 12, the kingdom's dragon flying over it | Second |
| `03-king-army.jpg` | King view: the King in front of the castle gate with knights, archers and bannermen | Third (shows "play the King") |
| `04-autumn-fog.jpg` | Autumn with fog over the town | Fourth |
| `05-title.jpg` | Title screen (logo, menu, the army and the horde) | Last |

Missing, worth adding by the King or a later pass:
- A night battle: the scripted night raid (`docs/store/src/night.js`) came out too dark to read; a real game at night, with towers firing, says more.
- A co-op picture (two kingdoms in two colours) and a dragon flight picture.
- A short trailer or GIF (30 to 60 s): itch embeds a YouTube link; Steam wants one.
- A cover image for itch (630 x 500, shown in itch listings): crop of `01-town.jpg` plus the logo, to make **[CHOICE]**.

The scenes are scripted with seeded worlds (`docs/store/src/store_shots.py`, reusing `tools/shots/_prelude.js`); the HUD is real and in English. To retake: `npm run build`, then `python3 docs/store/src/store_shots.py town winter autumn`. Headless rendering crashes when memory is short; run one scene at a time.
