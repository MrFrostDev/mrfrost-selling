--- Import the QBCore core object
local QBCore = exports["qb-core"]:GetCoreObject()

--- Version log
local version = GetResourceMetadata(GetCurrentResourceName(), "version")
if version == nil then
    version = "UNKNOWN"
end

print("^3[MrFrost Selling]^7 " .. "^2Successfully loaded version " .. version .. " by MrFrost^7")

-- Register a server event that is triggered when a player tries to sell an item
-- Both arguments arrive from the client, including itemData.price, and are used
-- as given rather than being looked back up in Config.SellingSpots.
--- @param item: item
--- @param itemData: item Data
RegisterServerEvent(
    "mrfrost-selling:server:SellItem",
    -- Define a function that is executed when the event is triggered
    function(item, itemData)
        -- Define a variable that contains the source of the event
        local src = source

        -- Define a variable that contains the player object
        local Player = QBCore.Functions.GetPlayer(src)

        -- Check if the player has the item to be sold in their inventory
        if not exports["ps-inventory"]:HasItem(src, item, 1) then
            -- Trigger client event to show a notification to the source player
            TriggerClientEvent(
                "QBCore:Notify",
                src,
                Lang:t("info.missing_items", { item = QBCore.Shared.Items[item].label }),
                "error"
            )
            return
        end

        -- Get the total amount of the item the player has in their inventory
        -- The menu offers no quantity choice, so a sale always clears the
        -- player's whole stock of that item.
        local totalAmount = exports["ps-inventory"]:GetItemAmount(src, item)

        -- Remove all instances of the item from the player's inventory
        exports["ps-inventory"]:RemoveItem(src, item, totalAmount)

        -- Trigger client event to update the inventory of the source player
        -- The ItemBox call uses TriggerEvent rather than TriggerClientEvent, so
        -- it is raised server-side and never reaches the player's screen.
        TriggerEvent("inventory:client:ItemBox", QBCore.Shared.Items[item], "remove")
        TriggerClientEvent("inventory:client:UpdatePlayerInventory", src, false)

        -- Add money to the player's cash account based on the price of the item and the total amount sold
        -- The third argument is the reason string that shows up in qb-core's
        -- money log.
        Player.Functions.AddMoney(
            "cash",
            itemData.price * totalAmount,
            "Selling: " .. totalAmount .. "x " .. QBCore.Shared.Items[item].label
        )

        -- Trigger client event to show a notification to the source player
        TriggerClientEvent(
            "QBCore:Notify",
            src,
            Lang:t(
                "info.sold_items",
                { item = QBCore.Shared.Items[item].label, amount = totalAmount, price = totalAmount * itemData.price }
            ),
            "success"
        )
    end
)
