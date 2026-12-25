-- Tarew Hub : Stats Checker (original code, read-only panel)
local Config = {
    Dump = true,      -- print LocalPlayer values and tools to F9, to fill Paths/Items
    Interval = 1,
    -- Path under LocalPlayer, e.g. { "Folder", "ValueName" }. nil = unknown, shows "?".
    -- Source build: none yet. Fill from your own dump.
    Paths = { Level = nil, Race = nil, Beli = nil, Frag = nil, PullLever = nil },
    -- Exact Tool.Name from your dump. nil = unknown (grey dot).
    Items = {
        { "GodHuman" }, { "Cursed Dual Katana" }, { "Valkyrie Helm" },
        { "Soul Guitar" }, { "Mirror Fractal" }, { "Pull Lever", path = "PullLever" },
    },
}

local Players = game:GetService("Players")
local lp = Players.LocalPlayer

local function commas(n)
    if type(n) ~= "number" then return tostring(n) end
    local s = tostring(math.floor(n)):reverse():gsub("(%d%d%d)", "%1,"):reverse()
    return (s:gsub("^(-?),", "%1"))
end
assert(commas(7242568) == "7,242,568" and commas(100) == "100" and commas(-100) == "-100")

local function read(path)
    if not path then return nil end
    local node = lp
    for _, name in ipairs(path) do
        node = node:FindFirstChild(name)
        if not node then return nil end
    end
    if node:IsA("ValueBase") then return node.Value end
    return nil
end

-- true / false / nil (unknown)
local function owned(item)
    if item.path then
        local v = read(Config.Paths[item.path])
        if v == nil then return nil end
        return v == true
    end
    if not item[2] then return nil end
    for _, holder in ipairs({ lp:FindFirstChildOfClass("Backpack"), lp.Character }) do
        if holder:FindFirstChild(item[2]) then return true end
    end
    return false -- shortcut: carried tools only; stored inventory needs the game's own source
end

local BG, GOLD = Color3.fromRGB(14, 16, 26), Color3.fromRGB(214, 160, 70)
local WHITE = Color3.fromRGB(235, 235, 235)

local parent = (gethui and gethui()) or lp:WaitForChild("PlayerGui")
local old = parent:FindFirstChild("TarewHub")
if old then old:Destroy() end

local function make(class, props, to)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = to
    return o
end

local gui = make("ScreenGui", { Name = "TarewHub", ResetOnSpawn = false }, parent)

local function box(y, w, h)
    local f = make("Frame", {
        AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, y),
        Size = UDim2.fromOffset(w, h), BackgroundColor3 = BG, BackgroundTransparency = 0.08,
    }, gui)
    make("UICorner", { CornerRadius = UDim.new(0, 6) }, f)
    make("UIStroke", { Color = GOLD, Thickness = 1 }, f)
    return f
end

local function label(to, text, x, y, w, color, center)
    return make("TextLabel", {
        BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y),
        Size = UDim2.fromOffset(w, 20), Font = Enum.Font.GothamBold, TextSize = 13,
        TextColor3 = color or WHITE, Text = text, RichText = false,
        TextXAlignment = center and Enum.TextXAlignment.Center or Enum.TextXAlignment.Left,
    }, to)
end

local top = box(8, 300, 46)
label(top, "TAREW HUB", 0, 4, 300, GOLD, true)
local status = label(top, "Status : Starting", 0, 22, 300, WHITE, true)

local main = box(62, 400, 226)
label(main, "Tarew Stats Checker", 0, 8, 400, GOLD, true)
label(main, "Account Stats", 20, 40, 170, GOLD)
label(main, "Account Name", 220, 40, 170, GOLD)
label(main, lp.Name, 220, 62, 170)

local stats = {}
for i, key in ipairs({ "Level", "Race", "Beli", "Frag" }) do
    stats[key] = label(main, key .. ": ?", 20, 40 + i * 22, 190)
end

local dots = {}
for i, item in ipairs(Config.Items) do
    local x = 20 + ((i - 1) % 3) * 125
    local y = 170 + math.floor((i - 1) / 3) * 24
    dots[i] = label(main, "●", x, y, 14)
    label(main, item[1], x + 16, y, 108)
end

if Config.Dump then
    for _, d in ipairs(lp:GetDescendants()) do
        if d:IsA("ValueBase") then print("[Tarew] value", d:GetFullName(), d.Value)
        elseif d:IsA("Tool") then print("[Tarew] tool", d.Name) end
    end
end

task.spawn(function()
    while gui.Parent do
        local missing = 0
        for key, lbl in pairs(stats) do
            local v = read(Config.Paths[key])
            if v == nil then missing += 1 end
            lbl.Text = key .. ": " .. (v == nil and "?" or commas(v))
        end
        for i, item in ipairs(Config.Items) do
            local has = owned(item)
            dots[i].TextColor3 = has == nil and Color3.fromRGB(130, 130, 130)
                or has and Color3.fromRGB(70, 210, 100) or Color3.fromRGB(225, 70, 70)
        end
        status.Text = missing == 0 and "Status : Running" or ("Status : " .. missing .. " stat(s) unset")
        task.wait(Config.Interval)
    end
end)
