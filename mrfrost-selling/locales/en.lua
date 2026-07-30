-- Placeholders use the %{name} syntax of qb-core's Locale class, which is
-- loaded through @qb-core/shared/locale.lua in the fxmanifest.
-- Define a table that contains different translations for messages and phrases
local Translations = {
    info = {
        sell = "Sell: %{name} for $%{price}", -- Message template for selling an item
        missing_items = "You are missing something! (%{item})", -- Message displayed when player is missing the item
        sold_items = "You sold %{amount}x %{item} for $%{price}" -- Message template for selling items
    }
}

-- Create a new locale object and use the translations defined in the Translations table
-- Also set warnOnMissing to true to display warnings if a translation is missing
Lang =
    Lang or -- Use the existing Lang object or create a new one if it does not exist
    Locale:new( -- Create a new locale object
        {
            phrases = Translations, -- Set the translations for the locale
            warnOnMissing = true -- Display warnings if a translation is missing
        }
    )
