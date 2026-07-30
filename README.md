<p align="center">
  <img src="assets/banner.png" alt="mrfrost-selling" width="100%">
</p>

# mrfrost-selling

<p align="left">
  <img alt="FiveM" src="https://img.shields.io/badge/FiveM-F40552?logo=fivem&logoColor=white">
  <img alt="Lua" src="https://img.shields.io/badge/Lua-2C2D72?logo=lua&logoColor=white">
  <img alt="QBCore" src="https://img.shields.io/badge/QBCore-00A8E8">
  <img alt="qb-target: required" src="https://img.shields.io/badge/qb--target-required-7E57C2">
  <img alt="ps-inventory: required" src="https://img.shields.io/badge/ps--inventory-required-7E57C2">
  <img alt="i18n: en + de" src="https://img.shields.io/badge/i18n-en%20%2B%20de-5B8C5A">
  <img alt="status: archived" src="https://img.shields.io/badge/status-archived-9E9E9E">
  <img alt="maintained: no" src="https://img.shields.io/badge/maintained-no-C62828">
  <img alt="licence: GPL-3.0" src="https://img.shields.io/badge/licence-GPL--3.0-1E88E5">
</p>

A QBCore resource that places seller peds around the map and lets players sell
configured items to them for cash. Each selling spot is a small standalone file,
so adding a new buyer is a matter of copying a template rather than editing a
central config.

*Published as-is and no longer actively maintained — issues and PRs may not get a response.*

## Background

These scripts were written for a private GTA V roleplay server and ran there in
production. They are published here so the work stays available rather than
sitting on a disk, and so anyone who finds them useful can build on them.

Because they were built for one specific server rather than for general release,
they expect other resources that are **not** included here. You will
need to supply these yourself, or adapt the code around them:

- `qb-core`
- `qb-target`
- `qb-menu`
- `ps-inventory`


## Requirements

| Resource | Used for |
| --- | --- |
| [qb-core](https://github.com/qbcore-framework/qb-core) | Core object, player data, notifications, `QBCore.Shared.Items` lookups and the `Locale` class loaded through `@qb-core/shared/locale.lua` |
| [qb-target](https://github.com/qbcore-framework/qb-target) | `AddTargetEntity` on each seller ped, which is the only way to open the menu |
| [qb-menu](https://github.com/qbcore-framework/qb-menu) | `openMenu`, the item list the player picks from |
| [ps-inventory](https://github.com/Project-Sloth/ps-inventory) | `HasItem`, `GetItemAmount` and `RemoveItem` on both the client and the server |

Every item name used in a selling spot must also exist in
`qb-core/shared/items.lua`; the menu reads its label from there. The bundled
example spot sells `chicken_breast` and `egg`.

There is no database table and no SQL to run.

## Installation

1. Copy the `mrfrost-selling` folder into your server's `resources/` directory.
2. Add `ensure mrfrost-selling` to your `server.cfg`.
3. Make sure the items you intend to sell are defined in
   `qb-core/shared/items.lua` and have inventory images in `ps-inventory`.
4. Edit or replace `shared/chicken.lua` with your own selling spots. To add one,
   copy that file under a new name in `shared/`, give it a unique `spotName`,
   and change the coordinates, ped, blip and item list.

German text is available: set `setr qb_locale "de"` in your `server.cfg`.

## Configuration

`shared/config.lua` only creates the empty registry, `Config.SellingSpots`. The
spots themselves live one per file in `shared/`, and each file registers itself
into that table on start. `shared/chicken.lua` is the worked example.

| Key | Type | Description |
| --- | --- | --- |
| `spotName` | string | Unique key for the spot in `Config.SellingSpots` |
| `options.label` | string | Name shown on the qb-target option and as the menu header |
| `options.icon` | string | Font Awesome class used for the menu header icon |
| `options.spots` | array | One entry per physical location of this seller |
| `options.spots[n].coords` | vector4 | Ped position, with `w` as the heading |
| `options.spots[n].pedModel` | string | Ped model to spawn |
| `options.spots[n].scenario` | string | Scenario the ped plays in place |
| `options.spots[n].radius` | number | qb-target interaction distance |
| `options.spots[n].blip` | table or nil | Map blip; omit the table for no blip |
| `options.items` | table | Item name to `{ price, icon }`, plus optional `job` / `gang` arrays |

Full key-by-key reference, including the blip fields and the job and gang
restrictions, is in [docs/configuration.md](docs/configuration.md).

## Events

The resource registers no exports. It has two net events, both part of its own
internal flow rather than a stable public API.

| Event | Side | Arguments | Description |
| --- | --- | --- | --- |
| `mrfrost-selling:client:sellItem` | client | `data` table with `spot`, `item`, `itemData` | Fired by qb-menu when a row is picked; runs the job, gang and inventory checks |
| `mrfrost-selling:server:SellItem` | server | `item`, `itemData` | Removes the player's whole stock of `item` and pays `itemData.price` per unit |

It also listens for `QBCore:Client:OnPlayerLoaded` to cache the local player's
job and gang. See [docs/api.md](docs/api.md) for the details, including how the
server event treats its arguments.

## Documentation

| Page | Contents |
| --- | --- |
| [docs/configuration.md](docs/configuration.md) | Every configuration key, its type, default and effect |
| [docs/api.md](docs/api.md) | The net events, their payloads and the trust boundary between them |
| [docs/localisation.md](docs/localisation.md) | Locale keys, the `qb_locale` convar and translation coverage |
| [docs/known-issues.md](docs/known-issues.md) | Findings from a read-through of the source |

## Licence

[GPL-3.0](LICENSE)
