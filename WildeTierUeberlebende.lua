--[[
    Wilde Tier Überlebende — Script-Basis
    Version: 0.14.0
    Zielumgebung: Roblox Luau (Executor)

    Aufbau:
      1. Services & Konfiguration
      2. Zustand & Modul-Registry
      3. Hilfsfunktionen (Utils)
      4. GUI-Grundgerüst
      5. Initialisierung & öffentliche API

    Enthalten: Grundstruktur, GUI im dunklen Violett-Krallen-Stil (Logo, Icon-Tabs,
    Status-Pill, Pfoten-Wasserzeichen), Intro- und Klick-Animationen, ESP-Modul
    (Box, Name, Distanz, einstellbare Reichweite, schaltbare Lebensanzeige und
    Tierart-Anzeige als Unterpunkte), Spieler-Modul (unendliche Ausdauer mit
    automatischer Ausdauer-Erkennung, Ausdauer-Regeneration mit einstellbarem
    Faktor von 1x bis 5x sowie eigenstaendige Lebensregeneration mit eigenem
    Schalter und eigenem Faktor von 1x bis 5x) sowie
    Kampf-Modul (Auto-Attack
    ueber WolfActions/Bite mit frei belegbarer An/Aus-Taste und Auto-Lunge
    ueber die F-Faehigkeit).
    Logo und Pfote werden aus der Referenzgrafik als eingebettete PNG-Assets geladen
    (writefile/getcustomasset) und fallen bei fehlender Executor-Unterstuetzung auf
    gezeichnete Varianten zurueck.
    Key-System: Key-Eingabe im WTÜ-Design vor dem Hauptfenster. 40 generierte Keys
    aus dem Ordner "keys" (1, 7, 15 und 30 Tage, je 10 Stück), Gueltigkeit ab der
    ersten Aktivierung inkl. Roblox-Name des Erstnutzers, gespeichert in
    WTU_keydata.txt bzw. getgenv.
    Weitere Spielmechanik-Module folgen auf deine Anweisung.
]]

--==============================================================
-- 1) SERVICES & KONFIGURATION
--==============================================================
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer

local CONFIG = {
    name = "Wilde Tier Überlebende",
    short_name = "WTU",
    version = "0.14.0",
    gui_name = "WTU_MainUI",

    -- Farbpalette (dunkles Violett/Schwarz-Thema mit lilafarbenem Akzent)
    accent = Color3.fromRGB(166, 98, 255),
    accent_dark = Color3.fromRGB(98, 36, 220),
    accent_deep = Color3.fromRGB(52, 22, 124),
    danger = Color3.fromRGB(224, 82, 112),
    background = Color3.fromRGB(8, 7, 13),
    background_top = Color3.fromRGB(21, 12, 44),
    panel = Color3.fromRGB(15, 13, 25),
    panel_light = Color3.fromRGB(28, 23, 48),
    panel_border = Color3.fromRGB(48, 38, 86),
    content_bg = Color3.fromRGB(9, 8, 17),
    window_border = Color3.fromRGB(112, 66, 206),
    tab_active_left = Color3.fromRGB(88, 22, 214),
    tab_active_right = Color3.fromRGB(36, 16, 80),
    text = Color3.fromRGB(238, 234, 252),
    text_soft = Color3.fromRGB(206, 198, 232),
    text_muted = Color3.fromRGB(154, 144, 196),
    icon_muted = Color3.fromRGB(154, 140, 196),
    claw_color = Color3.fromRGB(48, 24, 102),
    streak_color = Color3.fromRGB(74, 42, 150),
    paw_color = Color3.fromRGB(24, 21, 44),

    toggle_key = Enum.KeyCode.RightShift,

    animations = {
        enabled = true,
        press_scale = 0.9,
        press_down_time = 0.06,
        press_up_time = 0.2,
        intro_scale = 0.86,
        intro_duration = 0.6,
        intro_hold = 0.85,
        intro_fade = 0.35,
        page_slide = 14,
        page_slide_time = 0.22,
    },

    esp = {
        default_enabled = false,
        default_distance = 500,
        min_distance = 50,
        max_distance = 3000,
        distance_step = 50,
        default_show_health = true,
        default_show_animal = true,
        box_color = Color3.fromRGB(166, 98, 255),
        box_thickness = 1.4,
        health_high_color = Color3.fromRGB(124, 214, 138),
        health_mid_color = Color3.fromRGB(214, 176, 78),
        health_low_color = Color3.fromRGB(224, 82, 96),
        health_bg_color = Color3.fromRGB(8, 7, 13),
        animal_color = Color3.fromRGB(204, 180, 255),
    },

    player = {
        default_infinite_stamina = false,
        stamina_fallback = 100,
        stamina_event_add = 10,
        stamina_event_interval = 0.1,
        stamina_event_enabled = true,
        base_speed_fallback = 16,
        sprint_speed_multiplier = 1.5,
        min_walk_speed = 4,
        max_walk_speed = 160,
        sprint_key = Enum.KeyCode.LeftShift,
        default_fast_regen = false,
        default_regen_multiplier = 1,
        min_regen_multiplier = 1,
        max_regen_multiplier = 5,
        regen_multiplier_step = 1,
        regen_fallback_rate = 0.1,
        regen_hold_time = 0.15,
        regen_scan_interval = 2,
        default_life_regen = false,
        default_life_regen_multiplier = 1,
        min_life_regen_multiplier = 1,
        max_life_regen_multiplier = 5,
        life_regen_multiplier_step = 1,
        -- Anteil der maximalen Lebenspunkte pro Sekunde bei 1x (0.1 = 10 %/s).
        life_regen_base_rate = 0.1,
    },

    combat = {
        default_auto_attack = false,
        auto_attack_key = Enum.KeyCode.T,
        default_auto_attack_key = Enum.KeyCode.T,
        default_auto_lunge = false,
        default_target_players = false,
        default_release_low_hp = true,
        default_range = 18,
        min_range = 6,
        max_range = 60,
        range_step = 2,
        bite_fallback_cooldown = 0.7,
        bite_hit_delay = 0.27,
        lunge_min_growth = 34,
        lunge_retry_interval = 2.5,
        lunge_release_retry = 4.0,
        lunge_prompt_scan_interval = 0.1,
        target_scan_interval = 0.1,
        bite_cooldown_cache_ttl = 1.0,
        prompt_idle_scan_interval = 0.5,
        prompt_refresh_interval = 1.0,
        kill_pause = 0.45,
        latch_dead_release_delay = 0.3,
        dead_latch_retry = 0.7,
        low_hp_release_ratio = 0.25,
        low_hp_resume_ratio = 0.30,
        ability_key = Enum.KeyCode.F,
        ability_key_hold = 0.06,
    },

    window_size = Vector2.new(720, 600),
    title_height = 72,
    sidebar_width = 220,
}

--==============================================================
-- 2) ZUSTAND & MODUL-REGISTRY
--==============================================================
local State = {
    gui = nil,
    window = nil,
    body = nil,
    status_dot = nil,
    status_halo = nil,
    status_label = nil,
    start_status_value = nil,
    tabs_container = nil,
    content_container = nil,
    minimize_button = nil,
    reopen_button = nil,
    esp_gui = nil,
    esp_connection = nil,
    stamina_connection = nil,
    stamina_speed_connection = nil,
    stamina_regen_connection = nil,
    combat_connection = nil,
    healing_connection = nil,

    visible = true,
    minimized = false,
    active_tab = nil,
    tabs = {},
    connections = {},
    size_tween = nil,
    window_scale = nil,
    intro_played = false,
    intro_overlay = nil,
    intro_tween = nil,
}

local Modules = {}

--- Registriert ein späteres Erweiterungsmodul (noch ohne Spielmechanik).
function Modules.register(module_table)
    if type(module_table) ~= "table" or type(module_table.name) ~= "string" then
        warn(string.format("[%s] Modul-Registrierung fehlgeschlagen: gueltiger Name fehlt.", CONFIG.short_name))
        return false
    end
    if Modules[module_table.name] ~= nil then
        warn(string.format("[%s] Modul '%s' ist bereits registriert.", CONFIG.short_name, module_table.name))
        return false
    end
    Modules[module_table.name] = module_table
    return true
end

--==============================================================
-- 3) HILFSFUNKTIONEN (UTILS)
--==============================================================
local Utils = {}

local function get_shared_env()
    if type(getgenv) == "function" then
        local ok, env = pcall(getgenv)
        if ok and type(env) == "table" then
            return env
        end
    end
    return _G
end

local shared_env = get_shared_env()

--- Erstellt eine Instanz; "Parent" wird immer zuletzt gesetzt.
function Utils.create(class_name, properties, children)
    local instance = Instance.new(class_name)
    local parent = nil

    if properties then
        for property, value in pairs(properties) do
            if property == "Parent" then
                parent = value
            else
                instance[property] = value
            end
        end
    end

    if children then
        for _, child in ipairs(children) do
            if child then
                child.Parent = instance
            end
        end
    end

    if parent then
        instance.Parent = parent
    end

    return instance
end

--- Verbindet ein Event mit Fehlerbehandlung und merkt sich die Verbindung.
function Utils.connect(signal, callback)
    local connection = signal:Connect(function(...)
        local ok, err = pcall(callback, ...)
        if not ok then
            warn(string.format("[%s] Event-Fehler: %s", CONFIG.short_name, tostring(err)))
        end
    end)
    table.insert(State.connections, connection)
    return connection
end

function Utils.disconnect_all()
    for _, connection in ipairs(State.connections) do
        pcall(function()
            connection:Disconnect()
        end)
    end
    table.clear(State.connections)
end

function Utils.disconnect(connection)
    if not connection then
        return
    end
    pcall(function()
        connection:Disconnect()
    end)
    local index = table.find(State.connections, connection)
    if index then
        table.remove(State.connections, index)
    end
end

function Utils.new_tween(instance, duration, goal, style, direction)
    local info = TweenInfo.new(
        duration,
        style or Enum.EasingStyle.Quad,
        direction or Enum.EasingDirection.Out
    )
    return TweenService:Create(instance, info, goal)
end

function Utils.tween(instance, duration, goal, style, direction)
    local tween = Utils.new_tween(instance, duration, goal, style, direction)
    tween:Play()
    return tween
end

--- Zeitquelle der Module (in Tests austauschbar).
Utils.clock = function()
    return os.clock()
end

function Utils.now()
    return Utils.clock()
end

function Utils.corner(parent, radius)
    return Utils.create("UICorner", {
        CornerRadius = UDim.new(0, radius or 8),
        Parent = parent,
    })
end

function Utils.stroke(parent, color, transparency, thickness)
    return Utils.create("UIStroke", {
        Color = color or CONFIG.panel_light,
        Transparency = transparency or 0.4,
        Thickness = thickness or 1,
        Parent = parent,
    })
end

function Utils.pad(parent, top, right, bottom, left)
    top = top or 0
    right = right or top
    bottom = bottom or top
    left = left or right

    return Utils.create("UIPadding", {
        PaddingTop = UDim.new(0, top),
        PaddingRight = UDim.new(0, right),
        PaddingBottom = UDim.new(0, bottom),
        PaddingLeft = UDim.new(0, left),
        Parent = parent,
    })
end

--- Liefert mögliche GUI-Parents in absteigender Priorität.
local function get_gui_parents()
    local parents = {}

    local function add(candidate)
        if typeof(candidate) == "Instance" and not table.find(parents, candidate) then
            table.insert(parents, candidate)
        end
    end

    if type(gethui) == "function" then
        local ok, result = pcall(gethui)
        if ok then
            add(result)
        end
    end

    local ok_core, core_gui = pcall(function()
        return game:GetService("CoreGui")
    end)
    if ok_core then
        add(core_gui)
    end

    if LocalPlayer then
        local ok_player, player_gui = pcall(function()
            return LocalPlayer:FindFirstChild("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 5)
        end)
        if ok_player then
            add(player_gui)
        end
    end

    return parents
end

--- Optionaler Schutz durch Executor-Funktionen (falls vorhanden).
local function apply_gui_protection(gui)
    if type(syn) == "table" and type(syn.protect_gui) == "function" then
        pcall(syn.protect_gui, gui)
    elseif type(protect_gui) == "function" then
        pcall(protect_gui, gui)
    end
end

--==============================================================
-- 3.1) EINGEBETTETE UI-ASSETS (AUS DER REFERENZVORLAGE)
--==============================================================
-- Logo und Pfote stammen aus der Referenzgrafik. Die PNG-Daten liegen als
-- Base64 im Script und werden ueber writefile + getcustomasset (oder
-- getsynasset) als lokale Assets bereitgestellt. Fehlen diese
-- Executor-Funktionen, greifen die gezeichneten Varianten in
-- create_logo_mark und create_content_decor.

local ASSET_LOGO_B64 = [==[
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
SUVORK5CYII=
]==]

local ASSET_PAW_B64 = [==[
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
]==]

local B64_LOOKUP = {}
do
    local alphabet = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    for index = 1, #alphabet do
        B64_LOOKUP[string.byte(alphabet, index)] = index - 1
    end
end

--- Dekodiert Base64 (Zeilenumbrueche und Whitespace werden ignoriert).
local function decode_base64(encoded)
    local output = {}
    local buffer = 0
    local bits = 0

    for index = 1, #encoded do
        local byte = string.byte(encoded, index)
        if byte == 61 then
            break
        end
        local value = B64_LOOKUP[byte]
        if value then
            buffer = buffer * 64 + value
            bits += 6
            if bits >= 8 then
                bits -= 8
                local divisor = 2 ^ bits
                local char_code = math.floor(buffer / divisor)
                buffer -= char_code * divisor
                output[#output + 1] = string.char(char_code)
            end
        end
    end

    return table.concat(output)
end

local AssetCache = {
    uris = {},
    files = {},
}

local function cleanup_asset_files()
    if type(delfile) ~= "function" then
        return
    end
    for _, file_name in ipairs(AssetCache.files) do
        pcall(delfile, file_name)
    end
    table.clear(AssetCache.files)
    table.clear(AssetCache.uris)
end

local function load_embedded_asset(key, file_name, encoded)
    if AssetCache.uris[key] ~= nil then
        return AssetCache.uris[key] or nil
    end
    AssetCache.uris[key] = false

    local writer = writefile
    local getter = nil
    if type(getcustomasset) == "function" then
        getter = getcustomasset
    elseif type(getsynasset) == "function" then
        getter = getsynasset
    end
    if type(writer) ~= "function" or not getter then
        return nil
    end

    local ok_write = pcall(writer, file_name, decode_base64(encoded))
    if not ok_write then
        return nil
    end
    table.insert(AssetCache.files, file_name)

    local function resolve(path)
        local ok, uri = pcall(getter, path)
        if ok and uri ~= nil and uri ~= false and not (type(uri) == "string" and uri == "") then
            return uri
        end
        return nil
    end

    local uri = resolve(file_name)
    if not uri and type(getworkspacefolder) == "function" then
        local ok_folder, folder = pcall(getworkspacefolder)
        if ok_folder and type(folder) == "string" and folder ~= "" then
            local separator = folder:find("\\", 1, true) and "\\" or "/"
            uri = resolve(folder .. separator .. file_name)
        end
    end

    if uri then
        AssetCache.uris[key] = uri
        return uri
    end
    return nil
end

local function get_asset_uri(key)
    if key == "logo" then
        return load_embedded_asset("logo", "wtu_logo_asset.png", ASSET_LOGO_B64)
    elseif key == "paw" then
        return load_embedded_asset("paw", "wtu_paw_asset.png", ASSET_PAW_B64)
    end
    return nil
end

--==============================================================
-- 4) GUI-GRUNDGERÜST
--==============================================================
local GUI = {}

-- ---------- Animations-Helfer ----------
local press_states = setmetatable({}, { __mode = "k" })
local knob_tweens = setmetatable({}, { __mode = "k" })
local page_tweens = setmetatable({}, { __mode = "k" })

local function get_motion_scale(instance)
    local existing = instance:FindFirstChild("MotionScale")
    if existing and existing:IsA("UIScale") then
        return existing
    end
    return Utils.create("UIScale", {
        Name = "MotionScale",
        Scale = 1,
        Parent = instance,
    })
end

function GUI.animate_press(button)
    if not button or not CONFIG.animations.enabled then
        return nil
    end

    local scale = get_motion_scale(button)
    local previous = press_states[button]
    if previous then
        if previous.down then
            pcall(function()
                previous.down:Cancel()
            end)
        end
        if previous.up then
            pcall(function()
                previous.up:Cancel()
            end)
        end
    end

    local state = { down = nil, up = nil }
    press_states[button] = state
    local cfg = CONFIG.animations
    scale.Scale = 1

    local down = Utils.new_tween(
        scale,
        cfg.press_down_time,
        { Scale = cfg.press_scale },
        Enum.EasingStyle.Quad,
        Enum.EasingDirection.Out
    )
    state.down = down
    down.Completed:Connect(function(playback_state)
        if playback_state == Enum.PlaybackState.Canceled then
            return
        end
        if press_states[button] ~= state or not scale.Parent then
            return
        end
        scale.Scale = cfg.press_scale
        state.up = Utils.new_tween(
            scale,
            cfg.press_up_time,
            { Scale = 1 },
            Enum.EasingStyle.Back,
            Enum.EasingDirection.Out
        )
        state.up:Play()
    end)
    down:Play()
    return down
end

function GUI.attach_press_animation(button)
    if not button then
        return
    end
    Utils.connect(button.MouseButton1Down, function()
        GUI.animate_press(button)
    end)
end

function GUI.animate_knob(knob, pressed)
    if not knob or not CONFIG.animations.enabled then
        return nil
    end
    local scale = get_motion_scale(knob)
    local previous = knob_tweens[knob]
    if previous then
        pcall(function()
            previous:Cancel()
        end)
    end
    local tween
    if pressed then
        tween = Utils.new_tween(
            scale,
            0.12,
            { Scale = 1.25 },
            Enum.EasingStyle.Quad,
            Enum.EasingDirection.Out
        )
    else
        tween = Utils.new_tween(
            scale,
            0.16,
            { Scale = 1 },
            Enum.EasingStyle.Back,
            Enum.EasingDirection.Out
        )
    end
    knob_tweens[knob] = tween
    tween:Play()
    return tween
end

function GUI.animate_page_in(page)
    if not page or not CONFIG.animations.enabled then
        return nil
    end
    local previous = page_tweens[page]
    if previous then
        pcall(function()
            previous:Cancel()
        end)
    end
    local cfg = CONFIG.animations
    page.Position = UDim2.fromOffset(cfg.page_slide, 0)
    local tween = Utils.new_tween(
        page,
        cfg.page_slide_time,
        { Position = UDim2.fromOffset(0, 0) },
        Enum.EasingStyle.Quad,
        Enum.EasingDirection.Out
    )
    page_tweens[page] = tween
    tween:Play()
    return tween
end

-- ---------- Stil-Helfer (Farbverläufe, Icons, Pfote, Krallen) ----------

local function make_color_sequence(stops)
    local keypoints = {}
    for _, stop in ipairs(stops) do
        table.insert(keypoints, ColorSequenceKeypoint.new(stop[1], stop[2]))
    end
    return ColorSequence.new(keypoints)
end

local function add_gradient(parent, color_stops, rotation, transparency_stops)
    local properties = {
        Name = "Gradient",
        Color = make_color_sequence(color_stops),
        Rotation = rotation or 0,
        Parent = parent,
    }
    if transparency_stops then
        local keypoints = {}
        for _, stop in ipairs(transparency_stops) do
            table.insert(keypoints, NumberSequenceKeypoint.new(stop[1], stop[2]))
        end
        properties.Transparency = NumberSequence.new(keypoints)
    end
    return Utils.create("UIGradient", properties)
end

local function add_white_gradient(parent)
    return add_gradient(parent, {
        { 0, Color3.new(1, 1, 1) },
        { 1, Color3.new(1, 1, 1) },
    }, 0)
end

local function create_icon(kind, parent, color, size)
    local s = size or 18
    local icon = {
        frame = Utils.create("Frame", {
            Name = "Icon_" .. kind,
            Size = UDim2.fromOffset(s, s),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = parent,
        }),
        parts = {},
        strokes = {},
        color = color or CONFIG.icon_muted,
        size = s,
    }

    local function part(name, properties)
        local frame = Utils.create("Frame", properties)
        frame.Name = name
        frame.BackgroundColor3 = icon.color
        frame.BorderSizePixel = 0
        frame.Parent = icon.frame
        table.insert(icon.parts, frame)
        return frame
    end

    if kind == "home" then
        local roof_size = math.floor(s * 0.62)
        local roof = part("Roof", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.44),
            Size = UDim2.fromOffset(roof_size, roof_size),
            Rotation = 45,
        })
        Utils.corner(roof, 2)

        local body = part("Body", {
            AnchorPoint = Vector2.new(0.5, 0),
            Position = UDim2.fromScale(0.5, 0.46),
            Size = UDim2.new(0.60, 0, 0.50, 0),
        })
        Utils.corner(body, 2)

        local door = Utils.create("Frame", {
            Name = "Door",
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.fromScale(0.5, 1),
            Size = UDim2.new(0.26, 0, 0.46, 0),
            BackgroundColor3 = CONFIG.background,
            BorderSizePixel = 0,
            Parent = body,
        })
        Utils.corner(door, 1)
    elseif kind == "target" then
        local ring = part("Ring", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(0.62, 0.62),
            BackgroundTransparency = 1,
        })
        Utils.corner(ring, 999)
        table.insert(icon.strokes, Utils.stroke(ring, icon.color, 0, math.max(1.5, s * 0.085)))

        local dot = part("Dot", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromScale(0.22, 0.22),
        })
        Utils.corner(dot, 999)

        local ticks = {
            { "Top", Vector2.new(0.5, 0.08), UDim2.fromScale(0.11, 0.24) },
            { "Bottom", Vector2.new(0.5, 0.92), UDim2.fromScale(0.11, 0.24) },
            { "Left", Vector2.new(0.08, 0.5), UDim2.fromScale(0.24, 0.11) },
            { "Right", Vector2.new(0.92, 0.5), UDim2.fromScale(0.24, 0.11) },
        }
        for _, tick in ipairs(ticks) do
            local tick_frame = part("Tick" .. tick[1], {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(tick[2].X, tick[2].Y),
                Size = tick[3],
            })
            Utils.corner(tick_frame, 2)
        end
    elseif kind == "claw" then
        local blades = {
            { x = 0.24, y = 0.54, h = 0.64 },
            { x = 0.50, y = 0.50, h = 0.80 },
            { x = 0.76, y = 0.54, h = 0.62 },
        }
        for index, blade in ipairs(blades) do
            local slash = part("Claw" .. index, {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.fromScale(blade.x, blade.y),
                Size = UDim2.new(0.13, 0, blade.h, 0),
                Rotation = 24,
            })
            Utils.corner(slash, 999)
        end
    elseif kind == "player" then
        local head = part("Head", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.25),
            Size = UDim2.fromScale(0.36, 0.36),
        })
        Utils.corner(head, 999)

        local body = part("Body", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.74),
            Size = UDim2.fromScale(0.68, 0.42),
        })
        Utils.corner(body, 999)
    end

    return icon
end

local function set_icon_color(icon, color)
    if not icon then
        return
    end
    icon.color = color
    for _, part in ipairs(icon.parts) do
        part.BackgroundColor3 = color
    end
    for _, stroke in ipairs(icon.strokes) do
        stroke.Color = color
    end
end

local function create_paw(parent, size, color, transparency)
    local paw = Utils.create("Frame", {
        Name = "PawWatermark",
        Size = UDim2.fromOffset(size, size),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parent,
    })

    local function blob(name, cx, cy, width, height, rotation)
        local frame = Utils.create("Frame", {
            Name = name,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.fromScale(cx, cy),
            Size = UDim2.fromScale(width, height),
            BackgroundColor3 = color,
            BackgroundTransparency = transparency or 0,
            BorderSizePixel = 0,
            Rotation = rotation or 0,
            Parent = paw,
        })
        Utils.create("UICorner", {
            CornerRadius = UDim.new(0.5, 0),
            Parent = frame,
        })
        return frame
    end

    blob("Pad", 0.50, 0.68, 0.54, 0.42, 0)
    blob("ToeOuterLeft", 0.15, 0.42, 0.17, 0.26, -26)
    blob("ToeInnerLeft", 0.37, 0.23, 0.18, 0.29, -8)
    blob("ToeInnerRight", 0.63, 0.23, 0.18, 0.29, 8)
    blob("ToeOuterRight", 0.85, 0.42, 0.17, 0.26, 26)
    return paw
end

local function new_slash(parent, name, center_x, center_y, width, height, rotation, color, transparency)
    local slash = Utils.create("Frame", {
        Name = name,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(center_x, center_y),
        Size = UDim2.fromOffset(width, height),
        BackgroundColor3 = color,
        BackgroundTransparency = transparency or 0,
        BorderSizePixel = 0,
        Rotation = rotation,
        Parent = parent,
    })
    Utils.corner(slash, math.max(1, math.floor(width * 0.5 + 0.5)))
    return slash
end

local function create_logo_mark(parent)
    local mark = Utils.create("Frame", {
        Name = "LogoMark",
        Position = UDim2.fromOffset(14, 10),
        Size = UDim2.fromOffset(74, 52),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parent,
    })

    -- Eingebettetes Logo aus der Referenzgrafik, falls lokale Assets verfuegbar sind.
    local logo_uri = get_asset_uri("logo")
    if logo_uri then
        local ok = pcall(function()
            Utils.create("ImageLabel", {
                Name = "LogoImage",
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Image = logo_uri,
                ScaleType = Enum.ScaleType.Fit,
                Parent = mark,
            })
        end)
        if ok then
            return mark
        end
    end

    -- Fallback: gezeichnete Krallen mit Farbverlauf.
    local bars = {
        { x = 14, y = 25, w = 5.5, h = 34, rotation = 25, transparency = 0.0 },
        { x = 33, y = 23, w = 6.0, h = 42, rotation = 25, transparency = 0.0 },
        { x = 53, y = 26, w = 5.0, h = 30, rotation = 25, transparency = 0.08 },
    }
    for index, bar in ipairs(bars) do
        local slash = new_slash(mark, "Slash" .. index, bar.x, bar.y, bar.w, bar.h, bar.rotation, Color3.new(1, 1, 1), bar.transparency)
        add_gradient(slash, {
            { 0, Color3.fromRGB(196, 143, 255) },
            { 1, CONFIG.accent_dark },
        }, 90)
    end

    return mark
end

local function create_content_decor(parent)
    local paw_uri = get_asset_uri("paw")
    local paw_created = false
    if paw_uri then
        paw_created = pcall(function()
            Utils.create("ImageLabel", {
                Name = "PawWatermark",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(1, -98, 1, -94),
                Size = UDim2.fromOffset(182, 175),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Image = paw_uri,
                ImageColor3 = CONFIG.paw_color,
                ImageTransparency = 0.05,
                ScaleType = Enum.ScaleType.Fit,
                ZIndex = 1,
                Parent = parent,
            })
        end)
    end
    if not paw_created then
        local paw = create_paw(parent, 150, CONFIG.paw_color, 0.08)
        paw.Position = UDim2.new(1, -98, 1, -94)
        paw.AnchorPoint = Vector2.new(0.5, 0.5)
        paw.ZIndex = 1
    end

    local claws = Utils.create("Frame", {
        Name = "ClawMarks",
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, 20, 0, -12),
        Size = UDim2.fromOffset(150, 156),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 1,
        Parent = parent,
    })
    local claw_specs = {
        { x = 44, y = 58, w = 10, h = 128, rotation = 33, transparency = 0.0 },
        { x = 88, y = 50, w = 9, h = 104, rotation = 33, transparency = 0.02 },
        { x = 126, y = 46, w = 8, h = 82, rotation = 33, transparency = 0.04 },
    }
    for index, spec in ipairs(claw_specs) do
        new_slash(claws, "Claw" .. index, spec.x, spec.y, spec.w, spec.h, spec.rotation, CONFIG.claw_color, spec.transparency)
    end

    local streaks = Utils.create("Frame", {
        Name = "Streaks",
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, 26, 1, 30),
        Size = UDim2.fromOffset(250, 190),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 1,
        Parent = parent,
    })
    local streak_specs = {
        { x = 168, y = 108, w = 230, h = 3, rotation = -32, transparency = 0.55 },
        { x = 188, y = 138, w = 190, h = 2, rotation = -32, transparency = 0.68 },
        { x = 204, y = 163, w = 150, h = 2, rotation = -32, transparency = 0.8 },
    }
    for index, spec in ipairs(streak_specs) do
        new_slash(streaks, "Streak" .. index, spec.x, spec.y, spec.w, spec.h, spec.rotation, CONFIG.streak_color, spec.transparency)
    end
end

local function build_info_row(parent, label_text, value_text)
    local row = Utils.create("Frame", {
        Name = "Row_" .. label_text,
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = parent,
    })

    Utils.create("TextLabel", {
        Name = "Label",
        Size = UDim2.new(0.42, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = label_text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text_muted,
        TextSize = 13,
        Font = Enum.Font.Gotham,
        Parent = row,
    })

    local value_label = Utils.create("TextLabel", {
        Name = "Value",
        Position = UDim2.new(0.42, 0, 0, 0),
        Size = UDim2.new(0.58, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = value_text,
        TextXAlignment = Enum.TextXAlignment.Right,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextColor3 = CONFIG.text,
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
        Parent = row,
    })

    Utils.create("Frame", {
        Name = "Divider",
        Position = UDim2.new(0, 0, 1, -1),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = CONFIG.panel_light,
        BackgroundTransparency = 0.5,
        BorderSizePixel = 0,
        Parent = row,
    })

    return value_label
end

function GUI.set_status(text, color)
    local resolved = color or CONFIG.accent
    if State.status_label then
        State.status_label.Text = text
    end
    if State.status_dot then
        State.status_dot.BackgroundColor3 = resolved
    end
    if State.status_halo then
        State.status_halo.BackgroundColor3 = resolved
    end
    if State.start_status_value then
        State.start_status_value.Text = text
    end
end

function GUI.select_tab(tab_id)
    if not State.tabs[tab_id] then
        return
    end
    local was_active = State.active_tab == tab_id

    for id, tab in pairs(State.tabs) do
        local active = (id == tab_id)
        tab.page.Visible = active
        if active and not was_active then
            GUI.animate_page_in(tab.page)
        end
        if active then
            tab.button.BackgroundColor3 = Color3.new(1, 1, 1)
            tab.button.BackgroundTransparency = 0
            tab.gradient.Color = make_color_sequence({
                { 0, CONFIG.tab_active_left },
                { 1, CONFIG.tab_active_right },
            })
            tab.stroke.Color = CONFIG.accent
            tab.stroke.Transparency = 0.2
            tab.label.TextColor3 = CONFIG.text
        else
            tab.button.BackgroundColor3 = CONFIG.panel
            tab.button.BackgroundTransparency = 0.15
            tab.gradient.Color = make_color_sequence({
                { 0, Color3.new(1, 1, 1) },
                { 1, Color3.new(1, 1, 1) },
            })
            tab.stroke.Color = CONFIG.panel_border
            tab.stroke.Transparency = 0.35
            tab.label.TextColor3 = CONFIG.icon_muted
        end
        set_icon_color(tab.icon, active and CONFIG.text or CONFIG.icon_muted)
    end

    State.active_tab = tab_id
end

--- Erstellt einen neuen Sidebar-Tab und liefert die zugehörige Page zurück.
function GUI.add_tab(tab_id, title, icon_kind)
    if State.tabs[tab_id] then
        return State.tabs[tab_id].page
    end

    local tab_order = 0
    for _, existing_tab in pairs(State.tabs) do
        if existing_tab.button.LayoutOrder > tab_order then
            tab_order = existing_tab.button.LayoutOrder
        end
    end
    tab_order += 1

    local button = Utils.create("TextButton", {
        Name = "Tab_" .. tab_id,
        LayoutOrder = tab_order,
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundColor3 = CONFIG.panel,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
        Parent = State.tabs_container,
    })
    Utils.corner(button, 10)

    local gradient = add_white_gradient(button)
    local stroke = Utils.stroke(button, CONFIG.panel_border, 0.35, 1)

    local icon = create_icon(icon_kind or "home", button, CONFIG.icon_muted, 18)
    icon.frame.Position = UDim2.new(0, 16, 0.5, 0)
    icon.frame.AnchorPoint = Vector2.new(0, 0.5)

    local label = Utils.create("TextLabel", {
        Name = "Label",
        Position = UDim2.new(0, 46, 0, 0),
        Size = UDim2.new(1, -56, 1, 0),
        BackgroundTransparency = 1,
        Text = title,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextColor3 = CONFIG.icon_muted,
        TextSize = 14,
        Font = Enum.Font.GothamMedium,
        Parent = button,
    })

    button.MouseEnter:Connect(function()
        if State.active_tab ~= tab_id then
            button.BackgroundColor3 = CONFIG.panel_light
            label.TextColor3 = CONFIG.text_soft
            set_icon_color(icon, CONFIG.text_soft)
        end
    end)
    button.MouseLeave:Connect(function()
        if State.active_tab ~= tab_id then
            button.BackgroundColor3 = CONFIG.panel
            label.TextColor3 = CONFIG.icon_muted
            set_icon_color(icon, CONFIG.icon_muted)
        end
    end)
    GUI.attach_press_animation(button)
    Utils.connect(button.Activated, function()
        GUI.select_tab(tab_id)
    end)

    local page = Utils.create("Frame", {
        Name = "Page_" .. tab_id,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Visible = false,
        ZIndex = 2,
        Parent = State.content_container,
    })

    State.tabs[tab_id] = {
        button = button,
        page = page,
        label = label,
        icon = icon,
        gradient = gradient,
        stroke = stroke,
    }

    if not State.active_tab then
        GUI.select_tab(tab_id)
    end

    return page
end

--- Spielt beim Ausfuehren eine kurze Intro-Animation (Splash + Fenster-Scale).
function GUI.play_intro()
    if not CONFIG.animations.enabled or State.intro_played then
        return false
    end
    if not State.window or not State.gui then
        return false
    end

    State.intro_played = true
    local cfg = CONFIG.animations

    local window_scale = get_motion_scale(State.window)
    State.window_scale = window_scale
    window_scale.Scale = cfg.intro_scale
    State.intro_tween = Utils.tween(
        window_scale,
        cfg.intro_duration,
        { Scale = 1 },
        Enum.EasingStyle.Back,
        Enum.EasingDirection.Out
    )

    local overlay = Utils.create("Frame", {
        Name = "IntroOverlay",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = CONFIG.background,
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        Active = false,
        ZIndex = 100,
        Parent = State.gui,
    })
    State.intro_overlay = overlay
    add_gradient(overlay, {
        { 0, Color3.fromRGB(27, 15, 62) },
        { 0.52, CONFIG.background },
        { 1, CONFIG.background },
    }, 90)

    local glow = Utils.create("Frame", {
        Name = "IntroGlow",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(560, 260),
        BackgroundColor3 = CONFIG.accent_deep,
        BackgroundTransparency = 0.86,
        BorderSizePixel = 0,
        ZIndex = 100,
        Parent = overlay,
    })
    Utils.corner(glow, 28)

    local card = Utils.create("Frame", {
        Name = "IntroCard",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(520, 206),
        BackgroundColor3 = CONFIG.panel,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        ZIndex = 101,
        Parent = overlay,
    })
    Utils.corner(card, 18)
    local card_stroke = Utils.stroke(card, CONFIG.accent, 0.2, 1.4)
    add_gradient(card, {
        { 0, Color3.fromRGB(27, 16, 60) },
        { 0.55, CONFIG.panel },
        { 1, Color3.fromRGB(10, 8, 20) },
    }, 90)

    local accent_line = Utils.create("Frame", {
        Name = "IntroLine",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0, 38),
        Size = UDim2.fromOffset(92, 3),
        BackgroundColor3 = CONFIG.accent,
        BorderSizePixel = 0,
        ZIndex = 104,
        Parent = card,
    })
    Utils.corner(accent_line, 2)

    local title = Utils.create("TextLabel", {
        Name = "IntroTitle",
        Position = UDim2.new(0, 0, 0, 58),
        Size = UDim2.new(1, 0, 0, 44),
        BackgroundTransparency = 1,
        Text = "WILDE TIER ÜBERLEBENDE",
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextColor3 = CONFIG.text,
        TextSize = 27,
        Font = Enum.Font.GothamBlack,
        ZIndex = 104,
        Parent = card,
    })
    local title_scale = get_motion_scale(title)
    title_scale.Scale = 0.72
    Utils.tween(
        title_scale,
        0.5,
        { Scale = 1 },
        Enum.EasingStyle.Back,
        Enum.EasingDirection.Out
    )

    local subtitle = Utils.create("TextLabel", {
        Name = "IntroSubtitle",
        Position = UDim2.new(0, 0, 0, 108),
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Text = "WTÜ  ·  v" .. CONFIG.version,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextColor3 = CONFIG.accent,
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        ZIndex = 104,
        Parent = card,
    })

    local tagline = Utils.create("TextLabel", {
        Name = "IntroTagline",
        Position = UDim2.new(0, 0, 0, 136),
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Text = "Jagen. Überleben. Dominieren.",
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextColor3 = CONFIG.text_muted,
        TextSize = 12,
        Font = Enum.Font.Gotham,
        ZIndex = 104,
        Parent = card,
    })

    task.delay(cfg.intro_hold, function()
        if State.intro_overlay ~= overlay then
            return
        end
        local fade_tween = Utils.new_tween(overlay, cfg.intro_fade, { BackgroundTransparency = 1 })
        fade_tween.Completed:Connect(function()
            if overlay.Parent then
                overlay:Destroy()
            end
            if State.intro_overlay == overlay then
                State.intro_overlay = nil
            end
        end)
        fade_tween:Play()

        for _, target in ipairs({ glow, card, accent_line }) do
            if target.Parent then
                Utils.tween(target, cfg.intro_fade, { BackgroundTransparency = 1 })
            end
        end
        Utils.tween(card_stroke, cfg.intro_fade, { Transparency = 1 })
        for _, label in ipairs({ title, subtitle, tagline }) do
            if label.Parent then
                Utils.tween(label, cfg.intro_fade, { TextTransparency = 1 })
            end
        end
    end)

    return true
end

function GUI.show()
    State.visible = true
    if State.window then
        State.window.Visible = true
        if CONFIG.animations.enabled then
            local scale = get_motion_scale(State.window)
            scale.Scale = 0.94
            Utils.tween(
                scale,
                0.2,
                { Scale = 1 },
                Enum.EasingStyle.Back,
                Enum.EasingDirection.Out
            )
        end
    end
    if State.reopen_button then
        State.reopen_button.Visible = false
    end
end

function GUI.hide()
    State.visible = false
    if State.window then
        State.window.Visible = false
    end
    if State.reopen_button then
        State.reopen_button.Visible = true
    end
end

function GUI.toggle()
    if State.visible then
        GUI.hide()
    else
        GUI.show()
    end
end

function GUI.toggle_minimize()
    if not State.window or not State.body then
        return
    end

    State.minimized = not State.minimized
    State.body.Visible = not State.minimized

    local target_height = State.minimized and CONFIG.title_height or CONFIG.window_size.Y
    if State.size_tween then
        pcall(function()
            State.size_tween:Cancel()
        end)
        State.size_tween = nil
    end
    State.size_tween = Utils.tween(State.window, 0.18, {
        Size = UDim2.fromOffset(CONFIG.window_size.X, target_height),
    })

    if State.minimize_button then
        State.minimize_button.Text = State.minimized and "+" or "-"
    end
end

local function make_draggable(window, handle)
    local dragging = false
    local drag_start = Vector2.zero
    local start_position = UDim2.fromOffset(0, 0)

    Utils.connect(handle.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        then
            dragging = true
            drag_start = Vector2.new(input.Position.X, input.Position.Y)
            start_position = window.Position
        end
    end)

    Utils.connect(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        then
            dragging = false
        end
    end)

    Utils.connect(UserInputService.InputChanged, function(input)
        if not dragging then
            return
        end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch
        then
            return
        end

        local delta = Vector2.new(input.Position.X, input.Position.Y) - drag_start
        window.Position = UDim2.new(
            start_position.X.Scale,
            start_position.X.Offset + delta.X,
            start_position.Y.Scale,
            start_position.Y.Offset + delta.Y
        )
    end)
end

--==============================================================
-- 4.9 ESP-MODUL
--==============================================================
local ESP = {
    enabled = CONFIG.esp.default_enabled,
    max_distance = CONFIG.esp.default_distance,
    show_health = CONFIG.esp.default_show_health,
    show_animal = CONFIG.esp.default_show_animal,
    entries = {},
    slider = nil,
    toggle_button = nil,
    option_buttons = {},
    distance_value_label = nil,
    count_label = nil,
    last_count = nil,
}

local SPECIES_ATTRIBUTE_NAMES = {
    "Species",
    "SpeciesName",
    "Animal",
    "AnimalType",
    "Creature",
    "CreatureType",
}

local function format_species_name(value)
    if type(value) ~= "string" then
        return nil
    end
    local text = value:gsub("_", " ")
    text = text:gsub("%s+", " ")
    text = text:match("^%s*(.-)%s*$")
    if not text or text == "" then
        return nil
    end
    text = text:gsub("(%l)(%u)", "%1 %2")
    text = text:gsub("^%l", string.upper)
    return text
end

local function find_species_on(source)
    if not source then
        return nil
    end
    for _, attribute_name in ipairs(SPECIES_ATTRIBUTE_NAMES) do
        local ok, value = pcall(source.GetAttribute, source, attribute_name)
        if ok then
            local formatted = format_species_name(value)
            if formatted then
                return formatted
            end
        end
    end
    return nil
end

local function get_animal_type(player, character, humanoid)
    local species = find_species_on(character)
        or find_species_on(humanoid)
        or find_species_on(player)
    if species then
        return species
    end

    if character then
        local name = character.Name
        if type(name) == "string" and name ~= ""
            and name ~= player.Name
            and name ~= player.DisplayName
        then
            return format_species_name(name)
        end
    end

    return nil
end

local function get_health_color(ratio)
    if ratio <= 0.25 then
        return CONFIG.esp.health_low_color
    elseif ratio <= 0.5 then
        return CONFIG.esp.health_mid_color
    end
    return CONFIG.esp.health_high_color
end

local function get_esp_target(player)
    local character = player.Character
    if not character or not character.Parent then
        return nil
    end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.Health <= 0 then
        return nil
    end

    local root = character:FindFirstChild("HumanoidRootPart")
    if not root or not root:IsA("BasePart") then
        root = character.PrimaryPart
    end
    if not root or not root:IsA("BasePart") then
        for _, child in ipairs(character:GetChildren()) do
            if child:IsA("BasePart") then
                root = child
                break
            end
        end
    end
    if not root or not root:IsA("BasePart") then
        return nil
    end

    local head = character:FindFirstChild("Head")
    if head and not head:IsA("BasePart") then
        head = nil
    end

    local health = 100
    local max_health = 100
    if humanoid then
        health = tonumber(humanoid.Health) or 0
        max_health = tonumber(humanoid.MaxHealth) or 100
        if max_health <= 0 then
            max_health = 100
        end
    end

    return {
        character = character,
        humanoid = humanoid,
        root = root,
        head = head,
        display_name = (player.DisplayName ~= "" and player.DisplayName) or player.Name,
        player_name = player.Name,
        species = get_animal_type(player, character, humanoid),
        health = health,
        max_health = max_health,
    }
end

local function get_hip_height(humanoid)
    if not humanoid then
        return 2
    end
    local ok, value = pcall(function()
        return humanoid.HipHeight
    end)
    if ok and type(value) == "number" and value > 0 then
        return value
    end
    return 2
end

function ESP.ensure_overlay()
    if State.esp_gui then
        if State.esp_gui.Parent then
            return State.esp_gui
        end
        State.esp_gui = nil
        ESP.entries = {}
    end

    local parent = nil
    if State.gui and State.gui.Parent then
        parent = State.gui.Parent
    else
        parent = get_gui_parents()[1]
    end
    if not parent then
        return nil
    end

    local ok, overlay = pcall(function()
        local existing = parent:FindFirstChild(CONFIG.gui_name .. "_ESP")
        if existing and existing:IsA("ScreenGui") then
            existing:Destroy()
        end
        return Utils.create("ScreenGui", {
            Name = CONFIG.gui_name .. "_ESP",
            ResetOnSpawn = false,
            IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            DisplayOrder = 998,
            Parent = parent,
        })
    end)

    if not ok or not overlay then
        warn(string.format("[%s] ESP-Overlay konnte nicht erstellt werden: %s", CONFIG.short_name, tostring(overlay)))
        return nil
    end

    apply_gui_protection(overlay)
    State.esp_gui = overlay
    return overlay
end

function ESP.get_entry(player)
    local entry = ESP.entries[player]
    if entry then
        return entry
    end
    if not State.esp_gui then
        return nil
    end

    local box = Utils.create("Frame", {
        Name = "ESP_Box",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 1,
        Parent = State.esp_gui,
    })
    Utils.stroke(box, CONFIG.esp.box_color, 0.1, CONFIG.esp.box_thickness)

    local animal_label = Utils.create("TextLabel", {
        Name = "ESP_Animal",
        Position = UDim2.new(0.5, 0, 0, -22),
        AnchorPoint = Vector2.new(0.5, 1),
        Size = UDim2.fromOffset(200, 15),
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = CONFIG.esp.animal_color,
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
        TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
        TextStrokeTransparency = 0.25,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 2,
        Parent = box,
    })

    local name_label = Utils.create("TextLabel", {
        Name = "ESP_Name",
        Position = UDim2.new(0.5, 0, 0, -4),
        AnchorPoint = Vector2.new(0.5, 1),
        Size = UDim2.fromOffset(180, 16),
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = CONFIG.text,
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
        TextStrokeTransparency = 0.25,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 2,
        Parent = box,
    })

    local distance_label = Utils.create("TextLabel", {
        Name = "ESP_Distance",
        Position = UDim2.new(0.5, 0, 1, 4),
        AnchorPoint = Vector2.new(0.5, 0),
        Size = UDim2.fromOffset(190, 15),
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = CONFIG.esp.box_color,
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
        TextStrokeColor3 = Color3.fromRGB(0, 0, 0),
        TextStrokeTransparency = 0.25,
        ZIndex = 2,
        Parent = box,
    })

    local health_bg = Utils.create("Frame", {
        Name = "ESP_HealthBg",
        Position = UDim2.new(0, 1, 1, 3),
        Size = UDim2.new(1, -2, 0, 4),
        BackgroundColor3 = CONFIG.esp.health_bg_color,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 2,
        Parent = box,
    })
    Utils.corner(health_bg, 2)

    local health_fill = Utils.create("Frame", {
        Name = "ESP_HealthFill",
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = CONFIG.esp.health_high_color,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = health_bg,
    })
    Utils.corner(health_fill, 2)

    entry = {
        box = box,
        animal_label = animal_label,
        name_label = name_label,
        distance_label = distance_label,
        health_bg = health_bg,
        health_fill = health_fill,
    }
    ESP.entries[player] = entry
    return entry
end

function ESP.remove_entry(player)
    local entry = ESP.entries[player]
    if not entry then
        return
    end
    if entry.box then
        pcall(function()
            entry.box:Destroy()
        end)
    end
    ESP.entries[player] = nil
end

function ESP.hide_all_entries()
    for _, entry in pairs(ESP.entries) do
        if entry.box then
            entry.box.Visible = false
        end
    end
end

function ESP.update_entry(entry, target, camera, distance)
    if not entry or not entry.box then
        return false
    end

    local root_position = target.root.Position
    local root_half_height = math.max(target.root.Size.Y * 0.5, 1)

    local top_world
    if target.head then
        top_world = target.head.Position + Vector3.new(0, target.head.Size.Y * 0.5 + 0.4, 0)
    else
        top_world = root_position + Vector3.new(0, root_half_height + 2.2, 0)
    end
    local bottom_world = root_position - Vector3.new(0, root_half_height + get_hip_height(target.humanoid), 0)

    local root_screen, root_on_screen = camera:WorldToViewportPoint(root_position)
    if not root_on_screen or root_screen.Z <= 0 then
        return false
    end

    local top_screen = camera:WorldToViewportPoint(top_world)
    local bottom_screen = camera:WorldToViewportPoint(bottom_world)
    if top_screen.Z <= 0 or bottom_screen.Z <= 0 then
        return false
    end

    local top_y = math.min(top_screen.Y, bottom_screen.Y)
    local bottom_y = math.max(top_screen.Y, bottom_screen.Y)
    local height = math.clamp(bottom_y - top_y, 10, 1400)
    local width = height * 0.55
    local center_x = (top_screen.X + bottom_screen.X) * 0.5
    if center_x ~= center_x then
        center_x = root_screen.X
    end

    entry.box.Position = UDim2.fromOffset(math.floor(center_x - width * 0.5 + 0.5), math.floor(top_y + 0.5))
    entry.box.Size = UDim2.fromOffset(math.floor(width + 0.5), math.floor(height + 0.5))
    entry.name_label.Text = target.display_name

    entry.animal_label.Visible = ESP.show_animal
    if ESP.show_animal then
        if target.species then
            entry.animal_label.Text = target.species
            entry.animal_label.TextColor3 = CONFIG.esp.animal_color
        else
            entry.animal_label.Text = "Unbekannt"
            entry.animal_label.TextColor3 = CONFIG.text_muted
        end
    end

    local health_ratio = 0
    if target.max_health and target.max_health > 0 then
        health_ratio = math.clamp(target.health / target.max_health, 0, 1)
    end

    entry.health_bg.Visible = ESP.show_health
    if ESP.show_health then
        entry.health_fill.Size = UDim2.new(health_ratio, 0, 1, 0)
        entry.health_fill.BackgroundColor3 = get_health_color(health_ratio)
        entry.distance_label.Position = UDim2.new(0.5, 0, 1, 10)
    else
        entry.distance_label.Position = UDim2.new(0.5, 0, 1, 4)
    end

    local distance_text = string.format("%d Studs", math.floor(distance + 0.5))
    if ESP.show_health then
        local hp = math.floor((target.health or 0) + 0.5)
        local max_hp = math.floor((target.max_health or 100) + 0.5)
        distance_text ..= string.format("  ·  %d/%d HP", hp, max_hp)
    end
    entry.distance_label.Text = distance_text
    entry.box.Visible = true
    return true
end

function ESP.render()
    local camera = workspace.CurrentCamera
    if not camera then
        return
    end

    local origin = camera.CFrame.Position
    if LocalPlayer and LocalPlayer.Character then
        local local_root = LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if local_root and local_root:IsA("BasePart") then
            origin = local_root.Position
        end
    end

    local used = {}
    local visible_count = 0

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local target = get_esp_target(player)
            if target then
                local distance = (target.root.Position - origin).Magnitude
                if distance <= ESP.max_distance then
                    local entry = ESP.get_entry(player)
                    if entry and ESP.update_entry(entry, target, camera, distance) then
                        used[player] = true
                        visible_count += 1
                    elseif entry then
                        entry.box.Visible = false
                    end
                end
            end
        end
    end

    for player, entry in pairs(ESP.entries) do
        if not used[player] and entry.box then
            entry.box.Visible = false
        end
    end

    if ESP.count_label and ESP.last_count ~= visible_count then
        ESP.last_count = visible_count
        ESP.count_label.Text = tostring(visible_count)
    end
end

function ESP.set_max_distance(value)
    local step = CONFIG.esp.distance_step
    local clamped = math.clamp(value or CONFIG.esp.default_distance, CONFIG.esp.min_distance, CONFIG.esp.max_distance)
    clamped = math.floor(clamped / step + 0.5) * step
    clamped = math.clamp(clamped, CONFIG.esp.min_distance, CONFIG.esp.max_distance)
    ESP.max_distance = clamped

    local range = math.max(CONFIG.esp.max_distance - CONFIG.esp.min_distance, 1)
    local ratio = math.clamp((clamped - CONFIG.esp.min_distance) / range, 0, 1)

    if ESP.slider then
        ESP.slider.fill.Size = UDim2.new(ratio, 0, 1, 0)
        ESP.slider.knob.Position = UDim2.new(ratio, 0, 0.5, 0)
    end
    if ESP.distance_value_label then
        ESP.distance_value_label.Text = string.format("%d Studs", clamped)
    end
end

local function apply_toggle_style(button, enabled)
    if not button then
        return
    end

    local target_bg, target_text, stroke_color, stroke_transparency
    if enabled then
        button.Text = "AN"
        target_bg = CONFIG.accent_dark
        target_text = CONFIG.text
        stroke_color = CONFIG.accent
        stroke_transparency = 0.25
    else
        button.Text = "AUS"
        target_bg = CONFIG.panel_light
        target_text = CONFIG.text_muted
        stroke_color = CONFIG.panel_border
        stroke_transparency = 0.3
    end

    local stroke = button:FindFirstChildOfClass("UIStroke")
    if CONFIG.animations.enabled then
        Utils.tween(button, 0.16, {
            BackgroundColor3 = target_bg,
            TextColor3 = target_text,
        })
        if stroke then
            Utils.tween(stroke, 0.16, {
                Color = stroke_color,
                Transparency = stroke_transparency,
            })
        end
    else
        button.BackgroundColor3 = target_bg
        button.TextColor3 = target_text
        if stroke then
            stroke.Color = stroke_color
            stroke.Transparency = stroke_transparency
        end
    end
end

function ESP.update_toggle_ui()
    apply_toggle_style(ESP.toggle_button, ESP.enabled)
end

function ESP.update_option_ui(option)
    local button = ESP.option_buttons[option]
    if not button then
        return
    end
    if option == "show_health" then
        apply_toggle_style(button, ESP.show_health)
    elseif option == "show_animal" then
        apply_toggle_style(button, ESP.show_animal)
    end
end

function ESP.set_option(option, enabled)
    enabled = enabled == true
    if option == "show_health" then
        if ESP.show_health == enabled then
            ESP.update_option_ui(option)
            return
        end
        ESP.show_health = enabled
        GUI.set_status(enabled and "Lebensanzeige an" or "Lebensanzeige aus")
    elseif option == "show_animal" then
        if ESP.show_animal == enabled then
            ESP.update_option_ui(option)
            return
        end
        ESP.show_animal = enabled
        GUI.set_status(enabled and "Tierart an" or "Tierart aus")
    else
        return
    end

    ESP.update_option_ui(option)
    if ESP.enabled then
        ESP.render()
    end
end

function ESP.set_enabled(enabled)
    enabled = enabled == true
    if ESP.enabled == enabled then
        ESP.update_toggle_ui()
        return
    end

    if enabled then
        local overlay = ESP.ensure_overlay()
        if not overlay then
            ESP.enabled = false
            ESP.update_toggle_ui()
            GUI.set_status("ESP konnte nicht gestartet werden", CONFIG.danger)
            return
        end

        ESP.enabled = true
        overlay.Enabled = true
        ESP.hide_all_entries()
        ESP.last_count = nil
        if ESP.count_label then
            ESP.count_label.Text = "0"
        end

        State.esp_connection = Utils.connect(RunService.RenderStepped, function()
            if ESP.enabled then
                ESP.render()
            end
        end)

        ESP.update_toggle_ui()
        GUI.set_status("ESP aktiv")
    else
        ESP.enabled = false
        if State.esp_connection then
            Utils.disconnect(State.esp_connection)
            State.esp_connection = nil
        end
        if State.esp_gui then
            State.esp_gui.Enabled = false
        end
        ESP.hide_all_entries()
        ESP.last_count = nil
        if ESP.count_label then
            ESP.count_label.Text = "0"
        end
        ESP.update_toggle_ui()
        GUI.set_status("Basis bereit")
    end
end

function ESP.build_page(page)
    Utils.create("TextLabel", {
        Name = "Heading",
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
        Text = "ESP",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextColor3 = CONFIG.text,
        TextSize = 22,
        Font = Enum.Font.GothamBold,
        Parent = page,
    })

    Utils.create("TextLabel", {
        Name = "SubHeading",
        Position = UDim2.new(0, 0, 0, 32),
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        Text = "Zeigt andere Spieler in der Nähe mit Box, Name und Entfernung. Reichweite, Lebensanzeige und Tierart sind einstellbar.",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        TextColor3 = CONFIG.text_muted,
        TextSize = 13,
        Font = Enum.Font.Gotham,
        Parent = page,
    })

    local card = Utils.create("Frame", {
        Name = "EspSettings",
        Position = UDim2.new(0, 0, 0, 78),
        Size = UDim2.new(1, 0, 0, 266),
        BackgroundColor3 = CONFIG.panel,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        Parent = page,
    })
    Utils.corner(card, 10)
    Utils.stroke(card, CONFIG.panel_border, 0.3, 1)
    Utils.pad(card, 14)

    local function add_divider(y)
        Utils.create("Frame", {
            Name = "Divider",
            Position = UDim2.new(0, 0, 0, y),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = CONFIG.panel_light,
            BackgroundTransparency = 0.45,
            BorderSizePixel = 0,
            Parent = card,
        })
    end

    local toggle_row = Utils.create("Frame", {
        Name = "ToggleRow",
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundTransparency = 1,
        Parent = card,
    })
    Utils.create("TextLabel", {
        Name = "ToggleLabel",
        Size = UDim2.new(0.6, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "ESP aktiv",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text,
        TextSize = 14,
        Font = Enum.Font.GothamMedium,
        Parent = toggle_row,
    })
    ESP.toggle_button = Utils.create("TextButton", {
        Name = "ToggleButton",
        Position = UDim2.new(1, 0, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        Size = UDim2.fromOffset(68, 26),
        BackgroundColor3 = CONFIG.panel_light,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "AUS",
        TextColor3 = CONFIG.text_muted,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        Parent = toggle_row,
    })
    Utils.corner(ESP.toggle_button, 13)
    Utils.stroke(ESP.toggle_button, CONFIG.panel_border, 0.3, 1)
    GUI.attach_press_animation(ESP.toggle_button)
    Utils.connect(ESP.toggle_button.Activated, function()
        ESP.set_enabled(not ESP.enabled)
    end)

    local sub_section = Utils.create("Frame", {
        Name = "EspSubOptions",
        Position = UDim2.new(0, 0, 0, 36),
        Size = UDim2.new(1, 0, 0, 86),
        BackgroundColor3 = CONFIG.panel_light,
        BackgroundTransparency = 0.72,
        BorderSizePixel = 0,
        Parent = card,
    })
    Utils.corner(sub_section, 8)
    Utils.pad(sub_section, 8, 10, 8, 12)

    Utils.create("Frame", {
        Name = "GuideLine",
        Position = UDim2.new(0, 0, 0, 2),
        Size = UDim2.new(0, 2, 1, -4),
        BackgroundColor3 = CONFIG.accent,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        Parent = sub_section,
    })

    Utils.create("TextLabel", {
        Name = "SubOptionsHeader",
        Position = UDim2.new(0, 14, 0, 0),
        Size = UDim2.new(1, -14, 0, 12),
        BackgroundTransparency = 1,
        Text = "UNTERPUNKTE",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text_muted,
        TextSize = 10,
        Font = Enum.Font.GothamBold,
        Parent = sub_section,
    })

    ESP.option_buttons = {}

    local function add_option_row(option_name, label_text, row_y)
        local row = Utils.create("Frame", {
            Name = "OptionRow_" .. option_name,
            Position = UDim2.new(0, 14, 0, row_y),
            Size = UDim2.new(1, -14, 0, 26),
            BackgroundTransparency = 1,
            Parent = sub_section,
        })

        Utils.create("TextLabel", {
            Name = "Label",
            Size = UDim2.new(1, -62, 1, 0),
            BackgroundTransparency = 1,
            Text = label_text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextColor3 = CONFIG.text,
            TextSize = 13,
            Font = Enum.Font.Gotham,
            Parent = row,
        })

        local button = Utils.create("TextButton", {
            Name = "Option_" .. option_name,
            Position = UDim2.new(1, 0, 0.5, 0),
            AnchorPoint = Vector2.new(1, 0.5),
            Size = UDim2.fromOffset(52, 20),
            BackgroundColor3 = CONFIG.panel_light,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Text = "AUS",
            TextColor3 = CONFIG.text_muted,
            TextSize = 11,
            Font = Enum.Font.GothamBold,
            Parent = row,
        })
        Utils.corner(button, 10)
        Utils.stroke(button, CONFIG.panel_border, 0.3, 1)
        GUI.attach_press_animation(button)

        ESP.option_buttons[option_name] = button
        Utils.connect(button.Activated, function()
            if option_name == "show_health" then
                ESP.set_option(option_name, not ESP.show_health)
            elseif option_name == "show_animal" then
                ESP.set_option(option_name, not ESP.show_animal)
            end
        end)
    end

    add_option_row("show_health", "Lebensanzeige", 16)
    add_option_row("show_animal", "Tierart anzeigen", 44)

    add_divider(128)

    Utils.create("TextLabel", {
        Name = "DistanceLabel",
        Position = UDim2.new(0, 0, 0, 138),
        Size = UDim2.new(0.6, 0, 0, 18),
        BackgroundTransparency = 1,
        Text = "Max. Entfernung",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text,
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
        Parent = card,
    })
    ESP.distance_value_label = Utils.create("TextLabel", {
        Name = "DistanceValue",
        Position = UDim2.new(0.4, 0, 0, 138),
        Size = UDim2.new(0.6, 0, 0, 18),
        BackgroundTransparency = 1,
        Text = "",
        TextXAlignment = Enum.TextXAlignment.Right,
        TextColor3 = CONFIG.text,
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        Parent = card,
    })

    local slider_hit = Utils.create("Frame", {
        Name = "DistanceSlider",
        Position = UDim2.new(0, 0, 0, 162),
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
        Active = true,
        Parent = card,
    })

    local track = Utils.create("Frame", {
        Name = "Track",
        Position = UDim2.new(0, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.new(1, 0, 0, 6),
        BackgroundColor3 = CONFIG.panel_light,
        BorderSizePixel = 0,
        Parent = slider_hit,
    })
    Utils.corner(track, 3)

    local fill = Utils.create("Frame", {
        Name = "Fill",
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = CONFIG.accent,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        Parent = track,
    })
    Utils.corner(fill, 3)

    local knob = Utils.create("Frame", {
        Name = "Knob",
        Position = UDim2.new(0, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = CONFIG.accent,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = slider_hit,
    })
    Utils.corner(knob, 7)
    Utils.stroke(knob, CONFIG.background, 0.25, 2)

    ESP.slider = {
        track = track,
        fill = fill,
        knob = knob,
        hit = slider_hit,
    }

    Utils.create("TextLabel", {
        Name = "RangeMin",
        Position = UDim2.new(0, 0, 0, 188),
        Size = UDim2.new(0.5, 0, 0, 14),
        BackgroundTransparency = 1,
        Text = tostring(CONFIG.esp.min_distance),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        Parent = card,
    })
    Utils.create("TextLabel", {
        Name = "RangeMax",
        Position = UDim2.new(0.5, 0, 0, 188),
        Size = UDim2.new(0.5, 0, 0, 14),
        BackgroundTransparency = 1,
        Text = tostring(CONFIG.esp.max_distance),
        TextXAlignment = Enum.TextXAlignment.Right,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        Parent = card,
    })

    add_divider(210)

    Utils.create("TextLabel", {
        Name = "CountLabel",
        Position = UDim2.new(0, 0, 0, 220),
        Size = UDim2.new(0.7, 0, 0, 18),
        BackgroundTransparency = 1,
        Text = "Spieler in Reichweite",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text_muted,
        TextSize = 13,
        Font = Enum.Font.Gotham,
        Parent = card,
    })
    ESP.count_label = Utils.create("TextLabel", {
        Name = "CountValue",
        Position = UDim2.new(0.7, 0, 0, 220),
        Size = UDim2.new(0.3, 0, 0, 18),
        BackgroundTransparency = 1,
        Text = "0",
        TextXAlignment = Enum.TextXAlignment.Right,
        TextColor3 = CONFIG.accent,
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        Parent = card,
    })

    Utils.create("TextLabel", {
        Name = "Hint",
        Position = UDim2.new(0, 0, 0, 352),
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundTransparency = 1,
        Text = "Unterpunkte gelten nur bei aktivem ESP. Max. Entfernung in Studs.",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        TextColor3 = CONFIG.text_muted,
        TextSize = 12,
        Font = Enum.Font.Gotham,
        Parent = page,
    })

    local dragging_slider = false

    local function set_from_screen_x(x)
        if not ESP.slider then
            return
        end
        local track_frame = ESP.slider.track
        local track_width = math.max(track_frame.AbsoluteSize.X, 1)
        local ratio = math.clamp((x - track_frame.AbsolutePosition.X) / track_width, 0, 1)
        local value = CONFIG.esp.min_distance + (CONFIG.esp.max_distance - CONFIG.esp.min_distance) * ratio
        ESP.set_max_distance(value)
    end

    Utils.connect(slider_hit.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        then
            dragging_slider = true
            set_from_screen_x(input.Position.X)
            GUI.animate_knob(knob, true)
        end
    end)

    Utils.connect(UserInputService.InputChanged, function(input)
        if not dragging_slider then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
        then
            set_from_screen_x(input.Position.X)
        end
    end)

    Utils.connect(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        then
            local was_dragging = dragging_slider
            dragging_slider = false
            if was_dragging then
                GUI.animate_knob(knob, false)
            end
        end
    end)

    Utils.connect(Players.PlayerRemoving, function(player)
        ESP.remove_entry(player)
    end)

    ESP.update_option_ui("show_health")
    ESP.update_option_ui("show_animal")
    ESP.set_max_distance(CONFIG.esp.default_distance)
    ESP.update_toggle_ui()
end

--==============================================================
-- 4.10 SPIELER-MODUL (UNENDLICH AUSDAUER, AUSDAUER- UND LEBENSREGENERATION)
--==============================================================
-- Ein einziger Heartbeat-Ticker (State.stamina_connection) treibt alle
-- Funktionen in fester Reihenfolge:
--   1. Unendlich Ausdauer    (fuellt erkannte Ausdauerwerte nur bei Bedarf auf)
--   2. Ausdauer-Regeneration (nur solange Unendlich Ausdauer aus ist)
--   3. Lebensregeneration    (unabhaengig von beiden Ausdauer-Funktionen)
--   4. Sprinttempo           (Teil von Unendlich Ausdauer)
-- So gibt es keine doppelten Verbindungen und keine widerspruechlichen Schreibzugriffe.
local Combat

local STAMINA_LATCH_ATTRIBUTES = {
    "Latched",
    "IsLatched",
    "Lunging",
    "IsLunging",
    "LungeActive",
    "WolfLunge",
}

local STAMINA_EPSILON = 1e-4

local function stamina_build_sprint_keys()
    local keys = { CONFIG.player.sprint_key or Enum.KeyCode.LeftShift }
    if CONFIG.toggle_key ~= Enum.KeyCode.RightShift then
        keys[#keys + 1] = Enum.KeyCode.RightShift
    end
    return keys
end

local STAMINA_SPRINT_KEYS = stamina_build_sprint_keys()

local Stamina = {
    enabled = CONFIG.player.default_infinite_stamina,
    toggle_button = nil,
    -- Eigenstaendige Lebensregeneration: eigener Schalter, eigener Faktor 1x-5x.
    life_regen = CONFIG.player.default_life_regen,
    life_regen_multiplier = CONFIG.player.default_life_regen_multiplier,
    life_toggle_button = nil,
    life_slider = nil,
    life_value_label = nil,
    -- Laufzeitzustand der Lebensregeneration: zuletzt geschriebener Lebenswert.
    life_state = nil,
    fast_regen = CONFIG.player.default_fast_regen,
    regen_multiplier = CONFIG.player.default_regen_multiplier,
    regen_toggle_button = nil,
    regen_slider = nil,
    regen_value_label = nil,
    targets = {},
    target_map = {},
    -- Logische Ressourcen ("stamina", "energy", "endurance") mit Anker, Spiegeln
    -- und ressourcengenauer Max-Kandidatenliste (wird bei refresh_targets gebaut).
    groups = {},
    -- Kompatibilitaetsfeld (API): Delta-Tracking wird nicht mehr verwendet.
    tracks = {},
    -- Laufzeitzustand der Regeneration: eine Quelle + zuletzt geschriebener Wert
    -- je Ressource. Verhindert Doppelzaehlung und auseinanderlaufende Spiegel.
    regen_states = {},
    scan_at = nil,
    scan_character = nil,
    base_speed = nil,
    sprint_speed = nil,
    forced_speed = nil,
    was_boosting = false,
    speed_character = nil,
    speed_humanoid = nil,
    tracked_shift_down = false,
    input_began_connection = nil,
    input_ended_connection = nil,
    event_ref = nil,
    event_folder = nil,
    last_event_at = nil,
    next_event_lookup_at = nil,
    last_regen_error_at = nil,
    last_error_at = nil,
    -- Beim Refresh ermittelte Max-Attribut-Referenzen (Kern-Instanzen bzw. bester
    -- maximaler Kandidat), damit pro Tick keine Attribut-Rundgaenge noetig sind.
    core_max_ref = nil,
    any_max_ref = nil,
}

-- Kontext-Cache: Charakter/Humanoid/Root werden nur bei Wechsel neu gesucht.
local stamina_ctx = {
    character = nil,
    humanoid = nil,
    hrp = nil,
    alive = false,
}

local function stamina_refresh_context()
    local ctx = stamina_ctx
    local character = LocalPlayer and LocalPlayer.Character or nil
    if not character or not character.Parent then
        ctx.character = nil
        ctx.humanoid = nil
        ctx.hrp = nil
        ctx.alive = false
        return nil
    end
    if ctx.character ~= character then
        ctx.character = character
        ctx.humanoid = character:FindFirstChildOfClass("Humanoid")
        ctx.hrp = character:FindFirstChild("HumanoidRootPart")
    else
        if not ctx.humanoid or ctx.humanoid.Parent ~= character then
            ctx.humanoid = character:FindFirstChildOfClass("Humanoid")
        end
        if not ctx.hrp or ctx.hrp.Parent ~= character then
            ctx.hrp = character:FindFirstChild("HumanoidRootPart")
        end
    end
    if ctx.humanoid then
        ctx.alive = (tonumber(ctx.humanoid.Health) or 0) > 0
    else
        ctx.alive = false
    end
    return ctx
end

local function get_stamina_target(player, character, humanoid)
    local instances = { player, character, humanoid }
    for index = 1, 3 do
        local instance = instances[index]
        if instance then
            local max_stamina = tonumber(instance:GetAttribute("MaxStamina"))
            if max_stamina and max_stamina > 0 and max_stamina < math.huge then
                return max_stamina
            end
        end
    end
    return CONFIG.player.stamina_fallback
end

local function stamina_valid_max(value)
    return type(value) == "number" and value > 0 and value < math.huge
end

local function stamina_truthy(value)
    if value == nil or value == false then
        return false
    end
    if type(value) == "number" then
        return value ~= 0
    end
    if type(value) == "string" then
        return value ~= ""
    end
    return true
end

local function stamina_is_sprint_key(keycode)
    if keycode == nil then
        return false
    end
    for index = 1, #STAMINA_SPRINT_KEYS do
        if keycode == STAMINA_SPRINT_KEYS[index] then
            return true
        end
    end
    return false
end

local function stamina_shift_down()
    if type(UserInputService.IsKeyDown) == "function" then
        for index = 1, #STAMINA_SPRINT_KEYS do
            local ok, down = pcall(UserInputService.IsKeyDown, UserInputService, STAMINA_SPRINT_KEYS[index])
            if ok and down == true then
                return true
            end
        end
    end
    return Stamina.tracked_shift_down == true
end

local function stamina_is_latched(character, humanoid, hrp)
    if hrp and hrp.Anchored == true then
        return true
    end
    if humanoid and humanoid.Sit == true then
        return true
    end
    if Combat and Combat.latched then
        return true
    end
    if character then
        for index = 1, #STAMINA_LATCH_ATTRIBUTES do
            if stamina_truthy(character:GetAttribute(STAMINA_LATCH_ATTRIBUTES[index])) then
                return true
            end
        end
    end
    return false
end

local function stamina_compute_sprint_speed(base)
    local cfg = CONFIG.player
    local multiplier = tonumber(cfg.sprint_speed_multiplier) or 1.5
    if multiplier < 1 then
        multiplier = 1
    end
    local min_speed = tonumber(cfg.min_walk_speed) or 4
    local max_speed = tonumber(cfg.max_walk_speed) or 160
    local speed = base * multiplier
    if speed < min_speed then
        speed = min_speed
    elseif speed > max_speed then
        speed = max_speed
    end
    return speed
end

local function stamina_reset_speed_tracking()
    Stamina.base_speed = nil
    Stamina.sprint_speed = nil
    Stamina.forced_speed = nil
    Stamina.was_boosting = false
    Stamina.speed_character = nil
    Stamina.speed_humanoid = nil
end

local function stamina_restore_base_speed()
    local humanoid = Stamina.speed_humanoid
    local base = Stamina.base_speed
    local forced = Stamina.forced_speed
    if humanoid and base and forced then
        pcall(function()
            local current = tonumber(humanoid.WalkSpeed)
            if current and math.abs(current - forced) < 0.01 then
                humanoid.WalkSpeed = base
            end
        end)
    end
    Stamina.forced_speed = nil
    Stamina.was_boosting = false
end

--==============================================================
-- Ausdauer-Event (optionaler Kompatibilitaetsweg ueber ReplicatedStorage.Events.Stamina)
--==============================================================
local function stamina_reset_event_tracking()
    Stamina.event_ref = nil
    Stamina.event_folder = nil
    Stamina.last_event_at = nil
    Stamina.next_event_lookup_at = nil
end

local function stamina_find_event(now)
    local cached = Stamina.event_ref
    local cached_folder = Stamina.event_folder
    if cached and cached_folder and cached.Parent == cached_folder and cached_folder.Parent == ReplicatedStorage then
        return cached
    end
    local retry_interval = 1
    if cached ~= nil or cached_folder ~= nil then
        Stamina.event_ref = nil
        Stamina.event_folder = nil
        Stamina.last_event_at = nil
        -- Verschwundenen Event kurzfristig (0.1s) erneut suchen, damit ein
        -- neu angelegtes/ersetztes Stamina-Event schnell wieder erkannt wird.
        Stamina.next_event_lookup_at = nil
        retry_interval = 0.1
    end
    if now < (Stamina.next_event_lookup_at or 0) then
        return nil
    end
    -- Negative Treffer kurz cachen, damit nicht jeder Tick suchen muss.
    Stamina.next_event_lookup_at = now + retry_interval

    local events = ReplicatedStorage:FindFirstChild("Events")
    if not events then
        return nil
    end
    local event = events:FindFirstChild("Stamina")
    if not event then
        return nil
    end

    local is_bindable = false
    pcall(function()
        is_bindable = event:IsA("BindableEvent")
    end)
    if not is_bindable then
        return nil
    end

    Stamina.event_folder = events
    Stamina.event_ref = event
    return event
end

--- Feuert Events.Stamina("add", Menge) gedrosselt (hoechstens alle
--- stamina_event_interval Sekunden); beim Einschalten einmal erzwungen.
local function stamina_pulse_event(now, force)
    if CONFIG.player.stamina_event_enabled == false then
        return false
    end
    local event = stamina_find_event(now)
    if not event then
        return false
    end

    local interval = tonumber(CONFIG.player.stamina_event_interval) or 0.1
    if interval < 0 then
        interval = 0
    end
    local last = Stamina.last_event_at
    if not force and last ~= nil and now >= last and (now - last) < interval then
        return false
    end

    local amount = tonumber(CONFIG.player.stamina_event_add) or 10
    local ok = pcall(function()
        event:Fire("add", amount)
    end)
    if not ok then
        Stamina.event_ref = nil
        Stamina.event_folder = nil
        return false
    end
    Stamina.last_event_at = now
    return true
end

--==============================================================
-- Ausdauer-Erkennung (Attribute der Kern-Instanzen + Zahlenwerte in PlayerGui/Backpack)
--==============================================================
local STAMINA_NAME_EXCLUDES = {
    "percent",
    "pct",
    "ratio",
    "regen",
    "recover",
    "rate",
    "cooldown",
    "cost",
    "drain",
    "speed",
    "multiplier",
    "mult",
    "time",
    "duration",
    "delay",
    "last",
    "next",
    "enabled",
    "disable",
    "jump",
    "event",
    "remote",
    "action",
    "consume",
    "consumption",
    "usage",
    "threshold",
    "delta",
    "change",
    "bar",
    "fill",
    "progress",
    "display",
    "label",
    "text",
    "alpha",
    "color",
    "width",
    "height",
    "offset",
    "transparency",
    "tooltip",
}

local STAMINA_RESOURCE_WORDS = {
    "stamina",
    "energy",
    "endurance",
}

local function stamina_normalize_name(name)
    local normalized = string.lower(tostring(name or ""))
    return (string.gsub(normalized, "[%s_%-%.]", ""))
end

--- Ordnet einen Attribut-/Werte-Namen als Ausdauer-Kandidat ein.
--- Rueckgabe: role ("max" | "current" | nil), resource_key ("stamina" | "energy" | "endurance" | nil).
--- Ausschlussnamen werden VOR der Max-Pruefung geprueft, damit z. B.
--- "StaminaBar", "StaminaPercent" oder "MaxStaminaRegen" keine Ressource sind.
local function stamina_classify_name(name)
    if type(name) ~= "string" then
        return nil, nil
    end
    local normalized = stamina_normalize_name(name)
    if normalized == "" then
        return nil, nil
    end
    for index = 1, #STAMINA_NAME_EXCLUDES do
        if normalized:find(STAMINA_NAME_EXCLUDES[index], 1, true) then
            return nil, nil
        end
    end
    local resource_key = nil
    for index = 1, #STAMINA_RESOURCE_WORDS do
        if normalized:find(STAMINA_RESOURCE_WORDS[index], 1, true) then
            resource_key = STAMINA_RESOURCE_WORDS[index]
            break
        end
    end
    if not resource_key then
        return nil, nil
    end
    if normalized:find("max", 1, true)
        or normalized:find("cap", 1, true)
        or normalized:find("limit", 1, true)
    then
        return "max", resource_key
    end
    return "current", resource_key
end

local function stamina_register_target(target)
    local per_instance = Stamina.target_map[target.instance]
    if not per_instance then
        per_instance = {}
        Stamina.target_map[target.instance] = per_instance
    end
    local id = target.kind .. ":" .. string.lower(target.name)
    if per_instance[id] ~= nil then
        return false
    end
    per_instance[id] = true
    Stamina.targets[#Stamina.targets + 1] = target
    return true
end

--- Scannt die Attribute einer Kern-Instanz und registriert Ausdauer-Kandidaten
--- samt logischer Ressource ("stamina", "energy", "endurance").
local function stamina_scan_attributes(instance)
    if not instance then
        return
    end
    local ok, attrs = pcall(instance.GetAttributes, instance)
    if not ok or type(attrs) ~= "table" then
        return
    end
    for attr_name, value in pairs(attrs) do
        if type(value) == "number" then
            local role, key = stamina_classify_name(attr_name)
            if role and key then
                stamina_register_target({
                    kind = "attribute",
                    instance = instance,
                    name = attr_name,
                    role = role,
                    key = key,
                    owner = instance,
                })
            end
        end
    end
end

--- Sucht Zahlenwerte (NumberValue/IntValue) mit Ausdauer-Namen unter einem Container.
--- Laeuft nur beim periodischen Refresh, nie pro Frame.
local function stamina_scan_value_objects(root)
    if not root then
        return
    end
    local ok, descendants = pcall(root.GetDescendants, root)
    if not ok or type(descendants) ~= "table" then
        return
    end
    for index = 1, #descendants do
        local descendant = descendants[index]
        if descendant:IsA("NumberValue") or descendant:IsA("IntValue") then
            local name = descendant.Name
            local role, key = stamina_classify_name(name)
            if role and key then
                local value_ok, value = pcall(function()
                    return descendant.Value
                end)
                if value_ok and type(value) == "number" then
                    stamina_register_target({
                        kind = "value",
                        instance = descendant,
                        name = tostring(name),
                        role = role,
                        key = key,
                        owner = descendant.Parent,
                    })
                end
            end
        end
    end
end

-- Vorwaertsdeklaration: refresh_targets liest beim Auffrischen bereits
-- Kandidatenwerte, die Funktion ist aber weiter unten definiert.
local stamina_read_target

local function stamina_current_name_exact(name, key)
    local normalized = stamina_normalize_name(name)
    return normalized == key
        or normalized == ("current" .. key)
        or normalized == (key .. "current")
end

local function stamina_max_name_exact(name, key)
    local normalized = stamina_normalize_name(name)
    return normalized == ("max" .. key) or normalized == (key .. "max")
end

--- Anker-Prioritaet fuer den aktuellen Wert einer logischen Ressource:
--- 1) Charakter-Attribut, 2) Spieler-Attribut, 3) Humanoid-Attribut,
--- 4) Zahlenwert (PlayerGui/Backpack). Innerhalb einer Stufe gewinnt der exakte
--- Name ("Stamina" vor "CurrentStamina"), danach deterministisch der Name.
local function stamina_core_anchor_rank(instance, ctx)
    if ctx and ctx.character and instance == ctx.character then
        return 1
    end
    if instance == LocalPlayer then
        return 2
    end
    if ctx and ctx.humanoid and instance == ctx.humanoid then
        return 3
    end
    return 4
end

local function stamina_anchor_is_better(candidate, best, ctx)
    local candidate_rank = stamina_core_anchor_rank(candidate.instance, ctx)
    local best_rank = stamina_core_anchor_rank(best.instance, ctx)
    if candidate_rank ~= best_rank then
        return candidate_rank < best_rank
    end
    local candidate_exact = (candidate.kind == "attribute" and stamina_current_name_exact(candidate.name, candidate.key)) and 0 or 1
    local best_exact = (best.kind == "attribute" and stamina_current_name_exact(best.name, best.key)) and 0 or 1
    if candidate_exact ~= best_exact then
        return candidate_exact < best_exact
    end
    local candidate_exact_value = (candidate.kind == "value" and stamina_current_name_exact(candidate.name, candidate.key)) and 0 or 1
    local best_exact_value = (best.kind == "value" and stamina_current_name_exact(best.name, best.key)) and 0 or 1
    if candidate_exact_value ~= best_exact_value then
        return candidate_exact_value < best_exact_value
    end
    local candidate_name = tostring(candidate.kind) .. ":" .. stamina_normalize_name(candidate.name)
    local best_name = tostring(best.kind) .. ":" .. stamina_normalize_name(best.name)
    return candidate_name < best_name
end

--- Rangfolge der Max-Kandidaten fuer eine Ressource (niedriger = besser):
--- gleiche Instanz, gleicher Besitzer, Kern-Max-Attribut (Spieler, Charakter,
--- Humanoid), sonstiges. Innerhalb jeder Stufe gewinnt "MaxStamina" vor
--- "StaminaCap". Es wird nie das groesste Max einer fremden Ressource genommen.
local function stamina_core_max_rank(instance, ctx)
    if instance == LocalPlayer then
        return 1
    end
    if ctx and ctx.character and instance == ctx.character then
        return 2
    end
    if ctx and ctx.humanoid and instance == ctx.humanoid then
        return 3
    end
    return nil
end

local function stamina_max_candidate_priority(candidate, anchor, ctx)
    local exact = stamina_max_name_exact(candidate.name, anchor.key) and 0 or 1
    if candidate.instance == anchor.instance then
        return exact
    end
    if anchor.owner ~= nil and candidate.owner == anchor.owner then
        return 2 + exact
    end
    local core_rank = stamina_core_max_rank(candidate.instance, ctx)
    if core_rank then
        return 4 + (core_rank - 1) * 2 + exact
    end
    return 10 + exact
end

local function stamina_max_candidate_before(a, b, anchor, ctx)
    local priority_a = stamina_max_candidate_priority(a, anchor, ctx)
    local priority_b = stamina_max_candidate_priority(b, anchor, ctx)
    if priority_a ~= priority_b then
        return priority_a < priority_b
    end
    local name_a = stamina_normalize_name(a.name)
    local name_b = stamina_normalize_name(b.name)
    if name_a ~= name_b then
        return name_a < name_b
    end
    return tostring(a.kind) < tostring(b.kind)
end

--- Sucht Ausdauer-Attribute an Spieler, Charakter und Humanoid sowie Zahlenwerte
--- in PlayerGui/Backpack. Periodisch aufgefrischt (Intervall: regen_scan_interval).
function Stamina.refresh_targets()
    Stamina.targets = {}
    Stamina.target_map = {}
    Stamina.core_max_ref = nil
    Stamina.any_max_ref = nil
    if not LocalPlayer then
        Stamina.groups = {}
        Stamina.regen_states = {}
        Stamina.scan_at = Utils.now()
        Stamina.scan_character = nil
        return
    end

    local ctx = stamina_refresh_context()
    local character = ctx and ctx.character or nil
    local humanoid = ctx and ctx.humanoid or nil

    -- Nur die drei Kern-Instanzen liefern Attribute (drei API-Aufrufe statt
    -- GetAttributes() auf jedem einzelnen Nachfahren des Spielerbaums).
    stamina_scan_attributes(LocalPlayer)
    if character then
        stamina_scan_attributes(character)
    end
    if humanoid then
        stamina_scan_attributes(humanoid)
    end

    -- Zahlenwerte liegen typischerweise in PlayerGui (Ausdauerleiste) oder Backpack.
    -- PlayerScripts & Co. enthalten keine Ausdauerwerte und werden bewusst ausgelassen.
    stamina_scan_value_objects(LocalPlayer:FindFirstChild("PlayerGui"))
    stamina_scan_value_objects(LocalPlayer:FindFirstChild("Backpack"))

    -- Kandidaten nach logischer Ressource gruppieren. Jede Gruppe bekommt genau
    -- einen Anker (Quelle) und eine deterministisch sortierte Max-Kandidatenliste.
    local groups = {}
    for index = 1, #Stamina.targets do
        local entry = Stamina.targets[index]
        if entry.key then
            local group = groups[entry.key]
            if not group then
                group = {
                    key = entry.key,
                    currents = {},
                    max_candidates = {},
                    anchor = nil,
                    max_refs = {},
                }
                groups[entry.key] = group
            end
            if entry.role == "current" then
                group.currents[#group.currents + 1] = entry
            elseif entry.role == "max" then
                group.max_candidates[#group.max_candidates + 1] = entry
            end
        end
    end
    for _, group in pairs(groups) do
        local anchor = nil
        for index = 1, #group.currents do
            local candidate = group.currents[index]
            if anchor == nil or stamina_anchor_is_better(candidate, anchor, ctx) then
                anchor = candidate
            end
        end
        group.anchor = anchor
        if anchor then
            local refs = {}
            for index = 1, #group.max_candidates do
                local candidate = group.max_candidates[index]
                if candidate.key == anchor.key then
                    refs[#refs + 1] = candidate
                end
            end
            table.sort(refs, function(a, b)
                return stamina_max_candidate_before(a, b, anchor, ctx)
            end)
            group.max_refs = refs
        end
    end
    Stamina.groups = groups
    Stamina.core_max_ref = nil
    Stamina.any_max_ref = nil

    -- Laufzeitzustand nur behalten, wenn der Anker derselbe bleibt. Bei neuem
    -- Anker (z. B. Respawn oder neuer Name) wird die Basis neu eingelesen.
    for key, state in pairs(Stamina.regen_states) do
        local group = groups[key]
        local anchor = group and group.anchor
        if not anchor
            or state.anchor_instance ~= anchor.instance
            or state.anchor_kind ~= anchor.kind
            or state.anchor_name ~= anchor.name
        then
            Stamina.regen_states[key] = nil
        end
    end

    Stamina.scan_at = Utils.now()
    Stamina.scan_character = character
end

local function stamina_maybe_refresh_targets(force)
    local interval = tonumber(CONFIG.player.regen_scan_interval) or 2
    if interval < 0.25 then
        interval = 0.25
    end
    local now = Utils.now()
    local character = LocalPlayer and LocalPlayer.Character or nil
    local stale = force == true
        or Stamina.scan_at == nil
        or Stamina.scan_character ~= character
    if not stale then
        local elapsed = now - Stamina.scan_at
        if elapsed < 0 or elapsed >= interval then
            stale = true
        end
    end
    if stale then
        Stamina.refresh_targets()
    end
end

stamina_read_target = function(target)
    if not target or not target.instance then
        return nil
    end
    if target.kind == "attribute" then
        local ok, value = pcall(target.instance.GetAttribute, target.instance, target.name)
        if ok and type(value) == "number" then
            return value
        end
        return nil
    elseif target.kind == "value" then
        local ok, value = pcall(function()
            return target.instance.Value
        end)
        if ok and type(value) == "number" then
            return value
        end
        return nil
    end
    return nil
end

local function stamina_write_target(target, value)
    if not target or not target.instance then
        return false
    end
    if target.kind == "attribute" then
        return (pcall(target.instance.SetAttribute, target.instance, target.name, value))
    elseif target.kind == "value" then
        return (pcall(function()
            target.instance.Value = value
        end))
    end
    return false
end

--- Obergrenze einer logischen Ressource: erster gueltiger Kandidat in der
--- deterministisch sortierten Liste (gleiche Instanz, gleicher Besitzer,
--- Kern-Max-Attribut, sonstiges) - niemals das Maximum einer fremden Ressource.
--- Ohne Kandidat gilt der konfigurierte Ausdauer-Fallback.
local function stamina_group_max(group)
    local refs = group and group.max_refs
    if refs then
        for index = 1, #refs do
            local value = stamina_read_target(refs[index])
            if stamina_valid_max(value) then
                return value
            end
        end
    end
    return CONFIG.player.stamina_fallback
end

--==============================================================
-- Unendlich Ausdauer
--==============================================================
--- Haelt alle erkannten Ausdauerwerte auf ihrer ressourceneigenen Obergrenze.
--- Geschrieben wird nur, wenn ein Wert tatsaechlich darunter liegt - kein
--- Dauerfeuer von SetAttribute.
function Stamina.apply(force_pulse)
    if not LocalPlayer then
        return false
    end
    local ctx = stamina_refresh_context()
    if not ctx then
        return false
    end
    local character = ctx.character
    local humanoid = ctx.humanoid
    local now = Utils.now()

    stamina_maybe_refresh_targets(false)
    -- Legacy-Kernmaximum wie bisher live aufloesen (MaxStamina an Spieler,
    -- Charakter, Humanoid), damit Aenderungen sofort wirken. Fuer die weiteren
    -- Stamina-Spiegel gilt derselbe Wert; Energy/Endurance nutzen ihre eigene
    -- Gruppe und niemals MaxStamina.
    local core_max = get_stamina_target(LocalPlayer, character, humanoid)
    if not stamina_valid_max(core_max) then
        core_max = CONFIG.player.stamina_fallback
    end

    -- 1) Spieler-Attribut "Stamina": nur auffuellen, wenn das Spiel es bereits nutzt.
    local player_stamina = LocalPlayer:GetAttribute("Stamina")
    if type(player_stamina) == "number" and math.abs(player_stamina - core_max) > STAMINA_EPSILON then
        LocalPlayer:SetAttribute("Stamina", core_max)
    end

    -- 2) Charakter-Attribut "Stamina" (Hauptwert). Weicht der Wert vom Maximum ab
    --    (auch nach oben, z. B. wenn MaxStamina entfernt wurde), wird angeglichen.
    local char_stamina = character:GetAttribute("Stamina")
    if type(char_stamina) ~= "number" or math.abs(char_stamina - core_max) > STAMINA_EPSILON then
        character:SetAttribute("Stamina", core_max)
    end

    -- 3) Jump-Sperre nur loesen, wenn sie gesetzt ist.
    if character:GetAttribute("DisableJump") ~= false then
        character:SetAttribute("DisableJump", false)
    end

    -- 4) Humanoid-Attribut nur auffuellen, wenn das Spiel es selbst angelegt hat.
    --    Wert = Maximum (kein math.huge: das bringt UI-Rechnungen und Checks durcheinander).
    if humanoid then
        local humanoid_stamina = humanoid:GetAttribute("Stamina")
        if type(humanoid_stamina) == "number" and math.abs(humanoid_stamina - core_max) > STAMINA_EPSILON then
            humanoid:SetAttribute("Stamina", core_max)
        end
    end

    -- 5) Alle ressourcenbezogenen aktuellen Werte (Stamina-Spiegel, Energy,
    --    Endurance, Zahlenwerte in PlayerGui/Backpack) auf ihr eigenes Maximum setzen.
    for key, group in pairs(Stamina.groups) do
        local max_value = key == "stamina" and core_max or stamina_group_max(group)
        if stamina_valid_max(max_value) then
            for index = 1, #group.currents do
                local entry = group.currents[index]
                local current = stamina_read_target(entry)
                if type(current) == "number" and current < max_value - STAMINA_EPSILON then
                    stamina_write_target(entry, max_value)
                end
            end
        end
    end

    -- Kompatibilitaets-Event: gedrosselt hoechstens alle stamina_event_interval
    -- Sekunden, beim Einschalten einmal erzwungen. Der Event-Cache verhindert
    -- eine Suche pro Tick, solange Events.Stamina existiert.
    stamina_pulse_event(now, force_pulse == true)
    return true
end

--==============================================================
-- Ausdauer-Regeneration (deterministisch, 1x bis 5x)
--==============================================================
--- Erholt jede logische Ressource (Stamina, Energy, Endurance) gleichmaessig:
---   Zuwachs pro Sekunde = ressourceneigenes Maximum * regen_fallback_rate
---                        * Multiplikator
--- (bei regen_fallback_rate = 0.1 also 10 %/s bei 1x, 50 %/s bei 5x).
--- Pro Ressource gibt es genau einen Anker (Quelle). Alle erkannten Spiegel
--- (z. B. Charakter-/Spieler-/Humanoid-Attribut und HUD-Zahlenwerte) werden pro
--- Tick mit demselben Zielwert beschrieben. Aendert das Spiel den Anker
--- (Verbrauch oder eigene Regeneration), wird der beobachtete Wert zur neuen
--- Basis; derselbe Fortschritt wird nie auf mehrere Spiegel addiert.
--- Die Erholung laeuft bei lebendigem Charakter in jedem Frame gleichmaessig
--- weiter - auch beim Sprinten und waehrend eines Latch. Verbraucht das Spiel
--- Ausdauer, wird der beobachtete Ankerwert zur neuen Basis und der Zuwachs
--- kommt obendrauf. Bei aktivem Unendlich Ausdauer ist die Regeneration
--- ausgesetzt (kein doppelter Schreiber).
function Stamina.apply_regen(delta_time)
    if Stamina.enabled or not Stamina.fast_regen or not LocalPlayer then
        return 0
    end
    local ctx = stamina_refresh_context()
    if not ctx or not ctx.humanoid or not ctx.alive then
        return 0
    end

    local dt = tonumber(delta_time) or 0
    if dt <= 0 then
        return 0
    elseif dt > 1 then
        dt = 1
    end

    local cfg = CONFIG.player
    local min_mult = tonumber(cfg.min_regen_multiplier) or 1
    local max_mult = tonumber(cfg.max_regen_multiplier) or 5
    if max_mult < min_mult then
        max_mult = min_mult
    end
    local multiplier = tonumber(Stamina.regen_multiplier) or tonumber(cfg.default_regen_multiplier) or min_mult
    if multiplier < min_mult then
        multiplier = min_mult
    elseif multiplier > max_mult then
        multiplier = max_mult
    end
    local base_rate = tonumber(cfg.regen_fallback_rate) or 0.1
    if base_rate < 0 then
        base_rate = 0
    end

    stamina_maybe_refresh_targets(false)
    local boosted_total = 0

    for key, group in pairs(Stamina.groups) do
        local anchor = group.anchor
        local max_value = stamina_group_max(group)
        local observed = anchor and stamina_read_target(anchor) or nil
        if anchor and stamina_valid_max(max_value) and type(observed) == "number" then
            local state = Stamina.regen_states[key]
            if state == nil
                or state.anchor_instance ~= anchor.instance
                or state.anchor_kind ~= anchor.kind
                or state.anchor_name ~= anchor.name
            then
                state = {
                    anchor_instance = anchor.instance,
                    anchor_kind = anchor.kind,
                    anchor_name = anchor.name,
                    value = observed,
                    initialized = false,
                }
                Stamina.regen_states[key] = state
            end

            local baseline
            if not state.initialized then
                baseline = observed
                state.initialized = true
            elseif math.abs(observed - state.value) > STAMINA_EPSILON then
                -- Das Spiel hat den Anker seit unserem letzten Schreiben veraendert
                -- (Verbrauch oder eigene Regeneration). Diesen Wert als neue Basis
                -- uebernehmen, statt den Fortschritt doppelt zu zaehlen.
                baseline = observed
            else
                baseline = state.value
            end

            local target = baseline
            if baseline < max_value - STAMINA_EPSILON then
                local gain = max_value * base_rate * multiplier * dt
                if gain > 0 then
                    target = math.min(max_value, baseline + gain)
                end
            end

            -- Auch ohne Zuwachs (z. B. am Maximum) alle Spiegel angleichen.
            local need_write = target > baseline + 1e-9
            if not need_write then
                for index = 1, #group.currents do
                    local current = stamina_read_target(group.currents[index])
                    if type(current) == "number" and math.abs(current - target) > STAMINA_EPSILON then
                        need_write = true
                        break
                    end
                end
            end

            if need_write then
                local anchor_ok = true
                for index = 1, #group.currents do
                    local entry = group.currents[index]
                    local current = stamina_read_target(entry)
                    if type(current) ~= "number" or math.abs(current - target) > STAMINA_EPSILON then
                        local ok = stamina_write_target(entry, target)
                        if entry == anchor and not ok then
                            anchor_ok = false
                        end
                    end
                end
                if anchor_ok then
                    if target > baseline + 1e-9 then
                        boosted_total += (target - baseline)
                    end
                    state.value = target
                else
                    state.value = observed
                end
            else
                state.value = target
            end
        end
    end
    return boosted_total
end

--==============================================================
-- Lebensregeneration (eigenstaendig, deterministisch, 1x bis 5x)
--==============================================================
--- Heilt monoton und gleichmaessig mit dem eigenen Lebens-Faktor:
---   Zuwachs pro Sekunde = MaxHealth * life_regen_base_rate * Multiplikator
--- (bei life_regen_base_rate = 0.1 also 10 %/s bei 1x, 50 %/s bei 5x).
--- Der zuletzt geschriebene Wert ist die Basis; jede externe Aenderung
--- (Schaden oder Fremdheilung) setzt die Basis auf den beobachteten Wert
--- zurueck, statt einen Doppel-/Verlustzuwachs zu erzeugen. Ein Heartbeat
--- ohne Zeitfortschritt (dt <= 0) heilt nicht. Laeuft unabhaengig von
--- Ausdauer-Regeneration und Unendlich Ausdauer.
function Stamina.apply_life_regen(delta_time)
    if not Stamina.life_regen or not LocalPlayer then
        return false
    end
    local ctx = stamina_refresh_context()
    if not ctx or not ctx.humanoid then
        Stamina.life_state = nil
        return false
    end
    if not ctx.alive then
        Stamina.life_state = nil
        return false
    end

    local dt = tonumber(delta_time) or 0
    if dt <= 0 then
        return false
    elseif dt > 1 then
        dt = 1
    end

    local cfg = CONFIG.player
    local min_mult = tonumber(cfg.min_life_regen_multiplier) or 1
    local max_mult = tonumber(cfg.max_life_regen_multiplier) or 5
    if max_mult < min_mult then
        max_mult = min_mult
    end
    local multiplier = tonumber(Stamina.life_regen_multiplier) or tonumber(cfg.default_life_regen_multiplier) or min_mult
    if multiplier < min_mult then
        multiplier = min_mult
    elseif multiplier > max_mult then
        multiplier = max_mult
    end
    local base_rate = tonumber(cfg.life_regen_base_rate) or 0.1
    if base_rate < 0 then
        base_rate = 0
    end

    local humanoid = ctx.humanoid
    local health = tonumber(humanoid.Health) or 0
    if health <= 0 then
        Stamina.life_state = nil
        return false
    end
    local max_health = tonumber(humanoid.MaxHealth) or 100
    if max_health <= 0 then
        max_health = 100
    end
    if health >= max_health then
        Stamina.life_state = nil
        return false
    end

    local state = Stamina.life_state
    if state == nil or state.character ~= ctx.character or state.humanoid ~= humanoid then
        state = {
            character = ctx.character,
            humanoid = humanoid,
            value = health,
        }
        Stamina.life_state = state
    end

    local baseline
    if math.abs(health - state.value) > STAMINA_EPSILON then
        baseline = health
    else
        baseline = state.value
    end

    local gain = max_health * base_rate * multiplier * dt
    if gain <= 0 then
        state.value = baseline
        return false
    end

    local target = math.min(max_health, baseline + gain)
    if target <= health + 1e-6 then
        state.value = health
        return false
    end
    local ok = pcall(function()
        humanoid.Health = target
    end)
    if ok then
        state.value = target
    else
        state.value = health
    end
    return ok
end

--==============================================================
-- Sprinttempo (Teil von Unendlich Ausdauer)
--==============================================================
function Stamina.enforce_speed()
    if not Stamina.enabled then
        return false
    end
    local ctx = stamina_refresh_context()
    if not ctx or not ctx.humanoid or not ctx.hrp then
        return false
    end
    local character = ctx.character
    local humanoid = ctx.humanoid
    local hrp = ctx.hrp

    local cfg = CONFIG.player
    local min_speed = tonumber(cfg.min_walk_speed) or 4
    local max_speed = tonumber(cfg.max_walk_speed) or 160

    if Stamina.speed_character ~= character or Stamina.speed_humanoid ~= humanoid then
        stamina_reset_speed_tracking()
        Stamina.speed_character = character
        Stamina.speed_humanoid = humanoid
    end

    if not ctx.alive then
        stamina_restore_base_speed()
        return false
    end

    local walk = tonumber(humanoid.WalkSpeed)
    if not walk or walk <= 0 then
        -- Bewegungs- oder Kontrollsperre (z. B. Stun/Latch): nicht hineinschreiben.
        Stamina.forced_speed = nil
        Stamina.was_boosting = false
        return false
    end

    local forced_before = Stamina.forced_speed
    local owned = forced_before ~= nil and math.abs(walk - forced_before) < 0.01
    if forced_before ~= nil and not owned then
        Stamina.forced_speed = nil
        if walk > forced_before then
            -- Das Spiel hat bereits ein hoeheres Tempo (eigenes Sprinten/Buff) gesetzt:
            -- nicht weiter erhoehen, nur beobachten.
        elseif walk >= min_speed and walk <= max_speed then
            -- Das Spiel hat unseren Wert nach unten ueberschrieben -> neue Basis uebernehmen.
            Stamina.base_speed = walk
        end
    elseif forced_before == nil and not Stamina.was_boosting and walk >= min_speed and walk <= max_speed then
        Stamina.base_speed = walk
    end

    if Stamina.base_speed == nil then
        if walk >= min_speed and walk <= max_speed then
            Stamina.base_speed = walk
        else
            Stamina.base_speed = tonumber(cfg.base_speed_fallback) or 16
        end
    end

    local blocked = stamina_is_latched(character, humanoid, hrp)
    local move_dir = humanoid.MoveDirection
    local moving = move_dir ~= nil and move_dir.Magnitude ~= nil and move_dir.Magnitude > 0.05
    local wants_sprint = (not blocked) and moving and stamina_shift_down()
    Stamina.sprint_speed = stamina_compute_sprint_speed(Stamina.base_speed)

    if not wants_sprint then
        if Stamina.forced_speed ~= nil or Stamina.was_boosting then
            stamina_restore_base_speed()
        end
        return false
    end

    local target = Stamina.sprint_speed
    local changed = false
    if walk < target - 0.01 then
        local ok = pcall(function()
            humanoid.WalkSpeed = target
        end)
        if ok then
            Stamina.forced_speed = target
            changed = true
        end
    elseif owned and target < walk - 0.01 then
        local ok = pcall(function()
            humanoid.WalkSpeed = target
        end)
        if ok then
            Stamina.forced_speed = target
            changed = true
        end
    elseif owned then
        Stamina.forced_speed = target
    else
        Stamina.forced_speed = nil
    end
    Stamina.was_boosting = true
    return changed
end

--==============================================================
-- UI-Aktualisierung
--==============================================================
function Stamina.update_toggle_ui()
    apply_toggle_style(Stamina.toggle_button, Stamina.enabled)
end

local function stamina_format_multiplier(value)
    return tostring(value) .. "x"
end

function Stamina.set_life_regen_multiplier(value)
    local cfg = CONFIG.player
    local min_mult = tonumber(cfg.min_life_regen_multiplier) or 1
    local max_mult = tonumber(cfg.max_life_regen_multiplier) or 5
    if max_mult < min_mult then
        max_mult = min_mult
    end
    local step = math.max(tonumber(cfg.life_regen_multiplier_step) or 1, 1)
    local clamped = math.clamp(tonumber(value) or cfg.default_life_regen_multiplier, min_mult, max_mult)
    local rounded = math.clamp(math.floor(clamped / step + 0.5) * step, min_mult, max_mult)
    Stamina.life_regen_multiplier = rounded

    local span = math.max(max_mult - min_mult, 1)
    local ratio = math.clamp((rounded - min_mult) / span, 0, 1)
    if Stamina.life_slider then
        Stamina.life_slider.fill.Size = UDim2.new(ratio, 0, 1, 0)
        Stamina.life_slider.knob.Position = UDim2.new(ratio, 0, 0.5, 0)
    end
    if Stamina.life_value_label then
        Stamina.life_value_label.Text = stamina_format_multiplier(rounded)
    end
    return rounded
end

function Stamina.update_life_ui()
    apply_toggle_style(Stamina.life_toggle_button, Stamina.life_regen)
    Stamina.set_life_regen_multiplier(Stamina.life_regen_multiplier)
end

function Stamina.set_regen_multiplier(value)
    local cfg = CONFIG.player
    local min_mult = tonumber(cfg.min_regen_multiplier) or 1
    local max_mult = tonumber(cfg.max_regen_multiplier) or 5
    if max_mult < min_mult then
        max_mult = min_mult
    end
    local step = math.max(tonumber(cfg.regen_multiplier_step) or 1, 1)
    local clamped = math.clamp(tonumber(value) or cfg.default_regen_multiplier, min_mult, max_mult)
    local rounded = math.clamp(math.floor(clamped / step + 0.5) * step, min_mult, max_mult)
    Stamina.regen_multiplier = rounded

    local span = math.max(max_mult - min_mult, 1)
    local ratio = math.clamp((rounded - min_mult) / span, 0, 1)
    if Stamina.regen_slider then
        Stamina.regen_slider.fill.Size = UDim2.new(ratio, 0, 1, 0)
        Stamina.regen_slider.knob.Position = UDim2.new(ratio, 0, 0.5, 0)
    end
    if Stamina.regen_value_label then
        Stamina.regen_value_label.Text = stamina_format_multiplier(rounded)
    end
    return rounded
end

function Stamina.update_regen_ui()
    apply_toggle_style(Stamina.regen_toggle_button, Stamina.fast_regen)
    Stamina.set_regen_multiplier(Stamina.regen_multiplier)
end

--==============================================================
-- Ticker & Schalter
--==============================================================
local function stamina_report_error(kind, err)
    local now = Utils.now()
    local last = Stamina.last_error_at
    if last == nil or now < last or (now - last) >= 5 then
        Stamina.last_error_at = now
        if kind == "Ausdauer-Regeneration" then
            Stamina.last_regen_error_at = now
        end
        warn(string.format("[%s] %s fehlgeschlagen: %s", CONFIG.short_name, kind, tostring(err)))
    end
end

local function stamina_run_guarded(kind, callback, ...)
    local ok, err = pcall(callback, ...)
    if not ok then
        stamina_report_error(kind, err)
    end
    return ok
end

--- Ein Ticker pro Frame; jeder Schritt ist einzeln abgesichert, damit ein Fehler
--- in einem Modul die anderen nicht blockiert.
local function stamina_tick(delta_time)
    if not LocalPlayer then
        return
    end
    local ctx = stamina_refresh_context()
    if not ctx then
        return
    end
    if Stamina.enabled then
        stamina_run_guarded("Unendlich Ausdauer", Stamina.apply, false)
    elseif Stamina.fast_regen then
        stamina_run_guarded("Ausdauer-Regeneration", Stamina.apply_regen, delta_time)
    end
    if Stamina.life_regen then
        stamina_run_guarded("Lebensregeneration", Stamina.apply_life_regen, delta_time)
    end
    if Stamina.enabled then
        stamina_run_guarded("Sprinttempo", Stamina.enforce_speed)
    end
end

local function stamina_should_run()
    return Stamina.enabled or Stamina.fast_regen or Stamina.life_regen
end

local function stamina_sync_connection()
    local should_run = stamina_should_run()
    if should_run and not State.stamina_connection then
        State.stamina_connection = Utils.connect(RunService.Heartbeat, function(delta_time)
            if stamina_should_run() then
                stamina_tick(delta_time)
            end
        end)
    elseif not should_run and State.stamina_connection then
        Utils.disconnect(State.stamina_connection)
        State.stamina_connection = nil
        Stamina.last_error_at = nil
        Stamina.last_regen_error_at = nil
    end
end

local function stamina_disconnect_input_trackers()
    if Stamina.input_began_connection then
        Utils.disconnect(Stamina.input_began_connection)
        Stamina.input_began_connection = nil
    end
    if Stamina.input_ended_connection then
        Utils.disconnect(Stamina.input_ended_connection)
        Stamina.input_ended_connection = nil
    end
end

local function stamina_connect_input_trackers()
    if not Stamina.input_began_connection then
        Stamina.input_began_connection = Utils.connect(UserInputService.InputBegan, function(input)
            if input and stamina_is_sprint_key(input.KeyCode) then
                Stamina.tracked_shift_down = true
            end
        end)
    end
    if not Stamina.input_ended_connection then
        Stamina.input_ended_connection = Utils.connect(UserInputService.InputEnded, function(input)
            if input and stamina_is_sprint_key(input.KeyCode) then
                Stamina.tracked_shift_down = false
            end
        end)
    end
end

function Stamina.set_enabled(enabled)
    enabled = enabled == true
    if Stamina.enabled == enabled then
        Stamina.update_toggle_ui()
        return
    end

    if enabled then
        Stamina.enabled = true
        stamina_reset_event_tracking()
        local ok_apply, err_apply = pcall(Stamina.apply, true)
        if not ok_apply then
            stamina_report_error("Unendlich Ausdauer", err_apply)
        end
        local ok_speed, err_speed = pcall(Stamina.enforce_speed)
        if not ok_speed then
            stamina_report_error("Sprinttempo", err_speed)
        end
        stamina_connect_input_trackers()
        stamina_sync_connection()
        Stamina.update_toggle_ui()
        GUI.set_status("Unendlich Ausdauer an")
    else
        Stamina.enabled = false
        stamina_restore_base_speed()
        stamina_reset_speed_tracking()
        stamina_reset_event_tracking()
        Stamina.tracked_shift_down = false
        stamina_disconnect_input_trackers()
        stamina_sync_connection()
        Stamina.update_toggle_ui()
        GUI.set_status("Unendlich Ausdauer aus")
    end
end

function Stamina.set_life_regen(enabled)
    enabled = enabled == true
    if Stamina.life_regen == enabled then
        Stamina.update_life_ui()
        return
    end
    Stamina.life_regen = enabled
    Stamina.life_state = nil
    stamina_sync_connection()
    Stamina.update_life_ui()
    GUI.set_status(enabled and "Lebensregeneration an" or "Lebensregeneration aus")
end

function Stamina.set_fast_regen(enabled)
    enabled = enabled == true
    if Stamina.fast_regen == enabled then
        Stamina.update_regen_ui()
        return
    end
    Stamina.fast_regen = enabled
    Stamina.tracks = {}
    Stamina.regen_states = {}
    if enabled then
        Stamina.refresh_targets()
    else
        Stamina.last_regen_error_at = nil
    end
    stamina_sync_connection()
    Stamina.update_regen_ui()
    GUI.set_status(enabled and "Ausdauer-Regeneration an" or "Ausdauer-Regeneration aus")
end

function Stamina.shutdown()
    Stamina.enabled = false
    Stamina.life_regen = false
    Stamina.fast_regen = false
    Stamina.life_regen_multiplier = CONFIG.player.default_life_regen_multiplier
    Stamina.regen_multiplier = CONFIG.player.default_regen_multiplier
    if State.stamina_connection then
        Utils.disconnect(State.stamina_connection)
        State.stamina_connection = nil
    end
    if State.stamina_speed_connection then
        Utils.disconnect(State.stamina_speed_connection)
        State.stamina_speed_connection = nil
    end
    if State.healing_connection then
        Utils.disconnect(State.healing_connection)
        State.healing_connection = nil
    end
    if State.stamina_regen_connection then
        Utils.disconnect(State.stamina_regen_connection)
        State.stamina_regen_connection = nil
    end
    stamina_disconnect_input_trackers()
    stamina_restore_base_speed()
    stamina_reset_speed_tracking()
    stamina_reset_event_tracking()
    Stamina.tracked_shift_down = false
    Stamina.toggle_button = nil
    Stamina.life_toggle_button = nil
    Stamina.life_slider = nil
    Stamina.life_value_label = nil
    Stamina.regen_toggle_button = nil
    Stamina.regen_slider = nil
    Stamina.regen_value_label = nil
    Stamina.targets = {}
    Stamina.target_map = {}
    Stamina.groups = {}
    Stamina.tracks = {}
    Stamina.regen_states = {}
    Stamina.life_state = nil
    Stamina.scan_at = nil
    Stamina.scan_character = nil
    Stamina.last_regen_error_at = nil
    Stamina.last_error_at = nil
    Stamina.core_max_ref = nil
    Stamina.any_max_ref = nil
    stamina_ctx.character = nil
    stamina_ctx.humanoid = nil
    stamina_ctx.hrp = nil
    stamina_ctx.alive = false
end

function Stamina.build_page(page)
    Utils.create("TextLabel", {
        Name = "Heading",
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
        Text = "Spieler",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextColor3 = CONFIG.text,
        TextSize = 22,
        Font = Enum.Font.GothamBold,
        Parent = page,
    })

    Utils.create("TextLabel", {
        Name = "SubHeading",
        Position = UDim2.new(0, 0, 0, 32),
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        Text = "Funktionen für deinen eigenen Charakter. Änderungen wirken sofort.",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        TextColor3 = CONFIG.text_muted,
        TextSize = 13,
        Font = Enum.Font.Gotham,
        Parent = page,
    })

    local card = Utils.create("Frame", {
        Name = "PlayerSettings",
        Position = UDim2.new(0, 0, 0, 78),
        Size = UDim2.new(1, 0, 0, 330),
        BackgroundColor3 = CONFIG.panel,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        Parent = page,
    })
    Utils.corner(card, 10)
    Utils.stroke(card, CONFIG.panel_border, 0.3, 1)
    Utils.pad(card, 14)

    local toggle_row = Utils.create("Frame", {
        Name = "StaminaRow",
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 1,
        Parent = card,
    })

    Utils.create("TextLabel", {
        Name = "StaminaLabel",
        Size = UDim2.new(0.7, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "Unendlich Ausdauer",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text,
        TextSize = 14,
        Font = Enum.Font.GothamMedium,
        Parent = toggle_row,
    })

    Stamina.toggle_button = Utils.create("TextButton", {
        Name = "StaminaToggle",
        Position = UDim2.new(1, 0, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        Size = UDim2.fromOffset(68, 26),
        BackgroundColor3 = CONFIG.panel_light,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "AUS",
        TextColor3 = CONFIG.text_muted,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        Parent = toggle_row,
    })
    Utils.corner(Stamina.toggle_button, 13)
    Utils.stroke(Stamina.toggle_button, CONFIG.panel_border, 0.3, 1)
    GUI.attach_press_animation(Stamina.toggle_button)
    Utils.connect(Stamina.toggle_button.Activated, function()
        Stamina.set_enabled(not Stamina.enabled)
    end)

    Utils.create("TextLabel", {
        Name = "StaminaDescription",
        Position = UDim2.new(0, 0, 0, 28),
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 1,
        Text = "Hält deine Ausdauer oben, hebt Jump-Sperren auf und hält beim Sprinten (Shift) das Sprinttempo aktiv.",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        Parent = card,
    })

    local life_row = Utils.create("Frame", {
        Name = "LifeRow",
        Position = UDim2.new(0, 0, 0, 58),
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 1,
        Parent = card,
    })

    Utils.create("TextLabel", {
        Name = "LifeLabel",
        Size = UDim2.new(0.7, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "Lebensregeneration",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text,
        TextSize = 14,
        Font = Enum.Font.GothamMedium,
        Parent = life_row,
    })

    Stamina.life_toggle_button = Utils.create("TextButton", {
        Name = "LifeToggle",
        Position = UDim2.new(1, 0, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        Size = UDim2.fromOffset(68, 26),
        BackgroundColor3 = CONFIG.panel_light,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "AUS",
        TextColor3 = CONFIG.text_muted,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        Parent = life_row,
    })
    Utils.corner(Stamina.life_toggle_button, 13)
    Utils.stroke(Stamina.life_toggle_button, CONFIG.panel_border, 0.3, 1)
    GUI.attach_press_animation(Stamina.life_toggle_button)
    Utils.connect(Stamina.life_toggle_button.Activated, function()
        Stamina.set_life_regen(not Stamina.life_regen)
    end)

    Utils.create("TextLabel", {
        Name = "LifeDescription",
        Position = UDim2.new(0, 0, 0, 86),
        Size = UDim2.new(1, 0, 0, 14),
        BackgroundTransparency = 1,
        Text = "Regeneriert dein Leben automatisch: 1x = 10 % Max-LP/s.",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        Parent = card,
    })

    Utils.create("Frame", {
        Name = "Divider",
        Position = UDim2.new(0, 0, 0, 104),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = CONFIG.panel_light,
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        Parent = card,
    })

    Utils.create("TextLabel", {
        Name = "LifeMultiplierLabel",
        Position = UDim2.new(0, 0, 0, 113),
        Size = UDim2.new(0.6, 0, 0, 16),
        BackgroundTransparency = 1,
        Text = "Regenerationsfaktor",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text,
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
        Parent = card,
    })
    Stamina.life_value_label = Utils.create("TextLabel", {
        Name = "LifeMultiplierValue",
        Position = UDim2.new(0.4, 0, 0, 113),
        Size = UDim2.new(0.6, 0, 0, 16),
        BackgroundTransparency = 1,
        Text = "",
        TextXAlignment = Enum.TextXAlignment.Right,
        TextColor3 = CONFIG.accent,
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        Parent = card,
    })

    local slider_hit = Utils.create("Frame", {
        Name = "LifeMultiplierSlider",
        Position = UDim2.new(0, 0, 0, 135),
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
        Active = true,
        Parent = card,
    })

    local track = Utils.create("Frame", {
        Name = "Track",
        Position = UDim2.new(0, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.new(1, 0, 0, 6),
        BackgroundColor3 = CONFIG.panel_light,
        BorderSizePixel = 0,
        Parent = slider_hit,
    })
    Utils.corner(track, 3)

    local fill = Utils.create("Frame", {
        Name = "Fill",
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = CONFIG.accent,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        Parent = track,
    })
    Utils.corner(fill, 3)

    local knob = Utils.create("Frame", {
        Name = "Knob",
        Position = UDim2.new(0, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = CONFIG.accent,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = slider_hit,
    })
    Utils.corner(knob, 7)
    Utils.stroke(knob, CONFIG.background, 0.25, 2)

    Stamina.life_slider = {
        track = track,
        fill = fill,
        knob = knob,
        hit = slider_hit,
    }

    Utils.create("TextLabel", {
        Name = "LifeMultiplierMin",
        Position = UDim2.new(0, 0, 0, 160),
        Size = UDim2.new(0.5, 0, 0, 12),
        BackgroundTransparency = 1,
        Text = stamina_format_multiplier(CONFIG.player.min_life_regen_multiplier),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        Parent = card,
    })
    Utils.create("TextLabel", {
        Name = "LifeMultiplierMax",
        Position = UDim2.new(0.5, 0, 0, 160),
        Size = UDim2.new(0.5, 0, 0, 12),
        BackgroundTransparency = 1,
        Text = stamina_format_multiplier(CONFIG.player.max_life_regen_multiplier),
        TextXAlignment = Enum.TextXAlignment.Right,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        Parent = card,
    })

    Utils.create("Frame", {
        Name = "RegenDivider",
        Position = UDim2.new(0, 0, 0, 182),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = CONFIG.panel_light,
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        Parent = card,
    })

    local regen_row = Utils.create("Frame", {
        Name = "RegenRow",
        Position = UDim2.new(0, 0, 0, 192),
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 1,
        Parent = card,
    })

    Utils.create("TextLabel", {
        Name = "RegenLabel",
        Size = UDim2.new(0.7, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "Ausdauer-Regeneration",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text,
        TextSize = 14,
        Font = Enum.Font.GothamMedium,
        Parent = regen_row,
    })

    Stamina.regen_toggle_button = Utils.create("TextButton", {
        Name = "RegenToggle",
        Position = UDim2.new(1, 0, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        Size = UDim2.fromOffset(68, 26),
        BackgroundColor3 = CONFIG.panel_light,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "AUS",
        TextColor3 = CONFIG.text_muted,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        Parent = regen_row,
    })
    Utils.corner(Stamina.regen_toggle_button, 13)
    Utils.stroke(Stamina.regen_toggle_button, CONFIG.panel_border, 0.3, 1)
    GUI.attach_press_animation(Stamina.regen_toggle_button)
    Utils.connect(Stamina.regen_toggle_button.Activated, function()
        Stamina.set_fast_regen(not Stamina.fast_regen)
    end)

    Utils.create("TextLabel", {
        Name = "RegenDescription",
        Position = UDim2.new(0, 0, 0, 222),
        Size = UDim2.new(1, 0, 0, 16),
        BackgroundTransparency = 1,
        Text = "Beschleunigt die Ausdauer-Regeneration: 1x = 10 %/s, 5x = 50 %/s (auch beim Sprinten).",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        Parent = card,
    })

    Utils.create("TextLabel", {
        Name = "RegenMultiplierLabel",
        Position = UDim2.new(0, 0, 0, 244),
        Size = UDim2.new(0.6, 0, 0, 16),
        BackgroundTransparency = 1,
        Text = "Regenerationsfaktor",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text,
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
        Parent = card,
    })
    Stamina.regen_value_label = Utils.create("TextLabel", {
        Name = "RegenMultiplierValue",
        Position = UDim2.new(0.4, 0, 0, 244),
        Size = UDim2.new(0.6, 0, 0, 16),
        BackgroundTransparency = 1,
        Text = "",
        TextXAlignment = Enum.TextXAlignment.Right,
        TextColor3 = CONFIG.accent,
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        Parent = card,
    })

    local regen_slider_hit = Utils.create("Frame", {
        Name = "RegenMultiplierSlider",
        Position = UDim2.new(0, 0, 0, 266),
        Size = UDim2.new(1, 0, 0, 24),
        BackgroundTransparency = 1,
        Active = true,
        Parent = card,
    })

    local regen_track = Utils.create("Frame", {
        Name = "Track",
        Position = UDim2.new(0, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.new(1, 0, 0, 6),
        BackgroundColor3 = CONFIG.panel_light,
        BorderSizePixel = 0,
        Parent = regen_slider_hit,
    })
    Utils.corner(regen_track, 3)

    local regen_fill = Utils.create("Frame", {
        Name = "Fill",
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = CONFIG.accent,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        Parent = regen_track,
    })
    Utils.corner(regen_fill, 3)

    local regen_knob = Utils.create("Frame", {
        Name = "Knob",
        Position = UDim2.new(0, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = CONFIG.accent,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = regen_slider_hit,
    })
    Utils.corner(regen_knob, 7)
    Utils.stroke(regen_knob, CONFIG.background, 0.25, 2)

    Stamina.regen_slider = {
        track = regen_track,
        fill = regen_fill,
        knob = regen_knob,
        hit = regen_slider_hit,
    }

    Utils.create("TextLabel", {
        Name = "RegenMultiplierMin",
        Position = UDim2.new(0, 0, 0, 292),
        Size = UDim2.new(0.5, 0, 0, 12),
        BackgroundTransparency = 1,
        Text = stamina_format_multiplier(CONFIG.player.min_regen_multiplier),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        Parent = card,
    })
    Utils.create("TextLabel", {
        Name = "RegenMultiplierMax",
        Position = UDim2.new(0.5, 0, 0, 292),
        Size = UDim2.new(0.5, 0, 0, 12),
        BackgroundTransparency = 1,
        Text = stamina_format_multiplier(CONFIG.player.max_regen_multiplier),
        TextXAlignment = Enum.TextXAlignment.Right,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        Parent = card,
    })

    Utils.create("TextLabel", {
        Name = "Hint",
        Position = UDim2.new(0, 0, 0, 420),
        Size = UDim2.new(1, 0, 0, 46),
        BackgroundTransparency = 1,
        Text = "Gilt nur für dich. Beide Regenerationen sind unabhängig schaltbar; 1x = 10 % des Maximums pro Sekunde, 5x = 50 %.",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        TextColor3 = CONFIG.text_muted,
        TextSize = 12,
        Font = Enum.Font.Gotham,
        Parent = page,
    })

    local dragging_slider = false

    local function set_life_from_screen_x(x)
        if not Stamina.life_slider then
            return
        end
        local track_frame = Stamina.life_slider.track
        local track_width = math.max(track_frame.AbsoluteSize.X, 1)
        local ratio = math.clamp((x - track_frame.AbsolutePosition.X) / track_width, 0, 1)
        local cfg = CONFIG.player
        Stamina.set_life_regen_multiplier(cfg.min_life_regen_multiplier + (cfg.max_life_regen_multiplier - cfg.min_life_regen_multiplier) * ratio)
    end

    Utils.connect(slider_hit.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        then
            dragging_slider = true
            set_life_from_screen_x(input.Position.X)
            GUI.animate_knob(knob, true)
        end
    end)

    Utils.connect(UserInputService.InputChanged, function(input)
        if not dragging_slider then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
        then
            set_life_from_screen_x(input.Position.X)
        end
    end)

    Utils.connect(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        then
            local was_dragging = dragging_slider
            dragging_slider = false
            if was_dragging then
                GUI.animate_knob(knob, false)
            end
        end
    end)

    local dragging_regen = false

    local function set_regen_from_screen_x(x)
        if not Stamina.regen_slider then
            return
        end
        local track_frame = Stamina.regen_slider.track
        local track_width = math.max(track_frame.AbsoluteSize.X, 1)
        local ratio = math.clamp((x - track_frame.AbsolutePosition.X) / track_width, 0, 1)
        local cfg = CONFIG.player
        Stamina.set_regen_multiplier(cfg.min_regen_multiplier + (cfg.max_regen_multiplier - cfg.min_regen_multiplier) * ratio)
    end

    Utils.connect(regen_slider_hit.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        then
            dragging_regen = true
            set_regen_from_screen_x(input.Position.X)
            GUI.animate_knob(regen_knob, true)
        end
    end)

    Utils.connect(UserInputService.InputChanged, function(input)
        if not dragging_regen then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
        then
            set_regen_from_screen_x(input.Position.X)
        end
    end)

    Utils.connect(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        then
            local was_dragging = dragging_regen
            dragging_regen = false
            if was_dragging then
                GUI.animate_knob(regen_knob, false)
            end
        end
    end)

    Stamina.update_toggle_ui()
    Stamina.update_life_ui()
    Stamina.update_regen_ui()
end

--==============================================================
-- 4.11 KAMPF-MODUL (AUTO-ATTACK & AUTO-LUNGE)
--==============================================================
local COMBAT_TARGET_FOLDERS = { "FeralNPCs", "FeralMice", "FeralCrows", "FeralCritters" }
local LATCH_BOOLEAN_ATTRIBUTES = {
    "Latched",
    "Lunging",
    "IsLatched",
    "IsLunging",
    "LungeActive",
    "WolfLunge",
}
local LATCH_TARGET_ATTRIBUTES = {
    "LungeTarget",
    "LatchedBy",
    "LungeVictim",
    "WolfLungeTarget",
}

Combat = {
    auto_attack = CONFIG.combat.default_auto_attack,
    auto_lunge = CONFIG.combat.default_auto_lunge,
    target_players = CONFIG.combat.default_target_players,
    release_low_hp = CONFIG.combat.default_release_low_hp,
    range = CONFIG.combat.default_range,

    toggle_buttons = {},
    option_buttons = {},
    hotkey_connection = nil,
    hotkey_button = nil,
    auto_attack_desc = nil,
    hotkey_hint = nil,
    capturing_hotkey = false,
    slider = nil,
    range_value_label = nil,
    count_label = nil,
    last_count = nil,

    target = nil,
    target_count = 0,
    hits = 0,
    kills = 0,
    lunges = 0,
    latch_releases = 0,

    last_bite_at = -math.huge,
    next_lunge_at = 0,
    latched = false,
    latch_target = nil,
    latch_dead_since = nil,
    latch_dead_target = nil,
    latch_stale_since = nil,
    next_release_at = 0,
    last_release_at = -math.huge,
    last_release_target = nil,
    last_prompt_scan_at = -math.huge,
    prompt_cached = false,
    prompt_candidates = {},
    prompt_watcher_connection = nil,
    prompt_watch_gui = nil,
    last_joint_scan_at = -math.huge,
    joint_model_cached = nil,
    input_warned = false,
    species_module = nil,
    next_species_lookup_at = 0,
    bite_cooldown_cache = nil,

    last_attack_target = nil,
    last_attack_target_dead = nil,
    last_attack_humanoid = nil,
    last_kill_at = -math.huge,
    kill_pause_until = 0,
    kill_credited = {},

    target_cache = nil,
    target_cache_at = -math.huge,
    target_cache_character = nil,
    target_cache_hrp = nil,
    target_cache_position = nil,
    target_cache_dirty = true,
}

local function combat_round_range(value)
    local cfg = CONFIG.combat
    local step = math.max(cfg.range_step, 1)
    local clamped = math.clamp(tonumber(value) or cfg.default_range, cfg.min_range, cfg.max_range)
    return math.clamp(math.floor(clamped / step + 0.5) * step, cfg.min_range, cfg.max_range)
end

local function combat_key_label(key)
    if not key then
        return "?"
    end
    local text = tostring(key)
    return string.match(text, "([^%.]+)$") or text
end

local function combat_truthy_latch(value)
    if value == nil or value == false then
        return false
    end
    if type(value) == "number" then
        return value ~= 0
    end
    if type(value) == "string" then
        return value ~= ""
    end
    return true
end

local function combat_is_alive_target(model, local_char)
    if not model or model == local_char or not model.Parent then
        return false, nil, nil
    end
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return false, nil, nil
    end
    local root = model:FindFirstChild("HumanoidRootPart")
    if not root or (tonumber(humanoid.Health) or 0) <= 0 then
        return false, nil, nil
    end
    if model:GetAttribute("FeralDead") then
        return false, nil, nil
    end
    local my_pack = nil
    if local_char then
        my_pack = local_char:GetAttribute("FeralPack")
    end
    if my_pack == nil and LocalPlayer then
        my_pack = LocalPlayer:GetAttribute("FeralPack")
    end
    if my_pack ~= nil then
        local pack = model:GetAttribute("FeralPack")
        if pack ~= nil and pack == my_pack then
            return false, nil, nil
        end
    end
    return true, humanoid, root
end

--- Sammelt alle lebenden Ziele in den Feral-Ordnern (plus Spielerziele) ein.
--- Zielseitige Latch-Attribute werden gleich mitgelesen, statt sie in jedem
--- Frame fuer jedes Ziel erneut abzufragen.
local function collect_combat_targets(local_char, hrp)
    local targets, seen = {}, {}
    local position = hrp.Position

    local my_pack = nil
    if local_char then
        my_pack = local_char:GetAttribute("FeralPack")
    end
    if my_pack == nil and LocalPlayer then
        my_pack = LocalPlayer:GetAttribute("FeralPack")
    end

    local function add(model)
        if not model or model == local_char or seen[model] then
            return
        end
        seen[model] = true
        if not model.Parent then
            return
        end
        local humanoid = model:FindFirstChildOfClass("Humanoid")
        if not humanoid then
            return
        end
        if (tonumber(humanoid.Health) or 0) <= 0 then
            return
        end
        local root = model:FindFirstChild("HumanoidRootPart")
        if not root then
            return
        end
        if model:GetAttribute("FeralDead") then
            return
        end
        if my_pack ~= nil then
            local pack = model:GetAttribute("FeralPack")
            if pack ~= nil and pack == my_pack then
                return
            end
        end

        local root_pos = root.Position
        local dx = root_pos.X - position.X
        local dy = root_pos.Y - position.Y
        local dz = root_pos.Z - position.Z
        local distance = math.sqrt(dx * dx + dy * dy + dz * dz)

        local latch_signal = false
        for index = 1, #LATCH_BOOLEAN_ATTRIBUTES do
            if combat_truthy_latch(model:GetAttribute(LATCH_BOOLEAN_ATTRIBUTES[index])) then
                latch_signal = true
                break
            end
        end
        if not latch_signal then
            for index = 1, #LATCH_TARGET_ATTRIBUTES do
                if model:GetAttribute(LATCH_TARGET_ATTRIBUTES[index]) == local_char then
                    latch_signal = true
                    break
                end
            end
        end

        targets[#targets + 1] = {
            model = model,
            humanoid = humanoid,
            root = root,
            distance = distance,
            latch_signal = latch_signal,
        }
    end

    for _, folder_name in ipairs(COMBAT_TARGET_FOLDERS) do
        local folder = workspace:FindFirstChild(folder_name)
        if folder then
            for _, model in ipairs(folder:GetChildren()) do
                add(model)
            end
        end
    end
    if Combat.target_players then
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local character = player.Character
                if character then
                    add(character)
                end
            end
        end
    end
    return targets
end

local function combat_nearest(targets, max_distance)
    local best, best_count = nil, 0
    for index = 1, #targets do
        local entry = targets[index]
        if entry.distance <= max_distance then
            best_count += 1
            if not best or entry.distance < best.distance then
                best = entry
            end
        end
    end
    return best, best_count
end

local function combat_invalidate_targets()
    Combat.target_cache_dirty = true
end

--- Aktualisiert nur die Distanzen, wenn sich der eigene Charakter bewegt hat.
--- Kein pcall und keine Tabellenzuweisung pro Ziel mehr.
local function combat_refresh_target_distances(targets, position)
    for index = 1, #targets do
        local entry = targets[index]
        local root = entry.root
        if not root or not root.Parent then
            return false
        end
        local root_pos = root.Position
        local dx = root_pos.X - position.X
        local dy = root_pos.Y - position.Y
        local dz = root_pos.Z - position.Z
        entry.distance = math.sqrt(dx * dx + dy * dy + dz * dz)
    end
    return true
end

local function combat_get_targets(local_char, hrp, now)
    local position = hrp.Position
    local dirty = Combat.target_cache_dirty == true
        or Combat.target_cache == nil
        or Combat.target_cache_character ~= local_char
        or Combat.target_cache_hrp ~= hrp
    if not dirty then
        local elapsed = now - (Combat.target_cache_at or -math.huge)
        if elapsed < 0 or elapsed >= CONFIG.combat.target_scan_interval then
            dirty = true
        end
    end
    if not dirty then
        local last = Combat.target_cache_position
        if not last then
            dirty = true
        elseif position.X ~= last.X or position.Y ~= last.Y or position.Z ~= last.Z then
            -- Nur Distanzen aktualisieren; der teure Ordner-Scan bleibt auf 0.1s begrenzt.
            if combat_refresh_target_distances(Combat.target_cache, position) then
                Combat.target_cache_position = position
            else
                dirty = true
            end
        end
    end
    if dirty then
        Combat.target_cache = collect_combat_targets(local_char, hrp)
        Combat.target_cache_at = now
        Combat.target_cache_character = local_char
        Combat.target_cache_hrp = hrp
        Combat.target_cache_position = position
        Combat.target_cache_dirty = false
    end
    return Combat.target_cache
end

local function combat_find_target_entry(candidates, model)
    if not model then
        return nil
    end
    for index = 1, #candidates do
        local entry = candidates[index]
        if entry.model == model then
            return entry
        end
    end
    return nil
end

local function combat_target_dead_or_gone(model)
    if not model or not model.Parent then
        return true
    end
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if not humanoid then
        return true
    end
    if (tonumber(humanoid.Health) or 0) <= 0 then
        return true
    end
    if model:GetAttribute("FeralDead") then
        return true
    end
    return false
end

local function combat_notify_kill(now, model)
    if model then
        local credited = Combat.kill_credited
        if type(credited) ~= "table" then
            credited = {}
            Combat.kill_credited = credited
        end
        if credited[model] then
            return false
        end
        credited[model] = true
    end
    Combat.kills += 1
    Combat.last_kill_at = now
    local pause_until = now + math.max(tonumber(CONFIG.combat.kill_pause) or 0, 0)
    if pause_until > (Combat.kill_pause_until or 0) then
        Combat.kill_pause_until = pause_until
    end
    return true
end

--- Verfolgt das zuletzt gebissene Ziel. Nutzt den zwischengespeicherten
--- Humanoiden weiter, solange er zum Modell gehoert (kein FindFirstChildOfClass
--- pro Frame, nur noch Health + FeralDead).
local function combat_track_last_attack(now)
    local model = Combat.last_attack_target
    if not model or Combat.last_attack_target_dead then
        return false
    end
    local alive = true
    local humanoid = Combat.last_attack_humanoid
    if not model.Parent then
        alive = false
    else
        if not humanoid or humanoid.Parent ~= model then
            humanoid = model:FindFirstChildOfClass("Humanoid")
            Combat.last_attack_humanoid = humanoid
        end
        if not humanoid then
            alive = false
        elseif (tonumber(humanoid.Health) or 0) <= 0 then
            alive = false
        elseif model:GetAttribute("FeralDead") then
            alive = false
        end
    end
    if not alive then
        Combat.last_attack_target_dead = true
        combat_notify_kill(now, model)
        return true
    end
    if now - (Combat.last_bite_at or now) > 5 then
        Combat.last_attack_target = nil
        Combat.last_attack_target_dead = nil
        Combat.last_attack_humanoid = nil
    end
    return false
end

local function combat_face_target(hrp, entry)
    if not hrp or not entry or not entry.root then
        return
    end
    if hrp.Anchored == true then
        return
    end
    local from = hrp.Position
    local to = entry.root.Position
    local flat = Vector3.new(to.X - from.X, 0, to.Z - from.Z)
    if flat.Magnitude > 0.01 and CFrame and CFrame.lookAt then
        hrp.CFrame = CFrame.lookAt(from, from + flat.Unit)
    end
end

local function combat_get_wolf_actions()
    local ok, remote = pcall(function()
        return ReplicatedStorage:FindFirstChild("WolfActions")
    end)
    if ok and remote then
        return remote
    end
    return nil
end

local function combat_get_species_module(now)
    if Combat.species_module then
        return Combat.species_module
    end
    if now < Combat.next_species_lookup_at then
        return nil
    end
    Combat.next_species_lookup_at = now + 2
    local ok, module = pcall(function()
        local feral_world = ReplicatedStorage:FindFirstChild("FeralWorld")
        local species = feral_world and feral_world:FindFirstChild("Species")
        if species then
            return require(species)
        end
        return nil
    end)
    if ok and type(module) == "table" then
        Combat.species_module = module
        return module
    end
    return nil
end

--- Biss-Cooldown mit kurzem Cache pro (Species, Growth, Modul): verhindert,
--- dass species_module.biteCooldown in jedem Frame erneut aufgerufen wird.
local function combat_get_bite_cooldown(local_char, now)
    local fallback = CONFIG.combat.bite_fallback_cooldown
    local species = local_char:GetAttribute("Species") or "Wolf"
    local growth = local_char:GetAttribute("Growth") or 1
    local ttl = tonumber(CONFIG.combat.bite_cooldown_cache_ttl) or 1
    local cache = Combat.bite_cooldown_cache
    if cache
        and cache.species == species
        and cache.growth == growth
        and cache.module == Combat.species_module
        and now >= cache.at
        and (now - cache.at) < ttl
    then
        return cache.value
    end
    local species_module = combat_get_species_module(now)
    local value = fallback
    if species_module then
        local ok, cooldown = pcall(species_module.biteCooldown, species, growth)
        if ok and type(cooldown) == "number" and cooldown > 0 then
            value = math.max(cooldown, 0.05)
        end
    end
    Combat.bite_cooldown_cache = {
        species = species,
        growth = growth,
        module = species_module,
        value = value,
        at = now,
    }
    return value
end

local function combat_try_bite(local_char, hrp, entry)
    local remote = combat_get_wolf_actions()
    if not remote or not entry or Combat.latched then
        return false
    end
    if hrp and hrp.Anchored == true then
        return false
    end
    local alive = combat_is_alive_target(entry.model, local_char)
    if not alive then
        return false
    end

    combat_face_target(hrp, entry)
    local t = workspace:GetServerTimeNow()
    local ok = pcall(function()
        local_char:SetAttribute("WolfBiteAt", t)
        remote:FireServer("Bite", t)
    end)
    if not ok then
        return false
    end

    task.delay(CONFIG.combat.bite_hit_delay, function()
        if Combat.latched or Combat.latch_target == entry.model then
            return
        end
        local model = entry.model
        if not model or not model.Parent then
            return
        end
        if model:GetAttribute("FeralDead") then
            return
        end
        local target_humanoid = entry.humanoid
        if not target_humanoid or target_humanoid.Parent ~= model then
            target_humanoid = model:FindFirstChildOfClass("Humanoid")
        end
        if target_humanoid and (tonumber(target_humanoid.Health) or 0) > 0 then
            pcall(function()
                remote:FireServer("BiteHit", { t = t, m = model })
            end)
        end
    end)

    Combat.hits += 1
    return true
end

local function combat_press_ability_key()
    local key = CONFIG.combat.ability_key
    local hold = CONFIG.combat.ability_key_hold
    local used = false

    if type(keypress) == "function" and type(keyrelease) == "function" then
        local ok = pcall(keypress, key)
        if not ok then
            ok = pcall(keypress, "F")
        end
        if ok then
            used = true
            task.delay(hold, function()
                local released = pcall(keyrelease, key)
                if not released then
                    pcall(keyrelease, "F")
                end
            end)
        end
    end

    if not used and type(keytap) == "function" then
        local ok = pcall(keytap, key)
        if not ok then
            ok = pcall(keytap, "F")
        end
        used = ok == true
    end

    if not used then
        local ok_vim, vim = pcall(function()
            return game:GetService("VirtualInputManager")
        end)
        if ok_vim and vim and vim.SendKeyEvent then
            local ok = pcall(function()
                vim:SendKeyEvent(true, key, false, game)
            end)
            if not ok then
                ok = pcall(function()
                    vim:SendKeyEvent(true, "F", false, game)
                end)
            end
            if ok then
                used = true
                task.delay(hold, function()
                    local released = pcall(function()
                        vim:SendKeyEvent(false, key, false, game)
                    end)
                    if not released then
                        pcall(function()
                            vim:SendKeyEvent(false, "F", false, game)
                        end)
                    end
                end)
            end
        end
    end

    return used
end

local function combat_gui_visible(obj)
    local current = obj
    local guard = 0
    while current and guard < 24 do
        if current:IsA("GuiObject") and current.Visible == false then
            return false
        end
        if current:IsA("ScreenGui") and current.Enabled == false then
            return false
        end
        current = current.Parent
        guard += 1
    end
    return true
end

--- Prompt-Erkennung: Statt PlayerGui in jedem Frame komplett zu durchsuchen,
--- werden einmal gefundene TextLabel/TextButton-Kandidaten zwischengespeichert
--- und pro Tick nur noch auf Text/Sichtbarkeit geprueft. Ein voller Rescan
--- laeuft nur, wenn keine Kandidaten bekannt sind (alle 0.5s) oder regelmaessig
--- zur Auffrischung (1s). Neue GUI-Elemente werden ueber DescendantAdded
--- sofort als Kandidat aufgenommen, sofern das Signal verfuegbar ist.
local PROMPT_TEXT_LET_GO = "let go"
local PROMPT_TEXT_RELEASE = "loslassen"

local function combat_text_matches_prompt(text)
    if type(text) ~= "string" or text == "" then
        return false
    end
    local lower = string.lower(text)
    return string.find(lower, PROMPT_TEXT_LET_GO, 1, true) ~= nil
        or string.find(lower, PROMPT_TEXT_RELEASE, 1, true) ~= nil
end

local function combat_on_prompt_descendant_added(descendant)
    if not descendant or type(Combat.prompt_candidates) ~= "table" then
        return
    end
    local ok, matches = pcall(function()
        if descendant:IsA("TextLabel") or descendant:IsA("TextButton") then
            return combat_text_matches_prompt(descendant.Text)
        end
        return false
    end)
    if not ok or not matches then
        return
    end
    local list = Combat.prompt_candidates
    for index = 1, #list do
        if list[index] == descendant then
            return
        end
    end
    list[#list + 1] = descendant
end

local function combat_detach_prompt_watcher()
    if Combat.prompt_watcher_connection then
        Utils.disconnect(Combat.prompt_watcher_connection)
        Combat.prompt_watcher_connection = nil
    end
    Combat.prompt_watch_gui = nil
end

local function combat_attach_prompt_watcher(player_gui)
    if not player_gui then
        return
    end
    if Combat.prompt_watcher_connection then
        if Combat.prompt_watch_gui == player_gui then
            return
        end
        combat_detach_prompt_watcher()
    end
    local ok_signal, signal = pcall(function()
        return player_gui.DescendantAdded
    end)
    if not ok_signal or not signal then
        return
    end
    local ok_connect, connection = pcall(Utils.connect, signal, combat_on_prompt_descendant_added)
    if ok_connect and connection then
        Combat.prompt_watch_gui = player_gui
        Combat.prompt_watcher_connection = connection
    end
end

local function combat_refresh_prompt_candidates()
    local list = {}
    if LocalPlayer then
        local player_gui = LocalPlayer:FindFirstChild("PlayerGui")
        if player_gui then
            combat_attach_prompt_watcher(player_gui)
            local ok, result = pcall(function()
                local found = {}
                local descendants = player_gui:GetDescendants()
                for index = 1, #descendants do
                    local descendant = descendants[index]
                    if descendant:IsA("TextLabel") or descendant:IsA("TextButton") then
                        if combat_text_matches_prompt(descendant.Text) then
                            found[#found + 1] = descendant
                        end
                    end
                end
                return found
            end)
            if ok and type(result) == "table" then
                list = result
            end
        end
    end
    Combat.prompt_candidates = list
    return list
end

local function combat_label_in_gui(label, player_gui)
    local current = label
    local guard = 0
    while current and guard < 32 do
        if current == player_gui then
            return true
        end
        current = current.Parent
        guard += 1
    end
    return false
end

local function combat_scan_let_go_prompt(now, force)
    local cfg = CONFIG.combat
    local idle_interval = tonumber(cfg.prompt_idle_scan_interval) or 0.5
    local refresh_interval = tonumber(cfg.prompt_refresh_interval) or 1.0
    if idle_interval < 0 then
        idle_interval = 0
    end
    if refresh_interval < 0 then
        refresh_interval = 0
    end

    local candidates = Combat.prompt_candidates
    if type(candidates) ~= "table" then
        candidates = combat_refresh_prompt_candidates()
    end

    local need_scan = force == true or Combat.last_prompt_scan_at == nil
    if not need_scan then
        local elapsed = now - Combat.last_prompt_scan_at
        if elapsed < 0 then
            need_scan = true
        elseif #candidates == 0 then
            if elapsed >= idle_interval then
                need_scan = true
            end
        elseif elapsed >= refresh_interval then
            need_scan = true
        end
    end
    if need_scan then
        Combat.last_prompt_scan_at = now
        candidates = combat_refresh_prompt_candidates()
    end

    local player_gui = nil
    if LocalPlayer then
        player_gui = LocalPlayer:FindFirstChild("PlayerGui")
    end

    local found = false
    local write = 0
    for index = 1, #candidates do
        local label = candidates[index]
        -- Kandidaten bleiben erhalten, solange sie im PlayerGui haengen (auch wenn
        -- der Text kurzzeitig nicht passt oder das Label versteckt ist). So werden
        -- spaetere Text-/Sichtbarkeitswechsel ohne vollen PlayerGui-Scan erkannt.
        if label and label.Parent and player_gui and combat_label_in_gui(label, player_gui) then
            write += 1
            candidates[write] = label
            if not found and combat_text_matches_prompt(label.Text) and combat_gui_visible(label) then
                found = true
                -- Nicht abbrechen: restliche Kandidaten werden weiter geprueft/aufgeraeumt.
            end
        end
    end
    for index = write + 1, #candidates do
        candidates[index] = nil
    end

    Combat.prompt_cached = found
    return found
end

local function combat_part_in_model(part, model)
    if not part or not model then
        return false
    end
    local current = part.Parent
    local guard = 0
    while current and guard < 12 do
        if current == model then
            return true
        end
        current = current.Parent
        guard += 1
    end
    return false
end

local function combat_model_of_part(part)
    local current = part and part.Parent
    local guard = 0
    while current and guard < 16 do
        if current:IsA("Model") then
            return current
        end
        current = current.Parent
        guard += 1
    end
    return nil
end

--- Sucht einen Joint/Weld, der den eigenen Charakter mit einem fremden Modell
--- verbindet. Direkte Property-Zugriffe statt pcall pro Joint.
local function combat_find_joint_model(local_char)
    if not local_char then
        return nil
    end
    local ok, descendants = pcall(function()
        return local_char:GetDescendants()
    end)
    if not ok or type(descendants) ~= "table" then
        return nil
    end
    for index = 1, #descendants do
        local descendant = descendants[index]
        local is_joint = descendant:IsA("JointInstance")
            or descendant:IsA("WeldConstraint")
            or descendant:IsA("Motor6D")
        if is_joint then
            local part0 = descendant.Part0
            local part1 = descendant.Part1
            if part0 and part1 then
                local p0_local = combat_part_in_model(part0, local_char)
                local p1_local = combat_part_in_model(part1, local_char)
                if p0_local ~= p1_local then
                    local foreign = p0_local and part1 or part0
                    local foreign_model = combat_model_of_part(foreign)
                    if foreign_model and foreign_model ~= local_char then
                        return foreign_model
                    end
                end
            end
        end
    end
    return nil
end

local function combat_get_joint_model(local_char, now)
    local interval = CONFIG.combat.lunge_prompt_scan_interval
    local last = Combat.last_joint_scan_at
    if last ~= nil and now >= last and (now - last) < interval then
        local cached = Combat.joint_model_cached
        if cached and not cached.Parent then
            Combat.joint_model_cached = nil
            return nil
        end
        return cached
    end
    Combat.last_joint_scan_at = now
    local model = combat_find_joint_model(local_char)
    if model and model.Parent then
        Combat.joint_model_cached = model
    else
        Combat.joint_model_cached = nil
    end
    return Combat.joint_model_cached
end

--- Liest Latch-Signale am eigenen Charakter (wenige Attribute) und nutzt fuer
--- die Ziele die beim Scan mitgelesenen Flags (kein Attribut-Rundgang mehr).
local function combat_latch_attr_info(local_char, candidates)
    local signal = false
    local attr_model = nil
    local attr_entry = nil

    for index = 1, #LATCH_TARGET_ATTRIBUTES do
        local value = local_char:GetAttribute(LATCH_TARGET_ATTRIBUTES[index])
        if typeof(value) == "Instance" then
            signal = true
            attr_model = value
            attr_entry = combat_find_target_entry(candidates, value)
            break
        elseif value == true then
            signal = true
        end
    end
    for index = 1, #LATCH_BOOLEAN_ATTRIBUTES do
        if combat_truthy_latch(local_char:GetAttribute(LATCH_BOOLEAN_ATTRIBUTES[index])) then
            signal = true
            break
        end
    end
    for index = 1, #candidates do
        local entry = candidates[index]
        if entry.latch_signal then
            return entry, true, entry.model
        end
    end
    return attr_entry, signal, attr_model
end

local function combat_detect_latch(local_char, candidates, now, prompt_visible)
    local attr_entry, attr_signal, attr_model = combat_latch_attr_info(local_char, candidates)
    local joint_model = combat_get_joint_model(local_char, now)
    local stored_model = Combat.latch_target

    -- Physischer Joint/Weld hat Vorrang, danach explizites Ziel-Attribut, dann gespeichertes Ziel.
    local chosen_model = nil
    if joint_model then
        chosen_model = joint_model
    elseif attr_model then
        chosen_model = attr_model
    elseif attr_entry then
        chosen_model = attr_entry.model
    elseif stored_model then
        chosen_model = stored_model
    end

    local latched = prompt_visible or attr_signal or joint_model ~= nil
    if not chosen_model and latched then
        local nearest = combat_nearest(candidates, math.huge)
        if nearest then
            chosen_model = nearest.model
        end
    end
    if latched and chosen_model then
        Combat.latch_target = chosen_model
    end
    local chosen_entry = combat_find_target_entry(candidates, chosen_model)
    return latched, chosen_entry, chosen_model
end

local function combat_health_ratio(humanoid)
    if not humanoid then
        return 0
    end
    local health = tonumber(humanoid.Health) or 0
    local max_health = tonumber(humanoid.MaxHealth) or 100
    if max_health <= 0 then
        max_health = 100
    end
    return health / max_health
end

local function combat_handle_missing_input(now)
    if not Combat.input_warned then
        Combat.input_warned = true
        GUI.set_status("Lunge: Eingabe nicht verfügbar", CONFIG.danger)
        warn(string.format(
            "[%s] Auto-Lunge: Executor bietet keine Eingabe-API (keypress/keytap/VirtualInputManager).",
            CONFIG.short_name
        ))
    end
    Combat.next_lunge_at = now + 5
end

local function combat_update_latch(local_char, humanoid, candidates, now)
    local prompt_visible = combat_scan_let_go_prompt(now, false)
    local latched, latch_entry, latch_model = combat_detect_latch(local_char, candidates, now, prompt_visible)
    local was_latched = Combat.latched
    Combat.latched = latched

    if not latched then
        if was_latched then
            Combat.latch_target = nil
            Combat.latch_dead_since = nil
            Combat.latch_dead_target = nil
            Combat.latch_stale_since = nil
            Combat.next_lunge_at = math.max(Combat.next_lunge_at or 0, now + CONFIG.combat.lunge_retry_interval)
        end
        return false
    end

    local model = latch_model or Combat.latch_target
    if model then
        Combat.latch_target = model
    end

    local should_release = false
    local retry_delay = CONFIG.combat.dead_latch_retry
    local target_dead = model ~= nil and combat_target_dead_or_gone(model)

    if target_dead then
        if Combat.latch_dead_target ~= model then
            Combat.latch_dead_target = model
            Combat.latch_dead_since = now
            combat_notify_kill(now, model)
        elseif not Combat.latch_dead_since then
            Combat.latch_dead_since = now
        end
        Combat.latch_stale_since = nil
        if (now - Combat.latch_dead_since) >= CONFIG.combat.latch_dead_release_delay then
            should_release = true
            retry_delay = CONFIG.combat.dead_latch_retry
        end
    elseif latch_entry then
        Combat.latch_dead_target = nil
        Combat.latch_dead_since = nil
        Combat.latch_stale_since = nil
        local my_ratio = combat_health_ratio(humanoid)
        local max_latch_distance = Combat.range * 1.8 + 10
        if Combat.release_low_hp and my_ratio <= CONFIG.combat.low_hp_release_ratio then
            should_release = true
            retry_delay = CONFIG.combat.lunge_release_retry
        elseif latch_entry.distance > max_latch_distance then
            should_release = true
            retry_delay = CONFIG.combat.lunge_release_retry
        end
    else
        Combat.latch_dead_target = nil
        Combat.latch_dead_since = nil
        if not model then
            if prompt_visible then
                should_release = true
                retry_delay = CONFIG.combat.lunge_release_retry
            end
        else
            if Combat.latch_stale_since == nil then
                Combat.latch_stale_since = now
            end
            if (now - Combat.latch_stale_since) >= CONFIG.combat.latch_dead_release_delay then
                should_release = true
                retry_delay = CONFIG.combat.dead_latch_retry
            end
        end
    end

    if should_release and now >= (Combat.next_release_at or 0) then
        if combat_press_ability_key() then
            Combat.latch_releases += 1
            Combat.next_release_at = now + retry_delay
            Combat.next_lunge_at = math.max(Combat.next_lunge_at or 0, now + CONFIG.combat.lunge_release_retry)
            Combat.last_release_at = now
            Combat.last_release_target = model
            Combat.latched = false
            Combat.latch_target = nil
            Combat.latch_dead_since = nil
            Combat.latch_dead_target = nil
            Combat.latch_stale_since = nil
            Combat.joint_model_cached = nil
            Combat.last_joint_scan_at = -math.huge
            Combat.prompt_cached = false
            Combat.last_prompt_scan_at = -math.huge
        else
            combat_handle_missing_input(now)
            Combat.next_release_at = now + 5
            Combat.next_lunge_at = math.max(Combat.next_lunge_at or 0, now + 5)
        end
    end

    return true
end

local function combat_update_lunge(local_char, hrp, humanoid, nearest, now)
    local growth = tonumber(local_char:GetAttribute("Growth"))
    if growth ~= nil and growth < CONFIG.combat.lunge_min_growth then
        return
    end
    if Combat.release_low_hp and combat_health_ratio(humanoid) <= CONFIG.combat.low_hp_resume_ratio then
        return
    end
    if not nearest or nearest.distance > Combat.range then
        return
    end
    if now < Combat.next_lunge_at or now < (Combat.kill_pause_until or 0) then
        return
    end

    combat_face_target(hrp, nearest)
    if combat_press_ability_key() then
        Combat.lunges += 1
        Combat.next_lunge_at = now + CONFIG.combat.lunge_retry_interval
        if Combat.input_warned then
            Combat.input_warned = false
            GUI.set_status("Auto-Lunge an")
        end
    else
        combat_handle_missing_input(now)
    end
end

function Combat.update_count_ui()
    if Combat.count_label and Combat.last_count ~= Combat.target_count then
        Combat.last_count = Combat.target_count
        Combat.count_label.Text = tostring(Combat.target_count)
    end
end

function Combat.step()
    if not LocalPlayer then
        return
    end
    local local_char = LocalPlayer.Character
    local hrp = local_char and local_char:FindFirstChild("HumanoidRootPart")
    local humanoid = local_char and local_char:FindFirstChildOfClass("Humanoid")
    if not (local_char and local_char.Parent and hrp and humanoid and (tonumber(humanoid.Health) or 0) > 0) then
        Combat.target = nil
        Combat.target_count = 0
        Combat.latched = false
        Combat.latch_target = nil
        Combat.latch_dead_since = nil
        Combat.latch_dead_target = nil
        Combat.latch_stale_since = nil
        Combat.joint_model_cached = nil
        Combat.last_attack_target = nil
        Combat.last_attack_target_dead = nil
        Combat.last_attack_humanoid = nil
        Combat.update_count_ui()
        return
    end

    local now = Utils.now()
    combat_track_last_attack(now)

    local targets = combat_get_targets(local_char, hrp, now)
    local nearest, count = combat_nearest(targets, Combat.range)

    if Combat.auto_attack and nearest then
        -- Schneller Tod/Gone-Check mit den zwischengespeicherten Verweisen.
        local alive = true
        local model = nearest.model
        local target_humanoid = nearest.humanoid
        if not model.Parent or not nearest.root.Parent then
            alive = false
        else
            if not target_humanoid or target_humanoid.Parent ~= model then
                target_humanoid = model:FindFirstChildOfClass("Humanoid")
                nearest.humanoid = target_humanoid
            end
            if not target_humanoid then
                alive = false
            elseif (tonumber(target_humanoid.Health) or 0) <= 0 then
                alive = false
            elseif model:GetAttribute("FeralDead") then
                alive = false
            end
        end
        if not alive then
            combat_invalidate_targets()
            targets = combat_get_targets(local_char, hrp, now)
            nearest, count = combat_nearest(targets, Combat.range)
        end
    end

    Combat.target = nearest and nearest.model or nil
    Combat.target_count = count
    Combat.update_count_ui()

    -- Latch-Erkennung und -Loesung laufen fuer jedes aktive Kampfmodul.
    local latched_now = combat_update_latch(local_char, humanoid, targets, now)
    if latched_now then
        return
    end

    local anchored = hrp.Anchored == true
    if Combat.auto_lunge and not anchored then
        combat_update_lunge(local_char, hrp, humanoid, nearest, now)
    end

    if Combat.auto_attack and nearest and not anchored and now >= (Combat.kill_pause_until or 0) then
        local cooldown = combat_get_bite_cooldown(local_char, now)
        if now - Combat.last_bite_at >= cooldown then
            if combat_try_bite(local_char, hrp, nearest) then
                Combat.last_bite_at = now
                Combat.last_attack_target = nearest.model
                Combat.last_attack_target_dead = false
                Combat.last_attack_humanoid = nearest.humanoid
            end
        end
    end
end

local function combat_clear_runtime_latch()
    Combat.latched = false
    Combat.latch_target = nil
    Combat.latch_dead_since = nil
    Combat.latch_dead_target = nil
    Combat.latch_stale_since = nil
    Combat.joint_model_cached = nil
    Combat.last_joint_scan_at = -math.huge
    Combat.last_prompt_scan_at = -math.huge
    Combat.prompt_cached = false
    Combat.last_attack_target = nil
    Combat.last_attack_target_dead = nil
    Combat.last_attack_humanoid = nil
    Combat.next_release_at = 0
end

local function combat_sync_connection()
    local should_run = Combat.auto_attack or Combat.auto_lunge
    if should_run and not State.combat_connection then
        State.combat_connection = Utils.connect(RunService.Heartbeat, function()
            if Combat.auto_attack or Combat.auto_lunge then
                Combat.step()
            end
        end)
    elseif not should_run and State.combat_connection then
        Utils.disconnect(State.combat_connection)
        State.combat_connection = nil
        Combat.target = nil
        Combat.target_count = 0
        Combat.kill_pause_until = 0
        Combat.target_cache = nil
        Combat.target_cache_character = nil
        Combat.target_cache_hrp = nil
        Combat.target_cache_position = nil
        Combat.target_cache_dirty = true
        combat_clear_runtime_latch()
        Combat.update_count_ui()
    end

    if should_run then
        if not Combat.prompt_watcher_connection and LocalPlayer then
            local player_gui = LocalPlayer:FindFirstChild("PlayerGui")
            if player_gui then
                combat_attach_prompt_watcher(player_gui)
            end
        end
    else
        combat_detach_prompt_watcher()
        Combat.prompt_candidates = {}
        Combat.prompt_cached = false
        Combat.prompt_watch_gui = nil
        Combat.bite_cooldown_cache = nil
    end
end

function Combat.update_toggle_ui()
    apply_toggle_style(Combat.toggle_buttons.auto_attack, Combat.auto_attack)
    apply_toggle_style(Combat.toggle_buttons.auto_lunge, Combat.auto_lunge)
end

function Combat.update_option_ui(option)
    local button = Combat.option_buttons[option]
    if not button then
        return
    end
    if option == "target_players" then
        apply_toggle_style(button, Combat.target_players)
    elseif option == "release_low_hp" then
        apply_toggle_style(button, Combat.release_low_hp)
    end
end

function Combat.reset_runtime()
    combat_detach_prompt_watcher()
    Combat.target = nil
    Combat.target_count = 0
    Combat.last_bite_at = -math.huge
    Combat.next_lunge_at = 0
    Combat.latched = false
    Combat.latch_target = nil
    Combat.latch_dead_since = nil
    Combat.latch_dead_target = nil
    Combat.latch_stale_since = nil
    Combat.next_release_at = 0
    Combat.last_release_at = -math.huge
    Combat.last_release_target = nil
    Combat.last_prompt_scan_at = -math.huge
    Combat.prompt_cached = false
    Combat.prompt_candidates = {}
    Combat.last_joint_scan_at = -math.huge
    Combat.joint_model_cached = nil
    Combat.input_warned = false
    Combat.bite_cooldown_cache = nil
    Combat.last_attack_target = nil
    Combat.last_attack_target_dead = nil
    Combat.last_attack_humanoid = nil
    Combat.last_kill_at = -math.huge
    Combat.kill_pause_until = 0
    Combat.kill_credited = {}
    Combat.target_cache = nil
    Combat.target_cache_at = -math.huge
    Combat.target_cache_character = nil
    Combat.target_cache_hrp = nil
    Combat.target_cache_position = nil
    Combat.target_cache_dirty = true
    Combat.update_count_ui()
end

function Combat.set_auto_attack(enabled)
    enabled = enabled == true
    if Combat.auto_attack == enabled then
        Combat.update_toggle_ui()
        return
    end
    Combat.auto_attack = enabled
    if enabled then
        Combat.last_bite_at = -math.huge
        Combat.last_attack_target = nil
        Combat.last_attack_target_dead = nil
        Combat.last_attack_humanoid = nil
        Combat.kill_pause_until = 0
        combat_invalidate_targets()
    end
    combat_sync_connection()
    Combat.update_toggle_ui()
    GUI.set_status(enabled and "Auto-Attack an" or "Auto-Attack aus")
end

function Combat.set_auto_lunge(enabled)
    enabled = enabled == true
    if Combat.auto_lunge == enabled then
        Combat.update_toggle_ui()
        return
    end
    Combat.auto_lunge = enabled
    if enabled then
        Combat.next_lunge_at = 0
        combat_invalidate_targets()
    end
    combat_sync_connection()
    Combat.update_toggle_ui()
    GUI.set_status(enabled and "Auto-Lunge an" or "Auto-Lunge aus")
end

function Combat.set_option(option, enabled)
    enabled = enabled == true
    if option == "target_players" then
        if Combat.target_players == enabled then
            Combat.update_option_ui(option)
            return
        end
        Combat.target_players = enabled
        combat_invalidate_targets()
        Combat.update_option_ui(option)
        GUI.set_status(enabled and "Spieler-Ziele an" or "Spieler-Ziele aus")
    elseif option == "release_low_hp" then
        if Combat.release_low_hp == enabled then
            Combat.update_option_ui(option)
            return
        end
        Combat.release_low_hp = enabled
        Combat.update_option_ui(option)
        GUI.set_status(enabled and "Lösen bei wenig Leben an" or "Lösen bei wenig Leben aus")
    end
end

function Combat.set_range(value)
    local clamped = combat_round_range(value)
    Combat.range = clamped
    combat_invalidate_targets()
    local cfg = CONFIG.combat
    local span = math.max(cfg.max_range - cfg.min_range, 1)
    local ratio = math.clamp((clamped - cfg.min_range) / span, 0, 1)
    if Combat.slider then
        Combat.slider.fill.Size = UDim2.new(ratio, 0, 1, 0)
        Combat.slider.knob.Position = UDim2.new(ratio, 0, 0.5, 0)
    end
    if Combat.range_value_label then
        Combat.range_value_label.Text = string.format("%d Studs", clamped)
    end
end

function Combat.is_valid_hotkey(key)
    if not key then
        return false
    end
    if key == Enum.KeyCode.Escape or key == Enum.KeyCode.Unknown then
        return false
    end
    if key == CONFIG.toggle_key then
        return false
    end
    return true
end

function Combat.update_hotkey_ui()
    local capturing = Combat.capturing_hotkey == true
    local key_label = combat_key_label(CONFIG.combat.auto_attack_key)
    if Combat.hotkey_button then
        Combat.hotkey_button.Text = capturing and "Taste..." or key_label
        if capturing then
            Combat.hotkey_button.BackgroundColor3 = CONFIG.accent_deep
            Combat.hotkey_button.TextColor3 = CONFIG.text
        else
            Combat.hotkey_button.BackgroundColor3 = CONFIG.panel_light
            Combat.hotkey_button.TextColor3 = CONFIG.accent
        end
    end
    if Combat.auto_attack_desc then
        if capturing then
            Combat.auto_attack_desc.Text = "Neue Taste drücken – Esc bricht ab."
        else
            Combat.auto_attack_desc.Text = "Bisst Ziele automatisch. "
                .. key_label
                .. " schaltet an/aus; Latch löst nach Kill."
        end
    end
    if Combat.hotkey_hint then
        Combat.hotkey_hint.Text = "Auto-Lunge tippt F bei Ziel (Fähigkeit ab 34 % Wachstum). "
            .. key_label
            .. " = Auto-Attack an/aus."
    end
end

function Combat.set_auto_attack_key(key)
    if not Combat.is_valid_hotkey(key) then
        return false
    end
    CONFIG.combat.auto_attack_key = key
    Combat.capturing_hotkey = false
    Combat.update_hotkey_ui()
    GUI.set_status("Auto-Attack-Hotkey: " .. combat_key_label(key))
    return true
end

function Combat.start_hotkey_capture()
    if Combat.capturing_hotkey then
        return false
    end
    Combat.capturing_hotkey = true
    Combat.update_hotkey_ui()
    GUI.set_status("Hotkey: Taste drücken")
    return true
end

function Combat.cancel_hotkey_capture(silent)
    if not Combat.capturing_hotkey then
        return false
    end
    Combat.capturing_hotkey = false
    Combat.update_hotkey_ui()
    if not silent then
        GUI.set_status("Hotkey-Auswahl abgebrochen")
    end
    return true
end

function Combat.build_page(page)
    Utils.create("TextLabel", {
        Name = "Heading",
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
        Text = "Kampf",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextColor3 = CONFIG.text,
        TextSize = 22,
        Font = Enum.Font.GothamBold,
        Parent = page,
    })

    Utils.create("TextLabel", {
        Name = "SubHeading",
        Position = UDim2.new(0, 0, 0, 32),
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        Text = "Greift Tiere in Reichweite automatisch an und setzt die Fähigkeit per Lunge ein.",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        TextColor3 = CONFIG.text_muted,
        TextSize = 13,
        Font = Enum.Font.Gotham,
        Parent = page,
    })

    local card = Utils.create("Frame", {
        Name = "CombatSettings",
        Position = UDim2.new(0, 0, 0, 78),
        Size = UDim2.new(1, 0, 0, 278),
        BackgroundColor3 = CONFIG.panel,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        Parent = page,
    })
    Utils.corner(card, 10)
    Utils.stroke(card, CONFIG.panel_border, 0.3, 1)
    Utils.pad(card, 12)

    local function add_divider(y)
        Utils.create("Frame", {
            Name = "Divider",
            Position = UDim2.new(0, 0, 0, y),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = CONFIG.panel_light,
            BackgroundTransparency = 0.45,
            BorderSizePixel = 0,
            Parent = card,
        })
    end

    local function add_main_toggle(key, label_text, desc_text, y, desc_y, divider_y, callback)
        local row = Utils.create("Frame", {
            Name = "Row_" .. key,
            Position = UDim2.new(0, 0, 0, y),
            Size = UDim2.new(1, 0, 0, 26),
            BackgroundTransparency = 1,
            Parent = card,
        })
        Utils.create("TextLabel", {
            Name = "Label",
            Size = UDim2.new(0.7, 0, 1, 0),
            BackgroundTransparency = 1,
            Text = label_text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextColor3 = CONFIG.text,
            TextSize = 14,
            Font = Enum.Font.GothamMedium,
            Parent = row,
        })
        local button = Utils.create("TextButton", {
            Name = "CombatToggle_" .. key,
            Position = UDim2.new(1, 0, 0.5, 0),
            AnchorPoint = Vector2.new(1, 0.5),
            Size = UDim2.fromOffset(68, 24),
            BackgroundColor3 = CONFIG.panel_light,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Text = "AUS",
            TextColor3 = CONFIG.text_muted,
            TextSize = 12,
            Font = Enum.Font.GothamBold,
            Parent = row,
        })
        Utils.corner(button, 12)
        Utils.stroke(button, CONFIG.panel_border, 0.3, 1)
        GUI.attach_press_animation(button)
        Utils.connect(button.Activated, function()
            callback()
        end)
        Combat.toggle_buttons[key] = button

        local description = Utils.create("TextLabel", {
            Name = "Description",
            Position = UDim2.new(0, 0, 0, desc_y),
            Size = UDim2.new(1, 0, 0, 14),
            BackgroundTransparency = 1,
            Text = desc_text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextColor3 = CONFIG.text_muted,
            TextSize = 11,
            Font = Enum.Font.Gotham,
            Parent = card,
        })

        add_divider(divider_y)
        return row, button, description
    end

    local auto_attack_key_label = combat_key_label(CONFIG.combat.auto_attack_key)
    local auto_attack_row, _, auto_attack_desc = add_main_toggle(
        "auto_attack",
        "Auto-Attack",
        "Bisst Ziele automatisch. " .. auto_attack_key_label .. " schaltet an/aus; Latch löst nach Kill.",
        0,
        25,
        43,
        function()
            Combat.set_auto_attack(not Combat.auto_attack)
        end
    )
    Combat.auto_attack_desc = auto_attack_desc

    Utils.create("TextLabel", {
        Name = "HotkeyCaption",
        Position = UDim2.new(1, -160, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        Size = UDim2.fromOffset(52, 16),
        BackgroundTransparency = 1,
        Text = "Hotkey",
        TextXAlignment = Enum.TextXAlignment.Right,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        Parent = auto_attack_row,
    })

    Combat.hotkey_button = Utils.create("TextButton", {
        Name = "HotkeyButton",
        Position = UDim2.new(1, -76, 0.5, 0),
        AnchorPoint = Vector2.new(1, 0.5),
        Size = UDim2.fromOffset(78, 22),
        BackgroundColor3 = CONFIG.panel_light,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = auto_attack_key_label,
        TextColor3 = CONFIG.accent,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        Parent = auto_attack_row,
    })
    Utils.corner(Combat.hotkey_button, 7)
    Utils.stroke(Combat.hotkey_button, CONFIG.accent, 0.5, 1)
    GUI.attach_press_animation(Combat.hotkey_button)
    Utils.connect(Combat.hotkey_button.Activated, function()
        if Combat.capturing_hotkey then
            Combat.cancel_hotkey_capture()
        else
            Combat.start_hotkey_capture()
        end
    end)
    add_main_toggle(
        "auto_lunge",
        "Auto-Lunge (F)",
        "Tippt F bei Ziel in Reichweite, hält den Biss und löst bei Gefahr.",
        50,
        75,
        93,
        function()
            Combat.set_auto_lunge(not Combat.auto_lunge)
        end
    )

    local sub_section = Utils.create("Frame", {
        Name = "CombatSubOptions",
        Position = UDim2.new(0, 0, 0, 100),
        Size = UDim2.new(1, 0, 0, 70),
        BackgroundColor3 = CONFIG.panel_light,
        BackgroundTransparency = 0.72,
        BorderSizePixel = 0,
        Parent = card,
    })
    Utils.corner(sub_section, 8)

    Utils.create("Frame", {
        Name = "GuideLine",
        Position = UDim2.new(0, 0, 0, 2),
        Size = UDim2.new(0, 2, 1, -4),
        BackgroundColor3 = CONFIG.accent,
        BackgroundTransparency = 0.35,
        BorderSizePixel = 0,
        Parent = sub_section,
    })

    Utils.create("TextLabel", {
        Name = "SubOptionsHeader",
        Position = UDim2.new(0, 14, 0, 4),
        Size = UDim2.new(1, -14, 0, 12),
        BackgroundTransparency = 1,
        Text = "UNTERPUNKTE",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text_muted,
        TextSize = 10,
        Font = Enum.Font.GothamBold,
        Parent = sub_section,
    })

    Combat.option_buttons = {}
    local function add_option_row(option_name, label_text, row_y, getter)
        local row = Utils.create("Frame", {
            Name = "OptionRow_" .. option_name,
            Position = UDim2.new(0, 14, 0, row_y),
            Size = UDim2.new(1, -24, 0, 24),
            BackgroundTransparency = 1,
            Parent = sub_section,
        })
        Utils.create("TextLabel", {
            Name = "Label",
            Size = UDim2.new(1, -62, 1, 0),
            BackgroundTransparency = 1,
            Text = label_text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextColor3 = CONFIG.text,
            TextSize = 13,
            Font = Enum.Font.Gotham,
            Parent = row,
        })
        local button = Utils.create("TextButton", {
            Name = "CombatOption_" .. option_name,
            Position = UDim2.new(1, 0, 0.5, 0),
            AnchorPoint = Vector2.new(1, 0.5),
            Size = UDim2.fromOffset(52, 20),
            BackgroundColor3 = CONFIG.panel_light,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Text = "AUS",
            TextColor3 = CONFIG.text_muted,
            TextSize = 11,
            Font = Enum.Font.GothamBold,
            Parent = row,
        })
        Utils.corner(button, 10)
        Utils.stroke(button, CONFIG.panel_border, 0.3, 1)
        GUI.attach_press_animation(button)
        Combat.option_buttons[option_name] = button
        Utils.connect(button.Activated, function()
            Combat.set_option(option_name, not getter())
        end)
    end

    add_option_row("target_players", "Spieler angreifen", 18, function()
        return Combat.target_players
    end)
    add_option_row("release_low_hp", "Bei wenig Leben lösen", 43, function()
        return Combat.release_low_hp
    end)

    Utils.create("TextLabel", {
        Name = "RangeLabel",
        Position = UDim2.new(0, 0, 0, 176),
        Size = UDim2.new(0.6, 0, 0, 16),
        BackgroundTransparency = 1,
        Text = "Angriffsreichweite",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text,
        TextSize = 13,
        Font = Enum.Font.GothamMedium,
        Parent = card,
    })
    Combat.range_value_label = Utils.create("TextLabel", {
        Name = "RangeValue",
        Position = UDim2.new(0.4, 0, 0, 176),
        Size = UDim2.new(0.6, 0, 0, 16),
        BackgroundTransparency = 1,
        Text = "",
        TextXAlignment = Enum.TextXAlignment.Right,
        TextColor3 = CONFIG.accent,
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        Parent = card,
    })

    local slider_hit = Utils.create("Frame", {
        Name = "CombatRangeSlider",
        Position = UDim2.new(0, 0, 0, 195),
        Size = UDim2.new(1, 0, 0, 20),
        BackgroundTransparency = 1,
        Active = true,
        Parent = card,
    })

    local track = Utils.create("Frame", {
        Name = "Track",
        Position = UDim2.new(0, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0, 0.5),
        Size = UDim2.new(1, 0, 0, 6),
        BackgroundColor3 = CONFIG.panel_light,
        BorderSizePixel = 0,
        Parent = slider_hit,
    })
    Utils.corner(track, 3)

    local fill = Utils.create("Frame", {
        Name = "Fill",
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = CONFIG.accent,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        Parent = track,
    })
    Utils.corner(fill, 3)

    local knob = Utils.create("Frame", {
        Name = "Knob",
        Position = UDim2.new(0, 0, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(14, 14),
        BackgroundColor3 = CONFIG.accent,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = slider_hit,
    })
    Utils.corner(knob, 7)
    Utils.stroke(knob, CONFIG.background, 0.25, 2)

    Combat.slider = {
        track = track,
        fill = fill,
        knob = knob,
        hit = slider_hit,
    }

    Utils.create("TextLabel", {
        Name = "RangeMin",
        Position = UDim2.new(0, 0, 0, 215),
        Size = UDim2.new(0.5, 0, 0, 12),
        BackgroundTransparency = 1,
        Text = tostring(CONFIG.combat.min_range),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        Parent = card,
    })
    Utils.create("TextLabel", {
        Name = "RangeMax",
        Position = UDim2.new(0.5, 0, 0, 215),
        Size = UDim2.new(0.5, 0, 0, 12),
        BackgroundTransparency = 1,
        Text = tostring(CONFIG.combat.max_range),
        TextXAlignment = Enum.TextXAlignment.Right,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        Parent = card,
    })

    add_divider(232)

    Utils.create("TextLabel", {
        Name = "CountLabel",
        Position = UDim2.new(0, 0, 0, 238),
        Size = UDim2.new(0.7, 0, 0, 16),
        BackgroundTransparency = 1,
        Text = "Ziele in Reichweite",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextColor3 = CONFIG.text_muted,
        TextSize = 13,
        Font = Enum.Font.Gotham,
        Parent = card,
    })
    Combat.count_label = Utils.create("TextLabel", {
        Name = "CountValue",
        Position = UDim2.new(0.7, 0, 0, 238),
        Size = UDim2.new(0.3, 0, 0, 16),
        BackgroundTransparency = 1,
        Text = "0",
        TextXAlignment = Enum.TextXAlignment.Right,
        TextColor3 = CONFIG.accent,
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        Parent = card,
    })

    Combat.hotkey_hint = Utils.create("TextLabel", {
        Name = "Hint",
        Position = UDim2.new(0, 0, 0, 362),
        Size = UDim2.new(1, 0, 0, 22),
        BackgroundTransparency = 1,
        Text = "Auto-Lunge tippt F bei Ziel (Fähigkeit ab 34 % Wachstum). " .. auto_attack_key_label .. " = Auto-Attack an/aus.",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        Parent = page,
    })

    local dragging_slider = false

    local function set_from_screen_x(x)
        if not Combat.slider then
            return
        end
        local track_frame = Combat.slider.track
        local track_width = math.max(track_frame.AbsoluteSize.X, 1)
        local ratio = math.clamp((x - track_frame.AbsolutePosition.X) / track_width, 0, 1)
        local cfg = CONFIG.combat
        Combat.set_range(cfg.min_range + (cfg.max_range - cfg.min_range) * ratio)
    end

    Utils.connect(slider_hit.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        then
            dragging_slider = true
            set_from_screen_x(input.Position.X)
            GUI.animate_knob(knob, true)
        end
    end)

    Utils.connect(UserInputService.InputChanged, function(input)
        if not dragging_slider then
            return
        end
        if input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
        then
            set_from_screen_x(input.Position.X)
        end
    end)

    Utils.connect(UserInputService.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
        then
            local was_dragging = dragging_slider
            dragging_slider = false
            if was_dragging then
                GUI.animate_knob(knob, false)
            end
        end
    end)

    Combat.update_option_ui("target_players")
    Combat.update_option_ui("release_low_hp")
    Combat.set_range(CONFIG.combat.default_range)
    Combat.update_toggle_ui()
    Combat.update_hotkey_ui()

    Combat.hotkey_connection = Utils.connect(UserInputService.InputBegan, function(input, game_processed)
        if not input then
            return
        end
        if Combat.capturing_hotkey then
            if input.UserInputType ~= Enum.UserInputType.Keyboard or game_processed then
                return
            end
            local key = input.KeyCode
            if key == Enum.KeyCode.Escape then
                Combat.cancel_hotkey_capture()
                return
            end
            if Combat.is_valid_hotkey(key) then
                Combat.set_auto_attack_key(key)
            else
                Combat.cancel_hotkey_capture(true)
                GUI.set_status("Hotkey nicht erlaubt")
            end
            return
        end
        if game_processed then
            return
        end
        if input.KeyCode == CONFIG.combat.auto_attack_key then
            local button = Combat.toggle_buttons.auto_attack
            if button then
                GUI.animate_press(button)
            end
            Combat.set_auto_attack(not Combat.auto_attack)
        end
    end)
end

--==============================================================
-- 4.6) KEY-SYSTEM (Key-Prüfung vor dem Hauptfenster)
--==============================================================
local KeySystem = {
    gui = nil,
    session = nil,
    data = nil,
    data_loaded = false,
    busy = false,
    attempt = 0,
    on_unlocked = nil,
    on_cancel = nil,
    elements = {},
}

KeySystem.STORAGE_KEY = "WTU_KEY_DATA"
KeySystem.DATA_FILE = "WTU_keydata.txt"
KeySystem.GUI_NAME = CONFIG.gui_name .. "_Key"
KeySystem.SUCCESS_COLOR = CONFIG.esp.health_high_color

--- Zeitquelle des Key-Systems (in Tests austauschbar).
KeySystem.clock = function()
    return os.time()
end

-- Generierte Keys aus dem Ordner "keys": je 10 Stück für 1, 7, 15 und 30 Tage.
-- Format: WTU-<Tage>D-XXXX-XXXX-XXXX, die Gültigkeit in Tagen steht direkt im Key.
KeySystem.KEYS = {
    -- 1 Tag gültig
    ["WTU-1D-EFU8-57RG-XCYB"] = { days = 1 },
    ["WTU-1D-FQB2-HZGE-8PH4"] = { days = 1 },
    ["WTU-1D-SRYW-TDPZ-YPTJ"] = { days = 1 },
    ["WTU-1D-M5B8-7NMS-6CX6"] = { days = 1 },
    ["WTU-1D-YE8S-DGMF-7E2F"] = { days = 1 },
    ["WTU-1D-XX3S-5FCY-GU7X"] = { days = 1 },
    ["WTU-1D-A3C8-ZPVM-4Q39"] = { days = 1 },
    ["WTU-1D-MB38-REJD-KRTX"] = { days = 1 },
    ["WTU-1D-6HXD-A28E-HQT7"] = { days = 1 },
    ["WTU-1D-HRMB-W5KT-HE3W"] = { days = 1 },
    -- 7 Tage gültig
    ["WTU-7D-FJ9W-SWDV-RC6H"] = { days = 7 },
    ["WTU-7D-NNX5-Y6KJ-NHRS"] = { days = 7 },
    ["WTU-7D-GFPW-P9MA-4CNQ"] = { days = 7 },
    ["WTU-7D-MR7R-DE57-MFE6"] = { days = 7 },
    ["WTU-7D-V2UE-3AHN-NB4G"] = { days = 7 },
    ["WTU-7D-R64R-D6TS-2CD9"] = { days = 7 },
    ["WTU-7D-52A4-MQN4-6XX8"] = { days = 7 },
    ["WTU-7D-XHZF-2MDQ-Q84U"] = { days = 7 },
    ["WTU-7D-UNCV-FQ4T-PHY6"] = { days = 7 },
    ["WTU-7D-EHG9-XPBX-7YRB"] = { days = 7 },
    -- 15 Tage gültig
    ["WTU-15D-ZZBY-KBJ3-VHBW"] = { days = 15 },
    ["WTU-15D-5T82-3GBD-SYAE"] = { days = 15 },
    ["WTU-15D-MGUD-8X8T-GJT3"] = { days = 15 },
    ["WTU-15D-86KE-BRYG-5FEC"] = { days = 15 },
    ["WTU-15D-QRER-WTUN-YYPP"] = { days = 15 },
    ["WTU-15D-7NXK-YXFK-ZN57"] = { days = 15 },
    ["WTU-15D-Y3BC-PVE2-FB7P"] = { days = 15 },
    ["WTU-15D-2Z9J-G9JE-8EKA"] = { days = 15 },
    ["WTU-15D-VAW2-QHZH-D7Z6"] = { days = 15 },
    ["WTU-15D-5UD2-8XMV-3MQ4"] = { days = 15 },
    -- 30 Tage gültig
    ["WTU-30D-VCYD-NAU7-CT7N"] = { days = 30 },
    ["WTU-30D-TP34-7YNN-PPBH"] = { days = 30 },
    ["WTU-30D-MUXN-9GQE-NCBG"] = { days = 30 },
    ["WTU-30D-TXMM-4JMC-3GN8"] = { days = 30 },
    ["WTU-30D-ZYW5-KR4Z-KYVZ"] = { days = 30 },
    ["WTU-30D-47F3-BEY8-UV6H"] = { days = 30 },
    ["WTU-30D-6ZW4-W2V2-CZP8"] = { days = 30 },
    ["WTU-30D-WESM-3CKC-W9EB"] = { days = 30 },
    ["WTU-30D-47HY-HDCD-UK2N"] = { days = 30 },
    ["WTU-30D-FY8F-JSF5-YTBE"] = { days = 30 },
}

local function key_day_label(days)
    if days == 1 then
        return "1 Tag"
    end
    return string.format("%d Tage", days)
end

local function key_format_remaining(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local days = math.floor(seconds / 86400)
    local hours = math.floor((seconds % 86400) / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    if days > 0 then
        return string.format("%d T. %d Std.", days, hours)
    end
    if hours > 0 then
        return string.format("%d Std. %d Min.", hours, minutes)
    end
    return string.format("%d Min.", minutes)
end

local function key_format_date(timestamp)
    local ok, text = pcall(os.date, "%d.%m.%Y %H:%M", timestamp)
    if ok and type(text) == "string" then
        return text
    end
    return tostring(timestamp)
end

-- ---------- Persistenz: Executor-Datei + getgenv-Fallback ----------

local function key_fs_api()
    if type(readfile) == "function" and type(writefile) == "function" then
        return {
            read = readfile,
            write = writefile,
            exists = type(isfile) == "function" and isfile or nil,
        }
    end
    if type(syn) == "table" and type(syn.readfile) == "function" and type(syn.writefile) == "function" then
        return {
            read = syn.readfile,
            write = syn.writefile,
            exists = type(syn.isfile) == "function" and syn.isfile or nil,
        }
    end
    return nil
end

local function key_storage_read()
    local api = key_fs_api()
    if not api then
        return nil
    end
    if api.exists then
        local exists_ok, exists = pcall(api.exists, KeySystem.DATA_FILE)
        if not exists_ok or not exists then
            return nil
        end
    end
    local read_ok, content = pcall(api.read, KeySystem.DATA_FILE)
    if read_ok and type(content) == "string" then
        return content
    end
    return nil
end

local function key_storage_write(payload)
    local api = key_fs_api()
    if not api then
        return false
    end
    local ok = pcall(api.write, KeySystem.DATA_FILE, payload)
    return ok
end

local function key_serialize(data)
    local lines = {}
    for key, record in pairs(data.keys) do
        local used_by = type(record.used_by) == "string" and record.used_by or ""
        if used_by ~= "" then
            table.insert(lines, string.format("%s=%d;%d;%s", key, record.activated or 0, record.expires or 0, used_by))
        else
            table.insert(lines, string.format("%s=%d;%d", key, record.activated or 0, record.expires or 0))
        end
    end
    table.sort(lines)
    return table.concat(lines, "\n")
end

-- Format pro Zeile: KEY=aktiviert;laeuft_ab[;roblox_name] (Unix-Zeit in Sekunden)
-- roblox_name ist der Name des Spielers, der den Key als Erstes aktiviert hat.
local function key_parse_into(payload, target)
    if type(payload) ~= "string" then
        return
    end
    for line in payload:gmatch("[^\r\n]+") do
        line = line:gsub("^%s+", ""):gsub("%s+$", "")
        local key, activated, expires, used_by = line:match("^([%w%-]+)=(%d+);(%d+);([%w_]+)$")
        if not key then
            key, activated, expires = line:match("^([%w%-]+)=(%d+);(%d+)$")
            used_by = nil
        end
        if key and expires and KeySystem.KEYS[key] then
            local existing = target.keys[key]
            local record = {
                activated = tonumber(activated) or 0,
                expires = tonumber(expires) or 0,
                used_by = used_by,
            }
            if existing then
                if record.used_by == nil and type(existing.used_by) == "string" then
                    record.used_by = existing.used_by
                end
                if record.expires > (existing.expires or 0) then
                    target.keys[key] = record
                elseif record.used_by and not existing.used_by then
                    existing.used_by = record.used_by
                end
            else
                target.keys[key] = record
            end
        end
    end
end

function KeySystem.load_data()
    if KeySystem.data_loaded and KeySystem.data then
        return KeySystem.data
    end

    local data = { keys = {} }

    local cached = shared_env[KeySystem.STORAGE_KEY]
    if type(cached) == "table" and type(cached.keys) == "table" then
        for key, record in pairs(cached.keys) do
            if KeySystem.KEYS[key] and type(record) == "table" then
                local used_by = type(record.used_by) == "string" and record.used_by:gsub("[^%w_]", "") or ""
                data.keys[key] = {
                    activated = tonumber(record.activated) or 0,
                    expires = tonumber(record.expires) or 0,
                    used_by = used_by ~= "" and used_by or nil,
                }
            end
        end
    end

    key_parse_into(key_storage_read(), data)

    KeySystem.data = data
    KeySystem.data_loaded = true
    return data
end

function KeySystem.save_data()
    local data = KeySystem.load_data()
    shared_env[KeySystem.STORAGE_KEY] = data
    key_storage_write(key_serialize(data))
    return true
end

-- ---------- Prüfung & Sitzung ----------

local function key_find_session(data, now)
    local best = nil
    for key, record in pairs(data.keys) do
        local entry = KeySystem.KEYS[key]
        if entry and type(record) == "table" and (record.expires or 0) > now then
            if not best or record.expires > best.expires then
                best = {
                    key = key,
                    days = entry.days,
                    activated = record.activated or 0,
                    expires = record.expires,
                    used_by = record.used_by,
                }
            end
        end
    end
    return best
end

function KeySystem.get_session()
    local now = KeySystem.clock()
    if KeySystem.session then
        if (KeySystem.session.expires or 0) > now then
            return KeySystem.session
        end
        KeySystem.session = nil
    end
    local found = key_find_session(KeySystem.load_data(), now)
    if found then
        KeySystem.session = found
    end
    return found
end

function KeySystem.get_remaining(session)
    if not session or not session.expires then
        return 0
    end
    return math.max(0, session.expires - KeySystem.clock())
end

function KeySystem.describe_session(session)
    session = session or KeySystem.session
    if not session then
        return "—"
    end
    return string.format("%s · bis %s", key_day_label(session.days), key_format_date(session.expires))
end

function KeySystem.normalize(raw)
    if type(raw) ~= "string" then
        return ""
    end
    local cleaned = raw:gsub("%s+", "")
    return cleaned:upper()
end

--- Roblox-Name des aktuellen Spielers (nur Buchstaben, Ziffern, Unterstrich).
local function key_player_name()
    if not LocalPlayer then
        return nil
    end
    local ok, name = pcall(function()
        return LocalPlayer.Name
    end)
    if not ok or type(name) ~= "string" then
        return nil
    end
    local cleaned = name:gsub("[^%w_]", "")
    if cleaned == "" then
        return nil
    end
    return cleaned
end

--- Prüft einen Key und aktiviert ihn beim ersten Mal.
--- Rückgabe: ok (boolean), Meldung (string), Sitzung (table | nil)
function KeySystem.validate(raw)
    local key = KeySystem.normalize(raw)
    if key == "" then
        return false, "Bitte einen Key eingeben.", nil
    end

    local entry = KeySystem.KEYS[key]
    if not entry then
        return false, "Key ungültig. Format: WTU-<Tage>D-XXXX-XXXX-XXXX", nil
    end

    local now = KeySystem.clock()
    local data = KeySystem.load_data()
    local record = data.keys[key]

    if record then
        if now >= (record.expires or 0) then
            return false, string.format(
                "Key abgelaufen am %s · %s Gültigkeit",
                key_format_date(record.expires),
                key_day_label(entry.days)
            ), nil
        end
        local session = {
            key = key,
            days = entry.days,
            activated = record.activated or 0,
            expires = record.expires,
            used_by = record.used_by,
        }
        return true, string.format(
            "Key gültig · %s · noch %s",
            key_day_label(entry.days),
            key_format_remaining(record.expires - now)
        ), session
    end

    local player_name = key_player_name()
    local expires = now + entry.days * 86400
    data.keys[key] = { activated = now, expires = expires, used_by = player_name }
    KeySystem.save_data()

    local session = {
        key = key,
        days = entry.days,
        activated = now,
        expires = expires,
        used_by = player_name,
    }
    return true, string.format(
        "Key aktiviert · %s gültig bis %s",
        key_day_label(entry.days),
        key_format_date(expires)
    ), session
end

-- ---------- Key-GUI ----------

local function key_schedule(delay_seconds, callback)
    if type(task) == "table" and type(task.delay) == "function" then
        task.delay(delay_seconds, callback)
    elseif type(task) == "table" and type(task.defer) == "function" then
        task.defer(callback)
    else
        callback()
    end
end

local function key_create_chip(parent, index, text)
    local chip = Utils.create("Frame", {
        Name = "DayChip_" .. index,
        Position = UDim2.fromOffset((index - 1) * 96, 0),
        Size = UDim2.fromOffset(90, 24),
        BackgroundColor3 = CONFIG.panel,
        BackgroundTransparency = 0.1,
        BorderSizePixel = 0,
        Parent = parent,
    })
    Utils.corner(chip, 12)
    Utils.stroke(chip, CONFIG.accent_dark, 0.3, 1)
    Utils.create("TextLabel", {
        Name = "Label",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = CONFIG.text_soft,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        Parent = chip,
    })
    return chip
end

function KeySystem.set_status(text, color)
    local label = KeySystem.elements.status
    if label then
        label.Text = text
        label.TextColor3 = color or CONFIG.text_muted
    end
end

function KeySystem.set_busy(busy)
    KeySystem.busy = busy
    local elements = KeySystem.elements
    if elements.button then
        elements.button.Active = not busy
    end
    if elements.button_label then
        elements.button_label.Text = busy and "Key wird geprüft…" or "Key aktivieren"
    end
    if elements.input then
        elements.input.TextEditable = not busy
    end
end

function KeySystem.close()
    KeySystem.attempt += 1
    local gui = KeySystem.gui
    KeySystem.gui = nil
    KeySystem.elements = {}
    KeySystem.busy = false
    KeySystem.on_unlocked = nil
    KeySystem.on_cancel = nil
    if gui then
        pcall(function()
            gui:Destroy()
        end)
    end
end

function KeySystem.cancel()
    local on_cancel = KeySystem.on_cancel
    KeySystem.close()
    if type(on_cancel) == "function" then
        pcall(on_cancel)
    end
end

function KeySystem.submit(raw)
    if KeySystem.busy or not KeySystem.gui then
        return false
    end

    local ok, message, session = KeySystem.validate(raw)
    if not ok then
        KeySystem.set_status(message, CONFIG.danger)
        if KeySystem.elements.input then
            pcall(function()
                KeySystem.elements.input:CaptureFocus()
            end)
        end
        return false
    end

    KeySystem.session = session
    KeySystem.set_status(message, KeySystem.SUCCESS_COLOR)
    KeySystem.set_busy(true)

    KeySystem.attempt += 1
    local attempt = KeySystem.attempt
    local on_unlocked = KeySystem.on_unlocked

    key_schedule(0.55, function()
        if attempt ~= KeySystem.attempt then
            return
        end
        KeySystem.close()
        if type(on_unlocked) == "function" then
            local call_ok, err = pcall(on_unlocked, session)
            if not call_ok then
                warn(string.format("[%s] Key-Freigabe fehlgeschlagen: %s", CONFIG.short_name, tostring(err)))
            end
        end
    end)
    return true
end

function KeySystem.build_ui()
    -- ScreenGui mit Fallback-Kette erstellen
    local screen_gui = nil
    for _, parent in ipairs(get_gui_parents()) do
        local ok, result = pcall(function()
            local existing = parent:FindFirstChild(KeySystem.GUI_NAME)
            if existing and existing:IsA("ScreenGui") then
                existing:Destroy()
            end
            return Utils.create("ScreenGui", {
                Name = KeySystem.GUI_NAME,
                ResetOnSpawn = false,
                IgnoreGuiInset = true,
                ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
                DisplayOrder = 1001,
                Parent = parent,
            })
        end)
        if ok and result then
            screen_gui = result
            break
        end
    end
    if not screen_gui then
        error("Key-GUI konnte nicht erstellt werden")
    end
    apply_gui_protection(screen_gui)
    KeySystem.gui = screen_gui

    -- Abgedunkelter Hintergrund blockiert Eingaben während der Key-Prüfung
    Utils.create("Frame", {
        Name = "Backdrop",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 0.42,
        BorderSizePixel = 0,
        Active = true,
        Parent = screen_gui,
    })

    local card = Utils.create("Frame", {
        Name = "KeyCard",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(430, 396),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Active = true,
        Parent = screen_gui,
    })
    KeySystem.elements.card = card

    local glow = Utils.create("Frame", {
        Name = "KeyGlow",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.new(1, 20, 1, 20),
        BackgroundColor3 = CONFIG.accent_deep,
        BackgroundTransparency = 0.72,
        BorderSizePixel = 0,
        ZIndex = 0,
        Parent = card,
    })
    Utils.corner(glow, 22)

    local surface = Utils.create("Frame", {
        Name = "KeySurface",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 1,
        Parent = card,
    })
    Utils.corner(surface, 14)
    Utils.stroke(surface, CONFIG.window_border, 0.15, 1.5)
    add_gradient(surface, {
        { 0, CONFIG.background_top },
        { 0.28, Color3.fromRGB(11, 9, 21) },
        { 1, Color3.fromRGB(7, 6, 12) },
    }, 90)

    -- Kopfbereich mit Logo, Titel und Schließen-Knopf
    local header = Utils.create("Frame", {
        Name = "KeyHeader",
        Size = UDim2.new(1, 0, 0, 72),
        BackgroundTransparency = 1,
        ZIndex = 2,
        Parent = surface,
    })
    create_logo_mark(header)

    Utils.create("TextLabel", {
        Name = "Title",
        Position = UDim2.fromOffset(96, 10),
        Size = UDim2.fromOffset(250, 30),
        BackgroundTransparency = 1,
        RichText = true,
        Text = '<i><font color="#EEEAFC">FERAL</font> <font color="#A662FF">WTÜ</font></i>',
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextColor3 = CONFIG.text,
        TextSize = 23,
        Font = Enum.Font.GothamBlack,
        ZIndex = 3,
        Parent = header,
    })

    Utils.create("TextLabel", {
        Name = "Subtitle",
        Position = UDim2.fromOffset(98, 39),
        Size = UDim2.new(1, -150, 0, 16),
        BackgroundTransparency = 1,
        Text = "Key-System  ·  Wilde Tier Überlebende",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.GothamMedium,
        ZIndex = 3,
        Parent = header,
    })

    local close_button = Utils.create("TextButton", {
        Name = "CloseButton",
        Size = UDim2.fromOffset(32, 32),
        Position = UDim2.new(1, -14, 0, 12),
        AnchorPoint = Vector2.new(1, 0),
        BackgroundColor3 = CONFIG.panel,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "×",
        TextColor3 = CONFIG.text_soft,
        TextSize = 18,
        Font = Enum.Font.GothamBold,
        ZIndex = 3,
        Parent = header,
    })
    Utils.corner(close_button, 8)
    local close_stroke = Utils.stroke(close_button, CONFIG.panel_border, 0.35, 1)
    GUI.attach_press_animation(close_button)
    close_button.MouseEnter:Connect(function()
        close_button.BackgroundColor3 = CONFIG.danger
        close_button.BackgroundTransparency = 0.05
        close_button.TextColor3 = CONFIG.text
        close_stroke.Color = CONFIG.danger
        close_stroke.Transparency = 0.25
    end)
    close_button.MouseLeave:Connect(function()
        close_button.BackgroundColor3 = CONFIG.panel
        close_button.BackgroundTransparency = 0.15
        close_button.TextColor3 = CONFIG.text_soft
        close_stroke.Color = CONFIG.panel_border
        close_stroke.Transparency = 0.35
    end)

    Utils.create("Frame", {
        Name = "HeaderDivider",
        Position = UDim2.new(0, 0, 0, 72),
        Size = UDim2.new(1, 0, 0, 1),
        BackgroundColor3 = CONFIG.panel_border,
        BackgroundTransparency = 0.45,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = surface,
    })

    Utils.create("TextLabel", {
        Name = "InputLabel",
        Position = UDim2.fromOffset(24, 88),
        Size = UDim2.new(1, -48, 0, 16),
        BackgroundTransparency = 1,
        Text = "Key eingeben",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextColor3 = CONFIG.accent,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        ZIndex = 3,
        Parent = surface,
    })

    Utils.create("TextLabel", {
        Name = "InputHint",
        Position = UDim2.fromOffset(24, 106),
        Size = UDim2.new(1, -48, 0, 16),
        BackgroundTransparency = 1,
        Text = "Gib einen gültigen Key ein, um FERAL WTÜ freizuschalten.",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextColor3 = CONFIG.text_muted,
        TextSize = 12,
        Font = Enum.Font.Gotham,
        ZIndex = 3,
        Parent = surface,
    })

    local input_frame = Utils.create("Frame", {
        Name = "KeyInputFrame",
        Position = UDim2.fromOffset(24, 132),
        Size = UDim2.new(1, -48, 0, 46),
        BackgroundColor3 = CONFIG.panel,
        BackgroundTransparency = 0.05,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = surface,
    })
    Utils.corner(input_frame, 10)
    local input_stroke = Utils.stroke(input_frame, CONFIG.panel_border, 0.25, 1.2)

    local input = Utils.create("TextBox", {
        Name = "KeyInput",
        Position = UDim2.new(0, 14, 0, 0),
        Size = UDim2.new(1, -28, 1, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClearTextOnFocus = false,
        TextEditable = true,
        Text = "",
        PlaceholderText = "WTU-7D-XXXX-XXXX-XXXX",
        PlaceholderColor3 = CONFIG.text_muted,
        TextColor3 = CONFIG.text,
        TextSize = 15,
        Font = Enum.Font.Code,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        ZIndex = 4,
        Parent = input_frame,
    })
    KeySystem.elements.input = input
    KeySystem.elements.input_stroke = input_stroke

    local chips = Utils.create("Frame", {
        Name = "DayChips",
        Position = UDim2.fromOffset(24, 190),
        Size = UDim2.new(1, -48, 0, 24),
        BackgroundTransparency = 1,
        ZIndex = 3,
        Parent = surface,
    })
    key_create_chip(chips, 1, "1 Tag")
    key_create_chip(chips, 2, "7 Tage")
    key_create_chip(chips, 3, "15 Tage")
    key_create_chip(chips, 4, "30 Tage")

    local status = Utils.create("TextLabel", {
        Name = "StatusText",
        Position = UDim2.fromOffset(24, 222),
        Size = UDim2.new(1, -48, 0, 42),
        BackgroundTransparency = 1,
        Text = "Format: WTU-<Tage>D-XXXX-XXXX-XXXX  ·  Gültigkeit startet mit der ersten Aktivierung.",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        ZIndex = 3,
        Parent = surface,
    })
    KeySystem.elements.status = status

    local button = Utils.create("TextButton", {
        Name = "ActivateButton",
        Position = UDim2.fromOffset(24, 272),
        Size = UDim2.new(1, -48, 0, 44),
        BackgroundColor3 = CONFIG.accent_dark,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
        ZIndex = 3,
        Parent = surface,
    })
    Utils.corner(button, 10)
    local button_stroke = Utils.stroke(button, CONFIG.accent, 0.2, 1.2)
    add_gradient(button, {
        { 0, Color3.fromRGB(140, 72, 255) },
        { 0.5, CONFIG.accent_dark },
        { 1, Color3.fromRGB(64, 22, 156) },
    }, 0)
    local button_label = Utils.create("TextLabel", {
        Name = "Label",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "Key aktivieren",
        TextColor3 = CONFIG.text,
        TextSize = 14,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Center,
        TextYAlignment = Enum.TextYAlignment.Center,
        ZIndex = 4,
        Parent = button,
    })
    KeySystem.elements.button = button
    KeySystem.elements.button_label = button_label
    KeySystem.elements.button_stroke = button_stroke

    Utils.create("Frame", {
        Name = "FooterDivider",
        Position = UDim2.fromOffset(24, 332),
        Size = UDim2.new(1, -48, 0, 1),
        BackgroundColor3 = CONFIG.panel_border,
        BackgroundTransparency = 0.55,
        BorderSizePixel = 0,
        ZIndex = 3,
        Parent = surface,
    })

    Utils.create("TextLabel", {
        Name = "FooterNote",
        Position = UDim2.fromOffset(24, 342),
        Size = UDim2.new(1, -48, 0, 36),
        BackgroundTransparency = 1,
        Text = "Keys sind 1, 7, 15 oder 30 Tage gültig. Nach Ablauf ist ein neuer Key nötig.",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        ZIndex = 3,
        Parent = surface,
    })

    -- Interaktionen
    GUI.attach_press_animation(button)
    button.MouseEnter:Connect(function()
        if KeySystem.busy then
            return
        end
        button_stroke.Color = CONFIG.accent
        button_stroke.Transparency = 0.0
        button_label.TextColor3 = Color3.new(1, 1, 1)
    end)
    button.MouseLeave:Connect(function()
        button_stroke.Color = CONFIG.accent
        button_stroke.Transparency = 0.2
        button_label.TextColor3 = CONFIG.text
    end)

    Utils.connect(button.Activated, function()
        KeySystem.submit(input.Text)
    end)

    input.Focused:Connect(function()
        input_stroke.Color = CONFIG.accent
        input_stroke.Transparency = 0.05
    end)
    Utils.connect(input.FocusLost, function(enter_pressed)
        input_stroke.Color = CONFIG.panel_border
        input_stroke.Transparency = 0.25
        if enter_pressed then
            KeySystem.submit(input.Text)
        end
    end)

    input.Text = ""
    Utils.connect(close_button.Activated, function()
        KeySystem.cancel()
    end)

    make_draggable(card, header)
end

function KeySystem.open(on_unlocked, on_cancel)
    KeySystem.on_unlocked = on_unlocked
    KeySystem.on_cancel = on_cancel
    KeySystem.attempt = 0
    local ok, err = pcall(KeySystem.build_ui)
    if not ok then
        KeySystem.gui = nil
        KeySystem.elements = {}
        warn(string.format("[%s] Key-GUI konnte nicht erstellt werden: %s", CONFIG.short_name, tostring(err)))
        return false
    end
    return true
end

function GUI.build()
    -- 4.1 ScreenGui mit Fallback-Kette erstellen
    local screen_gui = nil
    local last_error = "kein GUI-Parent verfuegbar"

    for _, parent in ipairs(get_gui_parents()) do
        local ok, result = pcall(function()
            for _, gui_name in ipairs({ CONFIG.gui_name, CONFIG.gui_name .. "_ESP" }) do
                local existing = parent:FindFirstChild(gui_name)
                if existing and existing:IsA("ScreenGui") then
                    existing:Destroy()
                end
            end
            return Utils.create("ScreenGui", {
                Name = CONFIG.gui_name,
                ResetOnSpawn = false,
                IgnoreGuiInset = true,
                ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
                DisplayOrder = 999,
                Parent = parent,
            })
        end)
        if ok and result then
            screen_gui = result
            break
        end
        last_error = tostring(result)
    end

    if not screen_gui then
        error("ScreenGui konnte nicht erstellt werden: " .. last_error)
    end

    apply_gui_protection(screen_gui)
    State.gui = screen_gui

    -- 4.2 Hauptfenster: transparenter Rahmen mit Glow und dunkler Oberfläche
    local window = Utils.create("Frame", {
        Name = "Window",
        Size = UDim2.fromOffset(CONFIG.window_size.X, CONFIG.window_size.Y),
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ClipsDescendants = false,
        Active = true,
        Parent = screen_gui,
    })
    State.window = window

    local window_glow = Utils.create("Frame", {
        Name = "WindowGlow",
        Position = UDim2.fromScale(0.5, 0.5),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.new(1, 18, 1, 18),
        BackgroundColor3 = CONFIG.accent_deep,
        BackgroundTransparency = 0.78,
        BorderSizePixel = 0,
        ZIndex = 0,
        Parent = window,
    })
    Utils.corner(window_glow, 22)

    local surface = Utils.create("Frame", {
        Name = "Surface",
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 1,
        Parent = window,
    })
    Utils.corner(surface, 14)
    Utils.stroke(surface, CONFIG.window_border, 0.15, 1.5)
    add_gradient(surface, {
        { 0, CONFIG.background_top },
        { 0.24, Color3.fromRGB(11, 9, 21) },
        { 1, Color3.fromRGB(7, 6, 12) },
    }, 90)

    -- 4.3 Titelleiste: Krallen-Logo, Schriftzug und Fensterknöpfe
    local title_bar = Utils.create("Frame", {
        Name = "TitleBar",
        Size = UDim2.new(1, 0, 0, CONFIG.title_height),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ZIndex = 2,
        Parent = window,
    })

    local drag_area = Utils.create("Frame", {
        Name = "DragArea",
        Size = UDim2.new(1, -100, 1, 0),
        BackgroundTransparency = 1,
        Active = true,
        ZIndex = 2,
        Parent = title_bar,
    })

    create_logo_mark(drag_area)

    Utils.create("TextLabel", {
        Name = "Title",
        Position = UDim2.fromOffset(96, 10),
        Size = UDim2.fromOffset(230, 30),
        BackgroundTransparency = 1,
        RichText = true,
        Text = '<i><font color="#EEEAFC">FERAL</font> <font color="#A662FF">WTÜ</font></i>',
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextColor3 = CONFIG.text,
        TextSize = 23,
        Font = Enum.Font.GothamBlack,
        Parent = drag_area,
    })

    Utils.create("TextLabel", {
        Name = "Subtitle",
        Position = UDim2.fromOffset(98, 39),
        Size = UDim2.new(1, -110, 0, 16),
        BackgroundTransparency = 1,
        Text = "Wilde Tier Überlebende  ·  v" .. CONFIG.version,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.GothamMedium,
        Parent = drag_area,
    })

    local function create_title_button(name, text, offset_x, hover_color)
        local button = Utils.create("TextButton", {
            Name = name,
            Size = UDim2.fromOffset(32, 32),
            Position = UDim2.new(1, offset_x, 0, 12),
            AnchorPoint = Vector2.new(1, 0),
            BackgroundColor3 = CONFIG.panel,
            BackgroundTransparency = 0.15,
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Text = text,
            TextColor3 = CONFIG.text_soft,
            TextSize = 18,
            Font = Enum.Font.GothamBold,
            ZIndex = 3,
            Parent = title_bar,
        })
        Utils.corner(button, 8)
        local stroke = Utils.stroke(button, CONFIG.panel_border, 0.35, 1)
        GUI.attach_press_animation(button)

        button.MouseEnter:Connect(function()
            button.BackgroundColor3 = hover_color or CONFIG.panel_light
            button.BackgroundTransparency = hover_color and 0.05 or 0
            button.TextColor3 = CONFIG.text
            stroke.Color = hover_color or CONFIG.accent
            stroke.Transparency = 0.25
        end)
        button.MouseLeave:Connect(function()
            button.BackgroundColor3 = CONFIG.panel
            button.BackgroundTransparency = 0.15
            button.TextColor3 = CONFIG.text_soft
            stroke.Color = CONFIG.panel_border
            stroke.Transparency = 0.35
        end)

        return button
    end

    local minimize_button = create_title_button("MinimizeButton", "-", -54)
    local close_button = create_title_button("CloseButton", "×", -14, CONFIG.danger)
    State.minimize_button = minimize_button

    Utils.connect(minimize_button.Activated, function()
        GUI.toggle_minimize()
    end)
    Utils.connect(close_button.Activated, function()
        GUI.hide()
    end)

    -- 4.4 Körperbereich: Sidebar mit Tabs & Status-Pill, Inhaltsfläche rechts
    local body = Utils.create("Frame", {
        Name = "Body",
        Position = UDim2.new(0, 0, 0, CONFIG.title_height),
        Size = UDim2.new(1, 0, 1, -CONFIG.title_height),
        BackgroundTransparency = 1,
        ZIndex = 2,
        Parent = window,
    })
    State.body = body

    local sidebar = Utils.create("Frame", {
        Name = "Sidebar",
        Size = UDim2.new(0, CONFIG.sidebar_width, 1, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Parent = body,
    })

    local tabs_container = Utils.create("Frame", {
        Name = "Tabs",
        Size = UDim2.new(1, 0, 1, -72),
        BackgroundTransparency = 1,
        Parent = sidebar,
    })
    Utils.create("UIListLayout", {
        Name = "Layout",
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Top,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
        Parent = tabs_container,
    })
    Utils.pad(tabs_container, 18, 12, 4, 12)
    State.tabs_container = tabs_container

    local status_pill = Utils.create("Frame", {
        Name = "StatusPill",
        Position = UDim2.new(0, 10, 1, -12),
        AnchorPoint = Vector2.new(0, 1),
        Size = UDim2.new(1, -20, 0, 38),
        BackgroundColor3 = CONFIG.panel,
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        Parent = sidebar,
    })
    Utils.corner(status_pill, 19)
    Utils.stroke(status_pill, CONFIG.panel_border, 0.25, 1)

    local status_halo = Utils.create("Frame", {
        Name = "StatusHalo",
        Position = UDim2.new(0, 20, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = CONFIG.accent,
        BackgroundTransparency = 0.8,
        BorderSizePixel = 0,
        Parent = status_pill,
    })
    Utils.corner(status_halo, 8)
    State.status_halo = status_halo

    local status_dot = Utils.create("Frame", {
        Name = "StatusDot",
        Position = UDim2.new(0, 20, 0.5, 0),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.fromOffset(7, 7),
        BackgroundColor3 = CONFIG.accent,
        BorderSizePixel = 0,
        Parent = status_pill,
    })
    Utils.corner(status_dot, 4)
    State.status_dot = status_dot

    Utils.create("TextLabel", {
        Name = "StatusPrefix",
        Position = UDim2.new(0, 34, 0, 0),
        Size = UDim2.new(0, 38, 1, 0),
        BackgroundTransparency = 1,
        Text = "Status:",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextColor3 = CONFIG.text_muted,
        TextSize = 11,
        Font = Enum.Font.Gotham,
        Parent = status_pill,
    })

    State.status_label = Utils.create("TextLabel", {
        Name = "StatusText",
        Position = UDim2.new(0, 70, 0, 0),
        Size = UDim2.new(1, -78, 1, 0),
        BackgroundTransparency = 1,
        Text = "Basis bereit",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextColor3 = CONFIG.accent,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        Parent = status_pill,
    })

    local content_container = Utils.create("Frame", {
        Name = "Content",
        Position = UDim2.new(0, CONFIG.sidebar_width, 0, 4),
        Size = UDim2.new(1, -(CONFIG.sidebar_width + 14), 1, -16),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = body,
    })
    Utils.corner(content_container, 16)
    Utils.stroke(content_container, CONFIG.panel_border, 0.3, 1)
    add_gradient(content_container, {
        { 0, Color3.fromRGB(18, 15, 34) },
        { 0.45, CONFIG.content_bg },
        { 1, Color3.fromRGB(7, 6, 12) },
    }, 90)
    State.content_container = content_container

    create_content_decor(content_container)

    -- 4.5 Start-Tab als erste Seite
    local start_page = GUI.add_tab("start", "Start", "home")
    Utils.pad(start_page, 20)

    Utils.create("TextLabel", {
        Name = "Heading",
        Size = UDim2.new(1, 0, 0, 28),
        BackgroundTransparency = 1,
        Text = "Übersicht",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextColor3 = CONFIG.text,
        TextSize = 22,
        Font = Enum.Font.GothamBold,
        Parent = start_page,
    })

    Utils.create("TextLabel", {
        Name = "SubHeading",
        Position = UDim2.new(0, 0, 0, 32),
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundTransparency = 1,
        Text = "Überblick über Spieler, Session und Status. Module lassen sich jederzeit ergänzen.",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        TextColor3 = CONFIG.text_muted,
        TextSize = 13,
        Font = Enum.Font.Gotham,
        Parent = start_page,
    })

    local info_card = Utils.create("Frame", {
        Name = "InfoCard",
        Position = UDim2.new(0, 0, 0, 78),
        Size = UDim2.new(1, 0, 0, 176),
        BackgroundColor3 = CONFIG.panel,
        BackgroundTransparency = 0.12,
        BorderSizePixel = 0,
        Parent = start_page,
    })
    Utils.corner(info_card, 12)
    Utils.stroke(info_card, CONFIG.panel_border, 0.3, 1)
    Utils.pad(info_card, 10, 12, 10, 12)
    Utils.create("UIListLayout", {
        Name = "Layout",
        FillDirection = Enum.FillDirection.Vertical,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 2),
        Parent = info_card,
    })

    local player_text = "—"
    if LocalPlayer then
        player_text = string.format("%s (@%s)", LocalPlayer.DisplayName, LocalPlayer.Name)
    end

    build_info_row(info_card, "Spieler", player_text)
    build_info_row(info_card, "Place-ID", tostring(game.PlaceId))
    build_info_row(info_card, "Platzversion", tostring(game.PlaceVersion))
    State.start_status_value = build_info_row(info_card, "Status", "Basis bereit")
    State.start_key_value = build_info_row(info_card, "Key", KeySystem.describe_session(KeySystem.session))

    local note_card = Utils.create("Frame", {
        Name = "ExtensionNote",
        Position = UDim2.new(0, 0, 0, 272),
        Size = UDim2.new(1, 0, 0, 52),
        BackgroundColor3 = CONFIG.panel,
        BackgroundTransparency = 0.3,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        Parent = start_page,
    })
    Utils.corner(note_card, 10)
    Utils.stroke(note_card, CONFIG.panel_border, 0.4, 1)

    Utils.create("Frame", {
        Name = "AccentStripe",
        Size = UDim2.new(0, 3, 1, 0),
        BackgroundColor3 = CONFIG.accent,
        BackgroundTransparency = 0.15,
        BorderSizePixel = 0,
        Parent = note_card,
    })

    Utils.create("TextLabel", {
        Name = "NoteText",
        Position = UDim2.new(0, 14, 0, 0),
        Size = UDim2.new(1, -26, 1, 0),
        BackgroundTransparency = 1,
        Text = "Erweiterungspunkt: Neue Tabs und Module lassen sich später über die Basis-API ergänzen, ohne das Grundgerüst umzubauen.",
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        TextWrapped = true,
        TextColor3 = CONFIG.text_muted,
        TextSize = 12,
        Font = Enum.Font.Gotham,
        Parent = note_card,
    })

    -- 4.5.1 ESP-Tab (Einstellungen + Overlay)
    local esp_page = GUI.add_tab("esp", "ESP", "target")
    Utils.pad(esp_page, 20)
    ESP.build_page(esp_page)

    -- 4.5.2 Spieler-Tab (eigene Charakter-Funktionen)
    local player_page = GUI.add_tab("player", "Spieler", "player")
    Utils.pad(player_page, 20)
    Stamina.build_page(player_page)

    -- 4.5.3 Kampf-Tab (Auto-Attack & Auto-Lunge)
    local combat_page = GUI.add_tab("combat", "Kampf", "claw")
    Utils.pad(combat_page, 20)
    Combat.build_page(combat_page)

    -- 4.6 Fenster verschiebbar machen
    make_draggable(window, drag_area)

    -- 4.7 Wiederöffnen-Button (sichtbar, wenn das Fenster geschlossen wurde)
    local reopen_button = Utils.create("TextButton", {
        Name = "ReopenButton",
        Size = UDim2.fromOffset(58, 36),
        Position = UDim2.fromOffset(16, 16),
        BackgroundColor3 = CONFIG.accent_dark,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "WTÜ",
        TextColor3 = CONFIG.text,
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        Visible = false,
        ZIndex = 5,
        Parent = screen_gui,
    })
    Utils.corner(reopen_button, 10)
    Utils.stroke(reopen_button, CONFIG.accent, 0.25, 1.2)
    GUI.attach_press_animation(reopen_button)
    Utils.connect(reopen_button.Activated, function()
        GUI.show()
    end)
    State.reopen_button = reopen_button

    GUI.play_intro()
    GUI.set_status("Basis bereit")
end

--==============================================================
-- 5) INITIALISIERUNG & ÖFFENTLICHE API
--==============================================================
local API
local cleanup

--- Baut das Hauptfenster und verbindet den An/Aus-Hotkey.
local function start_main_ui(session)
    local ok, err = pcall(GUI.build)
    if not ok then
        warn(string.format("[%s] GUI konnte nicht erstellt werden: %s", CONFIG.short_name, tostring(err)))
        return false
    end

    Utils.connect(UserInputService.InputBegan, function(input, game_processed)
        if game_processed then
            return
        end
        if input.KeyCode == CONFIG.toggle_key then
            GUI.toggle()
        end
    end)

    if State.start_key_value then
        State.start_key_value.Text = KeySystem.describe_session(session)
    end

    GUI.set_status("Basis bereit")
    return true
end

local function publish_api()
    shared_env.WTU = API
    shared_env.WTU_CLEANUP = cleanup
end

--- Startet das Script: mit gültigem Key direkt, sonst zuerst die Key-Eingabe.
local function initialize()
    local session = KeySystem.get_session()
    if session then
        if start_main_ui(session) then
            publish_api()
            return "ready"
        end
        cleanup()
        return "failed"
    end

    local opened = KeySystem.open(function(unlocked_session)
        if start_main_ui(unlocked_session) then
            publish_api()
        else
            cleanup()
        end
    end, function()
        cleanup()
    end)

    if not opened then
        cleanup()
        return "failed"
    end

    return "gated"
end

cleanup = function()
    KeySystem.close()
    KeySystem.session = nil
    if State.size_tween then
        pcall(function()
            State.size_tween:Cancel()
        end)
    end
    if State.intro_tween then
        pcall(function()
            State.intro_tween:Cancel()
        end)
    end
    Stamina.shutdown()
    Utils.disconnect_all()
    State.esp_connection = nil
    State.stamina_connection = nil
    State.stamina_speed_connection = nil
    State.stamina_regen_connection = nil
    State.combat_connection = nil
    State.healing_connection = nil
    State.size_tween = nil
    State.intro_tween = nil
    State.intro_overlay = nil
    State.window_scale = nil
    State.intro_played = false
    ESP.enabled = false
    ESP.entries = {}
    ESP.last_count = nil
    ESP.slider = nil
    ESP.toggle_button = nil
    ESP.option_buttons = {}
    ESP.distance_value_label = nil
    ESP.count_label = nil
    Stamina.enabled = false
    Stamina.fast_regen = false
    Combat.hotkey_connection = nil
    Combat.hotkey_button = nil
    Combat.auto_attack_desc = nil
    Combat.hotkey_hint = nil
    Combat.capturing_hotkey = false
    CONFIG.combat.auto_attack_key = CONFIG.combat.default_auto_attack_key
    Combat.auto_attack = CONFIG.combat.default_auto_attack
    Combat.auto_lunge = CONFIG.combat.default_auto_lunge
    Combat.target_players = CONFIG.combat.default_target_players
    Combat.release_low_hp = CONFIG.combat.default_release_low_hp
    Combat.range = CONFIG.combat.default_range
    Combat.toggle_buttons = {}
    Combat.option_buttons = {}
    Combat.slider = nil
    Combat.range_value_label = nil
    Combat.count_label = nil
    Combat.last_count = nil
    Combat.species_module = nil
    Combat.next_species_lookup_at = 0
    Combat.hits = 0
    Combat.kills = 0
    Combat.lunges = 0
    Combat.latch_releases = 0
    Combat.reset_runtime()
    if State.gui then
        pcall(function()
            State.gui:Destroy()
        end)
        State.gui = nil
    end
    if State.esp_gui then
        pcall(function()
            State.esp_gui:Destroy()
        end)
        State.esp_gui = nil
    end
    cleanup_asset_files()
    State.window = nil
    State.body = nil
    State.status_dot = nil
    State.status_halo = nil
    State.status_label = nil
    State.start_status_value = nil
    State.start_key_value = nil
    State.tabs_container = nil
    State.content_container = nil
    State.minimize_button = nil
    State.reopen_button = nil
    State.tabs = {}
    State.active_tab = nil
    State.visible = true
    State.minimized = false
    if type(shared_env.WTU) == "table" and shared_env.WTU.cleanup == cleanup then
        shared_env.WTU = nil
    end
    if shared_env.WTU_CLEANUP == cleanup then
        shared_env.WTU_CLEANUP = nil
    end
end

API = {
    version = CONFIG.version,
    config = CONFIG,
    state = State,
    utils = Utils,
    gui = GUI,
    esp = ESP,
    stamina = Stamina,
    combat = Combat,
    keys = KeySystem,
    modules = Modules,
    cleanup = cleanup,
}

-- Alte Instanz einer früheren Ausführung sauber entfernen
if type(shared_env.WTU_CLEANUP) == "function" then
    pcall(shared_env.WTU_CLEANUP)
    shared_env.WTU_CLEANUP = nil
end

-- "ready": Hauptfenster offen, API veröffentlicht.
-- "gated": Key-GUI offen, Hauptfenster und API folgen nach gültigem Key.
-- "failed": Fehler, cleanup() wurde bereits ausgeführt.
initialize()

