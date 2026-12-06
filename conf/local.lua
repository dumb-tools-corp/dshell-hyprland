--------------------------------------------------
-- Machine-Local Hardware Overrides (not synced to dshell)
--------------------------------------------------
hl.monitor({
	output = "eDP-1",
	mode = "1920x1080@60",
	position = "auto",
	scale = 1.20,
})

hl.device({
	name = "opentabletdriver-virtual-artist-tablet",
	output = "eDP-1",
})
