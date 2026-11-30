local Assets = {}

function Assets.load(atlas)
    local render = {sprites = atlas.sprites}
    if type(writefile) ~= "function" or type(getcustomasset) ~= "function" or not atlas.bytes then
        return render
    end

    local path = "super-external-gui/" .. atlas.filename
    local success, image = pcall(function()
        local installed = type(isfile) == "function" and isfile(path)
        if not installed then
            writefile(path, atlas.bytes)
        end
        return getcustomasset(path)
    end)
    if success and type(image) == "string" and image ~= "" then
        render.image = image
    end
    return render
end

return Assets
