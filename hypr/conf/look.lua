-- colors.lua генерирует matugen и в git его нет; пока он не создан (первая установка), берём запасные цвета
local ok, c = pcall(require, "colors")
if not ok then
    c = { primary = "rgba(b4c5ffee)", tertiary = "rgba(e2bbdbee)", inactive = "rgba(45464faa)" }
end

-- Прозрачность окон и размытие из панели (scripts/set-opacity.sh); пока файлов нет, действуют значения по умолчанию
local function saved(name, default)
    local config = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")
    local file = io.open(config .. "/hypr/" .. name, "r")
    if not file then return default end
    local v = tonumber(file:read("*l"))
    file:close()
    return v or default
end

local blur_size = saved("blur-size", 3)

-----------------------
---- LOOK AND FEEL ----
-----------------------

-- Refer to https://wiki.hypr.land/Configuring/Basics/Variables/
hl.config({
    general = {
        gaps_in  = 3,
        -- Отступ окон от краёв экрана и от бара (бар резервирует своё место, поэтому от него тоже gaps_out)
        gaps_out = 4,

        border_size = 2,

        col = {
            active_border   = { colors = { c.primary, c.tertiary }, angle = 45 },
            inactive_border = c.inactive,
        },

        -- Set to true to enable resizing windows by clicking and dragging on borders and gaps
        resize_on_border = false,

        -- Please see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Tearing/ before you turn this on
        allow_tearing = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 0,

        -- Change transparency of focused and unfocused windows
        active_opacity   = saved("opacity-active", 1.0),
        inactive_opacity = saved("opacity-inactive", 1.0),

        shadow = {
            enabled      = true,
            range        = 4,
            render_power = 3,
            color        = 0xee1a1a1a,
        },

        blur = {
            enabled   = blur_size > 0,
            size      = math.max(1, math.floor(blur_size)),
            passes    = math.floor(saved("blur-passes", 1)),
            vibrancy  = 0.1696,
        },
    },

    -- Кривые и сами анимации лежат в animations.lua
    animations = {
        enabled = true,
    },
})


----------------
----  MISC  ----
----------------

hl.config({
    misc = {
        force_default_wallpaper = -1,    -- Set to 0 or 1 to disable the anime mascot wallpapers
        disable_hyprland_logo   = true, -- If true disables the random hyprland logo / anime girl background. :(
        -- Окно, которое просит фокус (например, по клику на уведомление), получает его,
        -- а не просто подсвечивается как срочное
        focus_on_activate       = true,
    },
})
