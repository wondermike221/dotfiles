-- Loop short clips and animated images automatically.
local MAX_SECONDS = 60
local ANIMATED = { gif = true, apng = true, webp = true }

local function ext(path)
    return (path:match("%.([^./\\]+)$") or ""):lower()
end

mp.register_event("file-loaded", function()
    local path = mp.get_property("path", "")
    local duration = mp.get_property_number("duration")
    local has_video = mp.get_property("video-format") ~= nil
    local albumart = mp.get_property_bool("current-tracks/video/albumart", false)

    local loop = false
    if ANIMATED[ext(path)] then
        loop = true
    elseif has_video and not albumart and duration and duration < MAX_SECONDS then
        loop = true
    end
    mp.set_property("loop-file", loop and "inf" or "no")
end)
