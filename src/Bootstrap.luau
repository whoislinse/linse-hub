local Bootstrap = {}
local guiName = "SuperExternalPaperDemo"

local function applyFonts(root, fonts)
    for _, child in ipairs(root:GetDescendants()) do
        local weight = child:GetAttribute("FontWeight")
        if weight then
            child.FontFace = fonts[weight]
            local bitmap = child:FindFirstChild("PaperText")
            if bitmap then
                bitmap:Destroy()
                child.TextTransparency = 0
            end
        end
    end
end

function Bootstrap.mount(modules, atlas, fontUri)
    local players = game:GetService("Players")
    local input = game:GetService("UserInputService")
    local localPlayer = players.LocalPlayer
    local playerGui = localPlayer and localPlayer:WaitForChild("PlayerGui", 10)
    if not playerGui then
        warn("Super External: PlayerGui indisponível.")
        return nil
    end

    local guiService = game:GetService("GuiService")

    local ctx = {
        art = modules.Assets.load(atlas),
        fixtures = modules.Fixtures,
        fonts = modules.Theme.fallbackFonts(),
        theme = modules.Theme,
        widgets = modules.Widgets,
        motion = modules.Motion.new(game:GetService("TweenService"), guiService),
        duration = modules.Motion,
        scale = 1,
        state = {search = "", query = "", toggles = {}, sliders = {Punch = 0, Run = 0}},
    }

    function ctx.cancelDrag()
        if ctx.drag then
            if ctx.drag.scroll and ctx.drag.scroll.Parent then
                ctx.drag.scroll.ScrollingEnabled = true
            end
            ctx.drag = nil
        end
    end

    local gui = Instance.new("ScreenGui")
    gui.Name = guiName
    gui:SetAttribute("PaperDemo", true)
    gui.ResetOnSpawn = false
    gui.DisplayOrder = 30
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
    local root = ctx.widgets.frame(gui, "SafeArea", 0, 0, 0, 0)
    root.Size = UDim2.fromScale(1, 1)
    local more = modules.Panel.mount(ctx, root, modules.Navigation, modules.Controls)

    local connections = {
        input.InputChanged:Connect(function(event)
            local drag = ctx.drag
            if drag and (event == drag.input or
                (drag.input.UserInputType == Enum.UserInputType.MouseButton1 and event.UserInputType == Enum.UserInputType.MouseMovement)) then
                drag.update(event.Position.X)
            end
        end),
        input.InputEnded:Connect(function(event)
            local drag = ctx.drag
            if drag and (event == drag.input or
                (drag.input.UserInputType == Enum.UserInputType.MouseButton1 and event.UserInputType == Enum.UserInputType.MouseButton1)) then
                drag.update(event.Position.X)
                ctx.cancelDrag()
            end
        end),
        input.InputBegan:Connect(function(event, processed)
            if not processed and event.KeyCode == Enum.KeyCode.H and not input:GetFocusedTextBox() then
                more()
            end
        end),
        input.WindowFocusReleased:Connect(ctx.cancelDrag),
        guiService:GetPropertyChangedSignal("ReducedMotionEnabled"):Connect(function()
            if guiService.ReducedMotionEnabled then
                ctx.motion.finishAll()
            end
        end),
    }

    local alive = true
    gui.Destroying:Connect(function()
        alive = false
        ctx.cancelDrag()
        ctx.motion.destroy()
        for _, connection in ipairs(connections) do
            connection:Disconnect()
        end
    end)

    for _, existing in ipairs(playerGui:GetChildren()) do
        if existing:IsA("ScreenGui") and existing.Name == guiName and existing:GetAttribute("PaperDemo") then
            existing:Destroy()
        end
    end
    gui.Parent = playerGui

    if fontUri and fontUri ~= "" then
        task.spawn(function()
            local fonts = modules.Theme.loadFonts(game:GetService("TextService"), fontUri)
            if fonts and alive and gui.Parent then
                ctx.fonts = fonts
                ctx.customFont = true
                applyFonts(gui, fonts)
            end
        end)
    end

    return gui
end

return Bootstrap
