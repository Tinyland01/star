-- 顶部士气栏：紧凑深色版，增强阵营辨识。
-- 挂载位置不变，继续使用每段的「背景」「名称」「士气」三个文本框。
-- 背景：两行文字与深色底；名称：阵营色细条；士气：底部阴影。
local LEVEL = Enum.CustomVariableEntityType.Level
local WIDTH, HEIGHT, TOP_MARGIN = 640, 68, 16
local CARD_HEIGHT, GAP, FONT_SIZE = 64, 8, 16
local COLOR_BAND_HEIGHT = 10
local TINT_STRENGTH = 0.34
local INTERVAL = 0.5
local FACTIONS = {
    [1] = {"玩家1", 244, 63, 94},
    [2] = {"玩家2", 233, 205, 54},
    [3] = {"玩家3", 245, 155, 53},
    [4] = {"玩家4", 136, 217, 54},
    [11] = {"机器人1", 16, 173, 229},
    [12] = {"机器人2", 136, 128, 238},
    [13] = {"机器人3", 202, 141, 216},
}
local MARKS = {
    [0] = "○ ○ ○ ○ ○", [1] = "● ○ ○ ○ ○",
    [2] = "● ● ○ ○ ○", [3] = "● ● ● ○ ○",
    [4] = "● ● ● ● ○", [5] = "● ● ● ● ●",
}
local slots = {}
local ready = false
local elapsed = 0

local function Alive(c)
    return c ~= nil and c.alive
end

local function Layout(c, x, y, w, h)
    c:SetAnchorMin(0.5, 0.5)
    c:SetAnchorMax(0.5, 0.5)
    c:SetPivot(0.5, 0.5)
    c:SetLocalScale(1, 1, 1)
    c:SetLocalRotation(0, 0, 0)
    c:SetAnchoredPosition(x, y)
    c:SetSizeDelta(w, h)
    c.canControllerFocus = false
end

local function Read(name)
    return game.GetGlobalCustomVariableValue(LEVEL, name)
end

local function Cache()
    local root = script.object
    for i = 1, 4 do
        local panel = root:GetChild("阵营段" .. i)
        if not Alive(panel) then
            print("顶部士气栏：缺少阵营段" .. i)
            return false
        end
        local display = panel:GetChild("背景")
        local accent = panel:GetChild("名称")
        local shadow = panel:GetChild("士气")
        if not Alive(display) or not Alive(accent) or not Alive(shadow) then
            print("顶部士气栏：阵营段" .. i .. "缺少背景、名称或士气文本框")
            return false
        end
        panel:SetActive(true)
        for _, control in ipairs({display, accent, shadow}) do
            control:SetActive(true)
            control:SetVisible(true)
            control.enableOutline = false
        end
        display.fontSize = FONT_SIZE
        display.adaptiveFontSize = false
        display.horizontalAlignment = Enum.TextHorizontalAlignment.Middle
        display.verticalAlignment = Enum.TextVerticalAlignment.Middle
        accent.text = ""
        shadow.text = ""
        shadow:SetAsFirstSibling()
        display:SetAsLastSibling()
        accent:SetAsLastSibling()
        slots[i] = {panel = panel, display = display, accent = accent, shadow = shadow}
    end
    return true
end

local function Refresh()
    local root = script.object
    if not ready or not Alive(root) then return end
    if Read("士气栏显示") ~= true then
        root:SetVisible(false)
        return
    end
    local count = Read("士气栏人数")
    local ids = Read("士气栏阵营ID列表")
    local grades = Read("士气栏等级列表")
    if type(count) ~= "number" or count ~= math.floor(count)
        or count < 1 or count > 4 or ids == nil or grades == nil then
        root:SetVisible(false)
        return
    end
    for i = 1, count do
        if FACTIONS[ids[i]] == nil or type(grades[i]) ~= "number" then
            root:SetVisible(false)
            return
        end
    end
    local canvasW, canvasH = game.GetUICanvasSize()
    if canvasW <= 40 or canvasH <= 0 then
        root:SetVisible(false)
        return
    end
    local width = math.min(WIDTH, canvasW - 40)
    local cell = width / count
    local cardWidth = cell - GAP
    Layout(root, 0, canvasH / 2 - TOP_MARGIN - HEIGHT / 2, width, HEIGHT)

    for i = 1, 4 do
        local slot = slots[i]
        slot.panel:SetVisible(i <= count)
        if i <= count then
            local f = FACTIONS[ids[i]]
            local grade = math.floor(grades[i])
            local eliminated = grade == -1
            local dim = eliminated and 0.35 or 1
            local mark = "×"
            if not eliminated then
                grade = math.max(0, math.min(5, grade))
                mark = MARKS[grade]
            end
            Layout(slot.panel, -width / 2 + (i - 0.5) * cell, 0, cell, HEIGHT)
            Layout(slot.shadow, 0, -2, cardWidth, CARD_HEIGHT)
            Layout(slot.display, 0, 0, cardWidth, CARD_HEIGHT)
            Layout(slot.accent, 0, CARD_HEIGHT / 2 - COLOR_BAND_HEIGHT / 2,
                cardWidth, COLOR_BAND_HEIGHT)

            slot.shadow.bgColor = Color.FromRGBA(5, 9, 16, 90)
            slot.display.bgColor = Color.FromRGBA(
                math.floor(20 + f[2] * TINT_STRENGTH * dim),
                math.floor(25 + f[3] * TINT_STRENGTH * dim),
                math.floor(34 + f[4] * TINT_STRENGTH * dim), 245)
            slot.accent.bgColor = Color.FromRGBA(
                math.floor(f[2] * dim), math.floor(f[3] * dim),
                math.floor(f[4] * dim), 255)
            if eliminated then
                slot.display.fontColor = Color.FromRGBA(145, 153, 166, 255)
            else
                slot.display.fontColor = Color.FromRGBA(235, 240, 247, 255)
            end
            slot.display.text = f[1] .. "\n" .. mark
        end
    end
    root:SetVisible(true)
end

function OnStart()
    local root = script.object
    if not Alive(root) then return end
    root:SetVisible(false)
    ready = Cache()
    if not ready then return end
    elapsed = 0
    script:EnableUpdate(true)
    Refresh()
end

function OnUpdate(dt)
    elapsed = elapsed + dt
    if elapsed >= INTERVAL then
        elapsed = 0
        Refresh()
    end
end

function OnDestroy()
    ready = false
    slots = {}
end
