-- This file only creates the empty registry. The actual selling spots live in
-- one file per spot in this same folder (see chicken.lua for the template),
-- and each of those registers itself into Config.SellingSpots.
--
-- Note on load order: fxmanifest globs `shared/*.lua`, which loads
-- alphabetically, so chicken.lua is parsed before config.lua. The spot files
-- get away with that because they do their registration inside a CreateThread,
-- which does not run until every file in the resource has been loaded.

-- Import the QBCore core object
local QBCore = exports["qb-core"]:GetCoreObject()

-- Define a configuration table
Config = {}

-----------------------
-- DO NOT TOUCH BELOW--
-----------------------
-- Define processing spots in the game world by copying the template in the shared folder
-- Keyed by spot name -> options table; read by client/client.lua on resource start
Config.SellingSpots = {}