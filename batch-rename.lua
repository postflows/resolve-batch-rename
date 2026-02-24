-- ================================================
-- Batch Rename
-- Part of PostFlows toolkit for DaVinci Resolve
-- https://github.com/postflows
-- ================================================
-- Version: 4
-- Author: Sergey Knyazkov

resolve = Resolve()
local projectManager = resolve:GetProjectManager()
local project        = projectManager:GetCurrentProject()
local mediaPool      = project:GetMediaPool()

local DEBUG_MODE = false
function debugPrint(...) if DEBUG_MODE then print("[Debug]", ...) end end

-- ================================================
-- Styles
-- ================================================
local TEXT_COLOR    = "#ebebeb"
local BORDER_COLOR  = "#3a6ea5"
local PRIMARY_COLOR = "#c0c0c0"

local STYLE_BTN_PRIMARY = [[
    QPushButton {
        border: 1px solid #2C6E49; border-radius: 10px;
        background-color: #4C956C; color: #FFFFFF;
        min-height: 26px; max-height: 26px;
        font-size: 13px; font-weight: bold; padding: 0 12px;
    }
    QPushButton:hover   { background-color: #61B15A; }
    QPushButton:pressed { background-color: #76C893; }
]]
local STYLE_BTN_OP = [[
    QPushButton {
        border: 1px solid #3a6ea5; border-radius: 8px;
        background-color: #2a3f5f; color: #ebebeb;
        min-height: 24px; max-height: 24px;
        font-size: 12px; font-weight: bold; padding: 0 10px;
    }
    QPushButton:hover   { background-color: #3a5a8a; }
    QPushButton:checked { background-color: #3a6ea5; border: 1px solid #6aabff; color: #ffffff; }
]]
local STYLE_BTN_RESTORE = [[
    QPushButton {
        border: 1px solid #7a4a2a; border-radius: 8px;
        background-color: #7a3f1f; color: #ebebeb;
        min-height: 24px; max-height: 24px;
        font-size: 12px; font-weight: bold; padding: 0 10px;
    }
    QPushButton:hover   { background-color: #9a5a30; }
    QPushButton:pressed { background-color: #b07040; }
]]
local STYLE_BTN_MOVE = [[
    QPushButton {
        border: 1px solid #444; border-radius: 6px;
        background-color: #333; color: #ebebeb;
        min-height: 22px; max-height: 22px;
        min-width: 30px; max-width: 30px;
        font-size: 13px; font-weight: bold;
    }
    QPushButton:hover   { background-color: #555; }
    QPushButton:pressed { background-color: #666; }
]]
local STYLE_BTN_ICON = [[
    QPushButton {
        border: 1px solid #444; border-radius: 6px;
        background-color: #2a2a2a; color: #c0c0c0;
        min-height: 26px; max-height: 26px;
        min-width: 28px; max-width: 28px;
        font-size: 14px;
    }
    QPushButton:hover   { background-color: #3a3a3a; border-color: #3a6ea5; }
    QPushButton:pressed { background-color: #444; }
]]
local STYLE_CHECKBOX = [[
    QCheckBox { spacing: 8px; color: ]] .. TEXT_COLOR .. [[; font-size: 12px; }
    QCheckBox::indicator { width: 13px; height: 13px; border-radius: 3px; border: 2px solid ]] .. BORDER_COLOR .. [[; }
    QCheckBox::indicator:checked { background-color: ]] .. PRIMARY_COLOR .. [[; }
]]
local STYLE_COMBOBOX = [[
    QComboBox {
        border: 1px solid ]] .. BORDER_COLOR .. [[; border-radius: 5px;
        padding: 4px 8px; background-color: #2A2A2A; color: ]] .. TEXT_COLOR .. [[;
        min-height: 22px; max-height: 26px; font-size: 12px;
    }
]]
local STYLE_LABEL   = [[ QLabel { color: #c0c0c0; font-size: 12px; font-weight: bold; } ]]
local STYLE_STATUS  = [[ QLabel { color: #909090; font-size: 11px; padding: 2px 0; } ]]
local STYLE_SECTION = [[ QLabel { color: #aaaaaa; font-size: 11px; font-weight: bold; letter-spacing: 1px; } ]]
local STYLE_TREE    = [[
    QTreeWidget {
        background-color: #1e1e1e; alternate-background-color: #242424;
        color: #e0e0e0; font-size: 12px;
        border: 1px solid #3a3a3a; border-radius: 4px;
        selection-background-color: #3a6ea5; selection-color: #ffffff;
    }
    QTreeWidget::item { padding: 3px 2px; }
    QHeaderView::section {
        background-color: #2a2a2a; color: #c0c0c0;
        font-size: 11px; font-weight: bold;
        border: none; border-bottom: 1px solid #3a3a3a; padding: 4px 6px;
    }
]]
local STYLE_LINE_EDIT = [[
    QLineEdit {
        background-color: #2a2a2a; border: 1px solid #3a6ea5; border-radius: 4px;
        color: #ebebeb; font-size: 12px; padding: 3px 6px;
        min-height: 20px; max-height: 26px;
    }
]]

-- ================================================
-- Available metadata fields
-- ================================================
local ALL_META = {
    { label = "Clip Name",    prop = "Clip Name"       },
    { label = "File Name",    prop = "File Name"       },
    { label = "File Path",    prop = "File Path"       },
    { label = "Duration",     prop = "Duration"        },
    { label = "Type",         prop = "Type"            },
    { label = "Start TC",     prop = "Start TC"        },
    { label = "End TC",       prop = "End TC"          },
    { label = "FPS",          prop = "FPS"             },
    { label = "Resolution",   prop = "Resolution"      },
    { label = "Date Added",   prop = "Date Added"      },
    { label = "Date Created", prop = "Date Created"    },
    { label = "Date Modified",prop = "Date Modified"   },
    { label = "Reel Name",    prop = "Reel Name"       },
    { label = "Description",  prop = "Description"     },
    { label = "Camera #",     prop = "Camera #"        },
    { label = "Scene",        prop = "Scene"           },
    { label = "Take",         prop = "Take"            },
    { label = "Shot",         prop = "Shot"            },
    { label = "Angle",        prop = "Angle"           },
    { label = "Good Take",    prop = "Good Take"       },
}

-- Active column indices into ALL_META (column 0 = "#" always shown)
local activeColumns = { 1, 2 }  -- default: Clip Name, File Name

-- ================================================
-- State
-- ================================================
local stagingClips  = {}
local originalNames = {}
local activePanel   = nil

local BASE_HEIGHT      = 480
local PANEL_HEIGHT     = 135
local COLLAPSED_HEIGHT = BASE_HEIGHT

-- ================================================
-- UI
-- ================================================
local ui   = fu.UIManager
local disp = bmd.UIDispatcher(ui)
local WIN_W = 600

win = disp:AddWindow({
    ID = 'BRWin',
    WindowTitle = 'Batch Rename',
    MinimumSize = { WIN_W, COLLAPSED_HEIGHT },

    ui:VGroup{
        ID = 'root',
        Spacing = 6,
        Weight = 1,

        ui:HGroup{
            Weight = 0, Spacing = 8,
            ui:Label{ Text = "Apply to:", StyleSheet = STYLE_LABEL, Weight = 0 },
            ui:ComboBox{ ID = "ApplyTo", StyleSheet = STYLE_COMBOBOX, Weight = 1 },
            ui:CheckBox{ ID = "IncludeSubfolders", Text = "Subfolders", StyleSheet = STYLE_CHECKBOX, Weight = 0 },
            ui:CheckBox{ ID = "SkipTimelines",     Text = "Skip TLs",  StyleSheet = STYLE_CHECKBOX, Weight = 0 },
            ui:Button{ ID = "RefreshBtn", Text = "↺ Refresh", StyleSheet = STYLE_BTN_PRIMARY, Weight = 0 },
        },

        ui:HGroup{
            Weight = 0, Spacing = 8,
            ui:Label{ Text = "Sort by:", StyleSheet = STYLE_LABEL, Weight = 0 },
            ui:ComboBox{ ID = "SortBy",  StyleSheet = STYLE_COMBOBOX, Weight = 1 },
            ui:ComboBox{ ID = "SortDir", StyleSheet = STYLE_COMBOBOX, Weight = 0 },
            ui:Button{ ID = "SortApplyBtn", Text = "Apply Sort", StyleSheet = STYLE_BTN_PRIMARY, Weight = 0 },
            ui:Button{ ID = "ColumnsBtn",   Text = "⚙",  StyleSheet = STYLE_BTN_ICON,    Weight = 0 },
        },

        ui:Tree{
            ID = "ClipTree",
            Weight = 1,
            StyleSheet = STYLE_TREE,
            AlternatingRowColors = true,
            SelectionMode = "ExtendedSelection",
            RootIsDecorated = false,
            UniformRowHeights = true,
        },

        ui:HGroup{
            Weight = 0, Spacing = 6,
            ui:Button{ ID = "MoveUp",   Text = "↑", StyleSheet = STYLE_BTN_MOVE, Weight = 0 },
            ui:Button{ ID = "MoveDown", Text = "↓", StyleSheet = STYLE_BTN_MOVE, Weight = 0 },
            ui:Label{ ID = "ClipCount", Text = "0 clips", StyleSheet = STYLE_STATUS, Weight = 1 },
        },

        ui:Label{ Text = "", StyleSheet = "QLabel { border-top: 1px solid #333; max-height: 2px; }", Weight = 0 },

        ui:HGroup{
            Weight = 0, Spacing = 6,
            ui:Label{ Text = "RENAME:", StyleSheet = STYLE_SECTION, Weight = 0 },
            ui:Button{ ID = "BtnReplace", Text = "Replace",  StyleSheet = STYLE_BTN_OP,      Checkable = true, Weight = 1 },
            ui:Button{ ID = "BtnAdd",     Text = "Add Text", StyleSheet = STYLE_BTN_OP,      Checkable = true, Weight = 1 },
            ui:Button{ ID = "BtnRemove",  Text = "Remove",   StyleSheet = STYLE_BTN_OP,      Checkable = true, Weight = 1 },
            ui:Button{ ID = "BtnCustom",  Text = "Custom #", StyleSheet = STYLE_BTN_OP,      Checkable = true, Weight = 1 },
            ui:Label{ Text = " ", Weight = 0 },
            ui:Button{ ID = "BtnRestore", Text = "Restore",  StyleSheet = STYLE_BTN_RESTORE, Weight = 1 },
        },

        ui:Stack{
            ID = "PanelStack",
            Weight = 0,

            ui:VGroup{ ID = "PanelEmpty", Weight = 0 },

            ui:VGroup{ ID = "PanelReplace", Weight = 0, Spacing = 6,
                ui:HGroup{ Weight = 0, Spacing = 8,
                    ui:Label{ Text = "Find:",    StyleSheet = STYLE_LABEL, Weight = 0, MinimumSize = {55,0} },
                    ui:LineEdit{ ID = "ReplaceFind", StyleSheet = STYLE_LINE_EDIT, Weight = 1 },
                },
                ui:HGroup{ Weight = 0, Spacing = 8,
                    ui:Label{ Text = "Replace:", StyleSheet = STYLE_LABEL, Weight = 0, MinimumSize = {55,0} },
                    ui:LineEdit{ ID = "ReplaceWith", StyleSheet = STYLE_LINE_EDIT, Weight = 1 },
                },
                ui:HGroup{ Weight = 0, Spacing = 8,
                    ui:CheckBox{ ID = "ReplaceCaseSensitive", Text = "Case Sensitive", Checked = true, StyleSheet = STYLE_CHECKBOX, Weight = 1 },
                    ui:Button{   ID = "ReplaceApply", Text = "Apply", StyleSheet = STYLE_BTN_PRIMARY, Weight = 0 },
                },
            },

            ui:VGroup{ ID = "PanelAdd", Weight = 0, Spacing = 6,
                ui:HGroup{ Weight = 0, Spacing = 8,
                    ui:Label{ Text = "Text:",     StyleSheet = STYLE_LABEL, Weight = 0, MinimumSize = {55,0} },
                    ui:LineEdit{ ID = "AddText",  StyleSheet = STYLE_LINE_EDIT, Weight = 1 },
                    ui:Label{ Text = "Position:", StyleSheet = STYLE_LABEL, Weight = 0 },
                    ui:ComboBox{ ID = "AddPosition", StyleSheet = STYLE_COMBOBOX, Weight = 0 },
                },
                ui:HGroup{ Weight = 0, Spacing = 8,
                    ui:CheckBox{ ID = "AddDate",    Text = "Add Date", StyleSheet = STYLE_CHECKBOX, Weight = 0 },
                    ui:ComboBox{ ID = "DateFormat", StyleSheet = STYLE_COMBOBOX, Weight = 1 },
                    ui:Button{   ID = "AddApply",   Text = "Apply", StyleSheet = STYLE_BTN_PRIMARY, Weight = 0 },
                },
            },

            ui:VGroup{ ID = "PanelRemove", Weight = 0, Spacing = 6,
                ui:HGroup{ Weight = 0, Spacing = 8,
                    ui:Label{ Text = "Characters:", StyleSheet = STYLE_LABEL, Weight = 0, MinimumSize = {80,0} },
                    ui:LineEdit{ ID = "RemoveCount", StyleSheet = STYLE_LINE_EDIT, Weight = 0, MinimumSize = {60,0}, MaximumSize = {80,30} },
                    ui:Label{ Text = "From:", StyleSheet = STYLE_LABEL, Weight = 0 },
                    ui:ComboBox{ ID = "RemoveFrom",  StyleSheet = STYLE_COMBOBOX, Weight = 0 },
                    ui:HGap(0),
                    ui:Button{ ID = "RemoveApply", Text = "Apply", StyleSheet = STYLE_BTN_PRIMARY, Weight = 0 },
                },
            },

            ui:VGroup{ ID = "PanelCustom", Weight = 0, Spacing = 6,
                ui:HGroup{ Weight = 0, Spacing = 8,
                    ui:Label{ Text = "Name:",   StyleSheet = STYLE_LABEL, Weight = 0, MinimumSize = {45,0} },
                    ui:LineEdit{ ID = "CustomName",      StyleSheet = STYLE_LINE_EDIT, Text = "Custom_", Weight = 1 },
                    ui:Label{ Text = "From:",   StyleSheet = STYLE_LABEL, Weight = 0 },
                    ui:LineEdit{ ID = "CustomCountFrom", StyleSheet = STYLE_LINE_EDIT, Text = "1", Weight = 0, MinimumSize = {40,0}, MaximumSize = {50,30} },
                    ui:Label{ Text = "Digits:", StyleSheet = STYLE_LABEL, Weight = 0 },
                    ui:LineEdit{ ID = "CustomDigits",    StyleSheet = STYLE_LINE_EDIT, Text = "3", Weight = 0, MinimumSize = {40,0}, MaximumSize = {50,30} },
                    ui:Label{ Text = "Step:",   StyleSheet = STYLE_LABEL, Weight = 0 },
                    ui:LineEdit{ ID = "CustomStep",      StyleSheet = STYLE_LINE_EDIT, Text = "1", Weight = 0, MinimumSize = {40,0}, MaximumSize = {50,30} },
                },
                ui:HGroup{ Weight = 0, Spacing = 8,
                    ui:Label{ Text = "Position:", StyleSheet = STYLE_LABEL, Weight = 0 },
                    ui:CheckBox{ ID = "CustomAsPrefix", Text = "As prefix", StyleSheet = STYLE_CHECKBOX, Weight = 0 },
                    ui:CheckBox{ ID = "CustomAsSuffix", Text = "As suffix", StyleSheet = STYLE_CHECKBOX, Weight = 0 },
                    ui:HGap(0),
                    ui:Button{ ID = "CustomApply", Text = "Apply", StyleSheet = STYLE_BTN_PRIMARY, Weight = 0 },
                },
            },
        },

        ui:Label{ ID = "Status", Text = "Ready", StyleSheet = STYLE_STATUS, Alignment = { AlignLeft = true }, Weight = 0 },
    },
})

win:SetMinimumSize(WIN_W, COLLAPSED_HEIGHT)
win:Resize({ WIN_W, COLLAPSED_HEIGHT })
itm = win:GetItems()

-- ── Static ComboBox items ────────────────────────────
itm.ApplyTo:AddItems({ "Selected Clips/Timelines", "Current Bin", "All Clips in Media Pool" })
itm.SortDir:AddItems({ "A → Z", "Z → A" })
itm.AddPosition:AddItems({ "Before", "After" })
itm.RemoveFrom:AddItems({ "Start", "End" })
itm.DateFormat:AddItems({
    "YYYY-MM-DD (2025-03-04)",
    "MM/DD/YYYY (03/04/2025)",
    "DD-MM-YYYY (04-03-2025)",
    "Month DD, YYYY (March 04, 2025)",
})

-- ── SortBy: built from ALL_META ──────────────────────
for _, m in ipairs(ALL_META) do itm.SortBy:AddItem(m.label) end

itm.PanelStack.CurrentIndex = 0

-- ================================================
-- Column management
-- ================================================

function applyColumns()
    local headers = { "#" }
    for _, ci in ipairs(activeColumns) do
        table.insert(headers, ALL_META[ci].label)
    end
    itm.ClipTree.ColumnCount = #headers
    itm.ClipTree:SetHeaderLabels(headers)
    itm.ClipTree.ColumnWidth[0] = 36
    local colW = math.floor((WIN_W - 56) / math.max(#activeColumns, 1))
    for i = 1, #activeColumns do
        itm.ClipTree.ColumnWidth[i] = colW
    end
end

applyColumns()

-- ================================================
-- Core helpers
-- ================================================

function setStatus(msg) itm.Status.Text = msg end

function refreshTree()
    itm.ClipTree:Clear()
    for i, clip in ipairs(stagingClips) do
        local row = itm.ClipTree:NewItem()
        row.Text[0] = tostring(i)
        for ci, metaIdx in ipairs(activeColumns) do
            local ok, val = pcall(function()
                return tostring(clip:GetClipProperty(ALL_META[metaIdx].prop) or "")
            end)
            row.Text[ci] = ok and val or ""
        end
        itm.ClipTree:AddTopLevelItem(row)
    end
    itm.ClipCount.Text = #stagingClips .. " clip" .. (#stagingClips == 1 and "" or "s") .. " loaded"
end

function loadClips()
    stagingClips  = {}
    originalNames = {}
    local skipTL = itm.SkipTimelines.Checked
    local mode   = itm.ApplyTo.CurrentText

    local function collect(folder)
        if not folder or type(folder) ~= "userdata" then return end
        local clips = folder:GetClips()
        if clips then
            for _, clip in pairs(clips) do
                if type(clip) == "userdata" then
                    if not skipTL or clip:GetClipProperty("Type") ~= "Timeline" then
                        table.insert(stagingClips, clip)
                        originalNames[clip] = clip:GetClipProperty("Clip Name") or ""
                    end
                end
            end
        end
        if itm.IncludeSubfolders.Checked then
            local subs = folder:GetSubFolderList()
            if subs then
                for _, sub in pairs(subs) do collect(sub) end
            end
        end
    end

    if mode == "Selected Clips/Timelines" then
        local sel = mediaPool:GetSelectedClips()
        if sel then
            for _, clip in pairs(sel) do
                if type(clip) == "userdata" then
                    if not skipTL or clip:GetClipProperty("Type") ~= "Timeline" then
                        table.insert(stagingClips, clip)
                        originalNames[clip] = clip:GetClipProperty("Clip Name") or ""
                    end
                end
            end
        end
    elseif mode == "Current Bin" then
        collect(mediaPool:GetCurrentFolder())
    else
        collect(mediaPool:GetRootFolder())
    end

    applySortToStaging()
    refreshTree()
    setStatus(#stagingClips .. " clips loaded")
end

-- Parse Resolve date string "Thu Feb 5 2026 21:04:47" -> sortable number (Unix-like)
-- Returns nil if the string doesn't match the expected format.
local MONTH_NUM = {
    Jan=1, Feb=2, Mar=3, Apr=4,  May=5,  Jun=6,
    Jul=7, Aug=8, Sep=9, Oct=10, Nov=11, Dec=12,
}
function parseDateKey(s)
    -- Normalise double spaces (Date Modified uses "Jun  3" for single-digit days)
    local n = s:gsub("%s+", " ")

    -- Format 1: "Sat Nov 2 2024 13:58:11"  (Date Added, Date Created)
    local mon, day, year, h, m, sec =
        n:match("^%a+ (%a+) (%d+) (%d%d%d%d) (%d+):(%d+):(%d+)")

    if not mon then
        -- Format 2: "Fri Jun 3 18:52:23 2022"  (Date Modified)
        mon, day, h, m, sec, year =
            n:match("^%a+ (%a+) (%d+) (%d+):(%d+):(%d+) (%d%d%d%d)")
    end

    if not mon then return nil end
    local mn = MONTH_NUM[mon]
    if not mn then return nil end
    return tonumber(string.format("%04d%02d%02d%02d%02d%02d",
        year, mn, day, h, m, sec))
end

local DATE_PROPS = { ["Date Added"] = true, ["Date Created"] = true, ["Date Modified"] = true }

function applySortToStaging()
    local byLabel = itm.SortBy.CurrentText
    local asc     = (itm.SortDir.CurrentText == "A → Z")

    -- Find the property for the selected sort label
    local prop = "Clip Name"
    for _, m in ipairs(ALL_META) do
        if m.label == byLabel then prop = m.prop; break end
    end

    local isDate = DATE_PROPS[prop] == true

    debugPrint("Sort by: " .. prop .. " asc=" .. tostring(asc) .. " isDate=" .. tostring(isDate))

    -- Pre-compute sort keys safely outside the comparator.
    -- For date fields: numeric key (or 0 on parse failure).
    -- For other fields: lowercase string.
    local keys = {}
    for i, clip in ipairs(stagingClips) do
        local ok, raw = pcall(function()
            return tostring(clip:GetClipProperty(prop) or "")
        end)
        raw = ok and raw or ""
        if isDate then
            keys[i] = parseDateKey(raw) or 0
        else
            keys[i] = raw:lower()
        end
        debugPrint("  [" .. i .. "] key=" .. tostring(keys[i]))
    end

    -- Sort an index array (keeps comparator simple and type-safe)
    local order = {}
    for i = 1, #stagingClips do order[i] = i end

    table.sort(order, function(a, b)
        local ka, kb = keys[a], keys[b]
        if ka == kb then return a < b end      -- stable tie-break
        if asc then return ka < kb else return ka > kb end
    end)

    -- Rebuild stagingClips in-place
    local sorted = {}
    for _, i in ipairs(order) do sorted[#sorted + 1] = stagingClips[i] end
    for i = 1, #sorted do stagingClips[i] = sorted[i] end
    for i = #sorted + 1, #stagingClips do stagingClips[i] = nil end
end

function renameItem(clip, newName)
    if clip:GetClipProperty("Type") == "Timeline" then
        for i = 1, project:GetTimelineCount() do
            local tl = project:GetTimelineByIndex(i)
            if tl:GetName() == clip:GetClipProperty("Clip Name") then
                tl:SetName(newName); break
            end
        end
    else
        clip:SetClipProperty("Clip Name", newName)
    end
end

function getSelectedIndices()
    local indices = {}
    for i = 0, itm.ClipTree:TopLevelItemCount() - 1 do
        local item = itm.ClipTree:TopLevelItem(i)
        if item and item.Selected then table.insert(indices, i + 1) end
    end
    return indices
end

function getSelectedIndex()
    return getSelectedIndices()[1]
end

-- ================================================
-- Columns settings window
-- ================================================
function openColumnsWindow()
    -- Build active set for quick lookup
    local activeSet = {}
    for _, ci in ipairs(activeColumns) do activeSet[ci] = true end

    local cw = disp:AddWindow({
        ID = "ColWin",
        WindowTitle = "Configure Columns",
        MinimumSize = { 300, 460 },

        ui:VGroup{
            Spacing = 8,
            ui:Label{
                Text = "Select which metadata fields to show as columns.\nClick a row to toggle it on/off.",
                StyleSheet = STYLE_STATUS,
                Weight = 0,
            },
            ui:Tree{
                ID = "ColTree",
                Weight = 1,
                StyleSheet = STYLE_TREE,
                RootIsDecorated = false,
                UniformRowHeights = true,
                SelectionMode = "NoSelection",
            },
            ui:HGroup{
                Weight = 0, Spacing = 8,
                ui:Button{ ID = "ColOK",     Text = "Apply",  StyleSheet = STYLE_BTN_PRIMARY, Weight = 1 },
                ui:Button{ ID = "ColCancel", Text = "Cancel", StyleSheet = STYLE_BTN_RESTORE, Weight = 1 },
            },
        },
    })

    local cItm = cw:GetItems()
    cItm.ColTree.ColumnCount = 2
    cItm.ColTree:SetHeaderLabels({ "✓", "Field" })
    cItm.ColTree.ColumnWidth[0] = 32
    cItm.ColTree.ColumnWidth[1] = 220

    for i, m in ipairs(ALL_META) do
        local row = cItm.ColTree:NewItem()
        row.Text[0] = activeSet[i] and "✓" or ""
        row.Text[1] = m.label
        cItm.ColTree:AddTopLevelItem(row)
    end

    function cw.On.ColTree.ItemClicked(ev)
        if ev.item then
            ev.item.Text[0] = (ev.item.Text[0] == "✓") and "" or "✓"
        end
    end

    function cw.On.ColOK.Clicked(ev)
        local newCols = {}
        for i = 0, cItm.ColTree:TopLevelItemCount() - 1 do
            local row = cItm.ColTree:TopLevelItem(i)
            if row and row.Text[0] == "✓" then
                table.insert(newCols, i + 1)
            end
        end
        if #newCols == 0 then newCols = { 1 } end
        activeColumns = newCols
        applyColumns()
        refreshTree()
        disp:ExitLoop()
    end

    function cw.On.ColCancel.Clicked(ev) disp:ExitLoop() end
    function cw.On.ColWin.Close(ev)      disp:ExitLoop() end

    cw:Show()
    disp:RunLoop()
    cw:Hide()
end

-- ================================================
-- Toggle expandable panel
-- ================================================
function togglePanel(panelIndex, btnId)
    local buttons = { "BtnReplace", "BtnAdd", "BtnRemove", "BtnCustom" }
    if activePanel == btnId then
        activePanel = nil
        itm.PanelStack.CurrentIndex = 0
        win:Resize({ WIN_W, COLLAPSED_HEIGHT })
    else
        activePanel = btnId
        itm.PanelStack.CurrentIndex = panelIndex
        win:Resize({ WIN_W, COLLAPSED_HEIGHT + PANEL_HEIGHT })
    end
    for _, id in ipairs(buttons) do itm[id].Checked = (id == activePanel) end
end

-- ================================================
-- Event handlers
-- ================================================

function win.On.RefreshBtn.Clicked(ev)  loadClips() end
function win.On.ColumnsBtn.Clicked(ev)  openColumnsWindow() end

function win.On.SortApplyBtn.Clicked(ev)
    if #stagingClips == 0 then setStatus("No clips loaded"); return end
    applySortToStaging()
    refreshTree()
    setStatus("Sorted by " .. itm.SortBy.CurrentText .. " (" .. itm.SortDir.CurrentText .. ")")
end

function win.On.MoveUp.Clicked(ev)
    local indices = getSelectedIndices()
    if #indices == 0 or indices[1] <= 1 then return end
    for _, idx in ipairs(indices) do
        stagingClips[idx], stagingClips[idx-1] = stagingClips[idx-1], stagingClips[idx]
    end
    refreshTree()
    for _, idx in ipairs(indices) do
        local item = itm.ClipTree:TopLevelItem(idx - 2)
        if item then item.Selected = true end
    end
end

function win.On.MoveDown.Clicked(ev)
    local indices = getSelectedIndices()
    if #indices == 0 or indices[#indices] >= #stagingClips then return end
    for i = #indices, 1, -1 do
        local idx = indices[i]
        stagingClips[idx], stagingClips[idx+1] = stagingClips[idx+1], stagingClips[idx]
    end
    refreshTree()
    for _, idx in ipairs(indices) do
        local item = itm.ClipTree:TopLevelItem(idx)
        if item then item.Selected = true end
    end
end

function win.On.BtnReplace.Clicked(ev) togglePanel(1, "BtnReplace") end
function win.On.BtnAdd.Clicked(ev)     togglePanel(2, "BtnAdd")     end
function win.On.BtnRemove.Clicked(ev)  togglePanel(3, "BtnRemove")  end
function win.On.BtnCustom.Clicked(ev)  togglePanel(4, "BtnCustom")  end

function win.On.BtnRestore.Clicked(ev)
    if #stagingClips == 0 then setStatus("No clips loaded"); return end
    local count = 0
    for _, clip in ipairs(stagingClips) do
        local orig = clip:GetClipProperty("Type") == "Timeline"
            and (originalNames[clip] or clip:GetClipProperty("Clip Name"))
            or  clip:GetClipProperty("File Name")
        if orig and orig ~= "" then renameItem(clip, orig); count = count + 1 end
    end
    refreshTree()
    setStatus("Restored " .. count .. " clips to original names")
end

function win.On.ReplaceApply.Clicked(ev)
    if #stagingClips == 0 then setStatus("No clips loaded"); return end
    local find = itm.ReplaceFind.Text
    local repl = itm.ReplaceWith.Text
    local cs   = itm.ReplaceCaseSensitive.Checked
    local count = 0
    for _, clip in ipairs(stagingClips) do
        local old = clip:GetClipProperty("Clip Name")
        local new
        if cs then
            new = old:gsub(find, repl)
        else
            local lOld, lFind = old:lower(), find:lower()
            local pos, res = 1, ""
            while pos <= #old do
                local s = lOld:find(lFind, pos, true)
                if s then res = res .. old:sub(pos, s-1) .. repl; pos = s + #lFind
                else res = res .. old:sub(pos); break end
            end
            new = (res ~= "") and res or old
        end
        if new ~= old then renameItem(clip, new); count = count + 1 end
    end
    refreshTree()
    setStatus(count > 0 and ("Replaced in " .. count .. " clips") or "No matches found")
end

function win.On.AddApply.Clicked(ev)
    if #stagingClips == 0 then setStatus("No clips loaded"); return end
    local text    = itm.AddText.Text
    local pos     = itm.AddPosition.CurrentText
    local addDate = itm.AddDate.Checked
    local dateStr = ""
    if addDate then
        local fmt = itm.DateFormat.CurrentText
        if fmt:find("YYYY%-MM%-DD") then     dateStr = os.date("%Y-%m-%d")
        elseif fmt:find("MM/DD/YYYY") then   dateStr = os.date("%m/%d/%Y")
        elseif fmt:find("DD%-MM%-YYYY") then dateStr = os.date("%d-%m-%Y")
        else                                  dateStr = os.date("%B %d, %Y") end
    end
    local extra = (text ~= "" and dateStr ~= "") and (text .. "_" .. dateStr)
               or (text ~= "" and text)
               or (dateStr ~= "" and dateStr)
               or nil
    if not extra then setStatus("Nothing to add"); return end
    local count = 0
    for _, clip in ipairs(stagingClips) do
        local old = clip:GetClipProperty("Clip Name")
        local new = pos == "Before" and (extra .. "_" .. old) or (old .. "_" .. extra)
        renameItem(clip, new); count = count + 1
    end
    refreshTree()
    setStatus("Added text to " .. count .. " clips")
end

function win.On.RemoveApply.Clicked(ev)
    if #stagingClips == 0 then setStatus("No clips loaded"); return end
    local n    = tonumber(itm.RemoveCount.Text) or 0
    local from = itm.RemoveFrom.CurrentText
    local count = 0
    for _, clip in ipairs(stagingClips) do
        local old = clip:GetClipProperty("Clip Name")
        if n > 0 and n <= #old then
            local new = from == "Start" and old:sub(n+1) or old:sub(1, -n-1)
            renameItem(clip, new); count = count + 1
        end
    end
    refreshTree()
    setStatus("Removed characters from " .. count .. " clips")
end

function win.On.CustomApply.Clicked(ev)
    if #stagingClips == 0 then setStatus("No clips loaded"); return end
    local name     = itm.CustomName.Text ~= "" and itm.CustomName.Text or "Custom_"
    local startNum = tonumber(itm.CustomCountFrom.Text) or 1
    local digits   = tonumber(itm.CustomDigits.Text) or 3
    local step     = tonumber(itm.CustomStep.Text) or 1
    local asPrefix = itm.CustomAsPrefix.Checked
    local asSuffix = itm.CustomAsSuffix.Checked
    local fmt      = "%0" .. digits .. "d"
    for i, clip in ipairs(stagingClips) do
        local numStr = string.format(fmt, startNum + (i-1) * step)
        local old    = originalNames[clip] or clip:GetClipProperty("Clip Name")
        local new
        if not asPrefix and not asSuffix then new = name .. numStr
        elseif asSuffix then new = old .. "_" .. name .. numStr
        else new = name .. numStr .. "_" .. old end
        renameItem(clip, new)
    end
    refreshTree()
    setStatus("Renamed " .. #stagingClips .. " clips with custom format")
end

function win.On.BRWin.Close(ev) disp:ExitLoop() end

-- ================================================
-- Init
-- ================================================
loadClips()
win:Show()
disp:RunLoop()
win:Hide()
