local session_env_vars = table.concat({
	"WAYLAND_DISPLAY",
	"XDG_CURRENT_DESKTOP",
	"HYPRLAND_INSTANCE_SIGNATURE",
	"QT_QPA_PLATFORM",
	"GTK_USE_PORTAL",
	"LIBVA_DRIVER_NAME",
	"XDG_SESSION_TYPE",
	"XDG_SESSION_DESKTOP",
	"XDG_SESSION_ID",
}, " ")

hl.on("hyprland.start", function()
	local autostart_apps = {
		-- Export Wayland/Hyprland session variables to D-Bus and systemd --user first,
		-- clean up any prior caffeine inhibitor + stale runtime toggle flags, then launch supervised user units.
		table.concat({
			"dbus-update-activation-environment --systemd " .. session_env_vars .. " || true",
			"systemctl --user import-environment " .. session_env_vars .. " || true",
			"~/.config/hypr/scripts/caffeine.sh off >/dev/null 2>&1 || true",
			'rm -f /tmp/caffeine_on "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/dshell_caffeine_on" "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/dshell_caffeine.pid" "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr_touchpad_disabled" "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr_display_mode"',
			"systemctl --user restart quickshell.service awww-daemon.service udiskie.service dtheme-watch.service cliphist.service hypridle.service dshell-screensaver.service",
		}, "; "),
		"~/.local/bin/dshell-ctl list-wallpapers ~/Pictures/Wallpapers >/dev/null || true",
		"hyprctl setcursor Win11Concept-Light 32",
	}

	for _, app in ipairs(autostart_apps) do
		hl.exec_cmd(app)
	end
end)

-- Force Mesa/Intel EGL & Vulkan ICDs so apps don't load unused NVIDIA libraries
hl.env("__EGL_VENDOR_LIBRARY_FILENAMES", "/usr/share/glvnd/egl_vendor.d/50_mesa.json")
hl.env("VK_DRIVER_FILES", "/usr/share/vulkan/icd.d/intel_icd.json")

-- Reduce glibc multi-threaded heap fragmentation & disable AT-SPI accessibility bridge
hl.env("MALLOC_ARENA_MAX", "2")
hl.env("NO_AT_BRIDGE", "1")
hl.env("QT_ACCESSIBILITY", "0")

-- Toolkit / portal / hardware video acceleration environment variables
-- Note: AQ_NO_ATOMIC=1 lives in ~/.config/environment.d/hyprland.conf so it applies before Aquamarine starts.
hl.env("GTK_USE_PORTAL", "1")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("LIBVA_DRIVER_NAME", "iHD")

-- Set Hyprcursor and XCursor fallback environment variables
hl.env("XCURSOR_THEME", "Win11Concept-Light")
hl.env("XCURSOR_SIZE", "32")
hl.config({
	cursor = {
		enable_hyprcursor = false,
	},
})
