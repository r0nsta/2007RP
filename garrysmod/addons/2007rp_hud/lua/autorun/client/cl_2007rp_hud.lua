-- 2007RP HUD
-- Replaces only DarkRP_LocalPlayerHUD; the rest of DarkRP's HUD remains enabled.

if not CLIENT then return end

local HUD = {}
HUD.HookID = "2007RP_CustomLocalHUD"
HUD.Model = nil
HUD.ModelPath = nil
HUD.Health = 100
HUD.Armour = 0
HUD.LastModelSync = 0

surface.CreateFont("2007RP.HUD.Money", {
    font = "Tahoma",
    size = 27,
    weight = 900,
    antialias = true,
    extended = true
})

surface.CreateFont("2007RP.HUD.Job", {
    font = "Tahoma",
    size = 23,
    weight = 800,
    antialias = true,
    extended = true
})

surface.CreateFont("2007RP.HUD.Label", {
    font = "Tahoma",
    size = 17,
    weight = 700,
    antialias = true,
    extended = true
})

surface.CreateFont("2007RP.HUD.Value", {
    font = "Tahoma",
    size = 19,
    weight = 800,
    antialias = true,
    extended = true
})

local COL = {
    panel = Color(27, 28, 30, 235),
    inner = Color(39, 40, 42, 245),
    edge = Color(12, 13, 14, 245),
    orange = Color(230, 126, 34, 255),
    orangeDark = Color(171, 86, 24, 255),
    white = Color(242, 242, 238, 255),
    muted = Color(178, 180, 181, 255),
    green = Color(105, 190, 112, 255),
    track = Color(13, 14, 15, 245),
    armour = Color(155, 174, 190, 255)
}

local function GetDarkRPVar(ply, key, fallback)
    if not IsValid(ply) then return fallback end

    if isfunction(ply.getDarkRPVar) then
        local value = ply:getDarkRPVar(key)
        if value ~= nil then return value end
    end

    ply.DarkRPVars = ply.DarkRPVars or {}
    local value = ply.DarkRPVars[key]
    if value ~= nil then return value end

    return fallback
end

local function FormatMoney(amount)
    amount = tonumber(amount) or 0
    if DarkRP and isfunction(DarkRP.formatMoney) then
        return DarkRP.formatMoney(amount)
    end

    local formatted = tostring(math.floor(amount))
    while true do
        local result, count = formatted:gsub("^(-?%d+)(%d%d%d)", "%1,%2")
        formatted = result
        if count == 0 then break end
    end
    return "$" .. formatted
end

local function GetJobName(ply)
    local job = GetDarkRPVar(ply, "job", nil)
    if isstring(job) and job ~= "" then return job end

    local teamName = team.GetName(ply:Team())
    if isstring(teamName) and teamName ~= "" then return teamName end

    return "Unemployed"
end

local function SyncPortrait(ply)
    if not IsValid(ply) then return end

    local modelPath = ply:GetModel()
    if not isstring(modelPath) or modelPath == "" then return end

    if not IsValid(HUD.Model) or HUD.ModelPath ~= modelPath then
        if IsValid(HUD.Model) then HUD.Model:Remove() end

        HUD.Model = ClientsideModel(modelPath, RENDERGROUP_OPAQUE)
        HUD.ModelPath = modelPath

        if not IsValid(HUD.Model) then return end
        HUD.Model:SetNoDraw(true)
        HUD.Model:SetPos(vector_origin)
        HUD.Model:SetAngles(Angle(0, 180, 0))
    end

    if not IsValid(HUD.Model) then return end

    HUD.Model:SetSkin(ply:GetSkin() or 0)
    for _, bodygroup in ipairs(ply:GetBodyGroups() or {}) do
        HUD.Model:SetBodygroup(bodygroup.id, ply:GetBodygroup(bodygroup.id))
    end

    if isfunction(HUD.Model.SetPlayerColor) and isfunction(ply.GetPlayerColor) then
        HUD.Model:SetPlayerColor(ply:GetPlayerColor())
    end
end

local function DrawPortrait(x, y, w, h, ply)
    if not IsValid(ply) then return end

    if CurTime() >= HUD.LastModelSync then
        HUD.LastModelSync = CurTime() + 1
        SyncPortrait(ply)
    end

    local model = HUD.Model
    if not IsValid(model) then return end

    local mins, maxs = model:GetRenderBounds()
    local center = (mins + maxs) * 0.5
    local height = math.max(maxs.z - mins.z, 48)
    local distance = math.max(height * 1.55, 90)

    model:SetPos(Vector(0, 0, -mins.z))
    model:SetAngles(Angle(0, 180, 0))

    -- Render only the model in this viewport; no panel or backdrop is painted.
    cam.Start3D(
        Vector(distance, 0, center.z - mins.z),
        Angle(0, 180, 0),
        28,
        x, y, w, h,
        1,
        4096
    )
        render.SuppressEngineLighting(true)
        render.SetLightingOrigin(model:GetPos())
        render.ResetModelLighting(0.85, 0.85, 0.85)
        render.SetColorModulation(1, 1, 1)
        model:DrawModel()
        render.SuppressEngineLighting(false)
    cam.End3D()
end

local function DrawBar(x, y, w, h, fraction, fillColor)
    fraction = math.Clamp(tonumber(fraction) or 0, 0, 1)
    draw.RoundedBox(4, x, y, w, h, COL.track)

    local fillWidth = math.floor((w - 4) * fraction)
    if fillWidth > 0 then
        draw.RoundedBox(3, x + 2, y + 2, fillWidth, h - 4, fillColor)
    end
end

local function PaintHUD()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end

    local sw, sh = ScrW(), ScrH()
    local scale = math.Clamp(sw / 1920, 0.78, 1.15)
    local x, y = 28 * scale, sh - 174 * scale
    local w, h = 350 * scale, 144 * scale
    local gap = 8 * scale
    local portraitW, portraitH = 116 * scale, 164 * scale
    local portraitX, portraitY = x + w + gap, sh - portraitH - 14 * scale

    local money = GetDarkRPVar(ply, "money", 0)
    local salary = GetDarkRPVar(ply, "salary", 0)
    local jobName = GetJobName(ply)

    local maxHealth = 100
    if GAMEMODE and GAMEMODE.Config and tonumber(GAMEMODE.Config.startinghealth) then
        maxHealth = math.max(GAMEMODE.Config.startinghealth, 1)
    end

    local targetHealth = math.Clamp(ply:Health(), 0, maxHealth)
    local targetArmour = math.Clamp(ply:Armor(), 0, 100)
    HUD.Health = Lerp(FrameTime() * 8, HUD.Health, targetHealth)
    HUD.Armour = Lerp(FrameTime() * 8, HUD.Armour, targetArmour)

    -- Main card and restrained orange accent matching the job-selection UI.
    draw.RoundedBox(7, x - 2 * scale, y - 2 * scale, w + 4 * scale, h + 4 * scale, COL.edge)
    draw.RoundedBox(6, x, y, w, h, COL.panel)
    draw.RoundedBoxEx(6, x, y, 5 * scale, h, COL.orange, true, false, true, false)
    draw.RoundedBox(4, x + 10 * scale, y + 9 * scale, w - 20 * scale, h - 18 * scale, COL.inner)

    local left = x + 23 * scale
    local right = x + w - 18 * scale

    draw.SimpleText(FormatMoney(money), "2007RP.HUD.Money", left, y + 13 * scale, COL.white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(jobName, "2007RP.HUD.Job", left, y + 48 * scale, COL.white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    draw.SimpleText("SALARY", "2007RP.HUD.Label", left, y + 83 * scale, COL.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(FormatMoney(salary) .. " / payday", "2007RP.HUD.Value", right, y + 81 * scale, COL.green, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

    draw.SimpleText("HEALTH", "2007RP.HUD.Label", left, y + 108 * scale, COL.white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    DrawBar(left + 79 * scale, y + 101 * scale, w - 119 * scale, 14 * scale,
        HUD.Health / maxHealth, COL.orange)

    if targetArmour > 0 then
        draw.SimpleText("ARMOUR", "2007RP.HUD.Label", left, y + 128 * scale, COL.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        DrawBar(left + 79 * scale, y + 121 * scale, w - 119 * scale, 12 * scale,
            HUD.Armour / 100, COL.armour)
    end

    DrawPortrait(portraitX, portraitY, portraitW, portraitH, ply)
end

hook.Add("HUDShouldDraw", "2007RP.HideDefaultLocalHUD", function(name)
    if name == "DarkRP_LocalPlayerHUD" then return false end
end)

hook.Add("HUDPaint", HUD.HookID, PaintHUD)

hook.Add("ShutDown", "2007RP.CleanupHUDPortrait", function()
    if IsValid(HUD.Model) then HUD.Model:Remove() end
end)
