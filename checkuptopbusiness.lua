local imgui                 = require('mimgui')
local encoding              = require('encoding')
local sampev                = require('lib.samp.events')
local wm                    = require('lib.windows.message')
local cjc                   = require('carbJsonConfig')
local ffi                   = require('ffi')
ffi.cdef[[
    typedef struct {int x; int y;} POINT;
    typedef struct {int cbSize; int flags; int hCursor; POINT ptScreenPos;} CURSORINFO, *PCURSORINFO;
    int GetCursorInfo(PCURSORINFO pci);
]]

encoding.default            = 'CP1251'
u8                          = encoding.UTF8

local configPath = "config/checkupbiz.json"
local defaultConfig = {
    mimgui = {
        style = 1
    },
    bizIds = {
        0, 1, 2, 7, 19, 20, 21, 23, 25, 28, 29, 31, 42, 48, 58, 59, 65, 66, 67,
        87, 96, 98, 101, 115, 116, 117, 118, 121, 126, 136, 137, 159, 165, 174,
        175, 176, 177, 211, 212, 213, 220, 221, 222, 227, 232, 237, 238, 239,
        262, 264, 265, 268, 275, 276, 277, 278, 281, 282, 283, 284, 286, 287,
        291, 293, 300, 316, 317, 318, 319, 331, 332, 333, 334, 335, 336, 337,
        338, 339, 340, 341, 342, 343, 344, 345, 346, 348, 354, 359, 429, 430,
        431, 432, 433, 434, 435, 436, 437, 439, 440, 441, 442, 460
    },
}
local config = {}
cjc.load(configPath, config)

local fuckArzDevelopers = {
    ["2632.2126464844 1184.82421875 10.820300102234"] = "[LV] Радиостанция",
    ["-1964.3048095703 463.46530151367 35.171901702881"] = "[SF] Радиостанция"
}
local bizIds                = {}
local checkedBiz            = {}
local orgs                  = {}
local checkBizState         = false
local checkFamState         = false
local bizChecked            = 0
local famChecked            = 0
local lastDialogWasActive   = 0
local tab                   = 1
local checkFamily           = ""
local WinState              = imgui.new.bool()
local bizInputText          = imgui.new.char[4096](table.concat(config.bizIds, ", "))
local selected_theme        = imgui.new.int(config.mimgui.style)
local theme_list            = {u8"Классика", u8"Серая"}
local ImThemeList           = imgui.new['const char*'][#theme_list](theme_list)

function main()
    while not isSampAvailable() do wait(0) end
    
    sampRegisterChatCommand('ccheck', function() WinState[0] = not WinState[0] end)

    if not doesFileExist(configPath) then
        cjc.save(configPath, defaultConfig)
    end
    
    while true do wait(0) 
        if sampIsDialogActive() then
    		lastDialogWasActive = os.clock()
    	end
    end
end

imgui.OnInitialize(function()
    imgui.GetIO().IniFilename = nil
    theme(selected_theme[0])
end)

imgui.OnFrame(function() return WinState[0] end, function(player)
        local resX, resY = getScreenResolution()
        imgui.SetNextWindowPos(imgui.ImVec2(resX / 2, resY / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
        imgui.SetNextWindowSize(imgui.ImVec2(1200, 600), imgui.Cond.Always + imgui.WindowFlags.NoScrollbar)
        if imgui.Begin('Check-up Top-Bussiness', WinState, imgui.WindowFlags.NoResize + imgui.WindowFlags.NoCollapse) then
            for numberTab, nameTab in pairs({'Бизнесы', 'Частные Фраки', 'Скопировать всё', 'Настройки/Инфо'}) do 
                if imgui.ButtonActivated(tab == numberTab, u8(nameTab), imgui.ImVec2(135,24)) then 
                    tab = numberTab
                end
            end
            imgui.SetCursorPos(imgui.ImVec2(150, 28))
            if imgui.BeginChild("checker", imgui.ImVec2(-1, -1), true) then
                if tab == 1 then
                    imgui.Columns(3, 'Table info', true)
                    imgui.Text(u8'Айди бизнеса') imgui.SetColumnWidth(-1, 250)
                    imgui.NextColumn()
                    imgui.Text(u8'Владелец') 
                    imgui.NextColumn()
                    imgui.Text(u8'Заместители') 
                    imgui.Columns(1)
                    imgui.Separator()
                    if imgui.BeginChild("bizinfo", imgui.ImVec2(-1, 476), true) then
                        for _, v in ipairs(checkedBiz) do
                            imgui.Columns(3, 'Biz Info Check', true)
                            imgui.Text(v.bizIds) imgui.SetColumnWidth(-1, 250)
                            if imgui.IsItemClicked() then imgui.SetClipboardText(v.bizIds) end
                            imgui.NextColumn()
                            imgui.Text(v.bizOwner)
                            if imgui.IsItemClicked() then imgui.SetClipboardText(v.bizOwner) end
                            imgui.NextColumn()
                            imgui.Text(v.bizDeputy)
                            if imgui.IsItemClicked() then imgui.SetClipboardText(v.bizDeputy) end
                            imgui.Columns(1)
                            imgui.Separator()
                        end
                        imgui.EndChild()
                    end
                    if imgui.Button(checkBizState and u8"Выключить проверку" or u8"Запустить проверку", imgui.ImVec2(0, 0)) then
                        checkBizState = not checkBizState
                        cbizinfo()
                    end
                    imgui.SameLine()
                    imgui.Text(u8'Прогресс: ' .. bizChecked .. ' / ' .. #config.bizIds)                    
                    if imgui.Button(u8"Скопировать бизнесы") then
                        local lines = {}

                        for _, v in ipairs(checkedBiz) do
                            table.insert(lines, string.format(
                                '"%s","%s","%s"',
                                v.bizIds, 
                                v.bizOwner, 
                                v.bizDeputy
                            ))
                        end
                        clipboardBizText = table.concat(lines, "\n")
                        imgui.SetClipboardText(u8(clipboardBizText))
                    end
                elseif tab == 2 then
                    imgui.Columns(3, 'Table info', true)
                    imgui.Text(u8'Название фракции') imgui.SetColumnWidth(-1, 250)
                    imgui.NextColumn()
                    imgui.Text(u8'Владелец') 
                    imgui.NextColumn()
                    imgui.Text(u8'Заместители') 
                    imgui.Columns(1)
                    imgui.Separator()
                    if imgui.BeginChild("faminfo", imgui.ImVec2(-1, 476), true) then
                        for _, v in pairs(getSortedOrgs()) do
                            if v.owner then
                                imgui.Columns(3, 'Fam Info Check', true)
                                imgui.Text(u8(string.format("%s (%s)", v.orgName, v.familyName))) imgui.SetColumnWidth(-1, 250)
                                if imgui.IsItemClicked() then imgui.SetClipboardText(u8(string.format("%s (%s)", v.orgName, v.familyName))) end
                                imgui.NextColumn()
                                imgui.Text(v.owner)
                                if imgui.IsItemClicked() then imgui.SetClipboardText(v.owner) end
                                imgui.NextColumn()
                                imgui.Text(v.deputies)
                                if imgui.IsItemClicked() then imgui.SetClipboardText(v.deputies) end
                                imgui.Columns(1)
                                imgui.Separator()
                            end
                        end
                        imgui.EndChild()
                    end
                    if imgui.Button(checkFamState and u8"Выключить проверку" or u8"Запустить проверку", imgui.ImVec2(0, 0)) then
                        checkFamState = not checkFamState
                        cfaminfo()
                    end
                    imgui.SameLine()
                    imgui.Text(u8'Прогресс: ' .. famChecked .. ' / ' .. #(getSortedOrgs()))
                    if imgui.Button(u8"Скопировать фракции") then
                        local lines = {}

                        for _, v in ipairs(getSortedOrgs()) do
                            table.insert(lines, string.format(
                                '"%s (%s)","%s","%s"',
                                v.orgName, 
                                v.familyName, 
                                v.owner, 
                                v.deputies
                            ))
                        end
                        clipboardOrgsText = table.concat(lines, "\n")
                        imgui.SetClipboardText(u8(clipboardOrgsText))
                    end
                elseif tab == 3 then
                    imgui.Text(u8'Предпросмотр')
                    imgui.SameLine()
                    imgui.Text("(?)")
                    if imgui.IsItemHovered() then
                        imgui.BeginTooltip()
                        imgui.Text(u8'Данные предоставлены в csv формате. В таблице нажми Ctrl+V, затем - "Данные" > "Разделить текст на столбцы"')
                        imgui.EndTooltip()
                    end
                    if imgui.BeginChild('all', imgui.ImVec2(-1, 505), true) then
                        local tablesinone = merge_tables(getSortedOrgs(), checkedBiz)
                        local lines = {}

                        for _, v in ipairs(tablesinone) do
                            table.insert(lines, string.format(
                                '"%s","%s","%s"',
                                v.prettyName or v.name,
                                v.owner or "",
                                v.deputies or ""
                            ))
                        end

                        clipboardAllText = table.concat(lines, "\n")
                        imgui.Text(u8(clipboardAllText))
                        imgui.EndChild()
                    end
                    if imgui.Button(u8'Скопировать') then imgui.SetClipboardText(u8(clipboardAllText)) end
                elseif tab == 4 then
                    imgui.PushItemWidth(400)
                    imgui.InputTextWithHint(u8"", "1, 2, 3, 4, ..., 444", bizInputText, 4096)
                    imgui.PopItemWidth()
                    imgui.SameLine()
                    if imgui.Button(u8"Сохранить список бизнесов") then
                        bizIds = {}
                        idText = ffi.string(bizInputText)
                        for num in idText:gmatch("%d+") do
                            table.insert(bizIds, tonumber(num))
                        end
                        
                        config.bizIds = bizIds
                        cjc.save(configPath, config)
                        cjc.load(configPath, config)
                    end
                    imgui.SameLine()
                    imgui.Text(u8"Список бизнесов")
                    if imgui.BeginChild("bizInputText", imgui.ImVec2(400, 200), true) then
                        imgui.TextWrapped(bizInputText)
                        imgui.EndChild()
                    end
                    imgui.SameLine()
                    imgui.SetCursorPosY(50)
                    imgui.Text(u8"Источник:")
                    imgui.SameLine()
                    imgui.Link("https://github.com/syyaaxxlocker/adminScripts", "https://github.com/syyaaxxlocker/adminScripts")
                    imgui.SetCursorPosX(413)
                    imgui.PushItemWidth(100)
                    if imgui.Combo(u8"Тема", selected_theme, ImThemeList, #theme_list) then
                        theme(selected_theme[0])
                        config.mimgui.style = selected_theme[0]
                        cjc.save(configPath, config)
                    end
                    imgui.PopItemWidth()
                end
            end
            imgui.End()
        end
    end
)

function imgui.ButtonActivated(activated, ...)
    if activated then
        imgui.PushStyleColor(imgui.Col.Button, imgui.GetStyle().Colors[imgui.Col.CheckMark])
        imgui.PushStyleColor(imgui.Col.ButtonHovered, imgui.GetStyle().Colors[imgui.Col.CheckMark])
        imgui.PushStyleColor(imgui.Col.ButtonActive, imgui.GetStyle().Colors[imgui.Col.CheckMark])

            imgui.Button(...)

        imgui.PopStyleColor()
        imgui.PopStyleColor()
        imgui.PopStyleColor()

    else
        return imgui.Button(...)
    end
end

function imgui.Link(link, name, myfunc)
	local ImVec2 = imgui.ImVec2
	local ImVec4 = imgui.ImVec4
    myfunc = type(name) == 'boolean' and name or myfunc or false
    name = type(name) == 'string' and name or type(name) == 'boolean' and link or link
    local size = imgui.CalcTextSize(name)
    local p = imgui.GetCursorScreenPos()
    local p2 = imgui.GetCursorPos()
    local resultBtn = imgui.InvisibleButton('##'..link..name, size)
    if resultBtn then
        if not myfunc then
            get_cef("window.cef.Open('" .. tostring(link) .. "', 1);")
        end
    end
    imgui.SetCursorPos(p2)
    local col = { 0xFFFF7700, 0xFFFF9900 }
    local color = imgui.IsItemHovered() and col[1] or col[2]
    imgui.TextColored(imgui.ColorConvertU32ToFloat4(color), name)    
    
    return resultBtn
end

function get_cef(str)
	local bs = raknetNewBitStream()

	raknetBitStreamWriteInt8(bs, 17)
	raknetBitStreamWriteInt32(bs, 0)
	raknetBitStreamWriteInt16(bs, #str)
	raknetBitStreamWriteInt8(bs, is_encoded and 1 or 0)

	if is_encoded then
		raknetBitStreamEncodeString(bs, str)
	else
		raknetBitStreamWriteString(bs, str)
	end

	raknetEmulPacketReceiveBitStream(220, bs)
	raknetDeleteBitStream(bs)
end

function onWindowMessage(msg, wparam, lparam)
    if wparam == 27 then
        if WinState[0] or WinState[0] then
            if msg == wm.WM_KEYDOWN then
                consumeWindowMessage(true, false)
            end
            if msg == wm.WM_KEYUP then
                WinState[0] = false
            end
        end
    end
end

function cfaminfo()
    if checkFamState then
        orgs = {}
        famChecked = 0
        lua_thread.create(function() 
            sampSendChat("/gps")
            wait(1500)
            sampSendChat("/aplpos 0 0 3 0 0")
            wait(1500)
            for crd, _ in pairs(fuckArzDevelopers) do
                sampSendChat(string.format("/aplpos %s", crd))
                wait(1200)
            end

            for name, v in pairs(orgs) do                

                if not checkFamState then
                    break
                end
                
                sampSendChat(string.format("/checkfam %s", name))
                wait(1200)
            end
            checkFamState = false
        end)
    end
end

function cbizinfo()
    if checkBizState then
        checkedBiz = {}
        bizChecked = 0
        lua_thread.create(function() 
            for i, id in ipairs(config.bizIds) do
                if not WinState[0] then
                    while isCursorActive() do wait(0) end
                end
                while isGamePaused() do wait(0) end
                while (os.clock() - lastDialogWasActive) < 10.00 do wait(0) end

                if not checkBizState then
                    break
                end

                sampSendChat(string.format("/checkbiz %s", id))
                wait(1200)
            end
            checkBizState = false
        end)
    end
end

function isCursorActive()
    local pci = ffi.new("CURSORINFO")
    pci.cbSize = ffi.sizeof("CURSORINFO")
    ffi.C.GetCursorInfo(pci)
    return (pci.flags == 1)
end

function sampev.onShowDialog(dialog_id, style, title, bt0, bt1, text)
    if checkBizState and title:find('CheckBiz ID: %d+') then
        local bizId = title:match('CheckBiz ID: (%d+)')
        local owner, deputy = "", ""

        for line in text:gmatch('[^\r\n]+') do
            line = line:gsub('{......}', '')
            if line:find('Владелец') then
                owner = line:match('Владелец: (.*)') or ""
            elseif line:find('Заместители') then
                deputy = line:match('Заместители: (.*)') or ""
            end
        end
        if deputy == "-" then deputy = "" end

        local existingItem
        for _, item in ipairs(checkedBiz) do
            if item.bizOwner == owner then
                existingItem = item
                break
            end
        end

        if existingItem then
            if not existingItem.bizIds:find(bizId, 1, true) then
                if existingItem.bizIds == "" then
                    existingItem.bizIds = bizId
                else
                    existingItem.bizIds = existingItem.bizIds .. "; " .. bizId
                end
            end

            if deputy ~= "" then
                local deputiesSet = {}
                for dep in existingItem.bizDeputy:gmatch('[^;]+') do
                    dep = dep:match('^%s*(.-)%s*$')
                    if dep ~= "" then deputiesSet[dep] = true end
                end
                for dep in deputy:gmatch('[^,]+') do
                    dep = dep:match('^%s*(.-)%s*$')
                    if dep ~= "" then deputiesSet[dep] = true end
                end

                local allDeputies = {}
                for dep in pairs(deputiesSet) do table.insert(allDeputies, dep) end
                table.sort(allDeputies)
                existingItem.bizDeputy = table.concat(allDeputies, "; ")
            end

        else
            local newItem = { bizOwner = owner, bizDeputy = "", bizIds = bizId }

            if deputy ~= "" then
                local deputiesSet = {}
                for dep in deputy:gmatch('[^,]+') do
                    dep = dep:match('^%s*(.-)%s*$')
                    if dep ~= "" and dep ~= "-" then deputiesSet[dep] = true end
                end
                local deputiesList = {}
                for dep in pairs(deputiesSet) do table.insert(deputiesList, dep) end
                table.sort(deputiesList)
                newItem.bizDeputy = table.concat(deputiesList, "; ")
            end

            table.insert(checkedBiz, newItem)
        end

        bizChecked = bizChecked + 1
        return false
    end

    if checkFamState then
        if title:find("GPS Навигатор") then
            sampSendDialogResponse(dialog_id, 1, 1, "")
            return false
        end
        
        if title:find("Поиск по навигатору") then
            sampSendDialogResponse(dialog_id, 1, 0, "частная")
            return false
        end

        if title:find("Поиск в навигаторе") then
            for line in text:gmatch('[^\r\n]+') do
                line = line:gsub('{......}', '')
                if not line:find("Название") then
                    local orgName, familyName = line:match("(.*)%[ЧАСТНАЯ%] %[ Владеет: (%S+) %].*")
                    
                    if not orgName or not familyName then
                        goto continue
                    end
                    orgs[familyName] = {orgName = orgName, familyName = familyName}
                    
                    ::continue::
                end
            end
            sampSendDialogResponse(dialog_id, 0, 0, "")
            return false
        end
    end
end

function sampev.onCreate3DText(id, color, position, distance, testLOS, attachedPlayerId, attachedVehicleId, text)
    if checkFamState then
        text = text:gsub('{......}', '')
        if text:find("%[ Частная организация %]") then
            local coords = string.format("%s %s %s", position.x, position.y, position.z)
            local orgName = fuckArzDevelopers[coords]
            local familyName = text:match("%[ Частная организация %]\n\nОрганизация под контролем семьи: (%S+)")

            orgs[familyName] = {orgName = orgName, familyName = familyName}
        end
    end
end

function getSortedOrgs()
    local sortedOrgs = {}
    for _, v in pairs(orgs) do
        table.insert(sortedOrgs, v)
    end
    table.sort(sortedOrgs, function(a, b)
        return a.orgName > b.orgName 
    end)
    return sortedOrgs
end

function merge_tables(checkedOrgsTable, checkedBizTable)
    local result = {}

    for _, v in ipairs(checkedBizTable) do
        table.insert(result, {
            name = v.bizIds,
            owner = v.bizOwner,
            deputies = v.bizDeputy
        })
    end

    for _, v in pairs(checkedOrgsTable) do
        table.insert(result, {
            prettyName = string.format("%s (%s)", v.orgName, v.familyName),
            owner = v.owner,
            deputies = v.deputies
        })
    end

    return result
end

function sampev.onServerMessage(color, text)
    if checkFamState then
        if text:find("Семья: %S+ %[%d+%].*") then
            checkFamily = text:match("Семья: (%S+) %[%d+%].*")
            return false
        end

        if text:find("Лидер: %S+, Зам1:.*") then
            local owner, dep1, dep2, dep3 = text:match("Лидер: ([A-z0-9 ]+), Зам1: ([A-z0-9 ]+), Зам2: ([A-z0-9 ]+), Зам3: ([A-z0-9 ]+)")
            local deps = {dep1, dep2, dep3}
            local filtered = {}

            for _, dep in ipairs(deps) do
                if dep ~= "The State" then
                    table.insert(filtered, dep)
                end
            end

            local deputies = table.concat(filtered, "; ")

            local org = orgs[checkFamily]
            if org then
                org.owner, org.deputies = owner, string.format("%s", deputies)
            end
            famChecked = famChecked + 1
            return false
        end

        if text:find("Деньги: %d+ %| Семейные монеты: %d+") then
            return false
        end
    end
end

function theme(id)
    local style = imgui.GetStyle()
    local colors = style.Colors

    if id == 0 then
        imgui.StyleColorsDark()
    elseif id == 1 then
        colors[imgui.Col.Text]                   = imgui.ImVec4(0.95, 0.96, 0.98, 1.00)
        colors[imgui.Col.TextDisabled]           = imgui.ImVec4(0.50, 0.50, 0.50, 1.00)

        colors[imgui.Col.WindowBg]               = imgui.ImVec4(0.12, 0.12, 0.13, 1.00)
        colors[imgui.Col.PopupBg]                = imgui.ImVec4(0.16, 0.16, 0.17, 0.98)

        colors[imgui.Col.Border]                 = imgui.ImVec4(0.28, 0.28, 0.30, 0.60)
        colors[imgui.Col.BorderShadow]           = imgui.ImVec4(0.00, 0.00, 0.00, 0.00)

        colors[imgui.Col.FrameBg]                = imgui.ImVec4(0.20, 0.20, 0.22, 1.00)
        colors[imgui.Col.FrameBgHovered]         = imgui.ImVec4(0.25, 0.25, 0.28, 1.00)
        colors[imgui.Col.FrameBgActive]          = imgui.ImVec4(0.30, 0.30, 0.34, 1.00)

        colors[imgui.Col.TitleBg]                = imgui.ImVec4(0.10, 0.10, 0.11, 1.00)
        colors[imgui.Col.TitleBgActive]          = imgui.ImVec4(0.15, 0.15, 0.16, 1.00)
        colors[imgui.Col.TitleBgCollapsed]       = imgui.ImVec4(0.08, 0.08, 0.09, 1.00)

        colors[imgui.Col.MenuBarBg]              = imgui.ImVec4(0.14, 0.14, 0.15, 1.00)

        colors[imgui.Col.ScrollbarBg]            = imgui.ImVec4(0.10, 0.10, 0.10, 0.60)
        colors[imgui.Col.ScrollbarGrab]          = imgui.ImVec4(0.35, 0.35, 0.38, 1.00)
        colors[imgui.Col.ScrollbarGrabHovered]   = imgui.ImVec4(0.45, 0.45, 0.48, 1.00)
        colors[imgui.Col.ScrollbarGrabActive]    = imgui.ImVec4(0.55, 0.55, 0.58, 1.00)

        colors[imgui.Col.CheckMark]              = imgui.ImVec4(0.75, 0.75, 0.78, 0.50)

        colors[imgui.Col.SliderGrab]             = imgui.ImVec4(0.55, 0.55, 0.60, 1.00)
        colors[imgui.Col.SliderGrabActive]       = imgui.ImVec4(0.70, 0.70, 0.75, 1.00)

        colors[imgui.Col.Button]                 = imgui.ImVec4(0.24, 0.24, 0.26, 1.00)
        colors[imgui.Col.ButtonHovered]          = imgui.ImVec4(0.32, 0.32, 0.35, 1.00)
        colors[imgui.Col.ButtonActive]           = imgui.ImVec4(0.40, 0.40, 0.44, 1.00)

        colors[imgui.Col.Header]                 = imgui.ImVec4(0.25, 0.25, 0.28, 1.00)
        colors[imgui.Col.HeaderHovered]          = imgui.ImVec4(0.35, 0.35, 0.38, 1.00)
        colors[imgui.Col.HeaderActive]           = imgui.ImVec4(0.45, 0.45, 0.48, 1.00)

        colors[imgui.Col.Separator]              = imgui.ImVec4(0.35, 0.35, 0.38, 1.00)
        colors[imgui.Col.SeparatorHovered]       = imgui.ImVec4(0.50, 0.50, 0.55, 1.00)
        colors[imgui.Col.SeparatorActive]        = imgui.ImVec4(0.65, 0.65, 0.70, 1.00)

        colors[imgui.Col.ResizeGrip]             = imgui.ImVec4(0.40, 0.40, 0.43, 0.40)
        colors[imgui.Col.ResizeGripHovered]      = imgui.ImVec4(0.55, 0.55, 0.60, 0.70)
        colors[imgui.Col.ResizeGripActive]       = imgui.ImVec4(0.70, 0.70, 0.75, 1.00)
    end
end