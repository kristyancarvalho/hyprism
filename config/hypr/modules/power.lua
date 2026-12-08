local home = assert(os.getenv("HOME"), "HOME is required")
local cache_home = os.getenv("XDG_CACHE_HOME") or home .. "/.cache"
local cache = os.getenv("HYPRISM_CACHE_DIR") or cache_home .. "/hyprism"
local loader = loadfile(cache .. "/theme/power.lua")
if loader then
    pcall(loader)
end
