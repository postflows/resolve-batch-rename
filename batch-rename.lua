-- ================================================
-- Batch Rename
-- Part of PostFlows toolkit for DaVinci Resolve
-- https://github.com/postflows
-- ================================================

-- Batch Renamer for DaVinci Resolve
-- Version: 2
-- Author: Sergey Knyazkov
-- Description: A tool for batch renaming clips and timelines in DaVinci Resolve Media Pool.
-- Based on the Batch Rename script for Premiere Pro by editingtools.io.
-- Features:
-- - Replace text in clip/timeline names
-- - Add text (prefix/suffix) with optional date
-- - Remove characters from start/end
-- - Restore original names from file names
-- - Settings for target clips/timelines
-- - Custom format with sequential numbering:
--   - If neither "As prefix" nor "As suffix" is checked, rename clips/timelines completely with custom name and sequential number.
--   - If "As prefix" or "As suffix" is checked, add custom name and number as prefix or suffix to original clip/timeline name, separated by "_".
-- - Option to skip timelines in renaming process

-- Resolve API Initialization
resolve = Resolve()
local projectManager = resolve:GetProjectManager()
local project = projectManager:GetCurrentProject()
local mediaPool = project:GetMediaPool()

-- Debug Mode (set to true for troubleshooting)
local DEBUG_MODE = false

-- Prints debug messages if DEBUG_MODE is enabled
function debugPrint(...)
    if DEBUG_MODE then
        print("[Debug]", ...)
    end
end

local PRIMARY_COLOR = "#c0c0c0"
local BORDER_COLOR = "#3a6ea5"
local TEXT_COLOR = "#ebebeb"

local PRIMARY_ACTION_BUTTON_STYLE = [[
    QPushButton {
        border: 1px solid #2C6E49;
        max-height: 35px;
        border-radius: 14px;
        background-color: #4C956C;
        color: #FFFFFF;
        min-height: 30px;
        font-size: 16px;
        font-weight: bold;
    }
    QPushButton:hover {
        border: 1px solid ]] .. PRIMARY_COLOR .. [[;
        background-color: #61B15A;
    }
    QPushButton:pressed {
        border: 2px solid ]] .. PRIMARY_COLOR .. [[;
        background-color: #76C893;
    }
]]
local SEC_ACTION_BUTTON_STYLE = [[
    QPushButton {
        border: 1px solid #2C6E49;
        max-height: 55px;
        border-radius: 24px;
        background-color: #4C956C;
        color: #FFFFFF;
        min-height: 30px;
        font-size: 16px;
        font-weight: bold;
    }
    QPushButton:hover {
        border: 1px solid ]] .. PRIMARY_COLOR .. [[;
        background-color: #61B15A;
    }
    QPushButton:pressed {
        border: 2px solid ]] .. PRIMARY_COLOR .. [[;
        background-color: #76C893;
    }
]]
local CHECKBOX_STYLE = [[
    QCheckBox {
        spacing: 12px;
        color: ]] .. TEXT_COLOR .. [[;
        font-size: 14px;
    }
    QCheckBox::indicator {
        width: 15px;
        height: 15px;
        border-radius: 4px;
        border: 2px solid ]] .. BORDER_COLOR .. [[;
    }
    QCheckBox::indicator:checked {
        background-color: ]] .. PRIMARY_COLOR .. [[;
    }
]]

local COMBOBOX_STYLE = [[
    QComboBox {
        border: 1px solid ]] .. BORDER_COLOR .. [[;
        border-radius: 5px;
        padding: 8px;
        background-color: #2A2A2A;
        color: ]] .. TEXT_COLOR .. [[;
        min-height: 20px;
        max-height: 30px;
    }
]]

local STATUS_LABEL_STYLE = [[
    QLabel {
        color: #c0c0c0;
        font-size: 13px;
        font-weight: bold;
        padding: 5px 0;
    }
]]

local L_LABEL_STYLE = [[
    QLabel {
        color: #c0c0c0;
        font-size: 14px;
        font-weight: bold;
        padding: 5px 0;
        min-height: 20px;
        max-height: 30px;
    }
]]

local L2_LABEL_STYLE = [[
    QLabel {
        color: #c0c0c0;
        font-size: 12px;
        font-weight: bold;
        padding: 5px 0;
    }
]]

local T_LABEL_STYLE = [[
    QLabel {
        color: #c0c0c0;
        font-size: 16px;
        font-weight: bold;
        padding: 5px 0;
    }
]]

-- Creates the main UI window
local ui = fu.UIManager
local disp = bmd.UIDispatcher(ui)

local width, height = 475, 350

win = disp:AddWindow({
    ID = 'BatchRenameWin',
    WindowTitle = 'Batch Rename',
    MinimumSize = {width, height},

    ui:VGroup{
        ID = 'root',
        Weight = 1.0,
        ui:TabBar{ Weight = 0.0, ID = "Tabs" },
        ui:Stack{
            ID = "Stack",
            Weight = 1.0,
            ui:VGroup{
                ID = "ReplaceTab",
                Weight = 1.0,
                Spacing = 10,
                ui:Label{ Text = "Find and replace parts of a clip/timeline name", StyleSheet = T_LABEL_STYLE, Alignment = { AlignLeft = true }, Weight = 0.1 },
                ui:HGroup{
                    Weight = 0.5,
                    Spacing = 10,
                    ui:Label{ Text = "Find:", StyleSheet = L_LABEL_STYLE, Weight = 0.3 },
                    ui:LineEdit{ ID = "ReplaceFind", Weight = 1.0 },
                },
                ui:HGroup{
                    Weight = 0.5,
                    Spacing = 10,
                    ui:Label{ Text = "Replace:", StyleSheet = L_LABEL_STYLE, Weight = 0.3 },
                    ui:LineEdit{ ID = "ReplaceWith", Weight = 1.0 },
                },
                ui:CheckBox{ ID = "ReplaceCaseSensitive", Text = "Case Sensitive", Checked = true, StyleSheet = CHECKBOX_STYLE },
                ui:Button{ ID = "ReplaceApply", Text = "Apply", StyleSheet = PRIMARY_ACTION_BUTTON_STYLE, Alignment = { AlignHCenter = true } },
            },
            ui:VGroup{
                ID = "AddTab",
                Weight = 1.0,
                Spacing = 10,
                ui:Label{ Text = "Use this function to add text to clip/timeline names", StyleSheet = T_LABEL_STYLE, Alignment = { AlignLeft = true }, Weight = 0.1 },
                ui:HGroup{
                    Weight = 0.5,
                    Spacing = 10,
                    ui:Label{ Text = "Text:", StyleSheet = L_LABEL_STYLE, Weight = 0.3},
                    ui:LineEdit{ ID = "AddText", Weight = 1.0 },
                },
                ui:HGroup{
                    Weight = 0.5,
                    Spacing = 10,
                    ui:Label{ Text = "Position:", StyleSheet = L_LABEL_STYLE, Weight = 0.3},
                    ui:ComboBox{ ID = "AddPosition", StyleSheet = COMBOBOX_STYLE, Weight = 1.0 },
                },
                ui:HGroup{
                    Weight = 0.5,
                    Spacing = 10,
                    ui:CheckBox{ ID = "AddDate", Text = "Add Date", Alignment = { AlignHCenter = true }, StyleSheet = CHECKBOX_STYLE },  
                    ui:ComboBox{ ID = "DateFormat", StyleSheet = COMBOBOX_STYLE, Weight = 1.0 },
                },
                ui:Button{ ID = "AddApply", Text = "Apply", StyleSheet = PRIMARY_ACTION_BUTTON_STYLE, Alignment = { AlignHCenter = true } },
            },
            ui:VGroup{
                ID = "RemoveTab",
                Weight = 1.0,
                Spacing = 10,
                ui:Label{ Text = "Use this function to remove text from clip/timeline names", StyleSheet = T_LABEL_STYLE, Alignment = { AlignLeft = true }, Weight = 0.1 },
                ui:HGroup{
                    Weight = 0.5,
                    Spacing = 10,
                    ui:Label{ Text = "Characters:", StyleSheet = L_LABEL_STYLE, Weight = 0.3},
                    ui:LineEdit{ ID = "RemoveCount", Weight = 1.0 },
                },
                ui:HGroup{
                    Weight = 0.5,
                    Spacing = 10,
                    ui:Label{ Text = "From:", StyleSheet = L_LABEL_STYLE, Weight = 0.3},
                    ui:ComboBox{ ID = "RemoveFrom", StyleSheet = COMBOBOX_STYLE, Weight = 1.0 },
                },
                ui.VGap(45),
                ui:Button{ ID = "RemoveApply", Text = "Apply", StyleSheet = PRIMARY_ACTION_BUTTON_STYLE, Alignment = { AlignHCenter = true } },
            },
            ui:VGroup{
                ID = "CustomTab",
                Weight = 1.0,
                Spacing = 10,
                ui:Label{ Text = "Use this option to create custom clip/timeline names", StyleSheet = T_LABEL_STYLE, Alignment = { AlignLeft = true }, Weight = 0.1 },
                ui:HGroup{
                    Weight = 0.5,
                    Spacing = 10,
                    ui:Label{ Text = "Name:", StyleSheet = L2_LABEL_STYLE, Weight = 0.3},
                    ui:LineEdit{ ID = "CustomName", Weight = 1.0, Text = "Custom_" },
                },
                ui:HGroup{
                    Weight = 0.5,
                    Spacing = 10,
                    ui:Label{ Text = "Count from:", StyleSheet = L2_LABEL_STYLE, Weight = 0.3},
                    ui:LineEdit{ ID = "CustomCountFrom", Weight = 1.0, Text = "1" },
                },
                ui:HGroup{
                    Weight = 0.5,
                    Spacing = 10,
                    ui:Label{ Text = "Digits:", StyleSheet = L2_LABEL_STYLE, Weight = 0.3},
                    ui:LineEdit{ ID = "CustomDigits", Weight = 1.0, Text = "3" },
                },
                ui:HGroup{
                    Weight = 0.5,
                    Spacing = 10,
                    ui:Label{ Text = "Step:", StyleSheet = L2_LABEL_STYLE, Weight = 0.3},
                    ui:LineEdit{ ID = "CustomStep", Weight = 1.0, Text = "1" },
                },
                ui:HGroup{
                    Weight = 0.5,
                    Spacing = 10,
                    ui:Label{ Text = "Position:", StyleSheet = L2_LABEL_STYLE, Weight = 0.6},
                    ui:CheckBox{ ID = "CustomAsPrefix", Text = "As prefix", StyleSheet = CHECKBOX_STYLE },
                    ui:CheckBox{ ID = "CustomAsSuffix", Text = "As suffix", StyleSheet = CHECKBOX_STYLE },
                },
                ui:Button{ ID = "CustomApply", Text = "Rename selected clips/timelines", StyleSheet = PRIMARY_ACTION_BUTTON_STYLE, Alignment = { AlignHCenter = true } },
            },
            ui:VGroup{
                ID = "RestoreTab",
                Weight = 1.0,
                Spacing = 10,
                ui:Label{ Text = "Use this option to restore original filenames.\n This option does not work for timelines", StyleSheet = T_LABEL_STYLE, Alignment = { AlignCenter = true }, Weight = 0.1 },
                ui.VGap(30),
                ui:Button{ ID = "RestoreApply", Text = "Restore", StyleSheet = SEC_ACTION_BUTTON_STYLE, Alignment = { AlignHCenter = true } },
                ui.VGap(20),
            },
            ui:VGroup{
                ID = "SettingsTab",
                Weight = 1.0,
                Spacing = 5,
                ui:Label{ Text = "Adjust renaming settings to specify the scope of clips/timelines\n(selected, current bin, or all clips/timelines)", StyleSheet = T_LABEL_STYLE, Alignment = { AlignLeft = true }, Weight = 0.1 },
                ui.VGap(25),
                ui:HGroup{
                    Weight = 0.5,
                    Spacing = 10,
                    ui:Label{ Text = "Apply To:", StyleSheet = L_LABEL_STYLE, Weight = 0.3},
                    ui:ComboBox{ ID = "ApplyTo", StyleSheet = COMBOBOX_STYLE, Weight = 0.5 },
                },
                ui:HGroup{
                    Weight = 0.5,
                    Spacing = 5,
                    ui:Label{ Text = " ", Weight = 2},
                    ui:CheckBox{ ID = "IncludeSubfolders", Text = "Include Subfolders", Alignment = { AlignRight = true }, StyleSheet = CHECKBOX_STYLE},
                },
                ui:HGroup{
                    Weight = 0.5,
                    Spacing = 5,
                    ui:Label{ Text = " ", Weight = 2},
                    ui:CheckBox{ ID = "SkipTimelines", Text = "Skip Timelines", Alignment = { AlignRight = true }, StyleSheet = CHECKBOX_STYLE},
                },
                ui.VGap(45),
            },
        },
        ui:Label{ ID = "Status", StyleSheet = STATUS_LABEL_STYLE, Alignment = { AlignCenter = true }, Weight = 0.1 },
    },
})

-- Sets the minimum size and resizes the window
win:SetMinimumSize(width, height)
win:Resize({width, height})

-- Initializes UI items
itm = win:GetItems()
itm.Tabs:AddTab("Replace")
itm.Tabs:AddTab("Add Text")
itm.Tabs:AddTab("Remove")
itm.Tabs:AddTab("Custom")
itm.Tabs:AddTab("Restore")
itm.Tabs:AddTab("Settings")
itm.Stack.CurrentIndex = 0

-- Populates ComboBox items
itm.AddPosition:AddItems({"Before", "After"})
itm.RemoveFrom:AddItems({"Start", "End"})
itm.ApplyTo:AddItems({"Selected Clips/Timelines", "Current Bin", "All Clips/Timelines in Media Pool"})
itm.ApplyTo.CurrentIndex = 0
itm.DateFormat:AddItems({
    "YYYY-MM-DD (2025-03-04)",
    "MM/DD/YYYY (03/04/2025)",
    "DD-MM-YYYY (04-03-2025)",
    "Month DD, YYYY (March 04, 2025)"
})
itm.DateFormat.CurrentIndex = 0

-- Counts the number of elements in a table
function tableSize(tbl)
    local count = 0
    for _ in pairs(tbl) do count = count + 1 end
    return count
end
local originalNames = {}

-- Retrieves all clips and timelines from a folder
function getAllClips(folder)
    if not folder or type(folder) ~= "userdata" then
        return {}
    end
    local clips = folder:GetClips()
    local subfolders = folder:GetSubFolderList()
    local result = {}
    for _, clip in pairs(clips) do
        if type(clip) == "userdata" then
            table.insert(result, clip)
            originalNames[clip] = clip:GetClipProperty("Clip Name") or ""
        end
    end
    if itm.IncludeSubfolders.Checked then
        for _, subfolder in pairs(subfolders) do
            local subClips = getAllClips(subfolder)
            for _, clip in pairs(subClips) do
                table.insert(result, clip)
                originalNames[clip] = clip:GetClipProperty("Clip Name") or ""
            end
        end
    end
    table.sort(result, function(a, b)
        local nameA = originalNames[a] or ""
        local nameB = originalNames[b] or ""
        return nameA:lower() < nameB:lower()
    end)
    return result
end

-- Gets the target clips or timelines based on settings
function getTargetClips()
    local mode = itm.ApplyTo.CurrentText
    local clips = {}
    if mode == "Selected Clips/Timelines" then
        clips = mediaPool:GetSelectedClips()
        if not clips then
            itm.Status.Text = "No clips or timelines available"
            return {}
        end
    elseif mode == "Current Bin" then
        local folder = mediaPool:GetCurrentFolder()
        if not folder or type(folder) ~= "userdata" then
            itm.Status.Text = "No current bin available. Please select a bin in the Media Pool."
            return {}
        end
        clips = getAllClips(folder)
    elseif mode == "All Clips/Timelines in Media Pool" then
        local rootFolder = mediaPool:GetRootFolder()
        if not rootFolder or type(rootFolder) ~= "userdata" then
            itm.Status.Text = "No media pool available. Please ensure clips or timelines are loaded."
            return {}
        end
        clips = getAllClips(rootFolder)
    end
    local result = {}
    local skipTimelines = itm.SkipTimelines.Checked
    for _, clip in pairs(clips) do
        if type(clip) == "userdata" then
            if not skipTimelines or clip:GetClipProperty("Type") ~= "Timeline" then
                table.insert(result, clip)
            end
        end
    end
    table.sort(result, function(a, b)
        local nameA = a:GetClipProperty("Clip Name") or ""
        local nameB = b:GetClipProperty("Clip Name") or ""
        if nameA:match("^Custom_") and nameB:match("^Custom_") then
            local numA = tonumber(nameA:match("Custom_(%d+)")) or 0
            local numB = tonumber(nameB:match("Custom_(%d+)")) or 0
            return numA < numB
        end
        return nameA:lower() < nameB:lower()
    end)
    return result
end

-- Renames a clip or timeline based on its type
function renameItem(item, new_name)
    if item:GetClipProperty("Type") == "Timeline" then
        for i = 1, project:GetTimelineCount() do
            local timeline = project:GetTimelineByIndex(i)
            if timeline:GetName() == item:GetClipProperty("Clip Name") then
                timeline:SetName(new_name)
                debugPrint("Renamed timeline to: " .. new_name)
                break
            end
        end
    else
        item:SetClipProperty("Clip Name", new_name)
        debugPrint("Renamed clip to: " .. new_name)
    end
end

-- Handles tab switching in the UI
function win.On.Tabs.CurrentChanged(ev)
    itm.Stack.CurrentIndex = ev.Index
    itm.Status.Text = "Switched to " .. itm.Tabs.TabText[ev.Index]
end

-- Applies find-and-replace renaming to clips or timelines
function win.On.ReplaceApply.Clicked(ev)
    local clips = getTargetClips()
    if not clips or #clips == 0 then
        itm.Status.Text = "No clips or timelines available"
        return
    end
    local find = itm.ReplaceFind.Text
    local replace = itm.ReplaceWith.Text
    local caseSensitive = itm.ReplaceCaseSensitive.Checked
    local count = 0
    
    for _, clip in ipairs(clips) do
        local old_name = clip:GetClipProperty("Clip Name")
        local new_name
        
        if caseSensitive then
            new_name = old_name:gsub(find, replace)
        else
            local lower_old = old_name:lower()
            local lower_find = find:lower()
            local pos = 1
            local result = ""
            
            while pos <= #old_name do
                local start, _ = lower_old:find(lower_find, pos, true)
                if start then
                    result = result .. old_name:sub(pos, start - 1)
                    result = result .. replace
                    pos = start + #lower_find
                else
                    result = result .. old_name:sub(pos)
                    break
                end
            end
            new_name = result ~= "" and result or old_name
        end
        
        if new_name ~= old_name then
            renameItem(clip, new_name)
            count = count + 1
        end
    end
    if count > 0 then
        itm.Status.Text = "Renamed " .. count .. " clips/timelines"
    else
        itm.Status.Text = "No matches found for replacement"
    end
end

-- Adds text or date to clip/timeline names
function win.On.AddApply.Clicked(ev)
    local clips = getTargetClips()
    if not clips or #clips == 0 then
        itm.Status.Text = "No clips or timelines available"
        return
    end
    local text = itm.AddText.Text
    local position = itm.AddPosition.CurrentText
    local addDate = itm.AddDate.Checked
    local dateStr = ""
    if addDate then
        local format = itm.DateFormat.CurrentText
        if format == "YYYY-MM-DD (2025-03-04)" then
            dateStr = os.date("%Y-%m-%d")
        elseif format == "MM/DD/YYYY (03/04/2025)" then
            dateStr = os.date("%m/%d/%Y")
        elseif format == "DD-MM-YYYY (04-03-2025)" then
            dateStr = os.date("%d-%m-%Y")
        elseif format == "Month DD, YYYY (March 04, 2025)" then
            dateStr = os.date("%B %d, %Y")
        end
    end
    local count = 0
    for _, clip in ipairs(clips) do
        local old_name = clip:GetClipProperty("Clip Name")
        local new_name
        
        if addDate and text ~= "" then
            if position == "Before" then
                new_name = dateStr .. "_" .. text .. "_" .. old_name
            else
                new_name = old_name .. "_" .. text .. "_" .. dateStr
            end
        elseif addDate and text == "" then
            if position == "Before" then
                new_name = dateStr .. "_" .. old_name
            else
                new_name = old_name .. "_" .. dateStr
            end
        elseif not addDate and text ~= "" then
            if position == "Before" then
                new_name = text .. "_" .. old_name
            else
                new_name = old_name .. "_" .. text
            end
        else
            new_name = old_name
        end
        
        renameItem(clip, new_name)
        count = count + 1
    end
    itm.Status.Text = "Renamed " .. count .. " clips/timelines"
end

-- Removes characters from clip/timeline names
function win.On.RemoveApply.Clicked(ev)
    local clips = getTargetClips()
    if not clips or #clips == 0 then
        itm.Status.Text = "No clips or timelines available"
        return
    end
    local count = tonumber(itm.RemoveCount.Text) or 0
    local from = itm.RemoveFrom.CurrentText
    local renamed = 0
    for _, clip in ipairs(clips) do
        local old_name = clip:GetClipProperty("Clip Name")
        local new_name = old_name
        if count > 0 and count <= #old_name then
            new_name = from == "Start" and old_name:sub(count + 1) or old_name:sub(1, -count - 1)
            renameItem(clip, new_name)
            renamed = renamed + 1
        end
    end
    itm.Status.Text = "Renamed " .. renamed .. " clips/timelines"
end

-- Applies custom naming with sequential numbering
function win.On.CustomApply.Clicked(ev)
    local clips = getTargetClips()
    if not clips or #clips == 0 then
        itm.Status.Text = "No clips or timelines available"
        return
    end
    local name = itm.CustomName.Text or "Custom_"
    local startCount = tonumber(itm.CustomCountFrom.Text) or 1
    local digits = tonumber(itm.CustomDigits.Text) or 3
    local step = tonumber(itm.CustomStep.Text) or 1
    local asPrefix = itm.CustomAsPrefix.Checked
    local asSuffix = itm.CustomAsSuffix.Checked
    local count = 0

    local formatStr = "%0" .. digits .. "d"
    for i, clip in ipairs(clips) do
        local currentNumber = startCount + (i - 1) * step
        local numberStr = string.format(formatStr, currentNumber)
        local old_name = originalNames[clip] or clip:GetClipProperty("Clip Name")
        local new_name
        if not asPrefix and not asSuffix then
            new_name = name .. numberStr
        else
            new_name = asSuffix and (old_name .. "_" .. name .. numberStr) or (name .. numberStr .. "_" .. old_name)
        end
        renameItem(clip, new_name)
        count = count + 1
    end
    itm.Status.Text = "Renamed " .. count .. " clips/timelines with custom format"
end

-- Restores original clip or timeline names
function win.On.RestoreApply.Clicked(ev)
    local clips = getTargetClips()
    if not clips or #clips == 0 then
        itm.Status.Text = "No clips or timelines available"
        return
    end
    local count = 0
    for _, clip in ipairs(clips) do
        local original_name = clip:GetClipProperty("Type") == "Timeline" and (originalNames[clip] or clip:GetClipProperty("Clip Name")) or clip:GetClipProperty("File Name")
        if original_name and original_name ~= "" then
            renameItem(clip, original_name)
            count = count + 1
        end
    end
    itm.Status.Text = "Restored " .. count .. " clips/timelines to original names"
end

-- Closes the window and exits the UI loop
function win.On.BatchRenameWin.Close(ev)
    disp:ExitLoop()
end

-- Shows the window and runs the UI loop
win:Show()
disp:RunLoop()
win:Hide()