# Localisation

Strings live in `locales/`, using the `Locale` class from
`@qb-core/shared/locale.lua`. Placeholders use the `%{name}` syntax.

Two languages ship: English (`locales/en.lua`) and German (`locales/de.lua`).
German is selected with the `qb_locale` convar:

```cfg
setr qb_locale "de"
```

Any other value leaves the English strings active. The locale files are shared
scripts, so the same `Lang` object is used by both `client/client.lua` and
`server/server.lua`.

## Keys

| Key | Placeholders | English | German |
| --- | --- | --- | --- |
| `info.sell` | `name`, `price` | `Sell: %{name} for $%{price}` | `Verkaufe: %{name} für $%{price}` |
| `info.missing_items` | `item` | `You are missing something! (%{item})` | `Dir fehlt etwas! (%{item})` |
| `info.sold_items` | `amount`, `item`, `price` | `You sold %{amount}x %{item} for $%{price}` | `Du hast %{amount}x %{item} für $%{price} verkauft` |

Where each is used:

| Key | Used in |
| --- | --- |
| `info.sell` | `client/client.lua`, as the subtitle of each menu row |
| `info.missing_items` | `client/client.lua` before the sale, and `server/server.lua` on the server-side re-check |
| `info.sold_items` | `server/server.lua`, after the payout |

## Coverage

Both files define the same three keys, so neither language is missing a
translation of the other's strings.

There is, however, a fourth key that the code asks for and neither file
provides: `info.missing_role`, used in `client/client.lua` when a player fails
the `job` / `gang` check on an item. Because both locales are created with
`warnOnMissing = true`, requesting it logs a warning and the player sees the raw
key rather than a message. Adding it to both files would fix it, for example:

```lua
missing_role = "You are not allowed to sell this."
```

Note also that the German file is loaded before the English one — see
[known-issues.md](known-issues.md) — so the English strings do not act as a
fallback for German. Any key added to `en.lua` alone will be missing entirely
when `qb_locale` is `de`.

## Adding a language

1. Copy `locales/de.lua` to `locales/<code>.lua`.
2. Translate the `Translations` table.
3. Change the convar comparison at the bottom from `"de"` to your language code.

`fxmanifest.lua` globs `locales/*.lua`, so the file needs no registration. Bear
in mind that the glob loads alphabetically and that the first file to assign
`Lang` for a matching convar wins.
