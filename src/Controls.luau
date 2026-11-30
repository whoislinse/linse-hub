local Controls = {}
local pixel = UDim2.fromOffset

function Controls.build(ctx, parent, width, height, compact)
    local w = ctx.widgets
    local t = ctx.theme
    local fixtures = ctx.fixtures
    local scroll = w.scroll(parent, "MainScroll", 0, 0, width - 14, height)
    local railFraction
    if not compact then
        railFraction = 327 / 639
    end
    w.rail(ctx, parent, "MainRail", scroll, width - 10, 4, 5, height - 9, railFraction)
    local gutter = compact and 12 or 24
    local contentWidth = compact and width - 14 - 2 * gutter or 593
    local rowHeight = compact and 42 or 38
    local columnGap = 7
    local colWidth = compact and contentWidth or (contentWidth - columnGap) / 2
    local center = Enum.TextXAlignment.Center
    local right = Enum.TextXAlignment.Right

    local tooltipWidth = math.min(width - 20, 385)
    local tooltipHeight = compact and 40 or 28
    local tooltip = w.surface(parent, "ArmorTooltip", 0, 0, tooltipWidth, tooltipHeight, t.Tooltip, 4)
    tooltip.Visible = false
    w.stroke(tooltip, Color3.fromHex("252324"))
    local hint = w.text(ctx, tooltip, "Hint", "", 7, 0, tooltipWidth - 14, tooltipHeight, 13)
    hint.TextWrapped = compact
    hint.RichText = true
    local preview
    if not compact then
        preview = w.frame(tooltip, "Preview", 0, 0, tooltipWidth, tooltipHeight)
        w.text(ctx, preview, "Prompt", "Pressione", 7, 0, 61, 28, 13)
        local key = w.surface(preview, "Keycap", 70, 6, 15, 15, t.Text, 2)
        w.text(ctx, key, "Key", "H", 0, 0, 15, 15, 12, t.Canvas, 700, center)
        w.text(ctx, preview, "Instruction", "para ver mais informações de", 89, 0, 177, 28, 13)
        w.image(ctx, preview, "TooltipArmor", 268, 5, 17, 18, "·", t.Text)
        w.text(ctx, preview, "ControlName", "Colete Máximo", 289, 0, 90, 28, 13)
    end
    local body = nil
    local armor = nil
    local armorActive = false
    local expanded = false

    local function hideTooltip()
        ctx.motion.cancel(tooltip)
        tooltip.Visible = false
        armorActive = false
        expanded = false
    end

    local function showTooltip()
        if not armor or not armorActive or ctx.navigationOpen then
            return
        end
        local scale = ctx.scale
        local y = (armor.AbsolutePosition.Y - scroll.AbsolutePosition.Y) / scale
        if y < 0 or y + rowHeight > height then
            hideTooltip()
            return
        end
        local x = compact and 9 or width - tooltipWidth - 15
        local top = math.clamp(y + rowHeight - 2, 0, height - tooltipHeight)
        hint.Visible = compact or expanded
        if preview then
            preview.Visible = not expanded
        end
        hint.Text = expanded and "Colete Máximo • Valor de demonstração: 0"
            or 'Pressione <font color="#E8E2DF"><b>H</b></font> para ver mais informações de <b>Colete Máximo</b>'
        if not tooltip.Visible then
            tooltip.Position = pixel(x, math.max(0, top - 4))
            tooltip.Visible = true
            ctx.motion.play(tooltip, ctx.duration.Tooltip, {Position = pixel(x, top)})
        end
    end

    scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(hideTooltip)

    local function primary(entry, y)
        local gradient = entry.warning and t.WarningStops or t.RowStops
        local row = w.surface(body, entry.id, gutter, y, contentWidth, rowHeight, t.Control, 5, gradient, entry.warning and 0 or 90)
        local hover
        if entry.id == "Armor" then
            hover = w.hoverLayer(ctx, row, contentWidth, rowHeight, 5)
        end
        local sliderWidth = compact and math.floor(contentWidth * 0.43) or 284
        local labelWidth = entry.slider and contentWidth - sliderWidth - 52 or contentWidth - 107
        w.image(ctx, row, entry.icon, 7, (rowHeight - 25) / 2, 26, 25, "·", t.Text)
        w.text(ctx, row, "Label", entry.label, 39, 0, labelWidth, rowHeight, 15, entry.warning and t.Text or t.Muted)
        if entry.slider then
            w.slider(ctx, row, contentWidth - sliderWidth - 8, (rowHeight - 30) / 2, sliderWidth, ctx.state.sliders[entry.id], function(value)
                ctx.state.sliders[entry.id] = value
            end)
        else
            w.text(ctx, row, "Value", entry.value, contentWidth - 63, 0, 50, rowHeight, 14, t.AccentText, 600, right)
        end
        if entry.warning then
            w.image(ctx, row, "Warning", -5, -5, 16, 16, "!", Color3.fromHex("A2525B"))
        end
        if entry.id == "Armor" then
            armor = row
            local hit = w.button(row, "ArmorInfo", 0, 0, contentWidth, rowHeight)
            w.bindHover(ctx, hit, hover, "BackgroundTransparency", 1, 0.94)
            local function open()
                armorActive = true
                showTooltip()
            end
            hit.MouseEnter:Connect(open)
            hit.MouseLeave:Connect(hideTooltip)
            hit.SelectionGained:Connect(open)
            hit.SelectionLost:Connect(hideTooltip)
            hit.Activated:Connect(function(input)
                if input.UserInputType ~= Enum.UserInputType.MouseButton1 then
                    if tooltip.Visible then
                        hideTooltip()
                    else
                        open()
                    end
                end
            end)
        end
    end

    local function toggle(entry, x, y)
        local row = w.surface(body, entry.icon, x, y, colWidth, rowHeight, t.Control, 5, t.RowStops, 90)
        local hover = w.hoverLayer(ctx, row, colWidth, rowHeight, 5)
        w.image(ctx, row, entry.icon, 10, (rowHeight - 29) / 2, 30, 29, "·", t.Text)
        w.text(ctx, row, "Label", entry.label, 45, 0, colWidth - 103, rowHeight, 15, t.Muted)
        local show = w.toggle(ctx, row, colWidth - 47, (rowHeight - 12) / 2, ctx.state.toggles[entry.icon] == true)
        local hit = w.button(row, "ToggleInput", 0, 0, colWidth, rowHeight)
        w.bindHover(ctx, hit, hover, "BackgroundTransparency", 1, 0.94)
        hit.Activated:Connect(function()
            local nextValue = not ctx.state.toggles[entry.icon]
            ctx.state.toggles[entry.icon] = nextValue
            show(nextValue)
        end)
    end

    local function teleport(y, query, locations, shortcuts)
        local section = w.frame(body, "Teleport", gutter, y, contentWidth, 0)
        local ruleWidth = math.floor((contentWidth - 107) / 2)
        local lineColor = Color3.fromHex("E27933")
        local left = w.frame(section, "LeftRule", 0, 13, ruleWidth, 1, lineColor)
        local rightRule = w.frame(section, "RightRule", contentWidth - ruleWidth, 13, ruleWidth, 1, lineColor)
        local leftFade = Instance.new("UIGradient")
        local rightFade = Instance.new("UIGradient")
        leftFade.Transparency = NumberSequence.new(1, 0.25)
        rightFade.Transparency = NumberSequence.new(0.25, 1)
        leftFade.Parent = left
        rightFade.Parent = rightRule
        w.stroke(w.surface(section, "LeftDot", ruleWidth - 4, 10, 7, 7, t.Canvas, 4), t.AccentText)
        w.stroke(w.surface(section, "RightDot", contentWidth - ruleWidth - 3, 10, 7, 7, t.Canvas, 4), t.AccentText)
        w.text(ctx, section, "Heading", "Teleporte", ruleWidth, 0, contentWidth - 2 * ruleWidth, 27, 15, t.AccentText, 400, center)

        local offset = 35
        if #shortcuts > 0 then
            for i, entry in ipairs(shortcuts) do
                local x = compact and 0 or (i - 1) * (colWidth + columnGap)
                local top = compact and offset + (i - 1) * 31 or offset
                local chip = w.surface(section, entry.icon, x, top, colWidth, 26, Color3.fromHex("19110E"), 4)
                w.stroke(chip, Color3.fromHex("2D2018"))
                w.image(ctx, chip, entry.icon, 8, 4, 19, 19, "·", t.Muted)
                w.text(ctx, chip, "Label", entry.label, 33, 0, colWidth - 38, 26, 14, Color3.fromHex("877B76"))
            end
            offset += compact and (#shortcuts * 31 + 3) or 34
        end

        if #locations > 0 then
            local border = w.surface(section, "DestinationPanel", 0, offset, contentWidth, 104, Color3.fromHex("1D100A"), 5)
            local listWidth = contentWidth - 24
            local list = w.scroll(border, "DestinationScroll", 9, 0, listWidth, 104)
            local referenceOffset = query == "" and not compact and 12 or 0
            list.CanvasSize = pixel(0, #locations * 38 - 4 + referenceOffset)
            if referenceOffset > 0 then
                task.defer(function()
                    if list.Parent then
                        list.CanvasPosition = Vector2.new(0, referenceOffset * ctx.scale)
                    end
                end)
            end
            w.rail(ctx, border, "DestinationRail", list, contentWidth - 12, 2, 6, 99, 0.66, referenceOffset)
            local selectedLabel = nil

            for i, entry in ipairs(locations) do
                local row = w.surface(list, entry.icon, 0, (i - 1) * 38, listWidth, 34, t.Control, 4, t.DestinationStops, 90)
                local hover = w.hoverLayer(ctx, row, listWidth, 34, 4)
                w.image(ctx, row, entry.icon, 5, 5, 24, 24, "·", t.Muted)
                local coordinatesWidth = compact and 119 or 150
                local label = w.text(ctx, row, "Label", entry.label, 35, 0, listWidth - coordinatesWidth - 48, 34, 15, t.Muted)
                w.text(ctx, row, "Coordinates", entry.coordinates, listWidth - coordinatesWidth - 9, 0, coordinatesWidth, 34, compact and 12 or 14, t.Muted, 400, right)
                if ctx.state.destination == entry.icon then
                    label.TextColor3 = t.AccentText
                    selectedLabel = label
                end
                local hit = w.button(row, "ChooseDestination", 0, 0, listWidth, 34)
                w.bindHover(ctx, hit, hover, "BackgroundTransparency", 1, 0.94)
                hit.Activated:Connect(function()
                    if selectedLabel then
                        selectedLabel.TextColor3 = t.Muted
                    end
                    ctx.state.destination = entry.icon
                    label.TextColor3 = t.AccentText
                    selectedLabel = label
                end)
            end
            if query == "" then
                local fade = w.frame(border, "BottomFade", 9, 70, listWidth, 34, t.Canvas)
                local gradient = Instance.new("UIGradient")
                gradient.Rotation = 90
                gradient.Transparency = NumberSequence.new(1, 0.12)
                gradient.Parent = fade
            end
            offset += 104
        end
        section.Size = pixel(contentWidth, offset)
        return offset
    end

    local function render(query, reset)
        ctx.cancelDrag()
        hideTooltip()
        armor = nil
        if body then
            body:Destroy()
        end
        if reset then
            w.resetScroll(scroll)
        end
        body = w.frame(scroll, "Rows", 0, 0, width - 14, 0)

        local y = compact and 14 or 34
        local start = y
        for _, entry in ipairs(fixtures.Primary) do
            if fixtures.matches(entry.label, query) then
                primary(entry, y)
                y += rowHeight + 4
            end
        end

        local count = 0
        local columns = compact and 1 or 2
        for _, entry in ipairs(fixtures.Toggles) do
            if fixtures.matches(entry.label, query) then
                local x = gutter + count % columns * (colWidth + columnGap)
                toggle(entry, x, y + math.floor(count / columns) * (rowHeight + 5))
                count += 1
            end
        end
        if count > 0 then
            y += math.ceil(count / columns) * (rowHeight + 5) + 8
        end

        local locations = {}
        local shortcuts = {}
        local sectionMatch = fixtures.matches("Teleporte", query)
        for _, entry in ipairs(fixtures.Destinations) do
            if sectionMatch or fixtures.matches(entry.label .. " " .. entry.coordinates, query) then
                table.insert(locations, entry)
            end
        end
        for _, entry in ipairs(fixtures.Shortcuts) do
            if sectionMatch or fixtures.matches(entry.label, query) then
                table.insert(shortcuts, entry)
            end
        end
        if #locations > 0 or #shortcuts > 0 then
            y += teleport(y, query, locations, shortcuts)
        elseif y == start then
            w.text(ctx, body, "EmptyResults", "Nenhum resultado", gutter, y, contentWidth, 38, 15, t.Muted, 400, center)
            y += 38
        end
        body.Size = pixel(width - 14, y)
        scroll.CanvasSize = pixel(0, y + 24)
    end

    local function more()
        if tooltip.Visible then
            expanded = not expanded
            showTooltip()
        end
    end

    return {render = render, more = more, hideTooltip = hideTooltip}
end

return Controls
