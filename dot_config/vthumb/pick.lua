-- vthumb picker: loaded via --script by vthumb.ps1 only (not a global mpv script).
-- Press q to accept the current position, Q to cancel. Writes seconds to opt "vthumb-out".
local out = mp.get_opt("vthumb-out")
local last = nil
local cancelled = false

mp.observe_property("time-pos", "number", function(_, v)
    if v then last = v end
end)

mp.register_event("file-loaded", function()
    mp.set_property_bool("pause", true)
    mp.osd_message("vthumb: scrub (arrows, ',' '.' = frame step), q = use this frame, Q = cancel", 6)
end)

mp.add_forced_key_binding("Q", "vthumb-cancel", function()
    cancelled = true
    mp.command("quit")
end)

mp.register_event("shutdown", function()
    if cancelled or not out or not last then return end
    local f = io.open(out, "w")
    if f then
        f:write(string.format("%.3f", last))
        f:close()
    end
end)
