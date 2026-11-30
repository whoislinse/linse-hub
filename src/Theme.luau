local function color(hex)
    return Color3.fromHex(hex)
end

local Theme = {
    Canvas = color("140701"),
    Header = color("170904"),
    Border = color("302019"),
    Accent = color("E44D00"),
    AccentText = color("E97B36"),
    Text = color("E8E2DF"),
    Muted = color("AEA4A0"),
    Control = color("211E20"),
    Track = color("454447"),
    Thumb = color("B6B5B8"),
    ToggleTrack = color("47474B"),
    ToggleEdge = color("666469"),
    Rail = color("331709"),
    RailThumb = color("793811"),
    Search = color("201818"),
    Tooltip = color("121012"),
    RowStops = {{0, "1E1A18"}, {0.25, "221D1E"}, {0.48, "201E1F"}, {1, "1B191C"}},
    WarningStops = {{0, "A2525B"}, {0.16, "65363C"}, {0.35, "382326"}, {0.74, "1B191C"}, {1, "1B191C"}},
    ActiveStops = {{0, "8F3600"}, {0.06, "793000"}, {0.43, "391800"}, {0.66, "200C01"}, {1, "140701"}},
    RibbonStops = {{0, "DB3F01"}, {0.39, "DC4700"}, {0.61, "D95000"}, {0.83, "E66500"}, {1, "D57500"}},
    ProfileStops = {{0, "262526"}, {0.55, "1D1D1D"}, {1, "2A2828"}},
    DestinationStops = {{0, "29292D"}, {0.8, "232327"}, {1, "232327"}},
}

local weights = {
    [350] = Enum.FontWeight.Regular,
    [400] = Enum.FontWeight.Regular,
    [600] = Enum.FontWeight.SemiBold,
    [700] = Enum.FontWeight.Bold,
}

function Theme.fallbackFonts()
    local fonts = {}
    for size, weight in pairs(weights) do
        fonts[size] = Font.fromName("Roboto", weight)
    end
    return fonts
end

function Theme.loadFonts(textService, familyUri)
    local ok, family = pcall(textService.GetFamilyInfoAsync, textService, familyUri)
    if not ok or type(family) ~= "table" or type(family.Faces) ~= "table" then
        return nil
    end

    local fonts = {}
    for target in pairs(weights) do
        local closest = nil
        local distance = math.huge
        for _, face in ipairs(family.Faces) do
            if face.Style == Enum.FontStyle.Normal and typeof(face.Weight) == "EnumItem" then
                local difference = math.abs(face.Weight.Value - target)
                if difference < distance or (difference == distance and face.Weight.Value == 400) then
                    closest = face.Weight
                    distance = difference
                end
            end
        end
        if not closest then
            return nil
        end
        fonts[target] = Font.new(familyUri, closest, Enum.FontStyle.Normal)
    end
    return fonts
end

return Theme
