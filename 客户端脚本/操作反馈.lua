-- 挂载在「操作反馈」文本框上，初始激活开启。
-- 与模式提示处于同一个父容器下。
local PLAYER_SELF = Enum.CustomVariableEntityType.PlayerSelf
local POSITION_X, POSITION_Y = 0, 230
local WIDTH, HEIGHT, FONT_SIZE = 900, 65, 26
local DISPLAY_SECONDS = 2
local remainingTime = 0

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

local function HideFeedback()
    remainingTime = 0
    local control = script.object
    if control ~= nil and control.alive then
        control:SetVisible(false)
    end
end

local function RefreshFeedback()
    local control = script.object
    if control == nil or not control.alive then return end

    local message = game.GetGlobalCustomVariableValue(PLAYER_SELF, "升级反馈")
    if type(message) ~= "string" or message == "" or message == "清除提示" then
        HideFeedback()
        return
    end
    control.text = message
    control:SetVisible(true)
    remainingTime = DISPLAY_SECONDS
end

function OnStart()
    script:EnableUpdate(true)
    ApplyStyle()
    HideFeedback()
    script:RegisterCustomVariableChangedHandler(PLAYER_SELF, "升级反馈", RefreshFeedback)
    RefreshFeedback()
end

function OnUpdate(deltaTime)
    if remainingTime <= 0 then return end
    remainingTime = remainingTime - deltaTime
    if remainingTime <= 0 then HideFeedback() end
end

function OnDestroy()
    script:UnregisterCustomVariableChangedHandler(PLAYER_SELF, "升级反馈")
end
