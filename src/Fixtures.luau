local Fixtures = {
    Navigation = {
        {label = "Jogador", items = {{"Você", "Self"}, {"Jogadores", "Players"}}},
        {label = "Veículo", items = {{"Atual", "CurrentVehicle"}, {"Veículos", "Vehicles"}}},
        {label = "Combate", items = {{"Mira", "Aim"}, {"Armas", "Weapons"}}},
        {label = "Outros", items = {{"Diversos", "Misc"}, {"Recursos (103)", "Resources"}, {"Statebags (746)", "Statebags"}, {"Lua Executor", "Executor"}}},
    },
    Primary = {
        {id = "Revive", label = "Reviver Imediatamente", value = "198", icon = "Revive"},
        {id = "Armor", label = "Colete Máximo", value = "0", icon = "Armor"},
        {id = "Punch", label = "Força do Soco", slider = true, warning = true, icon = "Punch"},
        {id = "Run", label = "Corrida", slider = true, icon = "Run"},
    },
    Toggles = {
        {label = "Soco Rápido", icon = "FastPunch"},
        {label = "Sem Cair", icon = "NoFall"},
        {label = "Sem Colisão", icon = "NoCollision"},
        {label = "Sem Estamina", icon = "Stamina"},
        {label = "Invisível", icon = "Invisible"},
        {label = "À Prova d’Água", icon = "Water"},
        {label = "Deus", icon = "God"},
        {label = "NoClip", icon = "Noclip"},
        {label = "Freecam", icon = "Freecam"},
        {label = "Oxigênio Inf.", icon = "Oxygen"},
        {label = "Rolamento Inf.", icon = "Roll"},
        {label = "Sessão Solo", icon = "Solo"},
    },
    Shortcuts = {
        {label = "Teleportar pro Waypoint", icon = "Waypoint"},
        {label = "Teleportar pro final da Rota", icon = "Route"},
    },
    Destinations = {
        {label = "Maze Bank", icon = "Maze", coordinates = "-261, -1874, 26"},
        {label = "Airport", icon = "Airport", coordinates = "-1004, -2977, 14"},
        {label = "Pier", icon = "Pier", coordinates = "-1610, -960, 13"},
    },
}

local accents = {
    ["À"] = "a", ["Á"] = "a", ["Â"] = "a", ["Ã"] = "a",
    ["à"] = "a", ["á"] = "a", ["â"] = "a", ["ã"] = "a",
    ["É"] = "e", ["Ê"] = "e", ["é"] = "e", ["ê"] = "e",
    ["Í"] = "i", ["í"] = "i",
    ["Ó"] = "o", ["Ô"] = "o", ["Õ"] = "o",
    ["ó"] = "o", ["ô"] = "o", ["õ"] = "o",
    ["Ú"] = "u", ["Ü"] = "u", ["ú"] = "u", ["ü"] = "u",
    ["Ç"] = "c", ["ç"] = "c",
}

function Fixtures.fold(value)
    local characters = {}
    for _, codepoint in utf8.codes(value) do
        if codepoint < 0x300 or codepoint > 0x36F then
            local character = utf8.char(codepoint)
            table.insert(characters, accents[character] or string.lower(character))
        end
    end
    return table.concat(characters)
end

function Fixtures.matches(value, query)
    return query == "" or string.find(Fixtures.fold(value), query, 1, true) ~= nil
end

return Fixtures
