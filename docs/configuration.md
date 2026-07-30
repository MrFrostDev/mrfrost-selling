# Configuration

Configuration is split across two kinds of file, both in `shared/`:

- `shared/config.lua` creates the global `Config` table and one empty registry,
  `Config.SellingSpots`. There is nothing to change in it.
- One file per selling spot, also in `shared/`. Each declares a `spotName` and
  an `options` table, and registers itself as
  `Config.SellingSpots[spotName] = options`. `shared/chicken.lua` is the shipped
  example.

`fxmanifest.lua` loads `shared/*.lua` as a glob, so any new file dropped in that
folder is picked up with no further wiring. The registration happens inside a
`CreateThread`, which is what makes the alphabetical load order of the glob
irrelevant.

## `shared/config.lua`

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `Config.SellingSpots` | table | `{}` | Registry of spots, keyed by `spotName`. Read once by `client/client.lua` on resource start. |

## Spot file

Everything below is from `shared/chicken.lua`, with its values as the defaults.

### Top level

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `spotName` | string | `"chicken_seller"` | Key this spot is stored under. Must be unique across all spot files; a duplicate silently overwrites the earlier one. |

### `options`

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `icon` | string | `"fas fa-truck-fast"` | Font Awesome class. Used as the icon of the menu header row. |
| `label` | string | `"Hühnerfleisch Exporteur"` | Shown on the qb-target option and as the menu header text. |
| `spots` | array | one entry | Physical locations of this seller. Each entry gets its own ped, blip and target zone, and they all share `label` and `items`. |
| `items` | table | two entries | Items the spot buys, keyed by item name. |

### `options.spots[n]`

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `coords` | vector4 | `vector4(-872.89, -2735.38, 12.96, 54.87)` | Where the ped is created. `x`, `y`, `z` plus `w` as the heading in degrees. |
| `pedModel` | string | `'mp_m_shopkeep_01'` | Model requested and spawned for the seller. |
| `scenario` | string | `"WORLD_HUMAN_STAND_MOBILE"` | Passed to `TaskStartScenarioInPlace`. |
| `radius` | number | `1.5` | qb-target `distance` for the option, in metres. |
| `blip` | table or nil | see below | Map blip for this location. The whole table is optional; leave it out and no blip is created. |

### `options.spots[n].blip`

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `coords` | vector3 | `vector3(-872.89, -2735.38, 14.96)` | Blip position. Independent of the ped position, so it can be nudged. |
| `shortRange` | boolean | `true` | If true the blip only appears once the player is nearby. |
| `sprite` | number | `505` | Blip icon id. |
| `color` | number | `37` | Blip colour id. |
| `scale` | number | `0.6` | Blip size. |
| `label` | string | `"Hühnerfleisch Exporteur"` | Name shown on the map. Set separately from `options.label`. |

The blip is always created with display mode `6`, meaning it shows on both the
minimap and the pause-menu map. That is not configurable.

### `options.items[<item name>]`

The key is the item name as it appears in `qb-core/shared/items.lua`. The menu
row's title comes from `QBCore.Shared.Items[item].label`, so an item that is not
defined there will break the menu for the whole spot.

| Key | Type | Default | Description |
| --- | --- | --- | --- |
| `price` | number | `3` for `chicken_breast`, `1` for `egg` | Price per unit, paid into the player's cash. |
| `icon` | string | `"fa fa-drumstick-bite"`, `"fa fa-egg"` | Font Awesome class for the menu row. |
| `job` | array of strings | not set | Optional. Restricts the item to the listed job names. |
| `gang` | array of strings | not set | Optional. Restricts the item to the listed gang names. |

`job` and `gang` are not used in the example file, but `client/client.lua` reads
them. If either is present, the player has to match at least one name in either
list; a job match and a gang match count the same, so listing both widens the
access rather than narrowing it. The check runs on the client only — see
[known-issues.md](known-issues.md).

Example of a restricted item:

```lua
items = {
    ["goldbar"] = {
        price = 500,
        icon = "fa fa-coins",
        gang = { "lostmc", "ballas" }
    }
}
```

## Quantities

There is no amount prompt. Selecting an item sells the player's entire stock of
it in one transaction, at `price` per unit.

## Convars

| Convar | Values | Default | Description |
| --- | --- | --- | --- |
| `qb_locale` | `en`, `de` | `en` | Read by `locales/de.lua`. Any value other than `de` leaves the English strings in place. |
