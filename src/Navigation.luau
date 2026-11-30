local Navigation = {}
local pixel = UDim2.fromOffset

function Navigation.build(ctx, parent, height, compact, close)
    local w = ctx.widgets
    local t = ctx.theme
    local side = w.frame(parent, "Sidebar", 0, 0, 249, height, compact and t.Canvas or nil)
    side.Active = true
    side.ClipsDescendants = true
    w.frame(side, "Rule", 248, 0, 1, height, t.Border)
    local navHeight = height - 88
    local nav = w.surface(side, "Navigation", 10, 9, 229, navHeight, t.Canvas, 8)
    w.stroke(nav, t.Border)

    local scroll = w.scroll(nav, "NavigationScroll", 1, 1, 227, navHeight - 2)
    scroll.CanvasSize = pixel(0, 527)
    scroll.ScrollingEnabled = compact
    local top = 4
    for _, group in ipairs(ctx.fixtures.Navigation) do
        w.image(ctx, scroll, "Group", 8, top + 6, 19, 14, "·", t.AccentText)
        w.text(ctx, scroll, "GroupLabel", group.label, 32, top, 188, 26, 13)
        w.frame(scroll, "GroupRule", 0, top + 25, 226, 1, t.Border)
        top += 35

        for _, item in ipairs(group.items) do
            local selected = item[2] == "Self"
            local row = w.frame(scroll, item[2] .. "Navigation", 0, top, 226, 34)
            local hover
            if selected then
                row.BackgroundTransparency = 0
                w.gradient(row, t.ActiveStops, 0)
                if compact then
                    hover = w.hoverLayer(ctx, row, 226, 34, 0)
                end
                w.frame(row, "SelectedEdge", 0, 0, 3, 34, Color3.fromHex("C0500E"))
                local ring = w.surface(row, "SelectedRing", 202, 9, 16, 16, Color3.fromHex("22100A"), 8)
                w.stroke(ring, Color3.fromHex("6D331C"))
                w.surface(ring, "SelectedDot", 5, 5, 6, 6, Color3.fromHex("E88231"), 3)
            end
            local color = selected and t.Text or t.Muted
            w.image(ctx, row, item[2], 15, 6, 24, 23, "·", color)
            w.text(ctx, row, "Label", item[1], 47, 0, 149, 34, 15, color)
            if selected and compact then
                local hit = w.button(row, "CloseNavigation", 0, 0, 226, 34)
                w.bindHover(ctx, hit, hover, "BackgroundTransparency", 1, 0.94)
                hit.Activated:Connect(close)
            end
            top += 36
        end
        top += 7
    end

    local profile = w.surface(side, "Profile", 10, height - 69, 229, 60, t.Control, 8, t.ProfileStops, 54)
    profile.ClipsDescendants = true
    w.stroke(profile, Color3.fromHex("554244"))
    w.image(ctx, profile, "ProfileTexture", 1, 1, 227, 58)
    local avatar = w.surface(profile, "AvatarBackground", 8, 6, 48, 48, t.Track, 24)
    local face = w.image(ctx, avatar, "Avatar", 0, 0, 48, 48, "RM", t.Text)
    if face and face:IsA("ImageLabel") then
        w.corner(face, 24)
    end
    w.text(ctx, profile, "ProfileName", "linse", 65, 7, 132, 18, 13, t.Text, 400)
    w.image(ctx, profile, "Silver", 65, 25, 23, 17, "·", t.Text)
    w.text(ctx, profile, "Plan", "Silver", 92, 25, 34, 17, 12, t.Muted)
    local days = w.surface(profile, "DaysBadge", 128, 27, 60, 13, t.Track, 4)
    w.text(ctx, days, "Days", "9999 dias", 0, 0, 60, 13, 11, t.Text, 400, Enum.TextXAlignment.Center)
    w.frame(profile, "Progress", 65, 45, 146, 3, Color3.fromHex("3B3B3C"))
    w.image(ctx, profile, "Settings", 201, 4, 20, 21, "⚙", t.Muted)
    return side
end

return Navigation
