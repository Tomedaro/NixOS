-- Rofi
hl.layer_rule({
	match = { namespace = "rofi" },
	blur = true,
	ignore_alpha = 0.7,
})

-- Hyprpanel Menus
hl.layer_rule({
	match = {
		namespace = "^(bar-.*|notifications-window|mediamenu|notificationsmenu|calendarmenu|audiomenu|networkmenu|energymenu|dashboardmenu)$",
	},
	blur = true,
	ignore_alpha = 0.7,
})

-- Swaync
hl.layer_rule({
	match = { namespace = "^(swaync-control-center)$" },
	blur = true,
	ignore_alpha = 0.7,
})
hl.layer_rule({
	match = { namespace = "^(swaync-notification-window)$" },
	blur = true,
	ignore_alpha = 0.8,
})

-- Window Rules

hl.window_rule({
	match = { class = "^(com.github.rafostar.Clapper)$" },
	float = true,
})
hl.window_rule({
	match = { class = "^(org.kde.ark)$" },
	float = true,
})
hl.window_rule({
	match = { class = "^(nwg-look)$" },
	float = true,
})
hl.window_rule({
	match = { class = "^(qt5ct)$" },
	float = true,
})
hl.window_rule({
	match = { class = "^(yad)$" },
	float = true,
})
hl.window_rule({
	match = { class = "^(app.drey.Warp)$" },
	float = true,
})
hl.window_rule({
	match = { class = "^(net.davidotek.pupgui2)$" },
	float = true,
})
hl.window_rule({
	match = { class = "^(Signal)$" },
	float = true,
})
hl.window_rule({
	match = { class = "^(io.gitlab.theevilskeleton.Upscaler)$" },
	float = true,
})
hl.window_rule({
	match = { class = "^(pavucontrol)$" },
	float = true,
})
hl.window_rule({
	match = { class = "^(blueman-manager)$" },
	float = true,
})
hl.window_rule({
	match = { class = "^(.blueman-manager-wrapped)$" },
	float = true,
})
hl.window_rule({
	match = { class = "^(nm-applet)$" },
	float = true,
})
hl.window_rule({
	match = { class = "^(nm-connection-editor)$" },
	float = true,
})
hl.window_rule({
	match = { class = "^(org.kde.polkit-kde-authentication-agent-1)$" },
	float = true,
})

-- Float Picture-in-Picture window for firefox-based browsers
hl.window_rule({
	match = {
		title = "^(Picture-in-Picture)$",
		class = "^([Zz]en(-beta|-browser)?|[Ff]loorp|[Ff]irefox)$",
	},
	float = true,
	pin = true,
})

hl.window_rule({
	match = { tag = "games" },
	content = "game",
	sync_fullscreen = true,
	fullscreen = true,
	border_size = 0,
	no_shadow = true,
	no_blur = true,
	no_anim = true,
})
hl.window_rule({
	match = { content = "3" },
	tag = "+games",
})
hl.window_rule({
	match = { class = "^(steam_app.*|steam_app_\\d+)$" },
	tag = "+games",
})
hl.window_rule({
	match = { class = "^(gamescope)$" },
	tag = "+games",
})
hl.window_rule({
	match = { class = "(Waydroid)" },
	tag = "+games",
})
hl.window_rule({
	match = { class = "(osu!)" },
	tag = "+games",
})
hl.window_rule({
	match = { class = "^(com.libretro.RetroArch|[Rr]etro[Aa]rch)$" },
	tag = "+games",
})

-- Godot
hl.window_rule({
	match = {
		initial_title = "^(Godot)$",
		initial_class = "^(Godot)$",
	},
	tile = true,
})
hl.window_rule({
	match = {
		title = "^((.*)(DEBUG))",
		class = "^(Godot)$",
	},
	float = true,
})
hl.window_rule({
	match = {
		initial_title = "^(.*)(DEBUG)(.*)$",
		class = "^(Godot)$",
	},
	float = true,
})

hl.window_rule({
	match = { class = "^(microfetch)$" },
	float = true,
	center = true,
	size = "802 261",
})
hl.window_rule({
	match = { class = "^(perseverance-plan)$" },
	float = true,
	center = true,
	size = "1100 750",
})
hl.window_rule({
	match = { class = "^(ai\\.perseverance\\.Today)$" },
	float = true,
	center = true,
})
hl.window_rule({
	match = { class = "^(eog)$" },
	float = true,
})
