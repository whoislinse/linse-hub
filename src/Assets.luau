local Assets = {}

local function register(atlas)
    if type(writefile) ~= "function" or type(getcustomasset) ~= "function" then
        return nil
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
        return image
    end
    return nil
end

function Assets.load(atlas)
    return {
        sprites = atlas.Paper.sprites,
        image = register(atlas.Paper),
        text = atlas.Text.sprites,
        textImage = register(atlas.Text),
        textScale = atlas.Text.scale,
    }
end

return Assets
