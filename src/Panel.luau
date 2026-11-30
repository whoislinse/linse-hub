local Panel = {}
local pixel = UDim2.fromOffset
local center = Enum.TextXAlignment.Center

function Panel.mount(ctx, root, navigation, controls)
    local w = ctx.widgets
    local t = ctx.theme
    local window = w.frame(root, "Window", 0, 0, 900, 754)
    window.AnchorPoint = Vector2.new(0.5, 0.5)
    window.Position = UDim2.fromScale(0.5, 0.5)
    local uiScale = Instance.new("UIScale")
    uiScale.Parent = window

    local canvas = nil
    local credit = nil
    local controlView = nil
    local renderedWidth = nil
    local renderedHeight = nil
    local wasCompact = nil

    local function build(width, height, compact)
        ctx.cancelDrag()
        ctx.navigationOpen = false
        if canvas then
            canvas:Destroy()
            credit:Destroy()
        end

        window.Size = pixel(width, height + 34)
        local panelRadius = 10
        canvas = w.surface(window, "Panel", 0, 0, width, height, t.Canvas, panelRadius)
        canvas.Active = true
        w.stroke(canvas, t.Border).BorderStrokePosition = Enum.BorderStrokePosition.Inner
        local inner = width - 2
        local headerHeight = compact and 82 or 70
        local bodyHeight = height - headerHeight - 2

        local ribbon = w.surface(canvas, "Ribbon", 1, 1, inner, 23, t.Accent, nil, t.RibbonStops, 77)
        local upperRadius = UDim.new(0, panelRadius - 1)
        local ribbonCorners = w.corner(ribbon, 0)
        ribbonCorners.TopLeftRadius = upperRadius
        ribbonCorners.TopRightRadius = upperRadius
        local ribbonSplit = math.floor(inner / 2)
        local left = w.image(ctx, ribbon, "RibbonTextureLeft", 0, 0, ribbonSplit, 22)
        local right = w.image(ctx, ribbon, "RibbonTextureRight", ribbonSplit, 0, inner - ribbonSplit, 22)
        if left then
            w.corner(left, 0).TopLeftRadius = upperRadius
        end
        if right then
            w.corner(right, 0).TopRightRadius = upperRadius
        end
        w.image(ctx, ribbon, "RibbonWordmark", (inner - 128) / 2, 0, 128, 23, "Super External", t.Canvas)
        w.frame(ribbon, "Rule", 0, 22, inner, 1, Color3.fromHex("6E2807"))
        local header = w.frame(canvas, "Header", 1, 24, inner, headerHeight - 23, t.Header)
        w.frame(header, "Rule", 0, headerHeight - 24, inner, 1, t.Border)
        local logoWidth = compact and 156 or 214
        local logoHeight = compact and 28 or 38
        w.image(ctx, header, "Wordmark", compact and 10 or 17, compact and 1 or 4, logoWidth, logoHeight, "Super External", t.AccentText)
        if not compact then
            w.frame(header, "SidebarRule", 248, 0, 1, 47, t.Border)
        end

        local crumbX = compact and logoWidth + 17 or 259
        local crumbWidth = compact and inner - crumbX - 47 or 220
        if not compact or crumbWidth >= 110 then
            local prefix = compact and "" or "Navegando por "
            local prefixWidth = compact and 0 or w.textWidth(ctx, prefix, 15, 350, 107)
            local crumbHeight = compact and 30 or 46
            w.image(ctx, header, "Breadcrumb", crumbX, compact and 4 or 12, 22, 21, "·", t.Text)
            if not compact then
                w.text(ctx, header, "BreadcrumbPrefix", prefix, crumbX + 28, 0, prefixWidth, crumbHeight, 15)
            end
            w.text(ctx, header, "BreadcrumbLabel", "Você", crumbX + 28 + prefixWidth, 0, crumbWidth - 28 - prefixWidth, crumbHeight, compact and 13 or 15, t.AccentText)
        end

        local searchWidth = compact and inner - 20 or 380
        local search = w.frame(header, "Search", compact and 10 or inner - 8 - searchWidth, compact and 30 or 9, searchWidth, 26, t.Search)
        local placeholder = w.frame(search, "Placeholder", (searchWidth - 84) / 2 + 5, 0, 84, 26)
        w.image(ctx, placeholder, "Search", 0, 5, 15, 15, "⌕", t.Muted)
        w.text(ctx, placeholder, "SearchLabel", "Pesquisar", 18, 0, 66, 26, 14, Color3.fromHex("A39C9B"))
        local searchInput = w.textBox(ctx, search, 5, 0, searchWidth - 10, 26)
        w.bindHover(ctx, searchInput, search, "BackgroundColor3", t.Search, t.Search:Lerp(t.Text, 0.055))
        searchInput.Text = ctx.state.search
        placeholder.Visible = searchInput.Text == ""

        local body = w.frame(canvas, "Body", 1, headerHeight + 1, inner, bodyHeight)
        body.ClipsDescendants = compact
        local main = w.frame(body, "Main", compact and 0 or 249, 0, compact and inner or 649, bodyHeight)
        main.ClipsDescendants = true
        controlView = controls.build(ctx, main, compact and inner or 649, bodyHeight, compact)
        controlView.render(ctx.state.query, true)

        local side
        local function showNavigation(visible)
            if ctx.navigationOpen == visible then
                return
            end
            ctx.navigationOpen = visible
            if visible then
                ctx.cancelDrag()
                controlView.hideTooltip()
                main.Interactable = false
                side.Visible = true
            end
            side.Interactable = visible
            ctx.motion.play(side, ctx.duration.Drawer, {Position = pixel(visible and 0 or -side.Size.X.Offset, 0)}, function()
                if not ctx.navigationOpen then
                    side.Visible = false
                    main.Interactable = true
                end
            end)
        end
        side = navigation.build(ctx, body, bodyHeight, compact, function()
            showNavigation(false)
        end)
        if compact then
            side.ZIndex = 4
            side.Visible = false
            side.Interactable = false
            side.Position = pixel(-side.Size.X.Offset, 0)
            local menu = w.button(header, "NavigationMenu", inner - 43, 0, 38, 30)
            local hover = w.hoverLayer(ctx, menu, 38, 30, 4)
            w.text(ctx, menu, "MenuLabel", "≡", 0, 0, 38, 30, 22, t.Text, 600, center)
            w.bindHover(ctx, menu, hover, "BackgroundTransparency", 1, 0.94)
            menu.Activated:Connect(function()
                showNavigation(not ctx.navigationOpen)
            end)
        end

        searchInput:GetPropertyChangedSignal("Text"):Connect(function()
            local value = searchInput.Text
            placeholder.Visible = value == "" and not searchInput:IsFocused()
            ctx.state.search = value
            local query = ctx.fixtures.fold(value):match("^%s*(.-)%s*$")
            if query ~= ctx.state.query then
                ctx.state.query = query
                controlView.render(query, true)
            end
        end)
        searchInput.Focused:Connect(function()
            placeholder.Visible = false
            controlView.hideTooltip()
        end)
        searchInput.FocusLost:Connect(function()
            placeholder.Visible = searchInput.Text == ""
        end)

        if not compact then
            local version = w.surface(canvas, "VersionBadge", 98, 66, 54, 19, Color3.fromHex("3C200E"), 3)
            version.ZIndex = 3
            w.stroke(version, Color3.fromHex("663818"))
            w.text(ctx, version, "Version", "v3.8.6", 0, 0, 54, 19, 12, t.Text, 400, center)
        end
        credit = w.surface(window, "Credit", (width - 150) / 2, height + 8, 150, 26, t.Canvas, 4)
        w.stroke(credit, t.Border)
        w.text(ctx, credit, "Attribution", "super-remake", 0, 0, 150, 26, 14, t.Text, 400, center)
    end

    local function fit()
        local available = root.AbsoluteSize
        if available.X <= 0 or available.Y <= 0 then
            return
        end
        local compact = available.X < 700
        local width = compact and math.max(256, math.floor(available.X - 20)) or 900
        local height = compact and math.max(320, math.min(720, math.floor(available.Y - 54))) or 720
        local verticalPadding = compact and 12 or 36
        ctx.scale = math.clamp(math.min((available.X - 12) / width, (available.Y - verticalPadding) / (height + 34)), 0.01, 1)
        uiScale.Scale = ctx.scale
        if renderedWidth ~= width or renderedHeight ~= height or wasCompact ~= compact then
            renderedWidth, renderedHeight, wasCompact = width, height, compact
            build(width, height, compact)
        end
    end

    root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    fit()

    return function()
        if controlView then
            controlView.more()
        end
    end
end

return Panel
