-- 挂载在「模式提示」文本框上，初始激活开启。
-- 坐标为相对父容器中心的偏移。
local PLAYER_SELF = Enum.CustomVariableEntityType.PlayerSelf
local POSITION_X, POSITION_Y = 0, 300
local WIDTH, HEIGHT, FONT_SIZE = 260, 65, 30

local function ApplyStyle()
    local control = script.object
    if control == nil or not control.alive then return end

    control:SetAnchorMin(0.5, 0.5)
    control:SetAnchorMax(0.5, 0.5)
    control:SetPivot(0.5, 0.5)
    control:SetAnchoredPosition(POSITION_X, POSITION_Y)
    control:SetSizeDelta(WIDTH, HEIGHT)
    control:SetLocalScale(1, 1, 1)
    control:SetLocalRotation(0, 0, 0)
    control.fontSize = FONT_SIZE
    control.adaptiveFontSize = false
    control.fontColor = Color.FromRGBA(255, 255, 255, 255)
    control.bgColor = Color.FromRGBA(255, 255, 255, 0)
    control.enableOutline = true
    control.outlineColor = Color.FromRGBA(51, 51, 51, 255)
    control.horizontalAlignment = Enum.TextHorizontalAlignment.Middle
    control.verticalAlignment = Enum.TextVerticalAlignment.Middle
    control.canControllerFocus = false
end

local function RefreshVisibility()
    local control = script.object
    if control == nil or not control.alive then return end

    local reinforce = game.GetGlobalCustomVariableValue(PLAYER_SELF, "增援模式")
    local upgrade = game.GetGlobalCustomVariableValue(PLAYER_SELF, "升级模式")
    if upgrade == true then
        control.text = "升级模式"
        control:SetVisible(true)
    elseif reinforce == true then
        control.text = "增援模式"
        control:SetVisible(true)
    else
        control:SetVisible(false)
    end
end

function OnStart()
    ApplyStyle()
    script:RegisterCustomVariableChangedHandler(PLAYER_SELF, "增援模式", RefreshVisibility)
    script:RegisterCustomVariableChangedHandler(PLAYER_SELF, "升级模式", RefreshVisibility)
    RefreshVisibility()
end

function OnDestroy()
    script:UnregisterCustomVariableChangedHandler(PLAYER_SELF, "增援模式")
    script:UnregisterCustomVariableChangedHandler(PLAYER_SELF, "升级模式")
end
