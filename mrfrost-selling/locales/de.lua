-- Define a table that contains different translations for messages and phrases
local Translations = {
    info = {
        sell = "Verkaufe: %{name} für $%{price}", -- Message template for selling an item
        missing_items = "Dir fehlt etwas! (%{item})", -- Message displayed when player is missing the item
        sold_items = "Du hast %{amount}x %{item} für $%{price} verkauft"  -- Message template for selling items
    }
}

-- This condition checks if the 'qb_locale' convar is set to 'de'
-- if so, it creates a new Locale object with the German translations and other settings, and sets it as the Lang object
-- @return Lang object containing translations in German
-- Note that fxmanifest globs `locales/*.lua`, which loads alphabetically, so
-- this file runs before en.lua: Lang is still nil when it is read as the
-- fallback below, and en.lua then leaves the German object in place. See
-- docs/known-issues.md.
if GetConvar("qb_locale", "en") == "de" then
    Lang =
        Locale:new(
        {
            phrases = Translations, -- Translations table
            warnOnMissing = true, -- Display a warning message when a translation is missing
            fallbackLang = Lang -- Use English as the fallback language
        }
    )
end