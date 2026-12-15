-- 2007RP HUD
-- Replaces only DarkRP_LocalPlayerHUD; the rest of DarkRP's HUD remains enabled.

if not CLIENT then return end

local HUD = {}
HUD.HookID = "2007RP_CustomLocalHUD"
HUD.Model = nil
HUD.ModelPath = nil
HUD.Avatar = nil
HUD.AvatarSteamID = nil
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
    armour = Color(155, 174, 190, 255),
    health = Color(190, 48, 48, 255)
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
    end

    local model = HUD.Model
    if not IsValid(model) then return end

    model:SetSkin(ply:GetSkin() or 0)
    for _, group in ipairs(ply:GetBodyGroups() or {}) do
        model:SetBodygroup(group.id, ply:GetBodygroup(group.id))
    end

    -- Mirror the live player's animation state onto the portrait model.
    local sequence = ply:GetSequence()
    if sequence and sequence >= 0 then
        local sequenceName = ply:GetSequenceName(sequence)
        local portraitSequence = model:LookupSequence(sequenceName or "")
        if portraitSequence and portraitSequence >= 0 then
            model:SetSequence(portraitSequence)
            model:SetCycle(ply:GetCycle())
            model:SetPlaybackRate(ply:GetPlaybackRate())
        end
    end

    for i = 0, ply:GetNumPoseParameters() - 1 do
        local name = ply:GetPoseParameterName(i)
        if name and name ~= "" then
            model:SetPoseParameter(name, ply:GetPoseParameter(name))
        end
    end

    model:SetPos(vector_origin)
    model:SetAngles(Angle(0, 0, 0))
    model:SetupBones()
end

local function DrawPortrait(x, y, w, h, ply)
    if not IsValid(ply) then return end

    if CurTime() >= HUD.LastModelSync then
        HUD.LastModelSync = CurTime() + 0.05
        SyncPortrait(ply)
    end

    local model = HUD.Model
    if not IsValid(model) then return end

    local mins, maxs = model:GetRenderBounds()
    local height = math.max(maxs.z - mins.z, 64)
    local focusZ = math.Clamp(mins.z + height * 0.86, mins.z + 48, maxs.z)
    local focus = Vector(0, 0, focusZ)
    -- Close portrait framing: face and shoulders, not the full character.
    local cameraPos = Vector(46, 0, focusZ + 1)
    local cameraAng = (focus - cameraPos):Angle()

    cam.Start3D(cameraPos, cameraAng, 27, x, y, w, h, 1, 4096)
        render.SuppressEngineLighting(true)
        render.SetLightingOrigin(vector_origin)
        render.ResetModelLighting(0.9, 0.9, 0.9)
        render.SetColorModulation(1, 1, 1)
        model:SetupBones()
        model:DrawModel()
        render.SuppressEngineLighting(false)
    cam.End3D()
end

local function DrawBar(x, y, w, h, fraction, fillColor, label)
    fraction = math.Clamp(tonumber(fraction) or 0, 0, 1)
    draw.RoundedBox(4, x, y, w, h, COL.track)

    local fillWidth = math.floor((w - 4) * fraction)
    if fillWidth > 0 then
        draw.RoundedBox(3, x + 2, y + 2, fillWidth, h - 4, fillColor)
    end
    if label then draw.SimpleText(label, "2007RP.HUD.Label", x + w / 2, y + h / 2, COL.white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
end

local function PaintHUD()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return end

    local sw, sh = ScrW(), ScrH()
    -- Scale the whole HUD up slightly while keeping a consistent corner anchor.
    local scale = math.Clamp(sw / 1920, 0.78, 1.15) * 1.1
    local x = 2 * scale
    local w, h = 390 * scale, 154 * scale
    local y = sh - h - 2 * scale
    local portraitW, portraitH = 155 * scale, 165 * scale
    local portraitGap = 10 * scale
    local portraitX, portraitY = x + w + portraitGap, sh - portraitH - 2 * scale

    local money = GetDarkRPVar(ply, "money", 0)
    local salary = GetDarkRPVar(ply, "salary", 0)
    local jobName = GetJobName(ply)
    local rpName = GetDarkRPVar(ply, "rpname", ply:Nick())

    local maxHealth = math.max(tonumber(ply:GetMaxHealth()) or 100, 1)
    if maxHealth <= 1 and GAMEMODE and GAMEMODE.Config and tonumber(GAMEMODE.Config.startinghealth) then
        maxHealth = math.max(GAMEMODE.Config.startinghealth, 1)
    end

    local targetHealth = math.Clamp(ply:Health(), 0, maxHealth)
    local targetArmour = math.Clamp(ply:Armor(), 0, 100)
    HUD.Health = Lerp(FrameTime() * 8, HUD.Health, targetHealth)
    HUD.Armour = Lerp(FrameTime() * 8, HUD.Armour, targetArmour)

    -- Main card and restrained orange accent matching the job-selection UI.
    draw.RoundedBox(4, x - 1 * scale, y - 1 * scale, w + 2 * scale, h + 2 * scale, COL.edge)
    draw.RoundedBox(5, x, y, w, h, COL.panel)
    draw.RoundedBoxEx(5, x, y, 3 * scale, h, COL.orange, true, false, true, false)
    draw.RoundedBox(4, x + 4 * scale, y + 4 * scale, w - 8 * scale, h - 8 * scale, COL.inner)

    local avatarSize = 66 * scale
    local avatarX, avatarY = x + 15 * scale, y + 12 * scale
    if not IsValid(HUD.Avatar) then
        HUD.Avatar = vgui.Create("AvatarImage")
        HUD.Avatar:SetSize(avatarSize, avatarSize)
        HUD.Avatar:SetPaintedManually(true)
    end
    if IsValid(HUD.Avatar) then
        HUD.Avatar:SetSize(avatarSize, avatarSize)
        HUD.Avatar:SetPos(avatarX, avatarY)
        local steamID = ply:SteamID64()
        if HUD.AvatarSteamID ~= steamID then
            HUD.Avatar:SetPlayer(ply, 64)
            HUD.AvatarSteamID = steamID
        end
        HUD.Avatar:PaintManual()
    end

    local infoLeft = x + 94 * scale
    local right = x + w - 14 * scale
    local labelLeft = x + 15 * scale

    draw.SimpleText(FormatMoney(money), "2007RP.HUD.Money", infoLeft, y + 7 * scale, COL.white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(tostring(rpName), "2007RP.HUD.Label", infoLeft, y + 35 * scale, COL.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(jobName, "2007RP.HUD.Job", infoLeft, y + 52 * scale, COL.white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    -- Labels sit below the larger Steam avatar; values align in the information column.
    draw.SimpleText("SALARY", "2007RP.HUD.Label", labelLeft, y + 91 * scale, COL.muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText(FormatMoney(salary) .. " / payday", "2007RP.HUD.Value", infoLeft, y + 91 * scale, COL.green, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    draw.SimpleText("HP", "2007RP.HUD.Label", labelLeft, y + 125 * scale, COL.white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    local barX = infoLeft
    local barW = math.max(40 * scale, right - barX)
    DrawBar(barX, y + 116 * scale, barW, 19 * scale,
        HUD.Health / maxHealth, COL.health, math.floor(ply:Health()) .. "/" .. math.floor(maxHealth))

    if targetArmour > 0 then
        draw.RoundedBox(2, barX, y + 139 * scale, barW, 4 * scale, COL.track)
        draw.RoundedBox(2, barX, y + 139 * scale, barW * (HUD.Armour / 100), 4 * scale, COL.armour)
    end

    DrawPortrait(portraitX, portraitY, portraitW, portraitH, ply)
end

hook.Add("HUDShouldDraw", "2007RP.HideDefaultLocalHUD", function(name)
    if name == "DarkRP_LocalPlayerHUD" then return false end
end)

hook.Add("HUDPaint", HUD.HookID, PaintHUD)

hook.Add("ShutDown", "2007RP.CleanupHUDPortrait", function()
    if IsValid(HUD.Model) then HUD.Model:Remove() end
    if IsValid(HUD.Avatar) then HUD.Avatar:Remove() end
end)
