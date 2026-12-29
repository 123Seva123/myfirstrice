-- Главный файл конфига Hyprland: только подключает модули из conf/.
-- Docs: https://wiki.hypr.land/Configuring/Start/
--
-- colors.lua генерируется matugen (см. matugen/config.toml), руками не править.
-- Программы по умолчанию (conf/programs.lua) меняются из панели quickshell.

-- conf/monitors.lua и conf/programs.lua личные, в git их нет. Если файла нет
-- (например, после git pull без install.sh), создаём его из значений по умолчанию
local dir = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr/conf/"
for _, name in ipairs({ "monitors", "programs" }) do
    local existing = io.open(dir .. name .. ".lua", "r")
    if existing then
        existing:close()
    else
        local src = io.open(dir .. name .. ".default.lua", "r")
        if src then
            local dst = io.open(dir .. name .. ".lua", "w")
            if dst then
                dst:write(src:read("*a"))
                dst:close()
            end
            src:close()
        end
    end
end

require("conf.env")
require("conf.monitors")
require("conf.programs")
require("conf.autostart")
require("conf.look")
require("conf.animations")
require("conf.layouts")
require("conf.input")
require("conf.binds")
require("conf.rules")
