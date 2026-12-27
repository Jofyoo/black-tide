# Black Tide

Jeu Roblox de type **tycoon / simulateur de pirate** (Luau).

## Le jeu

- **Port Royal** : recrute ton équipage, améliore ton navire, vends ton butin.
- **En mer** : navigue avec le vent, brave les moussons (favorable, tempête, calme plat).
- **Actions** : fouille les îles au trésor, fouille l'épave piégée, aborde le vaisseau ennemi du Fort Redoute.
- **Progression** : or, butin avec raretés, renomm/niveau, 4 branches d'upgrade (Voiles, Canons, Coque, Cale), équipage avec bonus.
- **Sauvegarde automatique** via DataStore (toutes les 30 s et à la sortie).

## Commandes

| Action | Commande |
|---|---|
| Marcher au port / sur une île | ZQSD ou WASD (contrôles Roblox par défaut) |
| Embarquer / débarquer | Prompt contextuel près du bateau |
| Naviguer (embarqué) | ZQSD, WASD ou flèches |
| Tirer en combat | Espace, E ou clic gauge |

> Si le sens de rotation du bateau semble inversé, inverse `left`/`right` dans `BoatControls.local.lua`.

## Installation

### Option 1 : Rojo (recommandé)

1. Installe [Rojo](https://rojo.space/docs/v7/getting-started/installation/).
2. À la racine du dépôt :
   ```bash
   rojo build --output BlackTide.rbxl
   ```
3. Ouvre `BlackTide.rbxl` dans Roblox Studio et lance le jeu.

Tu peux aussi utiliser `rojo serve` avec le plugin Rojo de Studio pour un rechargement à chaud.

### Option 2 : copie manuelle dans Studio

Crée une place vide, puis recrée les instances suivantes en copiant le code de chaque fichier :

| Fichier source | Instance Roblox | Emplacement |
|---|---|---|
| `src/ReplicatedStorage/Modules/Config.lua` | ModuleScript `Config` | ReplicatedStorage > Modules |
| `src/ServerScriptService/GameState.lua` | ModuleScript `GameState` | ServerScriptService |
| `src/ServerScriptService/MapBuilder.server.lua` | Script `MapBuilder` | ServerScriptService |
| `src/ServerScriptService/Boat.server.lua` | Script `Boat` | ServerScriptService |
| `src/ServerScriptService/Weather.server.lua` | Script `Weather` | ServerScriptService |
| `src/ServerScriptService/Loot.server.lua` | Script `Loot` | ServerScriptService |
| `src/ServerScriptService/Combat.server.lua` | Script `Combat` | ServerScriptService |
| `src/StarterGui/HUD.client.lua` | LocalScript `HUD` | StarterGui |
| `src/StarterPlayerScripts/BoatControls.client.lua` | LocalScript `BoatControls` | StarterPlayer > StarterPlayerScripts |

Convention de nommage : `.server.lua` = Script serveur, `.client.lua` = LocalScript, sinon ModuleScript.

Les RemoteEvents (`ReplicatedStorage.Remotes`) et valeurs (`ReplicatedStorage.Values`) sont créés automatiquement au démarrage du serveur.

## Notes

- Conçu pour **un joueur à la fois** (les stats sont par joueur, la météo est globale).
- Le code n'a pas été testé dans Roblox Studio : en cas d'erreur, colle le message de la fenêtre **Output** pour correction.
- La sauvegarde DataStore fonctionne en mode Studio (avec les limitations DataStore de Studio) et en jeu publié.
