-- 2007RP Unified Q / F4 Menu
-- Client-side Derma addon. DarkRP remains authoritative for all job/entity actions.
-- Install: garrysmod/addons/2007rp_menu/lua/autorun/client/cl_2007rp_menu.lua

if SERVER then return end

local ADDON = "2007RP_UnifiedMenu"
local old = _G[ADDON]
if old and IsValid(old.Frame) then old.Frame:Remove() end

local MENU = {
    Frame = nil,
    Content = nil,
    TabButtons = {},
    LastTab = cookie.GetString("2007rp_last_menu_tab", "") or "",
    OpenedByQ = false,
    QHeld = false,
    CurrentTab = nil,
    PropsCategory = nil
}
_G[ADDON] = MENU

local C = {
    background = Color(28, 28, 28, 250),
    sidebar = Color(20, 20, 20, 255),
    panel = Color(38, 38, 38, 255),
    panelHover = Color(51, 51, 51, 255),
    border = Color(12, 12, 12, 255),
    orange = Color(218, 124, 43, 255),
    text = Color(225, 225, 225, 255),
    muted = Color(155, 155, 155, 255),
    green = Color(95, 170, 105, 255),
    red = Color(180, 85, 75, 255)
}

local PROP_ALLOWLIST = {
    ["Construction Props"] = true,
    ["Comic Props"] = true,
    ["Plastic"] = true,
    ["Basic"] = true,
    ["Gears"] = true,
    ["Half-Life 2: Props"] = true,
    ["Combine"] = true,
    ["Items and Weapons"] = true,
    ["Counter-Strike: Source: Map Props"] = true
}

local TAB_DEFS = {
    { id = "props", label = "Props", icon = "icon16/bricks.png" },
    { id = "jobs", label = "Jobs", icon = "icon16/group.png" },
    { id = "entities", label = "Entities", icon = "icon16/box.png" },
    { id = "inventory", label = "Inventory", icon = "icon16/briefcase.png" },
    { id = "loadout", label = "Loadout", icon = "icon16/gun.png" },
    { id = "casino", label = "Casino", icon = "icon16/coins.png" },
    { id = "misc", label = "Misc", icon = "icon16/application_view_list.png" }
}

local function IsAdmin(ply)
    if not IsValid(ply) then return false end
    if ply:IsAdmin() or ply:IsSuperAdmin() then return true end

    -- ULib groups can grant XGUI access without using the engine's built-in
    -- admin groups. This is a UI visibility check only; ULX still authorizes
    -- every command when XGUI is opened.
    if isfunction(ply.query) then
        local ok, allowed = pcall(ply.query, ply, "ulx menu")
        if ok and allowed == true then return true end
    end
    return false
end

local function GetPanelHost(parent)
    if IsValid(parent) and isfunction(parent.GetCanvas) then
        return parent:GetCanvas()
    end
    return parent
end

local function AddLabel(parent, value, font, color, height)
    local label = vgui.Create("DLabel", GetPanelHost(parent))
    label:Dock(TOP)
    label:DockMargin(12, 8, 12, 2)
    label:SetTall(height or 22)
    label:SetFont(font or "DermaDefault")
    label:SetTextColor(color or C.text)
    label:SetText(value or "")
    label:SetWrap(true)
    return label
end

local function AddHeader(parent, title, subtitle)
    AddLabel(parent, title, "DermaLarge", C.text, 30)
    if subtitle and subtitle ~= "" then
        AddLabel(parent, subtitle, "DermaDefault", C.muted, 30)
    end
end

local function AddNotice(parent, title, message)
    AddHeader(parent, title, message)
    local panel = vgui.Create("DPanel", GetPanelHost(parent))
    panel:Dock(TOP)
    panel:DockMargin(12, 14, 12, 0)
    panel:SetTall(58)
    panel.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, C.panel)
        surface.SetDrawColor(C.orange)
        surface.DrawRect(0, 0, 3, h)
    end
    local label = vgui.Create("DLabel", panel)
    label:Dock(FILL)
    label:DockMargin(12, 0, 8, 0)
    label:SetFont("DermaDefault")
    label:SetTextColor(C.muted)
    label:SetText("Coming soon")
end

local function NewScroll(parent)
    local scroll = vgui.Create("DScrollPanel", parent)
    scroll:Dock(FILL)
    scroll:DockMargin(10, 10, 10, 10)
    return scroll
end

local function AddCard(parent, height)
    local card = vgui.Create("DPanel", GetPanelHost(parent))
    card:Dock(TOP)
    card:DockMargin(10, 5, 10, 5)
    card:SetTall(height or 88)
    card.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, C.panel)
        surface.SetDrawColor(C.border)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end
    return card
end

local function CanSeeCategory(category, ply)
    if not istable(category) or not isfunction(category.canSee) then return true end
    local ok, visible = pcall(category.canSee, ply)
    return ok and visible == true
end

local function IsAllowedForJob(item, ply)
    if not istable(item) or item.allowed == nil then return true end
    if isnumber(item.allowed) then return item.allowed == ply:Team() end
    if not istable(item.allowed) then return true end
    return table.HasValue(item.allowed, ply:Team())
end

local function GetJobs()
    if not DarkRP then return {} end

    local categories = DarkRP.getCategories and DarkRP.getCategories()
    local output, seen = {}, {}
    local hasJobMembers = false

    if istable(categories) and istable(categories.jobs) then
        for _, category in pairs(categories.jobs) do
            if istable(category.members) and next(category.members) ~= nil then hasJobMembers = true end
            if CanSeeCategory(category, LocalPlayer()) then
                for _, job in pairs(category.members or {}) do
                    if istable(job) and job.command and not seen[job] then
                        local adminLevel = tonumber(job.admin) or 0
                        local canApply = adminLevel <= 0 or
                            (adminLevel == 1 and IsAdmin(LocalPlayer())) or
                            (adminLevel >= 2 and IsValid(LocalPlayer()) and LocalPlayer():IsSuperAdmin())
                        if canApply then
                            job._2007Category = category.name or "Other"
                            output[#output + 1] = job
                            seen[job] = true
                        end
                    end
                end
            end
        end
    end

    if not hasJobMembers and istable(RPExtraTeams) then
        for _, job in pairs(RPExtraTeams) do
            if istable(job) and job.command and not seen[job] then
                local adminLevel = tonumber(job.admin) or 0
                local canApply = adminLevel <= 0 or
                    (adminLevel == 1 and IsAdmin(LocalPlayer())) or
                    (adminLevel >= 2 and IsValid(LocalPlayer()) and LocalPlayer():IsSuperAdmin())
                if canApply then
                    output[#output + 1] = job
                    seen[job] = true
                end
            end
        end
    end

    table.sort(output, function(a, b)
        local ca, cb = tostring(a._2007Category or ""), tostring(b._2007Category or "")
        if ca ~= cb then return ca < cb end
        return tostring(a.name or "") < tostring(b.name or "")
    end)
    return output
end

local function JobRequiresVote(job, ply)
    if job.RequiresVote == nil then return job.vote == true end
    if isfunction(job.RequiresVote) then
        local ok, result = pcall(job.RequiresVote, ply, job.team)
        return ok and result == true
    end
    return tobool(job.RequiresVote)
end

local function CanApplyForJob(job, ply)
    if not IsValid(ply) then return false, "Player not ready" end
    if ply:Team() == job.team then return false, "You already have this job" end

    local required = job.NeedToChangeFrom
    if isnumber(required) and ply:Team() ~= required then return false, "You must change from " .. team.GetName(required) end
    if istable(required) and not table.HasValue(required, ply:Team()) then return false, "Your current job cannot apply" end

    local adminLevel = tonumber(job.admin) or 0
    if adminLevel == 1 and not IsAdmin(ply) then return false, "Admin only" end
    if adminLevel > 1 and not ply:IsSuperAdmin() then return false, "Superadmin only" end

    if job.customCheck then
        local ok, allowed = pcall(job.customCheck, ply)
        if ok and allowed == false then return false, "Your account does not meet this job's requirements" end
    end

    if isfunction(ply.isArrested) then
        local ok, arrested = pcall(ply.isArrested, ply)
        if ok and arrested then return false, "You cannot change jobs while arrested" end
    end

    local maximum = tonumber(job.max) or 0
    local count = isnumber(job.team) and team.NumPlayers(job.team) or 0
    if maximum > 0 then
        if maximum % 1 == 0 and count >= maximum then return false, "This job is full" end
        if maximum % 1 ~= 0 and player.GetCount() > 0 and (count + 1) / player.GetCount() > maximum then
            return false, "This job is full"
        end
    end

    if job.canStartVote then
        local ok, allowed = pcall(job.canStartVote, ply)
        if ok and allowed == false then return false, "A vote cannot be started right now" end
    end

    return true
end

local function BuildJobCard(parent, job)
    local card = AddCard(parent, 104)
    local stripe = job.color or Color(90, 90, 90)

    card.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, C.panel)
        surface.SetDrawColor(stripe)
        surface.DrawRect(0, 0, 4, h)
        surface.SetDrawColor(C.border)
        surface.DrawOutlinedRect(0, 0, w, h, 1)
    end

    local title = vgui.Create("DLabel", card)
    title:SetPos(14, 8)
    title:SetSize(430, 22)
    title:SetFont("DermaDefaultBold")
    title:SetTextColor(C.text)
    title:SetText(job.name or "Unnamed job")

    local detail = vgui.Create("DLabel", card)
    detail:SetPos(14, 32)
    detail:SetSize(math.max(180, card:GetWide() - 150), 62)
    detail:SetFont("DermaDefault")
    detail:SetTextColor(C.muted)
    detail:SetWrap(true)
    detail:SetText(tostring(job.description or "No description provided.") ..
        "\nSalary: $" .. string.Comma(tonumber(job.salary) or 0) ..
        ((job.vote and "\nRequires a vote." or "")))

    local become = vgui.Create("DButton", card)
    become:SetSize(112, 30)
    become:SetPos(0, 25)
    card.PerformLayout = function(self, w, h)
        detail:SetWide(math.max(180, w - 150))
        become:SetPos(w - 124, 25)
    end
    local canApply, reason = CanApplyForJob(job, LocalPlayer())
    local needsVote = JobRequiresVote(job, LocalPlayer())
    become:SetText(needsVote and "Request Vote" or "Become")
    become:SetEnabled(canApply)
    if not canApply then become:SetTooltip(reason or "Not currently available") end
    become:SetFont("DermaDefaultBold")
    become:SetTextColor(C.text)
    become.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, self:IsHovered() and C.orange or Color(76, 76, 76))
    end
    become.DoClick = function()
        if not IsValid(LocalPlayer()) then return end
        -- Match DarkRP's own F4 action, including jobs that require a vote.
        if JobRequiresVote(job, LocalPlayer()) then
            RunConsoleCommand("darkrp", "vote" .. tostring(job.command))
        else
            RunConsoleCommand("darkrp", tostring(job.command))
        end
    end
end

local function BuildJobs(parent)
    AddHeader(parent, "Jobs", "Choose a profession. DarkRP will validate eligibility when you apply.")
    local scroll = NewScroll(parent)
    local jobs = GetJobs()

    if #jobs == 0 then
        AddNotice(scroll, "No jobs found", "DarkRP has not exposed any job definitions yet.")
        return
    end

    local currentCategory
    for _, job in ipairs(jobs) do
        local category = job._2007Category or "Other"
        if category ~= currentCategory then
            currentCategory = category
            AddLabel(scroll, currentCategory, "DermaDefaultBold", C.orange, 24)
        end
        BuildJobCard(scroll, job)
    end
end

local function GetPropCategories()
    local found = {}
    if not spawnmenu then return found end

    -- The replacement Q menu may be the first thing to request the engine
    -- spawnlists, so populate the stock table if it has not been loaded yet.
    if isfunction(spawnmenu.GetPropTable) then
        local current = spawnmenu.GetPropTable()
        if (not istable(current) or next(current) == nil) and isfunction(spawnmenu.PopulateFromEngineTextFiles) then
            spawnmenu.PopulateFromEngineTextFiles()
        end
    end

    local sources = {
        isfunction(spawnmenu.GetPropTable) and spawnmenu.GetPropTable() or {},
        isfunction(spawnmenu.GetCustomPropTable) and spawnmenu.GetCustomPropTable() or {}
    }

    for _, source in ipairs(sources) do
        for fileName, info in pairs(source) do
            if istable(info) and PROP_ALLOWLIST[info.name or ""] then
                local key = string.lower(info.name)
                if not found[key] then
                    found[key] = {
                        name = info.name,
                        icon = info.icon,
                        contents = info.contents or {},
                        fileName = fileName,
                        id = info.id or 0,
                        parentid = info.parentid or 0
                    }
                end
            end
        end
    end

    local result = {}
    for _, category in pairs(found) do result[#result + 1] = category end
    table.sort(result, function(a, b)
        if a.id ~= b.id then return a.id < b.id end
        return a.name < b.name
    end)
    return result
end

local function SpawnProp(model)
    if not isstring(model) or model == "" then return end
    if not util.IsValidModel(model) then return end
    RunConsoleCommand("gm_spawn", model)
end

local function BuildPropIcon(parent, item)
    if item.type ~= "model" or not isstring(item.model) then return end
    if not util.IsValidModel(item.model) then return end

    local icon = parent:Add("DSpawnIcon")
    icon:SetModel(item.model, tonumber(item.skin) or 0)
    icon:SetSize(72, 72)
    icon:SetTooltip(string.GetFileFromFilename(item.model))
    icon.DoClick = function()
        SpawnProp(item.model)
    end
    icon.DoRightClick = function()
        SpawnProp(item.model)
    end
    return icon
end

function MENU:ShowPropCategory(category)
    if not IsValid(self.PropItems) then return end
    self.PropItems:Clear()
    self.PropsCategory = category.name

    local canvas = self.PropItems:GetCanvas()
    local title = vgui.Create("DLabel", canvas)
    title:Dock(TOP)
    title:DockMargin(8, 4, 8, 8)
    title:SetTall(22)
    title:SetFont("DermaDefaultBold")
    title:SetTextColor(C.orange)
    title:SetText(category.name)

    local layout = vgui.Create("DIconLayout", canvas)
    layout:Dock(TOP)
    layout:SetStretchHeight(true)
    layout:DockMargin(4, 0, 4, 4)
    layout:SetSpaceX(8)
    layout:SetSpaceY(8)

    local count = 0
    for _, item in SortedPairs(category.contents or {}) do
        if item.type == "model" then
            if BuildPropIcon(layout, item) then count = count + 1 end
        end
    end

    if count == 0 then
        local empty = vgui.Create("DLabel", canvas)
        empty:Dock(TOP)
        empty:DockMargin(8, 10, 8, 0)
        empty:SetTall(24)
        empty:SetTextColor(C.muted)
        empty:SetText("This approved category contains no usable prop models.")
    end
end

local function BuildProps(parent)
    AddHeader(parent, "Props", "Only the approved classic spawnlist categories are shown.")
    local categories = GetPropCategories()

    local body = vgui.Create("DPanel", parent)
    body:Dock(FILL)
    body:DockMargin(10, 8, 10, 10)
    body.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, C.panel)
    end

    local categoryList = vgui.Create("DScrollPanel", body)
    categoryList:Dock(LEFT)
    categoryList:SetWide(205)
    categoryList:DockMargin(5, 5, 5, 5)

    local items = vgui.Create("DScrollPanel", body)
    items:Dock(FILL)
    items:DockMargin(5, 5, 5, 5)
    MENU.PropItems = items

    for _, category in ipairs(categories) do
        local button = vgui.Create("DButton", categoryList:GetCanvas())
        button:Dock(TOP)
        button:DockMargin(2, 2, 2, 2)
        button:SetTall(30)
        button:SetText(category.name)
        button:SetFont("DermaDefault")
        button:SetTextColor(C.text)
        button.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, self:IsHovered() and C.panelHover or Color(30, 30, 30))
        end
        button.DoClick = function()
            MENU:ShowPropCategory(category)
        end
    end

    if #categories == 0 then
        AddNotice(categoryList, "Spawnlists not ready", "Garry's Mod has not populated the stock prop table yet. Reopen the menu after the spawnmenu has loaded.")
    else
        MENU:ShowPropCategory(categories[1])
    end
end

local function BuildEntityCard(parent, item, categoryName)
    local card = AddCard(parent, 82)

    local title = vgui.Create("DLabel", card)
    title:SetPos(14, 8)
    title:SetSize(430, 22)
    title:SetFont("DermaDefaultBold")
    title:SetTextColor(C.text)
    title:SetText(item.name or item.ent or "DarkRP entity")

    local detail = vgui.Create("DLabel", card)
    detail:SetPos(14, 32)
    detail:SetSize(math.max(180, card:GetWide() - 150), 38)
    detail:SetFont("DermaDefault")
    detail:SetTextColor(C.muted)
    detail:SetWrap(true)
    detail:SetText((categoryName or "Other") .. "  |  $" .. string.Comma(tonumber(item.price) or 0) ..
        "  |  Limit: " .. tostring(item.max or "unlimited"))

    local buy = vgui.Create("DButton", card)
    buy:SetSize(112, 30)
    buy:SetPos(0, 24)
    card.PerformLayout = function(self, w, h)
        detail:SetWide(math.max(180, w - 150))
        buy:SetPos(w - 124, 24)
    end
    buy:SetText("Purchase")
    buy:SetTextColor(C.text)
    buy.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, self:IsHovered() and C.orange or Color(76, 76, 76))
    end
    buy.DoClick = function()
        if not isstring(item.cmd) or item.cmd == "" then return end
        -- The DarkRP purchase command is executed on the server, which rechecks
        -- job, customCheck, affordability, limits, alive/arrested state and hooks.
        RunConsoleCommand("darkrp", item.cmd)
    end
end

local function GetDarkRPEntities()
    local ply = LocalPlayer()
    local result, seen = {}, {}
    if not DarkRP then return result end

    local categories = DarkRP.getCategories and DarkRP.getCategories()
    local hasEntityMembers = false
    if istable(categories) and istable(categories.entities) then
        for _, category in pairs(categories.entities) do
            if istable(category.members) and next(category.members) ~= nil then hasEntityMembers = true end
            if CanSeeCategory(category, ply) then
                for _, item in pairs(category.members or {}) do
                    if istable(item) and item.cmd and IsAllowedForJob(item, ply) and not seen[item] then
                        result[#result + 1] = { item = item, category = category.name or "Other" }
                        seen[item] = true
                    end
                end
            end
        end
    end

    if not hasEntityMembers and istable(DarkRPEntities) then
        for _, item in pairs(DarkRPEntities) do
            if istable(item) and item.cmd and IsAllowedForJob(item, ply) and not seen[item] then
                result[#result + 1] = { item = item, category = item.category or "Other" }
                seen[item] = true
            end
        end
    end

    table.sort(result, function(a, b)
        if a.category ~= b.category then return a.category < b.category end
        return tostring(a.item.name or "") < tostring(b.item.name or "")
    end)
    return result
end

local function BuildEntities(parent)
    AddHeader(parent, "Entities", "DarkRP entities available to your current job. The server makes the final permission decision.")
    local scroll = NewScroll(parent)
    local entities = GetDarkRPEntities()

    if #entities == 0 then
        AddNotice(scroll, "No job entities available", "There are no DarkRP custom entities listed for your current job.")
        return
    end

    local category
    for _, entry in ipairs(entities) do
        if entry.category ~= category then
            category = entry.category
            AddLabel(scroll, category, "DermaDefaultBold", C.orange, 24)
        end
        BuildEntityCard(scroll, entry.item, category)
    end
end

local function BuildAdmin(parent)
    AddHeader(parent, "Admin", "Administrative tools are provided by the server's installed permission system.")

    local ply = LocalPlayer()
    if not IsAdmin(ply) then
        AddNotice(parent, "Access unavailable", "Your server account is not marked as an administrator.")
        return
    end

    local ulxAvailable = istable(ULib) or istable(xgui) or
        (concommand.GetTable and (concommand.GetTable().ulx ~= nil or concommand.GetTable().xgui ~= nil))

    local card = AddCard(parent, 104)
    local title = vgui.Create("DLabel", card)
    title:SetPos(14, 10)
    title:SetSize(440, 24)
    title:SetFont("DermaDefaultBold")
    title:SetTextColor(C.text)
    title:SetText("ULX Administration (XGUI)")

    local detail = vgui.Create("DLabel", card)
    detail:SetPos(14, 36)
    detail:SetSize(450, 46)
    detail:SetFont("DermaDefault")
    detail:SetTextColor(C.muted)
    detail:SetWrap(true)
    detail:SetText(ulxAvailable and "Open the existing ULX interface. ULX continues to enforce every command permission." or
        "ULX was not detected on this client. If it is installed server-side, try its menu command after joining.")

    local open = vgui.Create("DButton", card)
    open:SetSize(150, 30)
    open:SetPos(0, 34)
    card.PerformLayout = function(self, w, h)
        detail:SetWide(math.max(180, w - 180))
        open:SetPos(w - 164, 34)
    end
    open:SetText("Open ULX Menu")
    open:SetTextColor(C.text)
    open.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, self:IsHovered() and C.orange or Color(76, 76, 76))
    end
    open.DoClick = function()
        if not IsAdmin(LocalPlayer()) then return end
        MENU:Close()
        RunConsoleCommand("ulx", "menu")
    end
end

local BUILDERS = {
    props = BuildProps,
    jobs = BuildJobs,
    entities = BuildEntities,
    inventory = function(parent) AddNotice(parent, "Inventory", "Your personal inventory will be added in a later development phase.") end,
    loadout = function(parent) AddNotice(parent, "Loadout", "Your saved loadouts will be added in a later development phase.") end,
    casino = function(parent) AddNotice(parent, "Casino", "Casino features will be added in a later development phase.") end,
    misc = function(parent) AddNotice(parent, "Misc", "Additional server utilities will be added here.") end,
    admin = BuildAdmin
}

function MENU:Close()
    if IsValid(self.Frame) then self.Frame:Close() end
end

function MENU:SelectTab(tabID, userSelected)
    if not IsValid(self.Frame) or not BUILDERS[tabID] then return end
    if tabID == "admin" and not IsAdmin(LocalPlayer()) then return end

    self.CurrentTab = tabID
    if userSelected then
        self.LastTab = tabID
        cookie.Set("2007rp_last_menu_tab", tabID)
    end

    if IsValid(self.Content) then
        self.Content:Clear()
        self.PropItems = nil
        BUILDERS[tabID](self.Content)
    end

    for id, button in pairs(self.TabButtons) do
        if IsValid(button) then
            button:SetTextColor(id == tabID and C.orange or C.text)
        end
    end
end

function MENU:Open(source)
    if IsValid(self.Frame) then
        -- Pressing Q while an F4-opened window is visible must not make Q-release close it.
        if source == "f4" then self.OpenedByQ = false end
        self.Frame:MakePopup()
        return
    end

    local frame = vgui.Create("DFrame")
    self.Frame = frame
    frame:SetSize(math.min(math.max(ScrW() * 0.78, 760), 1180), math.min(math.max(ScrH() * 0.78, 560), 820))
    frame:Center()
    frame:SetTitle("2007RP")
    frame:SetDraggable(true)
    frame:ShowCloseButton(true)
    frame:SetSizable(true)
    frame:SetDeleteOnClose(true)
    frame:MakePopup()
    frame:SetKeyboardInputEnabled(true)
    frame.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, C.background)
    end

    frame.OnClose = function()
        if MENU.Frame == frame then
            MENU.Frame = nil
            MENU.Content = nil
            MENU.TabButtons = {}
            MENU.PropItems = nil
            MENU.OpenedByQ = false
        end
    end

    local sidebar = vgui.Create("DPanel", frame)
    sidebar:Dock(LEFT)
    sidebar:SetWide(164)
    sidebar:DockMargin(0, 0, 0, 0)
    sidebar.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, C.sidebar)
        surface.SetDrawColor(C.border)
        surface.DrawRect(w - 1, 0, 1, h)
    end

    local brand = vgui.Create("DLabel", sidebar)
    brand:Dock(TOP)
    brand:DockMargin(12, 12, 8, 14)
    brand:SetTall(28)
    brand:SetFont("DermaLarge")
    brand:SetTextColor(C.orange)
    brand:SetText("2007RP")

    local tabs = vgui.Create("DScrollPanel", sidebar)
    tabs:Dock(FILL)
    tabs:DockMargin(5, 0, 5, 8)
    self.TabButtons = {}

    local visibleTabs = table.Copy(TAB_DEFS)
    if IsAdmin(LocalPlayer()) then
        visibleTabs[#visibleTabs + 1] = { id = "admin", label = "Admin", icon = "icon16/shield.png" }
    end

    for _, tab in ipairs(visibleTabs) do
        local button = vgui.Create("DButton", tabs)
        button:Dock(TOP)
        button:DockMargin(2, 2, 2, 2)
        button:SetTall(34)
        button:SetText("  " .. tab.label)
        button:SetFont("DermaDefaultBold")
        button:SetTextColor(C.text)
        button:SetContentAlignment(4)
        button.Paint = function(self, w, h)
            local selected = MENU.CurrentTab == tab.id
            draw.RoundedBox(0, 0, 0, w, h, selected and Color(65, 48, 34) or
                (self:IsHovered() and C.panelHover or Color(29, 29, 29)))
            if selected then
                surface.SetDrawColor(C.orange)
                surface.DrawRect(0, 0, 3, h)
            end
        end
        button.DoClick = function()
            MENU:SelectTab(tab.id, true)
        end
        self.TabButtons[tab.id] = button
    end

    local content = vgui.Create("DPanel", frame)
    content:Dock(FILL)
    content:DockMargin(0, 0, 0, 0)
    content.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, C.background)
    end
    self.Content = content

    self.OpenedByQ = source == "q"

    local selected = self.LastTab
    if not BUILDERS[selected] or (selected == "admin" and not IsAdmin(LocalPlayer())) then
        selected = source == "f4" and "jobs" or "props"
    end
    -- Opening on a default tab is not a tab selection; persist only after a click.
    self:SelectTab(selected, false)
end

hook.Remove("PlayerBindPress", "2007RP_UnifiedMenu_Binds")
hook.Add("PlayerBindPress", "2007RP_UnifiedMenu_Binds", function(_, bind, pressed)
    bind = string.lower(bind or "")

    if bind == "+menu" then
        MENU.QHeld = pressed
        if pressed then
            if not IsValid(MENU.Frame) then MENU:Open("q") end
        elseif MENU.OpenedByQ then
            MENU:Close()
        end
        return true
    end

    if bind == "gm_showspare2" and pressed then
        if IsValid(MENU.Frame) then
            MENU:Close()
        else
            MENU:Open("f4")
        end
        return true
    end
end)

hook.Remove("ShutDown", "2007RP_UnifiedMenu_Cleanup")
hook.Add("ShutDown", "2007RP_UnifiedMenu_Cleanup", function()
    if IsValid(MENU.Frame) then MENU.Frame:Remove() end
end)

print("[2007RP] Unified Q/F4 menu loaded. Q opens Props; F4 opens Jobs.")
