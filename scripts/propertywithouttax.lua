local imgui                 = require('mimgui')
local sampev                = require('lib.samp.events')
local encoding              = require('encoding')
local wm                    = require('lib.windows.message')
local inicfg                = require('inicfg')

encoding.default            = 'CP1251'
u8                          = encoding.UTF8

local directIni             = "properties.ini"
local ini = inicfg.load({
    mimgui = {
        style = 0
    }
}, directIni)

inicfg.save(ini, directIni)

local WinState              = imgui.new.bool(false)
local storages              = {}
local flats                 = {}
local tab                   = 1
local selected_theme        = imgui.new.int(ini.mimgui.style)
local theme_list            = {u8"Классика", u8"Серая"}
local ImThemeList           = imgui.new['const char*'][#theme_list](theme_list)

function main()
    while not isSampAvailable() do wait(0) end

    sampRegisterChatCommand('properties', function() WinState[0] = not WinState[0] end)

    while true do wait(0) end
end

imgui.OnInitialize(function()
    imgui.GetIO().IniFilename = nil
    theme(selected_theme[0])
end)

imgui.OnFrame(function() return WinState[0] end, function(player)
        local resX, resY = getScreenResolution()
        local sizeX, sizeY = 550, 505
        imgui.SetNextWindowPos(imgui.ImVec2(resX / 2, resY / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
        imgui.SetNextWindowSize(imgui.ImVec2(sizeX, sizeY), imgui.Cond.FirstUseEver)
        if imgui.Begin(u8'Проверка складов и квартир', WinState, imgui.WindowFlags.NoCollapse + imgui.WindowFlags.NoResize) then
            for numberTab, nameTab in pairs({'Склады', 'Квартиры', 'Инфо'}) do 
                if imgui.ButtonActivated(tab == numberTab, u8(nameTab), imgui.ImVec2(80,24)) then 
                    tab = numberTab
                end
            end
            if tab == 1 or tab == 2 then
                imgui.SetCursorPosY(450)
                if imgui.Button(u8"Скопировать", imgui.ImVec2(80, 20)) then
                    if tab == 1 then
                        local lines = {}

                        for _, v in ipairs(storages) do
                            table.insert(lines, string.format("%s", v.owner))
                        end
                        
                        clipboardBizText = table.concat(lines, "\n")
                        imgui.SetClipboardText(u8(clipboardBizText))                      
                    elseif tab == 2 then
                        local lines = {}

                        for _, v in ipairs(flats) do
                            table.insert(lines, string.format("%s", v.owner))
                        end

                        clipboardBizText = table.concat(lines, "\n")
                        imgui.SetClipboardText(u8(clipboardBizText))                        
                    end
                end
                if imgui.Button(u8"Очистить", imgui.ImVec2(80, 20)) then 
                    storages = {} 
                    flats = {}
                end
            end
            imgui.SetCursorPos(imgui.ImVec2(95, 28))
            if imgui.BeginChild("info", imgui.ImVec2(-1, 445), true) then
                if tab == 1 then                    
                    for i, v in ipairs(storages) do            
                        imgui.Columns(3, 'storages', true) 
                        imgui.Text(u8('Владелец склада uid%s - %s'):format(v.id, v.owner)) imgui.SetColumnWidth(-1, 300)
                        if imgui.IsItemClicked() then
                            imgui.LogToClipboard()
                            imgui.LogText(v.owner)
                            imgui.LogFinish()
                        end                        
                        imgui.NextColumn()
                        if imgui.Button(u8'ТП##'..v.id) then sampSendChat(('/gotosklad %s'):format(v.id)) end imgui.SetColumnWidth(-1, 40)
                        imgui.NextColumn()
                        if imgui.Button(u8'ЧЕКОФФ##'..v.id) then sampSendChat(('/checkoff %s'):format(v.owner)) end imgui.SetColumnWidth(-1, 200)
                        imgui.Columns(1)
                        imgui.Separator()
                    end
                elseif tab == 2 then                    
                    for i, v in ipairs(flats) do
                        imgui.Columns(3, 'flats', true) 
                        imgui.Text(u8('Владелец квартиры №%s - %s'):format(v.id, v.owner)) imgui.SetColumnWidth(-1, 300)
                        if imgui.IsItemClicked() then
                            imgui.LogToClipboard()
                            imgui.LogText(v.owner)
                            imgui.LogFinish()
                        end            
                        imgui.NextColumn()
                        if imgui.Button(u8'ТП##'..v.id) then sampSendChat(('/gotohouse %s'):format(v.id)) end imgui.SetColumnWidth(-1, 40)
                        imgui.NextColumn()
                        if imgui.Button(u8'ЧЕКОФФ##'..v.id) then sampSendChat(('/checkoff %s'):format(v.owner)) end imgui.SetColumnWidth(-1, 200)
                        imgui.Columns(1)
                        imgui.Separator()
                    end
                elseif tab == 3 then
                    if imgui.Combo(u8"Тема", selected_theme, ImThemeList, #theme_list) then
                        theme(selected_theme[0])
                        ini.mimgui.style = selected_theme[0]
                        inicfg.save(ini, directIni)
                    end               
                    imgui.Separator()
                    imgui.TextWrapped(u8"\nСкрипт создавался для удобного и быстрого просмотра владельцев имущества, на которое не капает налог.")
                    imgui.TextWrapped(u8"Нажав на первую колонку таблицы скопируется ник. С остальными колонками думаю всё понятно.\n\n")
                    imgui.Separator()
                    imgui.TextWrapped(u8"\n[Склады] Для того, чтобы они появились в окне скрипта необходимо телепортироваться(зайти) в интерьер складского помещения.")
                    imgui.TextWrapped(u8"\n[Квартиры] Для того, чтобы они появились в окне скрипта необходимо на ресепшене ЖК открыть информацию о квартирах.\n\n")
                    imgui.Separator()
                    imgui.TextWrapped(u8"\n Кнопка 'Скопировать' нужна, чтобы быстро скопировать все ники в буфер обмена.")
                    imgui.TextWrapped(u8"\n Кнопка 'Очистить' нужна, чтобы очистить найденые склады и квартиры в окне.")
                end
                imgui.EndChild()
            end
            imgui.SetCursorPosX(95)
            imgui.TextWrapped(u8'Источник:')
            imgui.SameLine()
            imgui.Link('https://github.com/syyaaxxlocker/adminScripts', 'https://github.com/syyaaxxlocker/adminScripts')
            imgui.End()
        end
    end
)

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

function sampev.onCreate3DText(id, color, position, distance, testLOS, attachedPlayerId, attachedVehicleId, text)
    text = text:gsub('{......}', '')
    if text:find('Склад%s%№%d+%s%(uid%s%d+%)') then
        local storageId, storageOwner = text:match('Склад%s%№%d+%s%(uid%s(%d+)%)\n\nВладелец:%s([A-z0-9_]+)')

        if not storageId then
            storageId = text:match('Склад%s%№%d+%s%(uid%s(%d+)%)\n\nСтоимость:%s%$%d+')
        end
        
        if not storageOwner then storageOwner = 'The State' end
        print(storageId, storageOwner)
        local exist = false

        for i, v in ipairs(storages) do
            if v.id == storageId then
                exist = true
                break
            end
        end

        if not exist then
            table.insert(storages, {id = storageId, owner = storageOwner})

            table.sort(storages, (function(a, b)
                return tonumber(a.id) < tonumber(b.id)
            end))
        end
    end
end

function sampev.onShowDialog(dialogId, style, title, button1, button2, text)
    if title:find('Информация о квартирах') or title:find('Сотрудник.*') then
        local lines = {}
    
        for line in text:gmatch('[^\r\n]+') do
            line = line:gsub('{......}', '')
            table.insert(lines, line)
        end
    
        for i, line in ipairs(lines) do
            if line:find('%[%№%s%d+%]%sВладелец.*:%s[A-z0-9_]+') then
                local exist = false
                local flatId, flatOwner = line:match('%[%№%s(%d+)%]%sВладелец.*:%s([A-z0-9_]+)')
                for i, v in ipairs(flats) do
                    if v.id == flatId then
                        exist = true
                        break
                    end
                end
                if not exist then
                    table.insert(flats, {id = flatId, owner = flatOwner})
                    
                    table.sort(flats, (function(a, b)
                        return tonumber(a.id) < tonumber(b.id)
                    end))
                end
            end
        end
        
        if WinState[0] then
            sampSendDialogResponse(dialogId, 0, nil, nil)
            return false
        end
    end
end

function sampev.onServerMessage(color, text)
    if WinState[0] and text:find("Вы телепортировались к складскому помещению uid.*") then
        return false
    end
end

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

function theme(id)
    imgui.SwitchContext()
    local style = imgui.GetStyle()
    local colors = style.Colors

    if id == 0 then
        imgui.StyleColorsDark()
    elseif id == 1 then
        colors[imgui.Col.Text]                   = imgui.ImVec4(0.95, 0.96, 0.98, 1.00)
        colors[imgui.Col.TextDisabled]           = imgui.ImVec4(0.50, 0.50, 0.50, 1.00)

        colors[imgui.Col.WindowBg]               = imgui.ImVec4(0.12, 0.12, 0.13, 1.00)
        colors[imgui.Col.ChildBg]                = imgui.ImVec4(0.14, 0.14, 0.15, 1.00)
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

        colors[imgui.Col.Tab]                    = imgui.ImVec4(0.18, 0.18, 0.20, 1.00)
        colors[imgui.Col.TabHovered]             = imgui.ImVec4(0.35, 0.35, 0.38, 1.00)
        colors[imgui.Col.TabActive]              = imgui.ImVec4(0.28, 0.28, 0.31, 1.00)
        colors[imgui.Col.TabUnfocused]           = imgui.ImVec4(0.14, 0.14, 0.15, 1.00)
        colors[imgui.Col.TabUnfocusedActive]     = imgui.ImVec4(0.22, 0.22, 0.24, 1.00)
    end
end