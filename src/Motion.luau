local Motion = {
    Hover = 0.10,
    Toggle = 0.14,
    Tooltip = 0.09,
    Drawer = 0.16,
}

function Motion.new(tweenService, guiService)
    local active = {}
    local motion = {}

    local function clear(target)
        local entry = active[target]
        if entry then
            active[target] = nil
            entry.completed:Disconnect()
            entry.destroying:Disconnect()
        end
        return entry
    end

    local function apply(target, goal, finished)
        for property, value in pairs(goal) do
            target[property] = value
        end
        if finished then
            finished()
        end
    end

    function motion.cancel(target)
        local entry = clear(target)
        if entry then
            entry.tween:Cancel()
            entry.tween:Destroy()
        end
    end

    function motion.play(target, seconds, goal, finished)
        motion.cancel(target)
        if guiService.ReducedMotionEnabled or seconds == 0 then
            apply(target, goal, finished)
            return
        end

        local tween = tweenService:Create(target, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
        local entry = {tween = tween, goal = goal, finished = finished}
        active[target] = entry
        entry.completed = tween.Completed:Connect(function(status)
            if active[target] == entry then
                clear(target)
                tween:Destroy()
                if status == Enum.PlaybackState.Completed and finished then
                    finished()
                end
            end
        end)
        entry.destroying = target.Destroying:Connect(function()
            motion.cancel(target)
        end)
        tween:Play()
    end

    function motion.finishAll()
        for target, entry in pairs(table.clone(active)) do
            motion.cancel(target)
            if target.Parent then
                apply(target, entry.goal, entry.finished)
            end
        end
    end

    function motion.destroy()
        for target in pairs(table.clone(active)) do
            motion.cancel(target)
        end
    end

    return motion
end

return Motion
