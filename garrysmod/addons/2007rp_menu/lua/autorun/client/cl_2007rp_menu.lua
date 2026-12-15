-- 2007RP Unified Q / F4 Menu
-- Client-side first implementation slice: shared frame, tab navigation and key routing.
-- Install under garrysmod/addons/2007rp_menu/lua/autorun/client/cl_2007rp_menu.lua

if SERVER then return end

local MENU = {}
MENU.Frame = nil
MENU.LastTab = cookie.GetString("2007rp_last_menu_tab", "") or ""
MENU.OpenedByQ = false
MENU.QHeld = false
MENU.Tabs = {
    { id = "props", label = "Props" },
    { id = "jobs", label = "Jobs" },
    { id = "entities", label = "Entities" },
    { id = "inventory", label = "Inventory" },
    { id = "loadout", label = "Loadout" },
    { id = "casino", label = "Casino" },
    { id = "misc", label = "Misc" }
}

_G["2007RP_UnifiedMenu"] = MENU

local ORANGE = Color(220, 125, 45)
local PANEL = Color(35, 35, 35, 250)
local PANEL_DARK = Color(24, 24, 24, 255)
local TEXT = Color(225, 225, 225)
local MUTED = Color(155, 155, 155)

local function AddSectionLabel(parent, title, subtitle)
    local heading = vgui.Create("DLabel", parent)
    heading:Dock(TOP)
    heading:DockMargin(12, 12, 12, 2)
    heading:SetTall(25)
    heading:SetFont("DermaLarge")
    heading:SetTextColor(TEXT)
    heading:SetText(title)

    if subtitle and subtitle ~= "" then
        local description = vgui.Create("DLabel", parent)
        description:Dock(TOP)
        description:DockMargin(13, 0, 12, 8)
        description:SetTall(22)
        description:SetFont("DermaDefault")
        description:SetTextColor(MUTED)
        description:SetText(subtitle)
    end
end

local function AddPlaceholder(parent, title, detail)
    AddSectionLabel(parent, title, detail)

    local note = vgui.Create("DLabel", parent)
    note:Dock(TOP)
    note:DockMargin(14, 18, 14, 0)
    note:SetTall(24)
    note:SetFont("DermaDefaultBold")
    note:SetTextColor(MUTED)
    note:SetText("This section is not wired up yet.")
end

local function BuildProps(parent)
    AddSectionLabel(parent, "Props", "The approved stock prop categories will appear here.")

    local note = vgui.Create("DLabel", parent)
    note:Dock(TOP)
    note:DockMargin(14, 14, 14, 0)
    note:SetTall(42)
    note:SetWrap(true)
    note:SetAutoStretchVertical(true)
    note:SetTextColor(MUTED)
    note:SetText("The menu shell is in place. The next integration step is to connect the existing Garry's Mod prop browser while allowing only the nine categories in the 2007RP specification. Stock categories are deliberately not duplicated here.")
end

local function BuildJobs(parent)
    AddSectionLabel(parent, "Jobs", "Choose a role in the city.")

    if not DarkRP or not isfunction(DarkRP.getJobs) then
        AddPlaceholder(parent, "DarkRP unavailable", "The Jobs list requires DarkRP to be installed and loaded.")
        return
    end

    local jobs = DarkRP.getJobs() or {}
    local sorted = {}

    for _, job in pairs(jobs) do
        if istable(job) and job.name and job.command then
            sorted[#sorted + 1] = job
        end
    end

    table.sort(sorted, function(a, b)
        return string.lower(a.name) < string.lower(b.name)
    end)

    if #sorted == 0 then
        AddPlaceholder(parent, "No jobs found", "DarkRP returned no available job definitions.")
        return
    end

    for _, job in ipairs(sorted) do
        local card = vgui.Create("DPanel", parent)
        card:Dock(TOP)
        card:DockMargin(10, 4, 10, 4)
        card:SetTall(82)
        card.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, Color(42, 42, 42, 255))
            surface.SetDrawColor(job.color or Color(100, 100, 100))
            surface.DrawRect(0, 0, 4, h)
        end

        local name = vgui.Create("DLabel", card)
        name:SetPos(14, 8)
        name:SetSize(420, 22)
        name:SetFont("DermaDefaultBold")
        name:SetTextColor(TEXT)
        name:SetText(job.name)

        local details = vgui.Create("DLabel", card)
        details:SetPos(14, 31)
        details:SetSize(math.max(180, parent:GetWide() - 170), 40)
        details:SetWrap(true)
        details:SetAutoStretchVertical(false)
        details:SetFont("DermaDefault")
        details:SetTextColor(MUTED)

        local description = isstring(job.description) and job.description or ""
        local salary = tonumber(job.salary) or 0
        details:SetText(description .. (description ~= "" and "\n" or "") .. "Salary: $" .. string.Comma(salary))

        local become = vgui.Create("DButton", card)
        become:SetText("Become")
        become:SetSize(104, 30)
        become:SetPos(math.max(10, parent:GetWide() - 132), 25)
        become:SetTextColor(TEXT)
        become.Paint = function(self, w, h)
            draw.RoundedBox(0, 0, 0, w, h, self:IsHovered() and ORANGE or Color(75, 75, 75))
        end
        become.DoClick = function()
            if not IsValid(LocalPlayer()) then return end
            RunConsoleCommand("darkrp", "job", tostring(job.command))
        end
    end
end

local BUILDERS = {
    props = BuildProps,
    jobs = BuildJobs,
    entities = function(parent)
        AddPlaceholder(parent, "Entities", "Job-specific DarkRP entities will be connected here.")
    end,
    inventory = function(parent)
        AddPlaceholder(parent, "Inventory", "Coming soon.")
    end,
    loadout = function(parent)
        AddPlaceholder(parent, "Loadout", "Coming soon.")
    end,
    casino = function(parent)
        AddPlaceholder(parent, "Casino", "Coming soon.")
    end,
    misc = function(parent)
        AddPlaceholder(parent, "Misc", "Coming soon.")
    end
}

function MENU:Close()
    if IsValid(self.Frame) then
        self.Frame:Close()
    end
end

function MENU:SelectTab(tabID)
    if not IsValid(self.Frame) then return end
    if not BUILDERS[tabID] then return end

    self.LastTab = tabID
    cookie.Set("2007rp_last_menu_tab", tabID)

    if IsValid(self.Content) then
        self.Content:Clear()
        BUILDERS[tabID](self.Content)
    end

    for id, button in pairs(self.TabButtons or {}) do
        if IsValid(button) then
            button:SetTextColor(id == tabID and ORANGE or TEXT)
        end
    end
end

function MENU:Open(source)
    if IsValid(self.Frame) then
        if source == "q" then
            self.OpenedByQ = true
        elseif source == "f4" then
            self.OpenedByQ = false
        end
        self.Frame:MakePopup()
        return
    end

    local frame = vgui.Create("DFrame")
    self.Frame = frame
    frame:SetSize(math.min(ScrW() * 0.82, 1120), math.min(ScrH() * 0.82, 760))
    frame:Center()
    frame:SetTitle("2007RP")
    frame:SetDraggable(true)
    frame:ShowCloseButton(true)
    frame:SetSizable(true)
    frame:MakePopup()
    frame:SetKeyboardInputEnabled(true)
    frame:DockPadding(0, 0, 0, 0)
    frame.Paint = function(self, w, h)
        draw.RoundedBox(0, 0, 0, w, h, PANEL)
        draw.RoundedBox(0, 0, 0, w, 24, PANEL_DARK)
    end

    frame.OnClose = function()
        if MENU.Frame == frame then
            MENU.Frame = nil
            MENU.Content = nil
            MENU.TabButtons = nil
            MENU.OpenedByQ = false
            gui.EnableScreenClicker(false)
        end
    end

    frame.OnKeyCodePressed = function(_, key)
        if key == KEY_ESCAPE then
            MENU:Close()
        end
    end

    self.OpenedByQ = source == "q"

    local tabs = vgui.Create("DPanel", frame)
    tabs:Dock(TOP)
    tabs:SetTall(36)
    tabs:DockMargin(8, 30, 8, 0)
    tabs.Paint = function(_, w, h)
        draw.RoundedBox(0, 0, 0, w, h, PANEL_DARK)
    end

    self.TabButtons = {}
    for _, tab in ipairs(self.Tabs) do
        local button = vgui.Create("DButton", tabs)
        button:Dock(LEFT)
        button:DockMargin(2, 2, 2, 2)
        button:SetWide(104)
        button:SetText(tab.label)
        button:SetFont("DermaDefaultBold")
        button:SetTextColor(TEXT)
        button.Paint = function(selfButton, w, h)
            draw.RoundedBox(0, 0, 0, w, h, selfButton:IsHovered() and Color(58, 58, 58) or Color(38, 38, 38))
        end
        button.DoClick = function()
            MENU:SelectTab(tab.id)
        end
        self.TabButtons[tab.id] = button
    end

    local content = vgui.Create("DScrollPanel", frame)
    content:Dock(FILL)
    content:DockMargin(8, 8, 8, 8)
    self.Content = content

    local selected = self.LastTab
    if not BUILDERS[selected] then
        selected = source == "f4" and "jobs" or "props"
    end

    self:SelectTab(selected)
end

hook.Remove("PlayerBindPress", "2007RP_UnifiedMenu_Binds")
hook.Add("PlayerBindPress", "2007RP_UnifiedMenu_Binds", function(_, bind, pressed)
    bind = string.lower(bind or "")

    if bind == "+menu" then
        MENU.QHeld = pressed

        if pressed then
            if not IsValid(MENU.Frame) then
                MENU:Open("q")
            end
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
    if IsValid(MENU.Frame) then
        MENU.Frame:Remove()
    end
end)
