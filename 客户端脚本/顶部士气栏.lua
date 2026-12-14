-- 顶部士气栏：阵营色带、士气圆点与升级进度。
-- 每段包含「背景」「名称」「士气」「进度底」「进度填充」五个文本框。
-- 背景显示两行文字；名称为色带；士气为阴影；新增两项用于进度条。
local LEVEL = Enum.CustomVariableEntityType.Level
local WIDTH, HEIGHT, TOP_MARGIN = 640, 68, 16
local CARD_HEIGHT, GAP, FONT_SIZE = 64, 8, 16
local COLOR_BAND_HEIGHT = 10
local TINT_STRENGTH = 0.34
local PROGRESS_HEIGHT, PROGRESS_INSET = 4, 12
local INTERVAL = 0.5
local THRESHOLDS = {0, 500, 1000, 2000, 4000, 8000}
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

-- 用同一份点数计算圆点和进度，避免等级/点数列表分开同步时出现错配。
local function GetMoraleProgress(points)
    points = math.max(0, math.min(8000, math.floor(points)))
    local grade = 0
    for i = #THRESHOLDS, 1, -1 do
        if points >= THRESHOLDS[i] then
            grade = i - 1
            break
        end
    end
    if grade == 5 then return grade, 1 end
    local lower = THRESHOLDS[grade + 1]
    local upper = THRESHOLDS[grade + 2]
    return grade, (points - lower) / (upper - lower)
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
        local track = panel:GetChild("进度底")
        local fill = panel:GetChild("进度填充")
        if not Alive(display) or not Alive(accent) or not Alive(shadow)
            or not Alive(track) or not Alive(fill) then
            print("顶部士气栏：阵营段" .. i .. "需要背景、名称、士气、进度底、进度填充五个文本框")
            return false
        end
        panel:SetActive(true)
        for _, control in ipairs({display, accent, shadow, track, fill}) do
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
        track.text = ""
        fill.text = ""
        shadow:SetAsFirstSibling()
        display:SetAsLastSibling()
        accent:SetAsLastSibling()
        track:SetAsLastSibling()
        fill:SetAsLastSibling()
        slots[i] = {
            panel = panel, display = display, accent = accent,
            shadow = shadow, track = track, fill = fill
        }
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
    local points = Read("士气栏点数列表")
    if type(count) ~= "number" or count ~= math.floor(count)
        or count < 1 or count > 4 or ids == nil or grades == nil or points == nil then
        root:SetVisible(false)
        return
    end
    for i = 1, count do
        if FACTIONS[ids[i]] == nil or type(grades[i]) ~= "number"
            or type(points[i]) ~= "number" then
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
            local eliminated = grades[i] == -1
            local grade, progress = GetMoraleProgress(points[i])
            local dim = eliminated and 0.35 or 1
            local mark = "×"
            if not eliminated then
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

            local trackWidth = math.max(1, cardWidth - PROGRESS_INSET * 2)
            local progressY = -CARD_HEIGHT / 2 + 7
            Layout(slot.track, 0, progressY, trackWidth, PROGRESS_HEIGHT)
            slot.track.bgColor = Color.FromRGBA(225, 235, 250, 40)
            slot.track:SetVisible(not eliminated)
            slot.fill.bgColor = Color.FromRGBA(f[2], f[3], f[4], 255)
            if not eliminated and progress > 0 then
                local fillWidth = trackWidth * progress
                -- 宽度变化时移动中心，保持左边缘与底槽左侧对齐。
                Layout(slot.fill, -trackWidth / 2 + fillWidth / 2,
                    progressY, fillWidth, PROGRESS_HEIGHT)
                slot.fill:SetVisible(true)
            else
                -- 不设置零宽度，避免出现最小尺寸残留。
                slot.fill:SetVisible(false)
            end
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
