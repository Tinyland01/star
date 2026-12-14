-- 临时诊断版：仍挂在「顶部士气栏」总容器，不增删控件。
-- 始终显示诊断面板；原始开局状态只写入日志，不作为显示开关。
-- 扩大父容器，三个文本框错开位置，排查遮挡、裁剪和文字渲染。
local LEVEL = Enum.CustomVariableEntityType.Level
local WIDTH, HEIGHT, TOP_MARGIN = 800, 340, 20
local INTERVAL = 0.5
local DEFAULT_IDS = {1, 11, 12, 13}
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
    [0] = "□ □ □ □ □", [1] = "■ □ □ □ □",
    [2] = "■ ■ □ □ □", [3] = "■ ■ ■ □ □",
    [4] = "■ ■ ■ ■ □", [5] = "■ ■ ■ ■ ■",
}
local slots = {}
local ready, logged = false, false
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

local function Style(c, r, g, b)
    c:SetActive(true)
    c:SetVisible(true)
    c.fontSize = 24
    c.adaptiveFontSize = false
    c.fontColor = Color.FromRGBA(r, g, b, 255)
    c.horizontalAlignment = Enum.TextHorizontalAlignment.Middle
    c.verticalAlignment = Enum.TextVerticalAlignment.Middle
    -- 诊断时关闭描边，排除描边设置干扰。
    c.enableOutline = false
end

local function Read(name)
    return game.GetGlobalCustomVariableValue(LEVEL, name)
end

local function Dump(label, c)
    local x, y = c:GetAnchoredPosition()
    local w, h = c:GetSizeDelta()
    print("士气栏诊断", label, "类型", typeof(c),
        "位置", x, y, "大小", w, h,
        "字号", c.fontSize, "字色", tostring(c.fontColor),
        "文字", c.text)
end

local function Cache()
    local root = script.object
    for i = 1, 4 do
        local panel = root:GetChild("阵营段" .. i)
        if not Alive(panel) then
            print("士气栏诊断：缺少阵营段" .. i)
            return false
        end
        local bg = panel:GetChild("背景")
        local name = panel:GetChild("名称")
        local morale = panel:GetChild("士气")
        if not Alive(bg) or not Alive(name) or not Alive(morale) then
            print("士气栏诊断：阵营段" .. i .. "缺少三个文本框")
            return false
        end
        panel:SetActive(true)
        panel:SetVisible(true)
        Style(bg, 255, 255, 255)
        Style(name, 255, 255, 0)
        Style(morale, 0, 255, 255)
        bg:SetAsFirstSibling()
        name:SetAsLastSibling()
        morale:SetAsLastSibling()
        slots[i] = {panel = panel, bg = bg, name = name, morale = morale}
    end
    return true
end

local function Refresh()
    local root = script.object
    if not ready or not Alive(root) then return end
    local ids = Read("士气栏阵营ID列表")
    local grades = Read("士气栏等级列表")
    local canvasW, canvasH = game.GetUICanvasSize()
    if canvasW <= 40 or canvasH <= 0 then return end
    local width = math.min(WIDTH, canvasW - 40)
    local cell = width / 4
    Layout(root, 0, canvasH / 2 - TOP_MARGIN - HEIGHT / 2, width, HEIGHT)

    for i = 1, 4 do
        local s = slots[i]
        local id = ids ~= nil and ids[i] or DEFAULT_IDS[i]
        local f = FACTIONS[id] or {"未知阵营", 120, 120, 120}
        local grade = grades ~= nil and grades[i] or nil
        local mark = "NO DATA"
        if type(grade) == "number" then
            if grade == -1 then
                mark = "X"
            else
                mark = MARKS[math.max(0, math.min(5, math.floor(grade)))]
            end
        end

        Layout(s.panel, -width / 2 + (i - 0.5) * cell, 0, cell, HEIGHT)
        s.panel:SetVisible(true)
        -- 三个区域不重叠，且全部位于扩大后的父容器内部。
        Layout(s.bg, 0, 130, cell - 4, 64)
        Layout(s.name, 0, 20, cell - 4, 80)
        Layout(s.morale, 0, -95, cell - 4, 80)

        s.bg.bgColor = Color.FromRGBA(f[2], f[3], f[4], 150)
        s.name.bgColor = Color.FromRGBA(20, 20, 20, 220)
        s.morale.bgColor = Color.FromRGBA(30, 30, 90, 220)
        -- 同时测试英数与中文，并测试原来的背景文本框能否显示字。
        s.bg.text = "BG " .. i .. "\nTEXT TEST"
        s.name.text = "NAME " .. i .. "\n" .. f[1]
        s.morale.text = "LV " .. tostring(grade) .. "\n" .. mark
    end
    root:SetVisible(true)

    if not logged then
        logged = true
        print("士气栏诊断：已执行位置分离。原始显示状态", Read("士气栏显示"),
            "人数", Read("士气栏人数"), "画布", canvasW, canvasH)
        Dump("背景1", slots[1].bg)
        Dump("名称1", slots[1].name)
        Dump("士气1", slots[1].morale)
        game.PrintClientUITree()
    end
end

function OnStart()
    local root = script.object
    if not Alive(root) then return end
    root:SetVisible(false)
    ready = Cache()
    if not ready then return end
    elapsed, logged = 0, false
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
