--------------------------------------------------
-- Monitor Configuration
--------------------------------------------------
-- See https://wiki.hypr.land/Configuring/Basics/Monitors/
-- Machine-specific displays or tablet bindings belong in conf/local.lua
-- (or are persisted automatically via Display Settings in conf/dshell-monitors.lua).
hl.monitor({
	output = "",
	mode = "preferred",
	position = "auto",
	scale = "auto",
})

--------------------------------------------------
-- Core Compositor Configuration
--------------------------------------------------
hl.config({
	input = {
		kb_layout = "us",
		follow_mouse = 1,

		touchpad = {
			natural_scroll = true,
			tap_to_click = true,
		},
	},
	gestures = {
		workspace_swipe_distance = 300,
		workspace_swipe_cancel_ratio = 0.25,
		workspace_swipe_create_new = true,
	},
	cursor = {
		no_hardware_cursors = true,
		use_cpu_buffer = false,
	},
	xwayland = {
		force_zero_scaling = true,
	},
})

-- 3-finger horizontal touchpad swipe switches workspaces
hl.gesture({
	fingers = 3,
	direction = "horizontal",
	action = "workspace",
})
