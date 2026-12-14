-- 挂载到「顶部士气栏」容器；容器保持激活，直接放在客户端画布下。
-- 子层级：阵营段1～4，每段包含「背景」「名称」「士气」三个文本框。
-- 读取系统关卡预定义变量，服务端每0.5秒发布一次。
local LEVEL = Enum.CustomVariableEntityType.Level
local MAX_SLOTS = 4
local BAR_WIDTH, BAR_HEIGHT = 800, 64
local TOP_MARGIN, SIDE_MARGIN, SEGMENT_GAP = 20, 20, 2
local REFRESH_INTERVAL = 0.5

local FACTIONS = {
    [1] = {name = "玩家1", color = {244, 63, 94}},
    [2] = {name = "玩家2", color = {233, 205, 54}},
    [3] = {name = "玩家3", color = {245, 155, 53}},
    [4] = {name = "玩家4", color = {136, 217, 54}},
    [11] = {name = "机器人1", color = {16, 173, 229}},
    [12] = {name = "机器人2", color = {136, 128, 238}},
    [13] = {name = "机器人3", color = {202, 141, 216}},
}
local MORALE_TEXT = {
    [0] = "□ □ □ □ □",
    [1] = "■ □ □ □ □",
    [2] = "■ ■ □ □ □",
    [3] = "■ ■ ■ □ □",
    [4] = "■ ■ ■ ■ □",
    [5] = "■ ■ ■ ■ ■",
}
local slots = {}
local elapsed = 0
local ready = false

local function Alive(control)
    return control ~= nil and control.alive
end

local function Layout(control, x, y, width, height)
    control:SetAnchorMin(0.5, 0.5)
    control:SetAnchorMax(0.5, 0.5)
    control:SetPivot(0.5, 0.5)
    control:SetAnchoredPosition(x, y)
    control:SetSizeDelta(width, height)
    control:SetLocalScale(1, 1, 1)
    control:SetLocalRotation(0, 0, 0)
    control.canControllerFocus = false
end

local function StyleText(control)
    control.fontSize = 20
    control.adaptiveFontSize = false
    control.fontColor = Color.FromRGBA(255, 255, 255, 255)
    control.bgColor = Color.FromRGBA(0, 0, 0, 0)
    control.horizontalAlignment = Enum.TextHorizontalAlignment.Middle
    control.verticalAlignment = Enum.TextVerticalAlignment.Middle
    control.enableOutline = true
    control.outlineColor = Color.FromRGBA(30, 30, 30, 220)
end

local function CacheControls()
    local root = script.object
    for i = 1, MAX_SLOTS do
        local panel = root:GetChild("阵营段" .. i)
        if not Alive(panel) then
            print("顶部士气栏：缺少直接子容器 阵营段" .. i)
            return false
        end
        local background = panel:GetChild("背景")
        local name = panel:GetChild("名称")
        local morale = panel:GetChild("士气")
        if not Alive(background) or not Alive(name) or not Alive(morale) then
            print("顶部士气栏：阵营段" .. i .. "缺少背景、名称或士气文本框")
            return false
        end
        -- 编辑器中子控件可能保留了未激活或不可见状态，显式恢复。
        -- 总容器仍由服务器的「士气栏显示」控制，不在这里激活总容器。
        panel:SetActive(true)
        panel:SetVisible(true)
        background:SetActive(true)
        background:SetVisible(true)
        name:SetActive(true)
        name:SetVisible(true)
        morale:SetActive(true)
        morale:SetVisible(true)
        background.text = ""
        background.enableOutline = false
        background:SetAsFirstSibling()
        StyleText(name)
        StyleText(morale)
        name:SetAsLastSibling()
        morale:SetAsLastSibling()
        slots[i] = {panel = panel, background = background, name = name, morale = morale}
    end
    return true
end

local function Refresh()
    local root = script.object
    if not Alive(root) or not ready then return end

    if game.GetGlobalCustomVariableValue(LEVEL, "士气栏显示") ~= true then
        root:SetVisible(false)
        return
    end
    local count = game.GetGlobalCustomVariableValue(LEVEL, "士气栏人数")
    local ids = game.GetGlobalCustomVariableValue(LEVEL, "士气栏阵营ID列表")
    local grades = game.GetGlobalCustomVariableValue(LEVEL, "士气栏等级列表")
    if type(count) ~= "number" or count ~= math.floor(count)
        or count < 1 or count > MAX_SLOTS or ids == nil or grades == nil then
        root:SetVisible(false)
        return
    end

    -- 服务端节点的列表序号从0开始；Lua中的列表按1开始访问。
    for i = 1, count do
        if FACTIONS[ids[i]] == nil or type(grades[i]) ~= "number" then
            root:SetVisible(false)
            return
        end
    end

    local canvasWidth, canvasHeight = game.GetUICanvasSize()
    if canvasWidth <= SIDE_MARGIN * 2 or canvasHeight <= 0 then
        root:SetVisible(false)
        return
    end
    local width = math.min(BAR_WIDTH, canvasWidth - SIDE_MARGIN * 2)
    local segmentWidth = width / count
    Layout(root, 0, canvasHeight / 2 - TOP_MARGIN - BAR_HEIGHT / 2, width, BAR_HEIGHT)

    for i = 1, MAX_SLOTS do
        local slot = slots[i]
        slot.panel:SetVisible(i <= count)
        if i <= count then
            local faction = FACTIONS[ids[i]]
            local grade = math.floor(grades[i])
            -- -1预留给未来正式出局系统；0级士气仍是存活状态。
            local eliminated = grade == -1
            local color = faction.color
            local dim = eliminated and 0.4 or 1
            Layout(slot.panel, -width / 2 + (i - 0.5) * segmentWidth, 0, segmentWidth, BAR_HEIGHT)
            Layout(slot.background, 0, 0, segmentWidth - SEGMENT_GAP, BAR_HEIGHT)
            Layout(slot.name, 0, 14, segmentWidth - 10, 28)
            Layout(slot.morale, 0, -14, segmentWidth - 10, 28)
            slot.background.bgColor = Color.FromRGBA(
                math.floor(color[1] * dim), math.floor(color[2] * dim),
                math.floor(color[3] * dim), 255)
            slot.name.text = faction.name
            if eliminated then
                slot.morale.text = "×"
            else
                grade = math.max(0, math.min(5, grade))
                slot.morale.text = MORALE_TEXT[grade]
            end
        end
    end
    root:SetVisible(true)
end

function OnStart()
    local root = script.object
    if not Alive(root) then return end
    root:SetVisible(false)
    ready = CacheControls()
    if not ready then return end
    elapsed = 0
    Refresh()
    script:EnableUpdate(true)
end

function OnUpdate(dt)
    elapsed = elapsed + dt
    if elapsed >= REFRESH_INTERVAL then
        elapsed = 0
        Refresh()
    end
end

function OnDestroy()
    ready = false
    slots = {}
end
