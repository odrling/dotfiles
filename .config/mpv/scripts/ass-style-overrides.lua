local settings = {
    enabled = false,
}

local styles_to_override = {}
local res_y = -1

local function override_rule(style, param, value)
    return style .. "." .. param .. "=" .. value
end

local function set_overrides()
    local fontsize = 25 * res_y / 360
    local margin_h = 40 * res_y / 360
    local margin_v = 18 * res_y / 360
    local outline = 1.2 * res_y / 360
    local shadow = 0.5 * res_y / 360

    local overrides = "Kerning=yes"
    for style, _ in pairs(styles_to_override) do
        overrides = overrides .. "," .. override_rule(style, "FontName", "Ghandi Sans")
        overrides = overrides .. "," .. override_rule(style, "FontSize", fontsize)
        overrides = overrides .. "," .. override_rule(style, "MarginL", margin_h)
        overrides = overrides .. "," .. override_rule(style, "MarginR", margin_h)
        overrides = overrides .. "," .. override_rule(style, "MarginV", margin_v)
        overrides = overrides .. "," .. override_rule(style, "Outline", outline)
        overrides = overrides .. "," .. override_rule(style, "Shadow", shadow)
        overrides = overrides .. "," .. override_rule(style, "Bold", 1)
    end

    mp.set_property("sub-ass-style-overrides", overrides)
end

local function get_res_y(ass_extradata)
    local format_line = string.gmatch(ass_extradata, "PlayResY:%s-([0-9]+)")()
    if format_line == nil then
        return -1
    end
    return tonumber(format_line)
end

local function get_format_fields()
    local ass_extradata = mp.get_property("sub-ass-extradata")
    if ass_extradata == nil then
        return nil
    end
    res_y = get_res_y(ass_extradata)
    if res_y < 0 then
        return nil
    end

    local events = string.match(ass_extradata, "%[Events%].+")

    local format_line = string.match(events, "Format:[^\n]+")
    if format_line == nil then
        return nil
    end
    format_line = string.gsub(format_line, "%s", "")

    local fields = {}
    for i in string.gmatch(format_line, "[^,]+") do
        fields[#fields + 1] = i
    end
    return fields
end

local function get_line_fields(format_fields, line)
    local line_fields = {}
    local i = 0
    for line_field in string.gmatch(string.gsub(line, ",,", ", ,"), "[^,]+") do
        i = i + 1
        if i <= #format_fields then
            line_fields[format_fields[i]] = line_field
        else
            line_fields["Text"] = line_fields["Text"] .. "," .. line_field
        end
    end
    return line_fields
end

local function is_ts_line(text)
    return string.match(text, "\\pos") ~= nil
end

local function new_line(_)
    if not settings.enabled then
        return
    end

    local format_fields = get_format_fields()
    if format_fields == nil then
        return
    end

    local ass_lines = mp.get_property("sub-text/ass-full")
    if ass_lines == nil then
        return nil
    end
    ass_lines = string.gmatch(ass_lines, "[^\n]+")

    for line in ass_lines do
        local line_fields = get_line_fields(format_fields, line)
        if not is_ts_line(line_fields["Text"]) then
            styles_to_override[line_fields["Style"]] = true
            set_overrides()
        end
    end
end

local function reset(_)
    styles_to_override = {}
    res_y = -1

    filename = mp.get_property("filename")
    if filename == nil then
        settings.enabled = false
    else
        settings.enabled = (
            string.match(filename, "HorribleSubs") ~= nil or
            string.match(filename, "Erai") ~= nil or
            string.match(filename, "SubsPlease") ~= nil
        )
    end

    set_overrides()
end

mp.observe_property("sub-text/ass-full", "string", new_line)
mp.observe_property("filename", "string", reset)
mp.observe_property("current-tracks/sub", "native", reset)
