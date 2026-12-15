-- 2007RP Native Spawn Menu Extension
-- Extends Garry's Mod's existing CreationMenu. No replacement frame is created.
-- DarkRP and ULX remain authoritative for all server-side actions.

if SERVER then return end

local ADDON = "2007RP_NativeMenu"
local MENU = _G[ADDON] or {}
_G[ADDON] = MENU

local PROPS_TAB
local JOBS_TAB = "Jobs"
local OPEN_SOURCE = "q"
local QPressWasMenuAlreadyOpen = false
local CUSTOM_TAB_NAMES = {
    ["Jobs"] = true, ["Entities"] = true, ["Inventory"] = true,
    ["Loadout"] = true, ["Casino"] = true, ["Misc"] = true, ["Settings"] = true, ["Admin"] = true
}

local CUSTOM_TABS = {
    JOBS_TAB,
    "Entities",
    "Inventory",
    "Loadout",
    "Casino",
    "Misc",
    "Admin"
}

local PROP_ALLOWED_PATHS = {
    ["Construction Props"] = true,
    ["Comic Props"] = true,
    ["Builder > Basic"] = true,
    ["Builder > Plastic"] = true,
    ["Builder > Gears"] = true,
    ["Half-Life 2 > Props"] = true,
    ["Half-Life 2 > Combine"] = true,
    ["Half-Life 2 > Items and Weapons"] = true,
    ["Counter-Strike: Source > Map Props"] = true
}

local C = {
    panel = Color(38, 38, 38, 255),
    border = Color(18, 18, 18, 255),
    orange = Color(218, 124, 43, 255),
    text = Color(225, 225, 225, 255),
    muted = Color(160, 160, 160, 255),
    green = Color(95, 170, 105, 255)
}

local function IsAdmin(ply)
    if not IsValid(ply) then return false end
    if ply:IsSuperAdmin() or ply:IsAdmin() then return true end
    if isfunction(ply.GetUserGroup) then
        local ok, group = pcall(ply.GetUserGroup, ply)
        group = ok and string.lower(tostring(group or "")) or ""
        if group == "superadmin" or group == "admin" then return true end
    end
    return false
end

local function FilterPropTables()
    if not spawnmenu then return end
    local sources = {
        spawnmenu.GetPropTable and spawnmenu.GetPropTable() or nil,
        spawnmenu.GetCustomPropTable and spawnmenu.GetCustomPropTable() or nil
    }

    for _, source in pairs(sources) do
        if istable(source) then
            local byID, keep = {}, {}
            for key, category in pairs(source) do
                if istable(category) then
                    local id = tostring(category.id or key)
                    byID[id] = category
                end
            end

            local function CategoryPath(id, visited)
                if visited[id] then return nil end
                visited[id] = true
                local category = byID[id]
                if not category then return nil end
                local name = tostring(category.name or "")
                local parentID = category.parentid
                if parentID == nil or tostring(parentID) == "0" then return name end
                local parentPath = CategoryPath(tostring(parentID), visited)
                if parentPath and parentPath ~= "" then return parentPath .. " > " .. name end
                return name
            end

            for id in pairs(byID) do
                local path = CategoryPath(id, {})
                if path then
                    for allowedPath in pairs(PROP_ALLOWED_PATHS) do
                        if path == allowedPath or string.sub(path, -#allowedPath - 3) == " > " .. allowedPath then
                            keep[id] = true
                            local current = byID[id]
                            local visited = {}
                            while current and current.parentid ~= nil and tostring(current.parentid) ~= "0" do
                                local parentID = tostring(current.parentid)
                                if visited[parentID] then break end
                                visited[parentID] = true
                                keep[parentID] = true
                                current = byID[parentID]
                            end
                            break
                        end
                    end
                end
            end

            for key, category in pairs(source) do
                local id = istable(category) and tostring(category.id or key) or nil
                if not id or not keep[id] then source[key] = nil end
            end
        end
    end
end

local BLOCKED_TOOLS = {
    axis = true, ballsocket = true, elastic = true, hydraulic = true,
    motor = true, muscle = true, pulley = true, rope = true,
    slider = true, winch = true, balloon = true, balloons = true,
    duplicator = true, dynamite = true, emitter = true,
    hoverball = true, lamp = true, lamps = true, light = true,
    thruster = true, wheel = true, eyeposer = true, fingerposer = true,
    faceposer = true, inflator = true, camera = true, paint = true,
    trails = true
}

local function InstallToolFilter()
    if not spawnmenu then return end
    if isfunction(spawnmenu.AddToolMenuOption) and not spawnmenu._2007RPToolFilterInstalled then
        local original = spawnmenu.AddToolMenuOption
        spawnmenu.AddToolMenuOption = function(tab, category, itemname, text, ...)
            local id = string.lower(tostring(itemname or "")):gsub("[^%w]", "")
            local label = string.lower(tostring(text or "")):gsub("[^%w]", "")
            if BLOCKED_TOOLS[id] or BLOCKED_TOOLS[label] or string.find(id, "finger", 1, true) or string.find(label, "fingerposer", 1, true) then return end
            return original(tab, category, itemname, text, ...)
        end
        spawnmenu._2007RPToolFilterInstalled = true
    end
    if isfunction(spawnmenu.GetTools) then
        for _, toolTab in pairs(spawnmenu.GetTools()) do
            for _, category in pairs(toolTab.Items or {}) do
                for index = #category, 1, -1 do
                    local item = category[index]
                    local id = string.lower(tostring(item.ItemName or "")):gsub("[^%w]", "")
                    local label = string.lower(tostring(item.Text or "")):gsub("[^%w]", "")
                    if BLOCKED_TOOLS[id] or BLOCKED_TOOLS[label] or string.find(id, "finger", 1, true) or string.find(label, "fingerposer", 1, true) then
                        table.remove(category, index)
                    end
                end
            end
        end
    end
end

local function InstallPropTableFilters()
    if not spawnmenu then return end
    if isfunction(spawnmenu.AddPropCategory) and not spawnmenu._2007RPAddPropCategoryWrapped then
        local originalAdd = spawnmenu.AddPropCategory
        spawnmenu.AddPropCategory = function(...)
            local result = originalAdd(...)
            timer.Simple(0, FilterPropTables)
            return result
        end
        spawnmenu._2007RPAddPropCategoryWrapped = true
    end
    if isfunction(spawnmenu.PopulateFromEngineTextFiles) and not spawnmenu._2007RPPopulateWrapped then
        local originalPopulate = spawnmenu.PopulateFromEngineTextFiles
        spawnmenu.PopulateFromEngineTextFiles = function(...)
            local result = originalPopulate(...)
            FilterPropTables()
            return result
        end
        spawnmenu._2007RPPopulateWrapped = true
    end
    FilterPropTables()
end

local function Panel(parent)
    local pnl = vgui.Create("DScrollPanel", parent)
    pnl:Dock(FILL)
    pnl:DockMargin(8, 8, 8, 8)
    return pnl
end

local function Header(parent, title, subtitle)
    local h = vgui.Create("DLabel", parent)
    h:Dock(TOP)
    h:DockMargin(8, 6, 8, 2)
    h:SetTall(28)
    h:SetFont("DermaLarge")
    h:SetTextColor(C.text)
    h:SetText(title)
    if subtitle then
        local s = vgui.Create("DLabel", parent)
        s:Dock(TOP)
        s:DockMargin(9, 0, 8, 8)
        s:SetTall(24)
        s:SetFont("DermaDefault")
        s:SetTextColor(C.muted)
        s:SetText(subtitle)
    end
end

local function Notice(parent, title, message)
    Header(parent, title, message)
    local line = vgui.Create("DPanel", parent)
    line:Dock(TOP)
    line:DockMargin(8, 8, 8, 4)
    line:SetTall(48)
    line.Paint = function(self, w, h)
        surface.SetDrawColor(C.panel)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(C.orange)
        surface.DrawRect(0, 0, 3, h)
    end
    local label = vgui.Create("DLabel", line)
    label:Dock(FILL)
    label:DockMargin(10, 0, 8, 0)
    label:SetTextColor(C.muted)
    label:SetText("Coming soon")
end

local function Card(parent, height)
    local card = vgui.Create("DPanel", parent)
    card:Dock(TOP)
    card:DockMargin(8, 4, 8, 4)
    card:SetTall(height or 78)
    card.Paint = function(self, w, h)
        surface.SetDrawColor(C.panel)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(C.border)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end
    return card
end

local function CategoryVisible(category, ply)
    if not istable(category) or not isfunction(category.canSee) then return true end
    local ok, visible = pcall(category.canSee, ply)
    return ok and visible == true
end

local function ResolveJobTeam(job, fallbackID)
    if isnumber(job and job.team) then return job.team end
    if istable(RPExtraTeams) then
        for teamID, definition in pairs(RPExtraTeams) do
            if definition == job and isnumber(teamID) then return teamID end
        end
    end
    return isnumber(fallbackID) and fallbackID or nil
end

local function GetJobs()
    if not DarkRP then return {} end
    local ply = LocalPlayer()
    local categories = DarkRP.getCategories and DarkRP.getCategories()
    local jobs, seen, hasMembers = {}, {}, false

    if istable(categories) and istable(categories.jobs) then
        for _, category in pairs(categories.jobs) do
            if istable(category.members) and next(category.members) ~= nil then hasMembers = true end
            if CategoryVisible(category, ply) then
                for memberID, job in pairs(category.members or {}) do
                    if istable(job) and job.command and not seen[job] then
                        local level = tonumber(job.admin) or 0
                        local allowed = level <= 0 or (level == 1 and IsAdmin(ply)) or (level >= 2 and ply:IsSuperAdmin())
                        if allowed then
                            jobs[#jobs + 1] = { data = job, team = ResolveJobTeam(job, memberID), category = category.name or "Other" }
                            seen[job] = true
                        end
                    end
                end
            end
        end
    end

    if not hasMembers and istable(RPExtraTeams) then
        for teamID, job in pairs(RPExtraTeams) do
            if istable(job) and job.command and not seen[job] then
                local level = tonumber(job.admin) or 0
                local allowed = level <= 0 or (level == 1 and IsAdmin(ply)) or (level >= 2 and ply:IsSuperAdmin())
                if allowed then jobs[#jobs + 1] = { data = job, team = ResolveJobTeam(job, teamID), category = job.category or "Other" } end
            end
        end
    end

    table.sort(jobs, function(a, b)
        if a.category ~= b.category then return a.category < b.category end
        return tostring(a.data.name or "") < tostring(b.data.name or "")
    end)
    return jobs
end

local function RequiresVote(job, ply)
    if job.RequiresVote == nil then return job.vote == true end
    if isfunction(job.RequiresVote) then
        local ok, result = pcall(job.RequiresVote, ply, job.team)
        return ok and result == true
    end
    return tobool(job.RequiresVote)
end

local function CanApply(job, ply)
    if not IsValid(ply) then return false, "Player not ready" end
    if ply:Team() == job.team then return false, "You already have this job" end
    local required = job.NeedToChangeFrom
    if isnumber(required) and ply:Team() ~= required then return false, "You must change from " .. team.GetName(required) end
    if istable(required) and not table.HasValue(required, ply:Team()) then return false, "Your current job cannot apply" end
    local level = tonumber(job.admin) or 0
    if level == 1 and not IsAdmin(ply) then return false, "Admin only" end
    if level > 1 and not ply:IsSuperAdmin() then return false, "Superadmin only" end
    if isfunction(job.customCheck) then
        local ok, allowed = pcall(job.customCheck, ply)
        if ok and allowed == false then return false, "You do not meet this job's requirements" end
    end
    if isfunction(ply.isArrested) then
        local ok, arrested = pcall(ply.isArrested, ply)
        if ok and arrested then return false, "You cannot change jobs while arrested" end
    end
    local maximum = tonumber(job.max) or 0
    local resolvedTeam = ResolveJobTeam(job, nil)
    local count = isnumber(resolvedTeam) and team.NumPlayers(resolvedTeam) or 0
    if maximum > 0 then
        if maximum % 1 == 0 and count >= maximum then return false, "This job is full" end
        if maximum % 1 ~= 0 and player.GetCount() > 0 and (count + 1) / player.GetCount() > maximum then
            return false, "This job is full"
        end
    end
    if isfunction(job.canStartVote) then
        local ok, allowed = pcall(job.canStartVote, ply)
        if ok and allowed == false then return false, "A vote cannot be started right now" end
    end
    return true
end

local function GetJobModel(job)
    local model = job and job.model
    if istable(model) then
        model = model[1]
    end
    if not isstring(model) or model == "" then
        local ply = LocalPlayer()
        model = IsValid(ply) and ply:GetModel() or "models/player/kleiner.mdl"
    end
    return model
end

local function SetupInteractiveModel(panel, model, scale)
    if not IsValid(panel) then return end
    local previousLook = panel:GetLookAt()
    local previousCam = panel:GetCamPos()
    panel:SetModel(isstring(model) and model ~= "" and model or "models/player/kleiner.mdl")
    panel:SetFOV(34)
    panel:SetAnimated(true)
    panel._2007RPYaw = 0
    panel._2007RPZoom = 1
    panel._2007RPScale = scale or 1

    panel.LayoutEntity = function(self, ent)
        if self.bAnimated then self:RunAnimation() end
        ent:SetAngles(Angle(0, self._2007RPYaw or 0, 0))
    end

    local function GetCamera(self)
        local ent = self:GetEntity()
        if not IsValid(ent) then return end
        local mins, maxs = ent:GetRenderBounds()
        local center = (mins + maxs) * 0.5
        local size = maxs - mins
        local radius = math.max(size.x, size.y, size.z, 24) * 0.5
        local fov = math.rad(self:GetFOV() * 0.5)
        local distance = (radius / math.sin(fov)) * 1.08 * (self._2007RPZoom or 1) * (self._2007RPScale or 1)
        local look = center + Vector(0, 0, size.z * 0.04)
        local cam = center + Vector(distance, distance * 0.10, size.z * 0.02)
        return look, cam
    end
    panel._2007RPGetCamera = GetCamera
    panel._2007RPTargetLook = nil
    panel._2007RPTargetCam = nil
    panel._2007RPCurrentLook = previousLook
    panel._2007RPCurrentCam = previousCam

    panel.Think = function(self)
        local look, cam = GetCamera(self)
        if not look then return end
        self._2007RPTargetLook = look
        self._2007RPTargetCam = cam
        local blend = math.min(FrameTime() * 7, 1)
        if not self._2007RPCurrentLook or not self._2007RPCurrentCam then
            self._2007RPCurrentLook = look
            self._2007RPCurrentCam = cam
        else
            self._2007RPCurrentLook = LerpVector(blend, self._2007RPCurrentLook, look)
            self._2007RPCurrentCam = LerpVector(blend, self._2007RPCurrentCam, cam)
        end
        self:SetLookAt(self._2007RPCurrentLook)
        self:SetCamPos(self._2007RPCurrentCam)
    end

    panel.OnMousePressed = function(self, code)
        if code == MOUSE_LEFT then
            self._2007RPDragging = true
            self._2007RPLastX = gui.MouseX()
            self:MouseCapture(true)
        end
    end
    panel.OnMouseReleased = function(self, code)
        if code == MOUSE_LEFT then
            self._2007RPDragging = false
            self:MouseCapture(false)
        end
    end
    panel.OnCursorMoved = function(self)
        if self._2007RPDragging then
            local mx = gui.MouseX()
            self._2007RPYaw = (self._2007RPYaw or 0) + (mx - (self._2007RPLastX or mx)) * 0.65
            self._2007RPLastX = mx
        end
    end
    panel.OnMouseWheeled = function(self, delta)
        self._2007RPZoom = math.Clamp((self._2007RPZoom or 1) - delta * 0.08, 0.55, 2.5)
        return true
    end
end

local function CreateModelThumbnail(parent, model)
    local icon = vgui.Create("DModelPanel", parent)
    icon:SetSize(64, 72)
    SetupInteractiveModel(icon, model, 1.75)
    icon:SetMouseInputEnabled(false)
    icon:SetKeyboardInputEnabled(false)
    return icon
end

local function BuildJobs()
    local pnl = Panel()
    Header(pnl, "Jobs", "Browse available professions and preview your character before applying.")
    local jobs = GetJobs()
    if #jobs == 0 then Notice(pnl, "No jobs found", "DarkRP has not exposed any job definitions yet.") return pnl end

    local selected = jobs[1]
    local previewCard = Card(pnl, 440)
    previewCard:DockMargin(8, 6, 8, 10)
    local modelPanel = vgui.Create("DModelPanel", previewCard)
    modelPanel:SetMouseInputEnabled(true)
    modelPanel:SetKeyboardInputEnabled(false)

    local info = vgui.Create("DPanel", previewCard)
    local roster = vgui.Create("DPanel", previewCard)
    roster.Paint = function(self, w, h) surface.SetDrawColor(35, 35, 35, 255) surface.DrawRect(0, 0, w, h) surface.SetDrawColor(C.border) surface.DrawOutlinedRect(0, 0, w, h, 1) end
    info.Paint = function(self, w, h)
        surface.SetDrawColor(44, 44, 44, 255) surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(C.orange) surface.DrawRect(0, 0, 3, h)
    end
    local title = vgui.Create("DLabel", info)
    title:SetFont("DermaLarge") title:SetTextColor(C.text)
    local category = vgui.Create("DLabel", info)
    category:SetFont("DermaDefaultBold") category:SetTextColor(C.orange)
    local description = vgui.Create("DLabel", info)
    description:SetFont("DermaDefaultBold") description:SetTextColor(C.muted)
    description:SetWrap(true) description:SetAutoStretchVertical(true)
    local salary = vgui.Create("DLabel", info)
    salary:SetFont("DermaLarge") salary:SetTextColor(C.green)
    local apply = vgui.Create("DButton", info)
    apply:SetFont("DermaDefaultBold") apply:SetTall(44)
    apply.Paint = function(self, w, h)
        surface.SetDrawColor(self:IsHovered() and Color(235, 145, 55) or C.orange)
        surface.DrawRect(0, 0, w, h)
        surface.SetDrawColor(C.border) surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local phase, progress, pending, holdUntil = "idle", 1, nil, 0
    local nextRosterRefresh = 0
    local rosterTitle, rosterCount
    local function RefreshRoster(entry)
    local job = entry.data
    roster:Clear()
    rosterTitle = vgui.Create("DLabel", roster)
    rosterTitle:SetPos(14, 14) rosterTitle:SetFont("DermaDefaultBold") rosterTitle:SetTextColor(C.text)
    rosterTitle:SetText("ON THIS JOB") rosterTitle:SizeToContents()
    local members = {}
    local maximum = tonumber(job.max) or 0
    local capacity = maximum == 0 and "Unlimited" or (maximum >= 1 and tostring(math.floor(maximum)) or tostring(math.ceil(maximum * player.GetCount())))
    local capLabel = vgui.Create("DLabel", roster)
    capLabel:SetPos(14, 54) capLabel:SetFont("DermaDefaultBold") capLabel:SetTextColor(C.orange)
    capLabel:SetText("CAPACITY  " .. (isnumber(entry.team) and team.NumPlayers(entry.team) or 0) .. " / " .. capacity) capLabel:SizeToContents()
    for _, ply in ipairs(player.GetAll()) do
        if IsValid(ply) and ply:Team() == entry.team then members[#members + 1] = ply end
    end
    table.sort(members, function(x, y) return string.lower(x:Nick()) < string.lower(y:Nick()) end)
    rosterCount = vgui.Create("DLabel", roster)
    rosterCount:SetPos(14, 36) rosterCount:SetFont("DermaDefault") rosterCount:SetTextColor(C.green)
    rosterCount:SetText(#members .. " online") rosterCount:SizeToContents()
    capLabel:SetText("CAPACITY  " .. #members .. " / " .. capacity) capLabel:SizeToContents()
    local y = 84
    if #members == 0 then
        local empty = vgui.Create("DLabel", roster)
        empty:SetPos(14, y) empty:SetFont("DermaDefault") empty:SetTextColor(C.muted)
        empty:SetText("Nobody is currently working this job.") empty:SizeToContents()
    else
        for _, member in ipairs(members) do
            local row = vgui.Create("DButton", roster)
            row:SetPos(10, y) row:SetSize(math.max(1, roster:GetWide() - 20), 30) row:SetText("")
            row.Paint = function(self, w, h)
                surface.SetDrawColor(self:IsHovered() and Color(66, 66, 66) or Color(46, 46, 46)) surface.DrawRect(0, 0, w, h)
                draw.SimpleText(IsValid(member) and member:Nick() or "Player left", "DermaDefaultBold", 9, h / 2, C.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText("PROFILE >", "DermaDefault", w - 8, h / 2, C.orange, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            end
            row.DoClick = function()
                if not IsValid(member) then return end
                local id64 = member:SteamID64()
                if isstring(id64) and id64 ~= "" and id64 ~= "0" then gui.OpenURL("https://steamcommunity.com/profiles/" .. id64) end
            end
            y = y + 34
        end
    end
    end

    local function SetPreview(entry)
        selected = entry
        local job = entry.data
        title:SetText(tostring(job.name or "Unnamed job")) title:SizeToContents()
        category:SetText(string.upper(tostring(entry.category or "Other"))) category:SizeToContents()
        description:SetText(tostring(job.description or "No description provided."))
        salary:SetText("$" .. string.Comma(tonumber(job.salary) or 0) .. "  /  PAYDAY")
        salary:SizeToContents()
        apply:SetText(RequiresVote(job, LocalPlayer()) and "Request Job Vote" or "Become this Job")
        SetupInteractiveModel(modelPanel, GetJobModel(job), 1.1)
        RefreshRoster(entry)
    end

    previewCard.Think = function(self)
        if phase == "idle" and CurTime() >= nextRosterRefresh then
            nextRosterRefresh = CurTime() + 2
            if selected then RefreshRoster(selected) end
        end
        if phase == "closing" then
            progress = math.max(0, progress - FrameTime() * 2.6)
            local eased = progress * progress
            info:SetAlpha(255 * eased) modelPanel:SetAlpha(255 * eased) roster:SetAlpha(255 * eased)
            self:SetTall(math.floor(Lerp(eased, 66, 440)))
            if progress <= 0 then
                if pending then SetPreview(pending) pending = nil end
                holdUntil = CurTime() + 0.28
                phase = "hold"
            end
        elseif phase == "hold" and CurTime() >= holdUntil then
            progress = 0
            phase = "opening"
        elseif phase == "opening" then
            progress = math.min(1, progress + FrameTime() * 2.6)
            local eased = 1 - (1 - progress) * (1 - progress)
            info:SetAlpha(255 * eased) modelPanel:SetAlpha(255 * eased) roster:SetAlpha(255 * eased)
            self:SetTall(math.floor(Lerp(eased, 66, 440)))
            if progress >= 1 then self:SetTall(440) info:SetAlpha(255) modelPanel:SetAlpha(255) roster:SetAlpha(255) phase = "idle" end
        end
    end

    local function UpdatePreview(entry)
        if not entry or selected == entry or phase ~= "idle" then return end
        pending = entry
        progress = 1
        phase = "closing"
    end

    previewCard.PerformLayout = function(self, w, h)
        local modelWide = math.min(250, math.max(190, math.floor(w * 0.22)))
        local rosterWide = math.min(270, math.max(210, math.floor(w * 0.24)))
        local infoWide = math.max(250, w - modelWide - rosterWide - 44)
        modelPanel:SetPos(10, 10) modelPanel:SetSize(modelWide, math.max(1, h - 20))
        info:SetPos(modelWide + 20, 10) info:SetSize(infoWide, math.max(1, h - 20))
        roster:SetPos(modelWide + infoWide + 30, 10) roster:SetSize(rosterWide, math.max(1, h - 20))
        local iw, ih = info:GetSize()
        title:SetPos(20, 18) title:SetWide(iw - 40)
        category:SetPos(22, 60) category:SetWide(iw - 44)
        description:SetPos(22, 100) description:SetSize(iw - 44, math.max(70, ih - 205))
        salary:SetPos(22, ih - 112)
        apply:SetPos(20, ih - 58) apply:SetWide(math.min(280, iw - 40))
    end

    apply.DoClick = function()
        if not selected then return end
        local job = selected.data
        RunConsoleCommand("darkrp", (RequiresVote(job, LocalPlayer()) and "vote" or "") .. tostring(job.command))
    end

    local currentCategory
    for _, entry in ipairs(jobs) do
        local job = entry.data
        if currentCategory ~= entry.category then
            currentCategory = entry.category
            local label = vgui.Create("DLabel", pnl)
            label:Dock(TOP) label:DockMargin(9, 8, 8, 3) label:SetTall(22)
            label:SetFont("DermaDefaultBold") label:SetTextColor(C.orange) label:SetText(tostring(currentCategory))
        end
        local row = Card(pnl, 104)
        local selectButton = vgui.Create("DButton", row)
        selectButton:Dock(FILL) selectButton:DockMargin(7, 6, 7, 6) selectButton:SetText("")
        selectButton.Paint = function(self, w, h)
            local chosen = selected == entry
            surface.SetDrawColor(chosen and Color(75, 58, 43) or Color(48, 48, 48)) surface.DrawRect(0, 0, w, h)
            surface.SetDrawColor(chosen and C.orange or C.border) surface.DrawOutlinedRect(0, 0, w, h, 1)
        end
        local thumb = CreateModelThumbnail(row, GetJobModel(job)) thumb:SetPos(10, 15)
        local rowTitle = vgui.Create("DLabel", row)
        rowTitle:SetPos(86, 10) rowTitle:SetFont("DermaLarge") rowTitle:SetTextColor(C.text)
        rowTitle:SetText(tostring(job.name or "Unnamed job")) rowTitle:SizeToContents() rowTitle:SetMouseInputEnabled(false)
        local rowSalary = vgui.Create("DLabel", row)
        rowSalary:SetFont("DermaDefaultBold") rowSalary:SetTextColor(C.green)
        rowSalary:SetText("$" .. string.Comma(tonumber(job.salary) or 0) .. " / payday")
        rowSalary:SizeToContents() rowSalary:SetMouseInputEnabled(false)
        local summary = vgui.Create("DLabel", row)
        summary:SetPos(86, 43) summary:SetFont("DermaDefault") summary:SetTextColor(C.muted)
        summary:SetWrap(true) summary:SetAutoStretchVertical(true)
        summary:SetText(tostring(job.description or "No description provided.")) summary:SetMouseInputEnabled(false)
        row.PerformLayout = function(self, w)
            rowSalary:SetPos(w - rowSalary:GetWide() - 18, 11)
            rowTitle:SetWide(math.max(120, w - rowSalary:GetWide() - 130))
            summary:SetWide(math.max(120, w - 108))
        end
        selectButton.DoClick = function() UpdatePreview(entry) end
    end
    SetPreview(selected)
    return pnl
end

local function SafePlayerTeam(ply)
    if not IsValid(ply) or not isfunction(ply.Team) then return nil end
    local ok, value = pcall(ply.Team, ply)
    if ok then return value end
    return nil
end

local function EntityAllowed(item, ply)
    if item.allowed == nil then return true end
    local playerTeam = SafePlayerTeam(ply)
    if playerTeam == nil then return false end
    if isnumber(item.allowed) then return item.allowed == playerTeam end
    return istable(item.allowed) and table.HasValue(item.allowed, playerTeam)
end

local function GetEntities()
    local ply = LocalPlayer()
    if not DarkRP then return {} end
    local categories = DarkRP.getCategories and DarkRP.getCategories()
    local result, seen, hasMembers = {}, {}, false
    if istable(categories) and istable(categories.entities) then
        for _, category in pairs(categories.entities) do
            if istable(category.members) and next(category.members) ~= nil then hasMembers = true end
            if CategoryVisible(category, ply) then
                for _, item in pairs(category.members or {}) do
                    if istable(item) and item.cmd and EntityAllowed(item, ply) and not seen[item] then
                        result[#result + 1] = { data = item, category = category.name or "Other" }
                        seen[item] = true
                    end
                end
            end
        end
    end
    if not hasMembers and istable(DarkRPEntities) then
        for _, item in pairs(DarkRPEntities) do
            if istable(item) and item.cmd and EntityAllowed(item, ply) and not seen[item] then
                result[#result + 1] = { data = item, category = item.category or "Other" }
                seen[item] = true
            end
        end
    end
    table.sort(result, function(a, b)
        if a.category ~= b.category then return a.category < b.category end
        return tostring(a.data.name or "") < tostring(b.data.name or "")
    end)
    return result
end

local function GetEntityModel(item)
    if isstring(item.model) and item.model ~= "" then return item.model end
    if isstring(item.Model) and item.Model ~= "" then return item.Model end
    return "models/props_junk/cardboard_box004a.mdl"
end

local function BuildEntities()
    local pnl = Panel()
    Header(pnl, "Entities", "Browse items available to your current job. Select an item to preview it.")
    local entities = GetEntities()
    if #entities == 0 then
        Notice(pnl, "No job entities available", "There are no DarkRP custom entities listed for your current job.")
        return pnl
    end

    local selected = entities[1]
    local previewCard = Card(pnl, 258)
    local modelPanel = vgui.Create("DModelPanel", previewCard)
    modelPanel:SetPos(8, 8)
    modelPanel:SetSize(190, 240)
    modelPanel:SetMouseInputEnabled(true)
    modelPanel:SetKeyboardInputEnabled(false)

    local title = vgui.Create("DLabel", previewCard)
    title:SetPos(210, 14)
    title:SetFont("DermaLarge")
    title:SetTextColor(C.text)
    title:SetText("Select an entity")

    local category = vgui.Create("DLabel", previewCard)
    category:SetPos(212, 52)
    category:SetFont("DermaDefaultBold")
    category:SetTextColor(C.orange)

    local detail = vgui.Create("DLabel", previewCard)
    detail:SetPos(212, 84)
    detail:SetFont("DermaDefault")
    detail:SetTextColor(C.muted)
    detail:SetWrap(true)
    detail:SetAutoStretchVertical(true)

    local purchase = vgui.Create("DButton", previewCard)
    purchase:SetSize(150, 32)
    purchase:SetText("Purchase")
    previewCard.PerformLayout = function(self, w, h)
        modelPanel:SetSize(190, h - 16)
        title:SetWide(math.max(180, w - 230))
        category:SetWide(math.max(180, w - 230))
        detail:SetWide(math.max(180, w - 230))
        purchase:SetPos(w - 166, h - 44)
    end

    local function UpdateEntity(entry)
        selected = entry
        local item = entry.data
        SetupInteractiveModel(modelPanel, GetEntityModel(item), 1.0)
        title:SetText(tostring(item.name or item.ent or "DarkRP entity"))
        title:SizeToContents()
        category:SetText(tostring(entry.category or "Other"))
        category:SizeToContents()
        detail:SetText("Price: $" .. string.Comma(tonumber(item.price) or 0) ..
            "\nLimit: " .. tostring(item.max or "Unlimited"))
        purchase:SetText("Purchase  $" .. string.Comma(tonumber(item.price) or 0))
    end

    purchase.DoClick = function()
        if selected and isstring(selected.data.cmd) and selected.data.cmd ~= "" then
            RunConsoleCommand("darkrp", selected.data.cmd)
        end
    end

    local current
    for _, entry in ipairs(entities) do
        local item = entry.data
        if current ~= entry.category then
            current = entry.category
            local label = vgui.Create("DLabel", pnl)
            label:Dock(TOP)
            label:DockMargin(9, 8, 8, 3)
            label:SetTall(24)
            label:SetFont("DermaDefaultBold")
            label:SetTextColor(C.orange)
            label:SetText(current)
        end
        local card = Card(pnl, 96)
        local thumb = CreateModelThumbnail(card, GetEntityModel(item))
        thumb:SetPos(10, 12)
        local itemTitle = vgui.Create("DLabel", card)
        itemTitle:SetPos(88, 13)
        itemTitle:SetFont("DermaLarge")
        itemTitle:SetTextColor(C.text)
        itemTitle:SetText(tostring(item.name or item.ent or "DarkRP entity"))
        itemTitle:SizeToContents()
        local itemDetail = vgui.Create("DLabel", card)
        itemDetail:SetPos(88, 52)
        itemDetail:SetFont("DermaDefault")
        itemDetail:SetTextColor(C.muted)
        itemDetail:SetText("$" .. string.Comma(tonumber(item.price) or 0) .. "  |  Limit: " .. tostring(item.max or "Unlimited"))
        itemDetail:SizeToContents()
        local select = vgui.Create("DButton", card)
        select:SetSize(112, 32)
        select:SetText("Preview")
        card.PerformLayout = function(self, w)
            itemTitle:SetWide(math.max(120, w - 230))
            itemDetail:SetWide(math.max(120, w - 230))
            select:SetPos(w - 122, 32)
        end
        select.DoClick = function() UpdateEntity(entry) end
    end
    UpdateEntity(selected)
    return pnl
end

local function GetTabScale()
    return math.Clamp(cookie.GetNumber("2007rp_q_tab_scale", 0), 0, 20)
end

local function ApplyQTabSizing()
    if not IsValid(g_SpawnMenu) or not isfunction(g_SpawnMenu.GetCreationMenu) then return end
    local creation = g_SpawnMenu:GetCreationMenu()
    if not IsValid(creation) then return end
    local scale = GetTabScale()
    local visited = {}

    local function ResizeSheet(sheet)
        if not IsValid(sheet) or visited[sheet] or not isfunction(sheet.GetItems) then return end
        visited[sheet] = true
        local items = sheet:GetItems() or {}
        for _, item in ipairs(items) do
            local tab = istable(item) and item.Tab or nil
            if IsValid(tab) and isfunction(tab.SetSize) then
                if not tab._2007RPBaseSize then
                    tab._2007RPBaseWide, tab._2007RPBaseTall = tab:GetSize()
                    tab._2007RPBaseSize = true
                end
                local label = isfunction(tab.GetText) and tab:GetText() or ""
                surface.SetFont("DermaDefault")
                local textWide = surface.GetTextSize(tostring(label))
                local extra = scale * 5
                tab:SetSize(math.max(tab._2007RPBaseWide, textWide + 34) + extra,
                    tab._2007RPBaseTall + scale * 2)
            end
        end
        local scroller = sheet.tabScroller
        if IsValid(scroller) then
            if not scroller._2007RPLayoutWrapped then
                local originalLayout = scroller.PerformLayout
                scroller.PerformLayout = function(self, ...)
                    if isfunction(originalLayout) then originalLayout(self, ...) end
                    local currentScale = GetTabScale()
                    for _, item in ipairs(sheet:GetItems() or {}) do
                        local tab = istable(item) and item.Tab or nil
                        if IsValid(tab) and tab._2007RPBaseSize then
                            local label = isfunction(tab.GetText) and tab:GetText() or ""
                            surface.SetFont("DermaDefault")
                            local textWide = surface.GetTextSize(tostring(label))
                            tab:SetSize(math.max(tab._2007RPBaseWide, textWide + 34) + currentScale * 5,
                                tab._2007RPBaseTall + currentScale * 2)
                        end
                    end
                end
                scroller._2007RPLayoutWrapped = true
            end
            scroller:InvalidateLayout(true)
        end
    end

    local function FindSheets(panel, depth)
        if not IsValid(panel) or depth > 6 then return end
        if isfunction(panel.GetItems) then
            local ok, items = pcall(panel.GetItems, panel)
            if ok and istable(items) then ResizeSheet(panel) end
        end
        if not isfunction(panel.GetChildren) then return end
        for _, child in ipairs(panel:GetChildren()) do FindSheets(child, depth + 1) end
    end

    FindSheets(creation, 0)
end


-- Client-side camera and viewmodel preferences.
local thirdPersonEnabled = cookie.GetNumber("2007rp_thirdperson_enabled", 0) == 1
local playerFOV = cookie.GetNumber("2007rp_player_fov", 90)
local thirdPersonKeyCode = cookie.GetNumber("2007rp_thirdperson_keycode", KEY_F6)
local viewmodelHidden = cookie.GetNumber("2007rp_viewmodel_hidden", 0) == 1
local keyWasDown = {}
local captureBindButton

hook.Remove("Think", "2007RP_ClientPreferences")
hook.Add("Think", "2007RP_ClientPreferences", function()
    -- Poll key edges clientside. This works without changing protected console binds.
    for keyCode = 1, KEY_LAST do
        local down = input.IsKeyDown(keyCode)
        if down and not keyWasDown[keyCode] then
            if IsValid(captureBindButton) then
                thirdPersonKeyCode = keyCode
                cookie.Set("2007rp_thirdperson_keycode", tostring(keyCode))
                captureBindButton:SetText("Bound key: " .. (input.GetKeyName(keyCode) or tostring(keyCode)) .. "  |  Click to change")
                captureBindButton._2007RPCapturing = false
                captureBindButton:KillFocus()
                captureBindButton = nil
            elseif keyCode == thirdPersonKeyCode and not gui.IsGameUIVisible() and not vgui.GetKeyboardFocus() then
                thirdPersonEnabled = not thirdPersonEnabled
                cookie.Set("2007rp_thirdperson_enabled", thirdPersonEnabled and "1" or "0")
            end
        end
        keyWasDown[keyCode] = down
    end
end)

hook.Remove("CalcView", "2007RP_ThirdPersonCamera")
hook.Add("CalcView", "2007RP_ThirdPersonCamera", function(ply, origin, angles, fov)
    if ply ~= LocalPlayer() or not IsValid(ply) then return end
    local targetFOV = math.Clamp(playerFOV or fov, 75, 110)
    if not thirdPersonEnabled or not ply:Alive() or ply:InVehicle() then
        if targetFOV ~= fov then return { fov = targetFOV } end
        return
    end
    local distance = 120
    local desired = origin - angles:Forward() * distance + angles:Right() * 12 + Vector(0, 0, 8)
    local trace = util.TraceHull({
        start = origin,
        endpos = desired,
        mins = Vector(-4, -4, -4),
        maxs = Vector(4, 4, 4),
        filter = ply,
        mask = MASK_SOLID
    })
    return {
        origin = trace.HitPos,
        angles = angles,
        fov = targetFOV,
        drawviewer = true
    }
end)

hook.Remove("PreDrawViewModel", "2007RP_HideViewmodel")
hook.Add("PreDrawViewModel", "2007RP_HideViewmodel", function()
    if viewmodelHidden then return true end
end)

local function BuildSettings()
    local pnl = Panel()
    Header(pnl, "Settings", "Personalise your 2007RP experience.")

    local card = Card(pnl, 470)
    card:DockMargin(8, 12, 8, 8)

    local function AddSlider(text, min, max, decimals, initial, callback)
        local slider = vgui.Create("DNumSlider", card)
        slider:Dock(TOP)
        slider:DockMargin(12, 4, 12, 0)
        slider:SetTall(38)
        slider:SetText(text)
        slider:SetMin(min)
        slider:SetMax(max)
        slider:SetDecimals(decimals or 0)
        slider:SetValue(initial)
        slider.OnValueChanged = function(_, value) callback(value) end
        return slider
    end

    local title = vgui.Create("DLabel", card)
    title:Dock(TOP)
    title:DockMargin(14, 12, 10, 2)
    title:SetFont("DermaLarge")
    title:SetTextColor(C.text)
    title:SetText("Interface and view")
    title:SizeToContents()

    AddSlider("Player FOV", 75, 110, 0, playerFOV, function(value)
        playerFOV = math.Clamp(math.Round(value), 75, 110)
        cookie.Set("2007rp_player_fov", tostring(playerFOV))
    end)

    AddSlider("Viewmodel FOV", 54, 90, 0, GetConVar("viewmodel_fov"):GetInt(), function(value)
        RunConsoleCommand("viewmodel_fov", tostring(math.Round(value)))
    end)

    local function AddToggle(labelText, command, defaultValue)
        local check = vgui.Create("DCheckBoxLabel", card)
        check:Dock(TOP)
        check:DockMargin(16, 7, 12, 2)
        check:SetText(labelText)
        check:SetTextColor(C.text)
        check:SetValue(GetConVar(command) and GetConVar(command):GetInt() or defaultValue)
        check:SizeToContents()
        check.OnChange = function(_, checked)
            RunConsoleCommand(command, checked and "1" or "0")
        end
        return check
    end

    AddToggle("Draw HUD", "cl_drawhud", 1)
    local viewmodelToggle = vgui.Create("DCheckBoxLabel", card)
    viewmodelToggle:Dock(TOP)
    viewmodelToggle:DockMargin(16, 7, 12, 2)
    viewmodelToggle:SetText("Draw viewmodel")
    viewmodelToggle:SetTextColor(C.text)
    viewmodelToggle:SetValue(viewmodelHidden and 0 or 1)
    viewmodelToggle:SizeToContents()
    viewmodelToggle.OnChange = function(_, checked)
        viewmodelHidden = not checked
        cookie.Set("2007rp_viewmodel_hidden", viewmodelHidden and "1" or "0")
    end

    local thirdTitle = vgui.Create("DLabel", card)
    thirdTitle:Dock(TOP)
    thirdTitle:DockMargin(14, 14, 10, 2)
    thirdTitle:SetFont("DermaLarge")
    thirdTitle:SetTextColor(C.text)
    thirdTitle:SetText("Third-person")
    thirdTitle:SizeToContents()

    local thirdToggle = vgui.Create("DCheckBoxLabel", card)
    thirdToggle:Dock(TOP)
    thirdToggle:DockMargin(16, 7, 12, 2)
    thirdToggle:SetText("Enable third-person camera")
    thirdToggle:SetTextColor(C.text)
    thirdToggle:SetValue(cookie.GetNumber("2007rp_thirdperson_enabled", 0))
    thirdToggle:SizeToContents()
    thirdToggle.OnChange = function(_, checked)
        thirdPersonEnabled = checked
        cookie.Set("2007rp_thirdperson_enabled", checked and "1" or "0")
    end

    local bindLabel = vgui.Create("DLabel", card)
    bindLabel:Dock(TOP)
    bindLabel:DockMargin(16, 10, 12, 2)
    bindLabel:SetFont("DermaDefault")
    bindLabel:SetTextColor(C.muted)
    bindLabel:SetText("Third-person toggle key")
    bindLabel:SizeToContents()

    local bindButton = vgui.Create("DButton", card)
    bindButton:Dock(TOP)
    bindButton:DockMargin(12, 4, 12, 8)
    bindButton:SetTall(30)
    bindButton:SetText("Bound key: " .. (input.GetKeyName(savedKey) or "F6") .. "  |  Click to change")
    bindButton.DoClick = function(self)
        if IsValid(captureBindButton) then
            captureBindButton._2007RPCapturing = false
        end
        captureBindButton = self
        self._2007RPCapturing = true
        self:SetText("Press a key now...")
        self:RequestFocus()
    end

    return pnl
end

local function BuildMisc()
    local pnl = Panel()
    Notice(pnl, "Misc", "Additional server utilities and quality-of-life options will appear here.")
    return pnl
end

local function BuildPlaceholder(name, message)
    local pnl = Panel()
    Notice(pnl, name, message)
    return pnl
end

local function BuildAdmin()
    local pnl = Panel()
    Header(pnl, "Admin", "Administrative tools provided by the server permission system.")
    if not IsAdmin(LocalPlayer()) then
        Notice(pnl, "Access unavailable", "ULX admin permissions have not been detected on this client yet. Reconnect after your server assigns the superadmin group.")
        return pnl
    end
    local card = Card(pnl, 82)
    local label = vgui.Create("DLabel", card)
    label:Dock(FILL)
    label:DockMargin(10, 8, 150, 8)
    label:SetTextColor(C.text)
    label:SetWrap(true)
    label:SetText("Open the existing ULX XGUI interface. ULX continues to enforce all command permissions.")
    local button = vgui.Create("DButton", card)
    button:SetSize(130, 28)
    button:SetText("Open ULX Menu")
    button:SetPos(0, 25)
    card.PerformLayout = function(self, w) button:SetPos(w - 140, 25) end
    button.DoClick = function()
        if IsAdmin(LocalPlayer()) then
            LocalPlayer():ConCommand("xgui\n")
        end
    end
    return pnl
end

local function RemoveStockSpawnlistSections()
    -- Keep the native content tree intact. The previous version removed
    -- OldSpawnlists, which is the ROOT node containing every prop category.
    -- Suppress only the unwanted optional UI and branches.
    hook.Remove("PopulateContent", "GameProps")
    hook.Remove("GameContentChanged", "RefreshSpawnmenuGames")
    hook.Remove("OnSaveSpawnlist", "DoSaveSpawnlist")
    hook.Remove("OnRevertSpawnlist", "DoRevertSpawnlists")

    if spawnmenu and isfunction(spawnmenu.GetCustomPropTable) and not spawnmenu._2007RPHideAddonSpawnlists then
        spawnmenu.GetCustomPropTable = function() return {} end
        spawnmenu._2007RPHideAddonSpawnlists = true
    end

    local sidebarTable = vgui.GetControlTable and vgui.GetControlTable("ContentSidebar")
    if istable(sidebarTable) and not sidebarTable._2007RPModifyDisabled then
        -- Sandbox's EnableModify creates Search, Save notification and Toolbox.
        -- The stock tree remains untouched.
        sidebarTable.EnableModify = function() end
        sidebarTable._2007RPModifyDisabled = true
    end

    local function RemoveAddonNodes(node, depth)
        if not IsValid(node) or depth > 8 or not isfunction(node.GetChildNodes) then return end
        local children = node:GetChildNodes() or {}
        for _, child in pairs(children) do
            if IsValid(child) then
                local label = string.lower(string.Trim(tostring(isfunction(child.GetText) and child:GetText() or "")))
                if label == "addons" or label == "#spawnmenu.category.addon_spawnlists" then
                    child:Remove()
                else
                    RemoveAddonNodes(child, depth + 1)
                end
            end
        end
    end

    if IsValid(g_SpawnMenu) and isfunction(g_SpawnMenu.GetCreationMenu) then
        local creation = g_SpawnMenu:GetCreationMenu()
        if IsValid(creation) and isfunction(creation.GetCreationTab) and PROPS_TAB then
            local props = creation:GetCreationTab(PROPS_TAB)
            local content = istable(props) and props.Panel or nil
            if IsValid(content) then
                local treeNode = content.OldSpawnlists
                if IsValid(treeNode) then RemoveAddonNodes(treeNode, 0) end
                for _, child in ipairs(content:GetChildren()) do
                    if IsValid(child) and child.OldSpawnlists then RemoveAddonNodes(child.OldSpawnlists, 0) end
                end
            end
        end
    end

    if not IsValid(g_SpawnMenu) or not isfunction(g_SpawnMenu.GetCreationMenu) then return end
    local creation = g_SpawnMenu:GetCreationMenu()
    if not IsValid(creation) then return end
    local tabs = creation.GetCreationTabs and creation:GetCreationTabs() or {}
    local tab = PROPS_TAB and tabs[PROPS_TAB] or nil
    if istable(tab) and isfunction(tab.Function) and not tab._2007RPRootRenamed then
        local original = tab.Function
        tab.Function = function(...)
            local content = original(...)
            if IsValid(content) and IsValid(content.OldSpawnlists) then
                -- Browse is the root node, not a disposable child. Rename it
                -- to Props so all approved native categories remain available.
                content.OldSpawnlists:SetText("Props")
            end
            return content
        end
        tab._2007RPRootRenamed = true
    end
end

local function ScheduleSpawnlistCleanup()
    RemoveStockSpawnlistSections()
    timer.Simple(0, RemoveStockSpawnlistSections)
    timer.Simple(0.2, RemoveStockSpawnlistSections)
end

local function RegisterNativeTabs()
    if not spawnmenu or not isfunction(spawnmenu.GetCreationTabs) then return end
    InstallToolFilter()
    InstallPropTableFilters()
    RemoveStockSpawnlistSections()

    -- Keep the engine's real Spawnlists tab and discard stock player-facing tabs.
    local tabs = spawnmenu.GetCreationTabs()
    PROPS_TAB = nil
    for name in pairs(tabs) do
        local lower = string.lower(tostring(name))
        if string.find(lower, "spawnlist", 1, true) or string.find(lower, "content_tab", 1, true) then
            PROPS_TAB = name
        elseif CUSTOM_TAB_NAMES[tostring(name)] == true then
            tabs[name] = nil
        else
            tabs[name] = nil
        end
    end

    if PROPS_TAB and istable(tabs[PROPS_TAB]) and not tabs[PROPS_TAB]._2007RPFactoryWrapped then
        local originalFactory = tabs[PROPS_TAB].Function
        if isfunction(originalFactory) then
            tabs[PROPS_TAB].Function = function(...)
                local content = originalFactory(...)
                if IsValid(content) and IsValid(content.OldSpawnlists) then
                    -- This is the native root for saved spawnlists; keep it.
                    -- Rename Browse to Props instead of deleting its tree.
                    content.OldSpawnlists:SetText("Props")
                end
                return content
            end
            tabs[PROPS_TAB]._2007RPFactoryWrapped = true
        end
    end

    FilterPropTables()
    if not PROPS_TAB then
        ErrorNoHalt("[2007RP] Native Props/Spawnlists tab was not found; custom tabs will still be registered.\n")
    end

    spawnmenu.AddCreationTab(JOBS_TAB, BuildJobs, "icon16/group.png", 20, "DarkRP jobs")
    spawnmenu.AddCreationTab("Entities", BuildEntities, "icon16/box.png", 30, "Job-specific DarkRP entities")
    spawnmenu.AddCreationTab("Inventory", function()
        return BuildPlaceholder("Inventory", "Your personal inventory will be added in a later development phase.")
    end, "icon16/briefcase.png", 40)
    spawnmenu.AddCreationTab("Loadout", function()
        return BuildPlaceholder("Loadout", "Saved loadouts will be added in a later development phase.")
    end, "icon16/gun.png", 50)
    spawnmenu.AddCreationTab("Casino", function()
        return BuildPlaceholder("Casino", "Casino features will be added in a later development phase.")
    end, "icon16/coins.png", 60)
    spawnmenu.AddCreationTab("Misc", BuildMisc, "icon16/application_view_list.png", 70)
    spawnmenu.AddCreationTab("Settings", BuildSettings, "icon16/cog.png", 75, "Menu preferences")
    spawnmenu.AddCreationTab("Admin", BuildAdmin, "icon16/shield.png", 80, "ULX administration")
end

local function SaveTabSelection()
    if not IsValid(g_SpawnMenu) or not isfunction(g_SpawnMenu.GetCreationMenu) then return end
    local creation = g_SpawnMenu:GetCreationMenu()
    if not IsValid(creation) or not isfunction(creation.GetCreationTab) then return end
    local tabs = creation:GetCreationTabs()
    ApplyQTabSizing()
    for name, sheet in pairs(tabs or {}) do
        if istable(sheet) and IsValid(sheet.Tab) and not sheet.Tab._2007RPWrapped then
            local tab = sheet.Tab
            local tabName = name
            local original = tab.DoClick
            tab.DoClick = function(self, ...)
                if isfunction(original) then original(self, ...) end
                cookie.Set("2007rp_last_menu_tab", tabName)
            end
            tab._2007RPWrapped = true
        end
    end
end

hook.Remove("PreReloadToolsMenu", "2007RP_NativeMenu_Register")
hook.Add("PreReloadToolsMenu", "2007RP_NativeMenu_Register", RegisterNativeTabs)

hook.Remove("SpawnMenuCreated", "2007RP_NativeMenu_Configure")
hook.Add("SpawnMenuCreated", "2007RP_NativeMenu_Configure", function(spawnMenu)
    timer.Simple(0, function() InstallToolFilter(); InstallPropTableFilters(); SaveTabSelection(); ScheduleSpawnlistCleanup() end)
end)

hook.Remove("SpawnMenuOpened", "2007RP_NativeMenu_RouteQ")
hook.Add("SpawnMenuOpened", "2007RP_NativeMenu_RouteQ", function()
    local remembered = cookie.GetString("2007rp_last_menu_tab", "")
    local legacyNames = {
        ["2007RP Jobs"] = "Jobs", ["2007RP Entities"] = "Entities",
        ["2007RP Inventory"] = "Inventory", ["2007RP Loadout"] = "Loadout",
        ["2007RP Casino"] = "Casino", ["2007RP Misc"] = "Misc", ["2007RP Admin"] = "Admin"
    }
    remembered = legacyNames[remembered] or remembered
    local target = remembered
    if target == "" then target = PROPS_TAB end
    if target and spawnmenu.GetCreationTabs()[target] then
        spawnmenu.SwitchCreationTab(target)
    end
    OPEN_SOURCE = "q"
    timer.Simple(0, SaveTabSelection)
    ScheduleSpawnlistCleanup()
end)

hook.Remove("PlayerBindPress", "2007RP_NativeMenu_F4")
hook.Add("PlayerBindPress", "2007RP_NativeMenu_F4", function(_, bind, pressed)
    bind = string.lower(bind or "")

    -- If F4 already has the native menu open, tapping Q must not let the
    -- engine's -menu command close that F4-pinned menu on key release.
    if bind == "+menu" then
        if pressed then
            QPressWasMenuAlreadyOpen = IsValid(g_SpawnMenu) and g_SpawnMenu:IsVisible()
            if QPressWasMenuAlreadyOpen then return true end
        elseif QPressWasMenuAlreadyOpen then
            QPressWasMenuAlreadyOpen = false
            return true
        end
        return
    end

    -- Q-only test phase: suppress DarkRP's legacy F4 bind entirely.
    if bind == "gm_showspare2" then return true end

end)

-- Reapply filtering and tab registration after spawnmenu_reload / language refresh.
hook.Remove("OnReloaded", "2007RP_NativeMenu_Reload")
hook.Add("OnReloaded", "2007RP_NativeMenu_Reload", function()
    timer.Simple(0, function()
        if spawnmenu and spawnmenu.GetCreationTabs then RegisterNativeTabs(); ScheduleSpawnlistCleanup() end
    end)
end)

print("[2007RP] Native Q-menu extension loaded; Q-only mode active.")
