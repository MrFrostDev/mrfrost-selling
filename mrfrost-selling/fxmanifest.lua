fx_version "cerulean"
game "gta5"
lua54 "yes"

name "mrfrost-selling"
description "MrFrost Selling"
author "MrFrost"
version "1.0.0"

shared_scripts {
	"@qb-core/shared/locale.lua",
	"shared/*.lua",
	"locales/*.lua"
}

client_scripts {
	"client/*.lua"
}

server_scripts {
	"server/*.lua"
}

-- Only relevant if the resource is ever packed as an escrowed asset: these
-- globs stay readable and editable on the server.
escrow_ignore {
	"shared/*.lua",
	"locales/*.lua"
}
