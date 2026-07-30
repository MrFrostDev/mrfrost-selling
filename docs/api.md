# API

The resource registers no exports. Its surface is two net events and one event
it listens for. Both of its own events exist to wire the qb-menu selection
through to the payout; they are documented here because they are network-visible
rather than because they are intended integration points.

## `mrfrost-selling:client:sellItem`

Registered in `client/client.lua`. Triggered by qb-menu through the `params`
block that `openSellingMenu` builds for each row.

Takes a single table:

| Field | Type | Description |
| --- | --- | --- |
| `spot` | string | The `Config.SellingSpots` key the menu was opened from. Assigned to a local and not used further. |
| `item` | string | Item name. |
| `itemData` | table | The item's entry from `options.items`, so at least `price` and `icon`, plus `job` / `gang` if configured. |

Behaviour:

1. If `itemData.job` or `itemData.gang` is set, re-reads the player's job and
   gang and requires a match in at least one of the two lists. On failure it
   notifies with `info.missing_role` and returns.
2. Checks `exports["ps-inventory"]:HasItem(item, 1)`. On failure it notifies with
   `info.missing_items` and returns.
3. Triggers `mrfrost-selling:server:SellItem` with `item` and `itemData`.

## `mrfrost-selling:server:SellItem`

Registered in `server/server.lua`.

| Argument | Type | Description |
| --- | --- | --- |
| `item` | string | Item name to sell. |
| `itemData` | table | Only `itemData.price` is read. |

Behaviour:

1. Re-checks `exports["ps-inventory"]:HasItem(src, item, 1)` and bails out with
   an `info.missing_items` notification if the player does not have it.
2. Reads the total the player is holding with
   `exports["ps-inventory"]:GetItemAmount(src, item)`.
3. Removes that entire amount with `exports["ps-inventory"]:RemoveItem`.
4. Adds `itemData.price * totalAmount` to the player's cash with the reason
   string `Selling: <amount>x <label>`.
5. Notifies the player with `info.sold_items`.

### Trust boundary

Both arguments come from the client and are used as received. `itemData` is not
looked back up in `Config.SellingSpots`, so the price is whatever the caller
sends, and there is no server-side check that the item belongs to a selling
spot, that the player is near one, or that any configured `job` / `gang`
restriction is satisfied. Anything triggering this event is effectively naming
its own price. See [known-issues.md](known-issues.md).

## Events consumed

| Event | Side | Description |
| --- | --- | --- |
| `QBCore:Client:OnPlayerLoaded` | client | Caches the player's job and gang and marks the client as spawned. |
| `onResourceStart` | client | Same, for the case where the resource is restarted while players are already in the world. |
| `inventory:client:ItemBox` | — | Raised after a sale, but with `TriggerEvent` rather than `TriggerClientEvent`. |
| `inventory:client:UpdatePlayerInventory` | client | Sent to the seller after the items are removed. |
