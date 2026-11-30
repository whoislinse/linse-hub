local Widgets = {}
local pixel = UDim2.fromOffset
local scale = UDim2.fromScale
local middle = Vector2.new(0.5, 0.5)
local zero = Vector2.zero

local function create(class, parent, properties)
    local object = Instance.new(class)
    for key, value in pairs(properties) do
        object[key] = value
    end
    object.Parent = parent
    return object
end

function Widgets.frame(parent, name, x, y, w, h, color)
    return create("Frame", parent, {
        Name = name,
        Position = pixel(x, y),
        Size = pixel(w, h),
        BorderSizePixel = 0,
        BackgroundColor3 = color or Color3.new(),
        BackgroundTransparency = color and 0 or 1,
    })
end

function Widgets.corner(parent, radius)
    return create("UICorner", parent, {CornerRadius = UDim.new(0, radius)})
end

function Widgets.stroke(parent, color, width)
    return create("UIStroke", parent, {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Color = color,
        Thickness = width or 1,
    })
end

function Widgets.gradient(parent, stops, rotation)
    local keys = {}
    for _, stop in ipairs(stops) do
        table.insert(keys, ColorSequenceKeypoint.new(stop[1], Color3.fromHex(stop[2])))
    end
    parent.BackgroundColor3 = Color3.new(1, 1, 1)
    return create("UIGradient", parent, {Color = ColorSequence.new(keys), Rotation = rotation})
end

function Widgets.surface(parent, name, x, y, w, h, color, radius, stops, angle)
    local frame = Widgets.frame(parent, name, x, y, w, h, color)
    if radius then
        Widgets.corner(frame, radius)
    end
    if stops then
        Widgets.gradient(frame, stops, angle)
    end
    return frame
end

function Widgets.button(parent, name, x, y, w, h)
    return create("TextButton", parent, {
        Name = name,
        Position = pixel(x, y),
        Size = pixel(w, h),
        Text = "",
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        BorderSizePixel = 0,
    })
end

function Widgets.hoverLayer(ctx, row, width, height, radius)
    local layer = Widgets.surface(row, "Hover", 0, 0, width, height, ctx.theme.Text, radius)
    layer.BackgroundTransparency = 1
    return layer
end

function Widgets.bindHover(ctx, hit, target, property, idle, highlighted)
    local hovered = false
    local selected = false
    local showing = false
    local function update()
        local visible = hovered or selected
        if showing ~= visible then
            showing = visible
            ctx.motion.play(target, ctx.duration.Hover, {[property] = visible and highlighted or idle})
        end
    end
    hit.MouseEnter:Connect(function()
        hovered = true
        update()
    end)
    hit.MouseLeave:Connect(function()
        hovered = false
        update()
    end)
    hit.SelectionGained:Connect(function()
        selected = true
        update()
    end)
    hit.SelectionLost:Connect(function()
        selected = false
        update()
    end)
end

local function textSprite(ctx, value, size, weight)
    if ctx.art.textImage and not ctx.customFont then
        return ctx.art.text[size .. ":" .. weight .. ":" .. value]
    end
    return nil
end

function Widgets.textWidth(ctx, value, size, weight, fallback)
    local sprite = textSprite(ctx, value, size, weight)
    return sprite and sprite[3] / ctx.art.textScale or fallback
end

function Widgets.text(ctx, parent, name, value, x, y, w, h, size, color, weight, align)
    weight = weight or 350
    local label = create("TextLabel", parent, {
        Name = name,
        Position = pixel(x, y),
        Size = pixel(w, h),
        Text = value,
        TextSize = size,
        FontFace = ctx.fonts[weight],
        TextColor3 = color or ctx.theme.Text,
        TextXAlignment = align or Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    })
    label:SetAttribute("FontWeight", weight)
    local sprite = textSprite(ctx, value, size, weight)
    local textScale = ctx.art.textScale
    if sprite and sprite[3] / textScale <= w then
        local width, height = sprite[3] / textScale, sprite[4] / textScale
        local offset = 0
        if align == Enum.TextXAlignment.Center then
            offset = (w - width) / 2
        elseif align == Enum.TextXAlignment.Right then
            offset = w - width
        end
        label.TextTransparency = 1
        local bitmap = create("ImageLabel", label, {
            Name = "PaperText",
            Position = UDim2.fromScale(offset / w, ((h - height) / 2 - 1) / h),
            Size = UDim2.fromScale(width / w, height / h),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Image = ctx.art.textImage,
            ImageColor3 = label.TextColor3,
            ImageRectOffset = Vector2.new(sprite[1], sprite[2]),
            ImageRectSize = Vector2.new(sprite[3], sprite[4]),
        })
        label:GetPropertyChangedSignal("TextColor3"):Connect(function()
            if bitmap.Parent then
                bitmap.ImageColor3 = label.TextColor3
            end
        end)
    end
    return label
end

function Widgets.textBox(ctx, parent, x, y, w, h)
    local box = create("TextBox", parent, {
        Name = "SearchInput",
        Position = pixel(x, y),
        Size = pixel(w, h),
        Text = "",
        PlaceholderText = "",
        ClearTextOnFocus = false,
        TextSize = 14,
        FontFace = ctx.fonts[350],
        TextColor3 = ctx.theme.Text,
        TextXAlignment = Enum.TextXAlignment.Center,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    })
    box:SetAttribute("FontWeight", 350)
    return box
end

function Widgets.image(ctx, parent, name, x, y, w, h, fallback, color)
    local sprite = ctx.art.sprites[name]
    if not ctx.art.image or not sprite then
        if fallback and fallback ~= "" then
            return Widgets.text(ctx, parent, name .. "Fallback", fallback, x, y, w, h, math.min(18, h), color, 600, Enum.TextXAlignment.Center)
        end
        return nil
    end

    return create("ImageLabel", parent, {
        Name = name,
        Position = pixel(math.round(x), math.round(y)),
        Size = pixel(w, h),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Image = ctx.art.image,
        ImageRectOffset = Vector2.new(sprite[1], sprite[2]),
        ImageRectSize = Vector2.new(sprite[3], sprite[4]),
        ResampleMode = Enum.ResamplerMode.Default,
    })
end

function Widgets.scroll(parent, name, x, y, w, h)
    return create("ScrollingFrame", parent, {
        Name = name,
        Position = pixel(x, y),
        Size = pixel(w, h),
        CanvasSize = UDim2.new(),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ScrollBarThickness = 0,
        ScrollBarImageTransparency = 1,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        VerticalScrollBarInset = Enum.ScrollBarInset.None,
        ElasticBehavior = Enum.ElasticBehavior.Never,
    })
end

function Widgets.rail(ctx, parent, name, scroll, x, y, w, h, fraction, startOffset)
    local rail = Widgets.surface(parent, name, x, y, w, h, ctx.theme.Rail, 3)
    local thumb = Widgets.surface(rail, "Thumb", 0, 0, w, 0, ctx.theme.RailThumb, 3)
    local function update()
        local viewport = scroll.AbsoluteWindowSize.Y
        local full = scroll.AbsoluteCanvasSize.Y
        local maxScroll = math.max(0, full - viewport)
        local thumbHeight = math.round(h * math.clamp(fraction or viewport / math.max(1, full), 0.12, 1))
        local start = (startOffset or 0) * ctx.scale
        local progress = maxScroll > start and math.clamp((scroll.CanvasPosition.Y - start) / (maxScroll - start), 0, 1) or 0
        thumb.Size = pixel(w, thumbHeight)
        thumb.Position = pixel(0, (h - thumbHeight) * progress)
        thumb.Visible = maxScroll > 0
    end
    scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(update)
    scroll:GetPropertyChangedSignal("AbsoluteCanvasSize"):Connect(update)
    scroll:GetPropertyChangedSignal("AbsoluteWindowSize"):Connect(update)
    update()
    return rail
end

function Widgets.slider(ctx, parent, x, y, w, value, changed)
    local hit = Widgets.button(parent, "Slider", x, y, w, 30)
    local track = Widgets.surface(hit, "Track", 5, 13, w - 10, 5, ctx.theme.Track, 3)
    Widgets.bindHover(ctx, hit, track, "BackgroundColor3", ctx.theme.Track, ctx.theme.Track:Lerp(ctx.theme.Text, 0.16))
    local fill = Widgets.surface(track, "Fill", 0, 0, 0, 5, ctx.theme.Accent, 3)
    local thumb = Widgets.surface(track, "Thumb", 0, 0, 10, 10, ctx.theme.Thumb, 5)
    thumb.AnchorPoint = middle
    Widgets.stroke(thumb, ctx.theme.Text, 2).BorderStrokePosition = Enum.BorderStrokePosition.Inner

    local function render(nextValue)
        value = math.clamp(nextValue, 0, 1)
        thumb.Position = UDim2.new(value, 2 - 4 * value, 0.5, 0)
        fill.Size = UDim2.new(value, 0, 1, 0)
        fill.Visible = value > 0
        hit:SetAttribute("Value", value)
        changed(value)
    end
    render(value)

    local function update(pointerX)
        if track.AbsoluteSize.X > 0 then
            render((pointerX - track.AbsolutePosition.X) / track.AbsoluteSize.X)
        end
    end

    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            if ctx.drag then
                return
            end
            local scroll = hit:FindFirstAncestorWhichIsA("ScrollingFrame")
            if scroll and input.UserInputType == Enum.UserInputType.Touch then
                scroll.ScrollingEnabled = false
            end
            ctx.drag = {input = input, update = update, scroll = scroll}
            update(input.Position.X)
        end
    end)
    hit.Activated:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.Gamepad1 then
            render(value >= 1 and 0 or math.min(1, value + 0.1))
        end
    end)
    return hit
end

function Widgets.toggle(ctx, parent, x, y, enabled)
    local base = Widgets.surface(parent, "Toggle", x, y, 31, 12, ctx.theme.ToggleTrack, 6)
    local edge = Widgets.stroke(base, ctx.theme.ToggleEdge)
    local knob = Widgets.surface(base, "Thumb", -1, -1, 13, 13, ctx.theme.Thumb, 7)
    Widgets.stroke(knob, ctx.theme.Text, 2).BorderStrokePosition = Enum.BorderStrokePosition.Inner
    local function show(value, seconds)
        base:SetAttribute("Enabled", value)
        ctx.motion.play(base, seconds, {BackgroundColor3 = value and ctx.theme.Accent or ctx.theme.ToggleTrack})
        ctx.motion.play(edge, seconds, {Color = value and ctx.theme.AccentText or ctx.theme.ToggleEdge})
        ctx.motion.play(knob, seconds, {Position = pixel(value and 19 or -1, -1)})
    end
    show(enabled, 0)
    return function(value)
        show(value, ctx.duration.Toggle)
    end
end

function Widgets.resetScroll(scroll)
    scroll.CanvasPosition = zero
end

return Widgets
