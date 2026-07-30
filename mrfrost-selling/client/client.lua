--- Import the QBCore core object
local QBCore = exports["qb-core"]:GetCoreObject()

local PlayerData = {}
local PlayerJob = ""
local PlayerGang = ""

--- Player spawned value
local spawned = false

--- Global table to store created blips
--- Filled by createBlip; nothing reads it back, so blips are not removed when
--- the resource stops.
local globalBlips = {}

-- Register an event for when the player loads into the game
RegisterNetEvent(
    "QBCore:Client:OnPlayerLoaded",
    function()
        -- Get the player data using the QBCore function and set the player job and gang
        PlayerData = QBCore.Functions.GetPlayerData()
        PlayerJob = PlayerData.job.name
        PlayerGang = PlayerData.gang.name
        -- Set spawned to true to indicate the player has loaded in
        spawned = true
    end
)

-- Add an event handler for when the resource starts
-- Covers a live restart, where OnPlayerLoaded has already fired and will not
-- fire again for a player who is standing in the world.
AddEventHandler(
    "onResourceStart",
    function(resource)
        -- Check if the resource that started is the current resource
        if resource == GetCurrentResourceName() then
            -- Get the player data using the QBCore function and set the player job and gang
            PlayerData = QBCore.Functions.GetPlayerData()
            PlayerJob = PlayerData.job.name
            PlayerGang = PlayerData.gang.name
            -- Set spawned to true to indicate the player has loaded in
            spawned = true
        end
    end
)

-- Create a thread for a loop to continuously get the player data
-- Runs once at resource start only, and exits as soon as job and gang are both
-- populated (or immediately, if `spawned` is still false at that point). The
-- sellItem handler re-reads player data itself, so nothing downstream depends
-- on this thread having succeeded. See docs/known-issues.md for the details of
-- the loop condition.
CreateThread(
    function()
        -- Wait until the player has a job and gang before continuing
        while spawned and (not PlayerJob or PlayerJob == nil or not PlayerGang or PlayerGang == nil) or
            (not PlayerData or not PlayerData == QBCore.Functions.GetPlayerData()) do
            -- Get the player data using the QBCore function and set the player job and gang
            PlayerData = QBCore.Functions.GetPlayerData()
            PlayerJob = PlayerData.job.name
            PlayerGang = PlayerData.gang.name
            -- Wait for 150 milliseconds before checking again
            Wait(150)
        end
    end
)

-- Start a new thread
-- Builds every ped, blip and qb-target zone exactly once, on the tick after all
-- scripts have loaded (which is also when the shared spot files have finished
-- registering themselves into Config.SellingSpots). Spots added to the config
-- later in the session are not picked up.
CreateThread(
    function()
        -- Loop through all the processing spots in the config
        for spot, spotData in pairs(Config.SellingSpots) do
            -- Loop through all the spots in the selling spot
            for index, data in ipairs(spotData.spots) do
                -- Create a blip for the selling spot
                createBlip(data)
                -- Declare a variable for the seller
                local seller
                -- Check if the seller entity exists
                -- `seller` is a fresh local and therefore always nil here, so
                -- this branch is always taken. It does not guard against peds
                -- left behind by a previous start of the resource.
                if not DoesEntityExist(seller) then
                    -- Request the model for the seller ped
                    RequestModel(data.pedModel)
                    -- Wait until the model is loaded
                    while not HasModelLoaded(data.pedModel) do
                        Wait(10)
                    end
                    -- Create the seller ped entity
                    -- 26 is PED_TYPE_MISSION; the two false arguments are
                    -- isNetwork and bScriptHostPed, so every player spawns their
                    -- own local copy rather than sharing one networked ped.
                    seller =
                        CreatePed(
                            26,
                            data.pedModel,
                            data.coords.x,
                            data.coords.y,
                            data.coords.z,
                            data.coords.w,
                            false,
                            false
                        )
                    -- Freeze the seller ped entity
                    FreezeEntityPosition(seller, true)
                    -- Make the seller ped entity invincible
                    SetEntityInvincible(seller, true)
                    -- Set blocking of non-temporary events for the seller ped entity
                    -- Keeps the ped in its scenario instead of reacting to
                    -- gunfire, traffic and other ambient events.
                    SetBlockingOfNonTemporaryEvents(seller, true)
                    -- Task the seller ped entity to start a scenario in place
                    TaskStartScenarioInPlace(seller, data.scenario, 0, true)
                end
                -- Add the seller entity as a target entity to qb-target
                exports["qb-target"]:AddTargetEntity(
                    seller,
                    {
                        options = {
                            {
                                -- Set the target entity option type to client
                                -- `action` takes precedence in qb-target, so
                                -- this type is never actually used.
                                type = "client",
                                -- Set the target entity option icon to the icon specified in the data
                                -- `data` is a single entry of spotData.spots,
                                -- which has no icon key; the icon is defined one
                                -- level up as spotData.icon.
                                icon = data.icon,
                                -- Set the target entity option target icon to the icon specified in the data
                                targeticon = data.icon,
                                -- Set the target entity option label to the label specified in the selling spot data
                                label = spotData.label,
                                -- Set the target entity option action to a function that opens the selling menu for the specified selling spot
                                action = function(entity)
                                    -- Check if the entity is a player
                                    -- The zone is bound to one specific ped, but
                                    -- another player standing on top of it can
                                    -- end up under the crosshair; ignore those.
                                    if IsPedAPlayer(entity) then
                                        return false
                                    end
                                    openSellingMenu(spot, spotData)
                                end
                            }
                        },
                        -- Set the target entity distance to the radius specified in the data
                        distance = data.radius
                    }
                )
            end
        end
    end
)

--- Creates a blip based on the given data.
--- @param data table A table containing the data for the blip.
function createBlip(data)
    if data.blip then
        --- Create a blip for the current coordinate
        local blip = AddBlipForCoord(data.blip.coords.x, data.blip.coords.y, data.blip.coords.z)
        --- Set the blip as short range or not
        SetBlipAsShortRange(blip, data.blip.shortRange)
        --- Set the sprite for the blip
        SetBlipSprite(blip, data.blip.sprite)
        --- Set the color for the blip
        SetBlipColour(blip, data.blip.color)
        --- Set the scale for the blip
        SetBlipScale(blip, data.blip.scale)
        --- Set the display for the blip
        --- 6 = show on both the minimap and the pause-menu map
        SetBlipDisplay(blip, 6)
        --- Begin setting the name for the blip
        BeginTextCommandSetBlipName("STRING")
        --- Add the label as the text for the name of the blip
        AddTextComponentString(data.blip.label)
        --- End setting the name for the blip
        EndTextCommandSetBlipName(blip)
        --- Add the created blip to the global table
        globalBlips[#globalBlips + 1] = blip
    end
end

--- Opens the selling menu for a given spot.
--- One entry per sellable item; picking one fires the client sellItem event via
--- qb-menu's params.event, with params.args delivered as its single argument.
--- @param spot string The key of the spot in Config.SellingSpots.
--- @param spotData table The data for the given spot.
function openSellingMenu(spot, spotData)
    local menuList = {}
    menuList[#menuList + 1] = {
        isMenuHeader = true,
        header = spotData.label,
        icon = spotData.icon
    }
    -- Every key in spotData.items has to exist in qb-core's shared items list,
    -- otherwise the lookups below index a nil value.
    for item, itemData in pairs(spotData.items) do
        menuList[#menuList + 1] = {
            header = QBCore.Shared.Items[item].label,
            txt = Lang:t("info.sell", { name = QBCore.Shared.Items[item].label, price = itemData.price }),
            icon = itemData.icon,
            params = {
                event = "mrfrost-selling:client:sellItem",
                args = {
                    spot = spot,
                    itemData = itemData,
                    item = item
                }
            }
        }
    end
    exports["qb-menu"]:openMenu(menuList) -- open menu
end

-- This event is triggered when a player tries to sell an item
-- Fired by qb-menu when a menu row is picked. The checks here are for feedback
-- only; the server repeats the inventory check before paying out.
RegisterNetEvent(
    "mrfrost-selling:client:sellItem",
    function(data)
        -- The data variable contains information about the item and its data
        local spot = data.spot -- The selling spot
        local itemData = data.itemData -- The data of the item being sold
        local item = data.item -- The name of the item being sold

        -- Check if the item requires a specific job or gang affiliation
        -- Both are optional arrays of names; matching any one of them is enough,
        -- and a job match counts the same as a gang match. This restriction is
        -- only enforced here on the client.
        if itemData.job or itemData.gang then
            -- Get the player's job and gang information
            PlayerData = QBCore.Functions.GetPlayerData()
            PlayerJob = PlayerData.job.name
            PlayerGang = PlayerData.gang.name
            local count = 0

            -- Check if the player has the required job or gang affiliation
            if itemData.job then
                for index, job in ipairs(itemData.job) do
                    if PlayerJob == job then
                        count = count + 1
                    end
                end
            end

            if itemData.gang then
                for index, gang in ipairs(itemData.gang) do
                    if PlayerGang == gang then
                        count = count + 1
                    end
                end
            end

            -- If the player does not have the required job or gang affiliation
            if count <= 0 then
                QBCore.Functions.Notify(Lang:t("info.missing_role"), "error")
                return
            end
        end

        -- Check if the player has the item being sold in their inventory
        -- ps-inventory's client-side HasItem takes (item, amount); the
        -- server-side one in server.lua takes the source as a first argument.
        if not exports["ps-inventory"]:HasItem(item, 1) then
            QBCore.Functions.Notify(Lang:t("info.missing_items", { item = QBCore.Shared.Items[item].label }), "error")
            return
        end
        -- Trigger a server event to sell the item
        TriggerServerEvent("mrfrost-selling:server:SellItem", item, itemData)
    end
)
