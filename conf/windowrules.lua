--------------------------------------------------
-- Quickshell Layer Rules
--------------------------------------------------
-- Instant, zero-animation layer surfaces (capture overlays, snap previews, OSD, tooltips)
hl.layer_rule({
	name = "quickshell-no-anim",
	match = {
		namespace = "^(quickshell-capture|quickshell-capture-hud|quickshell-snap|quickshell-osd|quickshell-tooltip|quickshell-ws-preview)$",
	},
	no_anim = true,
})

-- Translucent Quickshell popups & overlays with compositor blur.
-- NOTE: quickshell-launcher is intentionally excluded: it is a fullscreen
-- transparent layer surface, so blurring it smears the whole screen behind
-- the launcher card. It gets its own explicit no-blur rule below.
hl.layer_rule({
	name = "quickshell-blur",
	match = {
		namespace = "^(quickshell-popup|quickshell-notif-center|quickshell-notifications|quickshell-switcher|quickshell-powermenu|quickshell-polkit|quickshell-keybinds|quickshell-bt-pairing)$",
	},
	blur = true,
	ignore_alpha = 0.2,
})

-- Launcher: no compositor blur at all (fixes blurred backdrop when it opens)
hl.layer_rule({
	name = "quickshell-launcher-no-blur",
	match = {
		namespace = "^(quickshell-launcher)$",
	},
	blur = false,
})

--------------------------------------------------
-- Idle Inhibit & Direct-Scanout Opacity Rules
--------------------------------------------------
-- Prevent idle suspend/dimming while any application is fullscreen
hl.window_rule({
	name = "idle-inhibit-fullscreen",
	match = {
		class = ".*",
	},
	idle_inhibit = "fullscreen",
})

-- Keep fullscreen windows fully opaque so render.direct_scanout = 1 can engage
hl.window_rule({
	name = "opaque-fullscreen",
	match = {
		fullscreen = true,
	},
	opacity = "1.0 override 1.0 override",
})

-- Keep video players, browsers, and PDF/document viewers fully opaque
hl.window_rule({
	name = "opaque-media-browsers-docs",
	match = {
		class = "^(mpv|vlc|[Ff]irefox|org\\.mozilla\\.firefox|zen|zen-browser|chromium|Chromium|helium|Helium|org\\.pwmt\\.zathura|zathura|org\\.gnome\\.Evince|evince|org\\.gnome\\.Papers|papers|org\\.kde\\.okular|okular|com\\.github\\.johnfactotum\\.Foliate|foliate|sioyek)$",
	},
	opacity = "1.0 override 1.0 override",
})

--------------------------------------------------
-- Application & System Dialog Window Rules
--------------------------------------------------
hl.window_rule({
	name = "scrivano-file-picker",
	match = {
		class = "^(com\\.github\\.scrivanolabs\\.scrivano|[Ss]crivano)$",
		title = "^$",
	},
	float = true,
	size = { 600, 600 },
	center = true,
	no_blur = true,
	border_size = 0,
})

hl.window_rule({
	name = "file-picker",
	match = {
		class = "^(xdg-desktop-portal-gtk|Xdg-desktop-portal-gtk|xdg-desktop-portal-hyprland)$",
	},
	float = true,
	size = { 640, 600 },
	center = true,
	no_blur = true,
	border_size = 0,
})

hl.window_rule({
	name = "system-utility-dialogs",
	match = {
		class = "^(pavucontrol|org\\.pulseaudio\\.pavucontrol|nm-connection-editor|blueman-manager|\\.blueman-manager-wrapped)$",
	},
	float = true,
	center = true,
	size = { 760, 540 },
})

hl.window_rule({
	name = "common-file-print-dialogs",
	match = {
		title = "^(Open File|Open Folder|Save File|Save As|Print|Choose Files|Select Folder|File Upload).*$",
	},
	float = true,
	center = true,
})

hl.window_rule({
	name = "firefox-pip",
	match = {
		title = "Picture-in-Picture",
	},
	float = true,
	pin = true,
	size = { 372, 221 },
	move = { "monitor_w - 392", "monitor_h - 241" },
	no_initial_focus = true,
	keep_aspect_ratio = true,
	suppress_event = "maximize fullscreen",
})

hl.window_rule({
	name = "localsend",
	match = {
		class = "^(localsend|org\\.localsend\\.localsend_app|LocalSend)$",
	},
	float = true,
	center = true,
	size = { 720, 480 },
})
