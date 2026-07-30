# Known issues

Findings from a read-through of the source. Nothing here has been fixed — the
code is published as it was last run, and none of it can be tested against a
live server any more. Line numbers refer to the files as they ship.

## Server trusts the client's price

`server/server.lua:20`, `server/server.lua:58`

`mrfrost-selling:server:SellItem` receives `item` and `itemData` from the client
and uses them as given. `itemData.price` is multiplied by the stack size and
paid out without ever being compared against `Config.SellingSpots`. There is
also no check that the item belongs to any selling spot, and no check that the
player is anywhere near a seller ped.

A fix would send the spot key instead of the item table, look the price up
server-side with `Config.SellingSpots[spot].items[item]`, reject the event if
that lookup is nil, and optionally compare the player's coordinates against the
spot's `coords`.

## Job and gang restrictions are enforced on the client only

`client/client.lua:236`–`client/client.lua:265`

The `job` / `gang` check runs entirely in the client handler. The server event
does not look at the player's job or gang at all, so the restriction only holds
for players going through the menu.

Same fix as above: once the server knows which spot and item are involved it can
repeat the check against `Player.PlayerData.job.name` and
`Player.PlayerData.gang.name`.

## `info.missing_role` is not defined in any locale

`client/client.lua:262`, `locales/en.lua`, `locales/de.lua`

`Lang:t("info.missing_role")` is called when the job/gang check fails, but
neither locale file defines that key. Both locales are created with
`warnOnMissing = true`, so this logs a warning and the player is shown the raw
key. Adding a `missing_role` entry to the `info` table in both files fixes it.

## German locale loads first, so English is not a fallback

`fxmanifest.lua:13`, `locales/de.lua:23`, `locales/en.lua:14`

`shared_scripts` globs `locales/*.lua`, which expands alphabetically, so
`de.lua` runs before `en.lua`. Two consequences:

- `fallbackLang = Lang` in `de.lua:23` reads `Lang` while it is still nil, so
  the German locale has no fallback despite the comment saying it does.
- `en.lua` then assigns with `Lang = Lang or Locale:new(...)`, which is a no-op
  once German has already claimed `Lang`.

With only three keys, present in both files, nothing is visibly broken today.
It becomes a problem as soon as a key is added to `en.lua` alone. Listing the
locale files explicitly in the manifest, `en.lua` first, would resolve it.

## `inventory:client:ItemBox` is raised on the server

`server/server.lua:50`

```lua
TriggerEvent("inventory:client:ItemBox", QBCore.Shared.Items[item], "remove")
```

`TriggerEvent` on the server side raises the event server-side, where nothing
listens for it, so the "item removed" box never appears for the player. The line
below it does use `TriggerClientEvent` correctly. The fix is
`TriggerClientEvent("inventory:client:ItemBox", src, QBCore.Shared.Items[item], "remove")`.

## `Player` is not nil-checked before the payout

`server/server.lua:25`, `server/server.lua:56`

`QBCore.Functions.GetPlayer(src)` can return nil — a player who drops during the
transaction, or an event fired from a context with no matching player. By the
time `Player.Functions.AddMoney` runs on line 56 the items have already been
removed on line 45, so the failure loses the stock and pays nothing. An early
`if not Player then return end` after line 25 would cover it.

## `QBCore.Shared.Items[item]` is not nil-checked

`server/server.lua:33`, `:50`, `:59`, `:68`; `client/client.lua:205`, `:206`, `:271`

Every use indexes `.label` straight off the lookup. An item name that is not in
`qb-core/shared/items.lua` throws. On the client this takes the whole menu down
for that spot, because `openSellingMenu` builds every row before opening. On the
server, a crafted event with an unknown item name reaches line 33 first and
errors inside the handler.

## `RemoveItem` result is ignored

`server/server.lua:45`

The return value of `exports["ps-inventory"]:RemoveItem` is not checked; the
payout on line 56 happens whether or not the removal succeeded. Guarding the
payout on that return value would be the safer shape.

## Target icon is read from the wrong table

`client/client.lua:134`, `client/client.lua:136`

`icon = data.icon` and `targeticon = data.icon`, but `data` is one entry of
`options.spots`, which has no `icon` key — the icon is defined a level up as
`options.icon` and is available in the same scope as `spotData.icon`. Both
fields are therefore nil and qb-target falls back to its own default icon.
Changing them to `spotData.icon` matches what the config file documents.

## The player-data thread's loop condition is partly dead

`client/client.lua:56`–`client/client.lua:57`

```lua
while spawned and (not PlayerJob or PlayerJob == nil or not PlayerGang or PlayerGang == nil) or
    (not PlayerData or not PlayerData == QBCore.Functions.GetPlayerData()) do
```

`not` binds tighter than `==` in Lua, so the last clause parses as
`(not PlayerData) == QBCore.Functions.GetPlayerData()` — a boolean compared to a
table, which is always false. `not PlayerData` is false as well, since
`PlayerData` starts as `{}`. The entire right-hand side of the `or` therefore
never contributes anything, and `not PlayerJob or PlayerJob == nil` is a
duplicated test on a variable that starts as `""`.

What is left is a thread that runs once at resource start and exits immediately
whenever `spawned` is still false, which it usually is at that point. Nothing
downstream depends on it: the sell handler re-reads the player data itself. It
could be deleted outright, or replaced with a wait on
`QBCore.Functions.GetPlayerData().citizenid`.

## `PlayerData.job` can be nil in the resource-start handler

`client/client.lua:38`–`client/client.lua:40`

`onResourceStart` fires on the client while the player may still be at character
selection, at which point `QBCore.Functions.GetPlayerData()` has nothing in it
and `PlayerData.job.name` indexes a nil value. The same three lines in the
`OnPlayerLoaded` handler are safe, because that event only fires once the data
exists. A `if PlayerData and PlayerData.job then` guard would make the restart
path safe too.

## `DoesEntityExist` is called on a variable that is always nil

`client/client.lua:82`–`client/client.lua:87`

`local seller` is declared and then immediately tested with
`if not DoesEntityExist(seller)`, so the branch is always taken. It reads as if
it guards against re-creating a ped that already exists, but it cannot, because
nothing persists between runs. Either drop the check or keep the created peds in
a table and test against that.

## Nothing is cleaned up when the resource stops

`client/client.lua:14`, `client/client.lua:185`; no `onResourceStop` handler

`globalBlips` is filled by `createBlip` and never read again, and the seller peds
are not stored anywhere. Restarting the resource while players are in the world
leaves the previous blips and peds behind and adds a second set on top. A fix is
to keep the peds alongside the blips and remove both, plus the qb-target zones,
in an `onResourceStop` handler.

## Ped models are never released

`client/client.lua:89`–`client/client.lua:93`

`RequestModel` is not paired with `SetModelAsNoLongerNeeded` once the ped has
been created, so every seller model stays pinned in memory for the session.

## Unused values

- `shared/config.lua:11` — `QBCore` is imported and never used in that file.
- `client/client.lua:228` — `spot` is unpacked from the event payload and never
  read, although it is exactly the value the server would need to look the price
  up itself.
- `client/client.lua:78`, `:245`, `:253` — `index` loop variables that are not
  used; `_` would be conventional.

## `type = "client"` on a qb-target option that uses `action`

`client/client.lua:129`

qb-target runs the `action` function when one is present, so the `type` field
next to it has no effect. Harmless, but it suggests an event-based option that
does not exist.

## `client:sellItem` is exposed to the network

`client/client.lua:224`

The handler is registered with `RegisterNetEvent`. qb-menu triggers it locally
through `params.event`, so an `AddEventHandler` would be enough; as registered,
the event can also be pushed at a client from elsewhere. The consequence is
limited, because the client handler only forwards to the server event, which is
callable directly anyway.

## Registration loop waits 100 ms for nothing

`shared/chicken.lua:64`–`shared/chicken.lua:71`

The `while` assigns `Config.SellingSpots[spotName]` on its first pass, then waits
100 ms before re-testing a condition that is already false. A plain assignment
inside the thread is equivalent. The `CreateThread` wrapper itself is doing
useful work — it defers the assignment until `config.lua` has created `Config` —
so only the loop is redundant.

## Client build thread relies on thread ordering

`client/client.lua:73`, `shared/chicken.lua:64`

The thread that builds peds and blips reads `Config.SellingSpots` once, and the
spot files populate it from their own threads. Both are created during load, so
in practice the shared file's thread runs first and the table is ready. It is
still an implicit ordering assumption rather than a stated one, and any spot
registered later in the session is never built.

## Duplicate `spotName` silently wins

`shared/chicken.lua:66`

Two spot files sharing a `spotName` means the second registration overwrites the
first with no warning, and the lost spot has no ped, blip or target zone. A
`if Config.SellingSpots[spotName] then print(...) end` would at least surface it.

## Example spot labels are German while the default locale is English

`shared/chicken.lua:12`, `shared/chicken.lua:30`

`label` and `blip.label` are taken from the config verbatim and are never run
through `Lang:t`, so the shipped example shows German text even with
`qb_locale` at its `en` default. This is config data rather than a bug, but it
is worth knowing before the first start.
