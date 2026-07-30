-- Template for a selling spot. To add another one, copy this whole file under a
-- new name in shared/, change spotName, and edit the options table below.
-- Nothing else needs to be registered anywhere.

local spotName = "chicken_seller" -- Needs to be unique

local options = {
    ---------------------------------------------------------------------------------------------------------------------------------
    --                                                          CONFIG                                                             --
    ---------------------------------------------------------------------------------------------------------------------------------
    icon = "fas fa-truck-fast", -- Icon to show up with 'qb-target' https://fontawesome.com/
    label = "Hühnerfleisch Exporteur", -- Name of the selling spot 
    -- One entry per physical location. A spot can have several of these; they
    -- all share the label and item list defined above and below.
    spots = {
        [1] = {
            -- x, y, z and the heading the ped faces in degrees
            coords = vector4(-872.89, -2735.38, 12.96, 54.87), -- Location of the seller
            pedModel = 'mp_m_shopkeep_01', -- Ped Model for the seller 
            scenario = "WORLD_HUMAN_STAND_MOBILE", -- Scenario the Ped is playing
            radius = 1.5, -- Distance the player can interact with the Ped
            -- The whole blip table is optional; leave it out for a spot that
            -- should not appear on the map at all.
            blip = {
                coords = vector3(-872.89, -2735.38, 14.96), -- The location of the blip, set to a vector3 value
                shortRange = true, -- Whether the blip is visible at short range or not, set to a boolean value
                sprite = 505, -- The sprite or icon of the blip, set to a number value
                color = 37, -- The color of the blip, set to a number value
                scale = 0.6, -- The size of the blip, set to a number value
                label = "Hühnerfleisch Exporteur" -- The label or name of the blip, set to a string value
            }
        }
    },
    -- Keys must match item names in qb-core/shared/items.lua, because the menu
    -- reads QBCore.Shared.Items[item].label for the display name. Selling always
    -- moves the player's entire stack of the item, there is no amount prompt.
    --
    -- Each entry also accepts two optional keys that are not used in this
    -- example: job = { "police" } and gang = { "lostmc" }, arrays of names.
    -- If either is present the player must match at least one entry to sell.
    items = {
        ["chicken_breast"] = { -- Item to sell
            price = 3, -- Selling price of the Item, per unit
            icon = "fa fa-drumstick-bite" -- Icon that shows up in the menu https://fontawesome.com/
        },
        ["egg"] = {
            price = 1, -- Selling price of the Item
            icon = "fa fa-egg" -- Icon that shows up in the menu https://fontawesome.com/
        }
    }
    ---------------------------------------------------------------------------------------------------------------------------------
    --                                                      END OF CONFIG                                                          --
    ---------------------------------------------------------------------------------------------------------------------------------
}

-----------------------
-- DO NOT TOUCH BELOW--
-----------------------
-- Registers this spot into the shared registry. The CreateThread wrapper is
-- what makes the file order-independent: the body does not run until the tick
-- after every script has loaded, so Config from config.lua definitely exists by
-- then. The loop assigns on its first pass and the condition is false straight
-- afterwards, so this is a one-shot registration in practice.
CreateThread(
    function()
        while not Config.SellingSpots[spotName] do
            Config.SellingSpots[spotName] = options
            Wait(100)
        end
    end
)
