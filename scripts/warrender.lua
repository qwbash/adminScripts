script_properties('work-in-pause')

local imgui                 = require('mimgui')
local encoding              = require('encoding')
local sampev                = require('lib.samp.events')
local ffi                   = require('ffi')
local inicfg                = require('inicfg')
local wm                    = require('lib.windows.message')

encoding.default            = 'CP1251'
u8                          = encoding.UTF8

local directIni             = 'warsRender.ini'
local renderWindow          = imgui.new.bool(false)
local mafiaWars             = {}
local ghettoWars            = {}
local isSpectate            = false
local aligns                = {u8"Автоматическое", u8"Слева", u8"По центру", u8"Справа"}
local ImAligns              = imgui.new['const char*'][#aligns](aligns)
local tab                   = 1
local lastDialogWasActive   = 0
local mafiaPosEdit          = false
local capturePosEdit        = false
local currentFlooderType    = nil
local theme_list            = {u8"Классика", u8"Серая"}
local ImThemeList           = imgui.new['const char*'][#theme_list](theme_list)

ffi.cdef[[
    typedef struct {int x; int y;} POINT;
    typedef struct {int cbSize; int flags; int hCursor; POINT ptScreenPos;} CURSORINFO, *PCURSORINFO;
    int GetCursorInfo(PCURSORINFO pci);
]]

local ini = inicfg.load({
    mafiaSettings = {
        enabled     = true,
        x           = 1000,
        y           = 1000,
        font        = 'Arial',
        font_size   = 12,
        bold        = false,
        shadow      = false,
        border      = false,
        italics     = false,
        align       = 1,
        delay       = 5,
        hideInSpec  = false
    },
    captureSettings = {
        enabled     = true,
        x           = 1000,
        y           = 1000,
        font        = 'Arial',
        font_size   = 12,
        bold        = false,
        shadow      = false,
        border      = false,
        italics     = false,
        align       = 1,
        delay       = 5,
        hideInSpec  = false
    },
    mimgui = {
        style       = 0
    }
}, directIni)

inicfg.save(ini, directIni)

local settings = {
    mafia = {
        enable      = imgui.new.bool(ini.mafiaSettings.enabled),
        font        = imgui.new.char[128](ini.mafiaSettings.font),
        font_size   = imgui.new.int(ini.mafiaSettings.font_size),
        bold        = imgui.new.bool(ini.mafiaSettings.bold),
        shadow      = imgui.new.bool(ini.mafiaSettings.shadow),
        border      = imgui.new.bool(ini.mafiaSettings.border),
        italics     = imgui.new.bool(ini.mafiaSettings.italics), 
        align       = imgui.new.int(ini.mafiaSettings.align), 
        delay       = imgui.new.int(ini.mafiaSettings.delay),
        hideInSpec  = imgui.new.bool(ini.mafiaSettings.hideInSpec)
    },
    capture = {
        enable      = imgui.new.bool(ini.captureSettings.enabled),
        font        = imgui.new.char[128](ini.captureSettings.font),
        font_size   = imgui.new.int(ini.captureSettings.font_size),
        bold        = imgui.new.bool(ini.captureSettings.bold),
        shadow      = imgui.new.bool(ini.captureSettings.shadow),
        border      = imgui.new.bool(ini.captureSettings.border),
        italics     = imgui.new.bool(ini.captureSettings.italics),
        align       = imgui.new.int(ini.captureSettings.align), 
        delay       = imgui.new.int(ini.captureSettings.delay),
        hideInSpec  = imgui.new.bool(ini.captureSettings.hideInSpec)
    },
    mimgui = {
        style       = imgui.new.int(ini.mimgui.style)
    }
}

local pos = {
    mafia = {
        x = ini.mafiaSettings.x,
        y = ini.mafiaSettings.y
    },
    capture = {
        x = ini.captureSettings.x,
        y = ini.captureSettings.y
    }
}

function save()
    ini.mafiaSettings.enabled       = settings.mafia.enable[0]
    ini.mafiaSettings.font          = ffi.string(settings.mafia.font)
    ini.mafiaSettings.font_size     = settings.mafia.font_size[0]
    ini.mafiaSettings.bold          = settings.mafia.bold[0]
    ini.mafiaSettings.shadow        = settings.mafia.shadow[0]
    ini.mafiaSettings.border        = settings.mafia.border[0]
    ini.mafiaSettings.italics       = settings.mafia.italics[0]
    ini.mafiaSettings.align         = settings.mafia.align[0]
    ini.mafiaSettings.delay         = settings.mafia.delay[0]
    ini.mafiaSettings.hideInSpec    = settings.mafia.hideInSpec[0]
    ini.mafiaSettings.x             = pos.mafia.x
    ini.mafiaSettings.y             = pos.mafia.y

    ini.captureSettings.enabled     = settings.capture.enable[0]
    ini.captureSettings.font        = ffi.string(settings.capture.font)
    ini.captureSettings.font_size   = settings.capture.font_size[0]
    ini.captureSettings.bold        = settings.capture.bold[0]
    ini.captureSettings.shadow      = settings.capture.shadow[0]
    ini.captureSettings.border      = settings.capture.border[0]
    ini.captureSettings.italics     = settings.capture.italics[0]
    ini.captureSettings.align       = settings.capture.align[0]
    ini.captureSettings.delay       = settings.capture.delay[0]
    ini.captureSettings.hideInSpec    = settings.capture.hideInSpec[0]
    ini.captureSettings.x           = pos.capture.x
    ini.captureSettings.y           = pos.capture.y

    ini.mimgui.style                = settings.mimgui.style[0]

    inicfg.save(ini, directIni)
end

function main()
    while not isSampAvailable() do wait(0) end

    sampRegisterChatCommand('wrender', function()
        renderWindow[0] = not renderWindow[0]
    end)

    while not sampIsLocalPlayerSpawned() do wait(0) end
    wait(3000)

    lua_thread.create(mafiaFlooder)
    lua_thread.create(captureFlooder)

    while true do wait(0) 
        if sampIsDialogActive() then
    		lastDialogWasActive = os.clock()
    	end

        if settings.mafia.enable[0] then
            mafiaRender()

            if mafiaPosEdit then
                showCursor(true, true)
                pos.mafia.x, pos.mafia.y = getCursorPos()

                if wasKeyPressed(0x01) then
                    mafiaPosEdit = not mafiaPosEdit
                    renderWindow[0] = not renderWindow[0]
                    showCursor(false, false)
                    save()
                end
            end
        end

        if settings.capture.enable[0] then
            captureRender()

            if capturePosEdit then
                showCursor(true, true)
                pos.capture.x, pos.capture.y = getCursorPos()

                if wasKeyPressed(0x01) then
                    capturePosEdit = not capturePosEdit
                    renderWindow[0] = not renderWindow[0]
                    showCursor(false, false)
                    save()
                end
            end
        end
    end
end

function updateFont()
    if font then
        renderReleaseFont(font)
    end
    mafiaFont = renderCreateFont(ffi.string(settings.mafia.font), settings.mafia.font_size[0], (settings.mafia.bold[0] and 1 or 0) + (settings.mafia.italics[0] and 2 or 0) + (settings.mafia.border[0] and 4 or 0) + (settings.mafia.shadow[0] and 8 or 0))
    captureFont = renderCreateFont(ffi.string(settings.capture.font), settings.capture.font_size[0], (settings.capture.bold[0] and 1 or 0) + (settings.capture.italics[0] and 2 or 0) + (settings.capture.border[0] and 4 or 0) + (settings.capture.shadow[0] and 8 or 0))
end
updateFont()

imgui.OnInitialize(function()
    imgui.GetIO().IniFilename = nil
    theme(settings.mimgui.style[0])
end)

imgui.OnFrame(function() return renderWindow[0] and not isGamePaused() end, function(player)
        local resX, resY = getScreenResolution()
        local sizeX, sizeY = 500, 360
        imgui.SetNextWindowPos(imgui.ImVec2(resX / 2, resY / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
        imgui.SetNextWindowSize(imgui.ImVec2(sizeX, sizeY), imgui.Cond.FirstUseEver)
        if imgui.Begin(u8'Рендер сражений', renderWindow, imgui.WindowFlags.NoCollapse + imgui.WindowFlags.NoResize) then
            if imgui.ButtonActivated(tab == 1, u8'Стрелы') then tab = 1 end
            imgui.SameLine()
            if imgui.ButtonActivated(tab == 2, u8'Капты') then tab = 2 end
            imgui.SameLine()
            imgui.SetCursorPosX(330)
            imgui.PushItemWidth(125)
            if imgui.Combo(u8"Тема", settings.mimgui.style, ImThemeList, #theme_list) then
                theme(settings.mimgui.style[0])
                save()
            end
            imgui.PopItemWidth()
            if imgui.BeginChild('Child', imgui.ImVec2(-1, 280), true) then
                if tab == 1 then
                    if imgui.Checkbox(u8'Включено', settings.mafia.enable) then save() end
                    imgui.SameLine()
                    if imgui.Checkbox(u8'Скрытие в реконе', settings.mafia.hideInSpec) then save() end
                    if imgui.InputInt(u8'Кулдаун (мин)', settings.mafia.delay) then save() end

                    imgui.Text(u8'Настройки шрифта')
                    if imgui.InputText(u8'Название шрифта', settings.mafia.font, 128) then updateFont() save() end
                    if imgui.InputInt(u8'Размер шрифта', settings.mafia.font_size) then updateFont() save() end
                    if imgui.Checkbox(u8'Жирный', settings.mafia.bold) then updateFont() save() end
                    if imgui.Checkbox(u8'Тень', settings.mafia.shadow) then updateFont() save() end
                    if imgui.Checkbox(u8'Обводка', settings.mafia.border) then updateFont() save() end
                    if imgui.Checkbox(u8'Наклон', settings.mafia.italics) then updateFont() save() end
                    if imgui.Combo(u8'Выравнивание', settings.mafia.align, ImAligns, #aligns) then save() end

                    if imgui.Button(u8'Позиция', imgui.ImVec2(-1, -1)) then renderWindow[0] = not renderWindow[0] mafiaPosEdit = not mafiaPosEdit end
                elseif tab == 2 then    
                    if imgui.Checkbox(u8'Включено', settings.capture.enable) then save() end
                    imgui.SameLine()
                    if imgui.Checkbox(u8'Скрытие в реконе', settings.capture.hideInSpec) then save() end
                    if imgui.InputInt(u8'Кулдаун (мин)', settings.capture.delay) then save() end
                    
                    imgui.Text(u8'Настройки шрифта')
                    if imgui.InputText(u8'Название шрифта', settings.capture.font, 128) then updateFont() save() end
                    if imgui.InputInt(u8'Размер шрифта', settings.capture.font_size) then updateFont() save() end
                    if imgui.Checkbox(u8'Жирный', settings.capture.bold) then updateFont() save() end
                    if imgui.Checkbox(u8'Тень', settings.capture.shadow) then updateFont() save() end
                    if imgui.Checkbox(u8'Обводка', settings.capture.border) then updateFont() save() end
                    if imgui.Checkbox(u8'Наклон', settings.capture.italics) then updateFont() save() end
                    if imgui.Combo(u8'Выравнивание', settings.capture.align, ImAligns, #aligns) then save() end

                    if imgui.Button(u8'Позиция', imgui.ImVec2(-1, -1)) then renderWindow[0] = not renderWindow[0] capturePosEdit = not capturePosEdit end
                end
                imgui.EndChild()
            end
            imgui.TextWrapped(u8'Источник:')
            imgui.SameLine()
            imgui.Link('https://github.com/syyaaxxlocker/adminScripts', 'https://github.com/syyaaxxlocker/adminScripts')            
            imgui.End()
        end
    end
)

function sampev.onShowDialog(dialogId, style, title, button1, button2, text)
    if title:find("Панель администратора") then
        if currentFlooderType then
            local lines = {}
            local selectedIndex = -1
            local defaultIndex = -1
            local pattern = ''
            
            if currentFlooderType == 'mafia' then pattern = 'Общий список сражений мафий' else pattern = 'Общий список сражений банд' end

            for line in text:gmatch('[^\r\n]+') do
                line = line:gsub('{......}', '')
                table.insert(lines, line)
            end
        
            for i, line in ipairs(lines) do
                if line:find(pattern, 1, true) then
                    selectedIndex = i - 1
                    break
                end
            end
            
            local chosenIndex = selectedIndex ~= -1 and selectedIndex or defaultIndex

            if chosenIndex ~= -1 then
                sampSendDialogResponse(dialogId, 1, chosenIndex, nil)
            end
            
            return false
        elseif isProcessingDialog then
            sampSendDialogResponse(dialogId, 0, nil, nil)
            currentFlooderType = nil
            isProcessingDialog = false
            return false
        end                
    end
    
    if title:find('Список сражений') and currentFlooderType == "mafia" then
        mafiaWars = {}
        
        for line in text:gmatch('[^\r\n]+') do
            if line:find("%d+:%d+%s%d+%.%d+%.%d+%(%d+%s.-%)\t.-\t.-\t.-") then
                local date, biz, mafias, place = line:match("(%d+:%d+%s%d+%.%d+%.%d+%(%d+%s.-%))\t(.-)\t(.-)\t(.-)$") 
                table.insert(mafiaWars, {date = date, biz = biz, mafias = mafias, place = place})
            end
        end

        currentFlooderType = nil
        isProcessingDialog = true
        sampSendDialogResponse(dialogId, 0, nil, nil)
        return false
    end

    if title:find('Список сражений') and currentFlooderType == "capture" then
        ghettoWars = {}
        
        for line in text:gmatch('[^\r\n]+') do
            if line:find("%d+:%d+%s%d+%.%d+%.%d+%(%d+%s.-%)\t.-\t.-\t.-") then
                local date, place, bands, cuptureType = line:match("(%d+:%d+%s%d+%.%d+%.%d+%(%d+%s.-%))\t(.-)\t(.-)\t(.-)$") 
                table.insert(ghettoWars, {date = date, place = place, bands = bands, cuptureType = cuptureType})
            end
        end
        
        currentFlooderType = nil
        isProcessingDialog = true
        sampSendDialogResponse(dialogId, 0, nil, nil)
        return false
    end

    return {dialogId, style, title, button1, button2, text}
end

function sampev.onTogglePlayerSpectating(state)
    isSpectate = state
end

function mafiaRender()
    if not isPauseMenuActive() then        
        local x, y = pos.mafia.x, pos.mafia.y

        if settings.mafia.hideInSpec[0] and isSpectate then
            return
        end

        renderFontDrawTextAlign(mafiaFont, "Забитые стрелы:", x, y - 15, 0xFFFFFFFF, settings.mafia.align[0])
        if #mafiaWars ~= 0 then
            for k, v in ipairs(mafiaWars) do
                renderFontDrawTextAlign(mafiaFont, ("%s - %s"):format(v.date, v.mafias), x, y, 0xFFFFFFFF, settings.mafia.align[0])
                y = y + 17
            end
        else
            renderFontDrawTextAlign(mafiaFont, 'Отсутствуют', x, y, 0xFFFFFFFF, settings.mafia.align[0])
        end
    end
end

function captureRender()
    if not isPauseMenuActive() then
        local x, y = pos.capture.x, pos.capture.y

        if settings.capture.hideInSpec[0] and isSpectate then
            return
        end

        renderFontDrawTextAlign(captureFont, "Забитые капты:", x, y - 15, 0xFFFFFFFF, settings.capture.align[0])
        if #ghettoWars ~= 0 then
            for k, v in ipairs(ghettoWars) do
                
                renderFontDrawTextAlign(captureFont, ("%s - %s"):format(v.date, v.bands), x, y, 0xFFFFFFFF, settings.capture.align[0])
                y = y + 17
            end
        else
            renderFontDrawTextAlign(captureFont, 'Отсутствуют', x, y, 0xFFFFFFFF, settings.capture.align[0])
        end
    end
end

function mafiaFlooder() 
    while true do 
        wait(0)
        if sampIsLocalPlayerSpawned() and not isGamePaused() and not isCursorActive() then
            while (os.clock() - lastDialogWasActive) < 10.00 do wait(0) end
            
            while currentFlooderType do wait(0) end
            currentFlooderType = "mafia"
            
            sampSendChat("/apanel")
            wait(settings.mafia.delay[0] * 60 * 1000)
        end
    end
end

function captureFlooder() 
    while true do 
        wait(0)
        if sampIsLocalPlayerSpawned() and not isGamePaused() and not isCursorActive() then
            while (os.clock() - lastDialogWasActive) < 10.00 do wait(0) end
            
            while currentFlooderType do wait(0) end
            currentFlooderType = "capture"
            
            sampSendChat("/apanel")
            wait(settings.capture.delay[0] * 60 * 1000)
        end
    end
end

function imgui.TextColoredRGB(text)
    local style = imgui.GetStyle()
    local colors = style.Colors
    local ImVec4 = imgui.ImVec4

    local explode_argb = function(argb)
        local a = bit.band(bit.rshift(argb, 24), 0xFF)
        local r = bit.band(bit.rshift(argb, 16), 0xFF)
        local g = bit.band(bit.rshift(argb, 8), 0xFF)
        local b = bit.band(argb, 0xFF)
        return a, r, g, b
    end

    local getcolor = function(color)
        if color:sub(1, 6):upper() == 'SSSSSS' then
            local r, g, b = colors[1].x, colors[1].y, colors[1].z
            local a = tonumber(color:sub(7, 8), 16) or colors[1].w * 255
            return ImVec4(r, g, b, a / 255)
        end
        local color = type(color) == 'string' and tonumber(color, 16) or color
        if type(color) ~= 'number' then return end
        local r, g, b, a = explode_argb(color)
        return imgui.ImVec4(r/255, g/255, b/255, a/255)
    end

    local render_text = function(text_)
        for w in text_:gmatch('[^\r\n]+') do
            local text, colors_, m = {}, {}, 1
            w = w:gsub('{(......)}', '{%1FF}')
            while w:find('{........}') do
                local n, k = w:find('{........}')
                local color = getcolor(w:sub(n + 1, k - 1))
                if color then
                    text[#text], text[#text + 1] = w:sub(m, n - 1), w:sub(k + 1, #w)
                    colors_[#colors_ + 1] = color
                    m = n
                end
                w = w:sub(1, n - 1) .. w:sub(k + 1, #w)
            end
            if text[0] then
                for i = 0, #text do
                    imgui.TextColored(colors_[i] or colors[1], u8(text[i]))
                    imgui.SameLine(nil, 0)
                end
                imgui.NewLine()
            else imgui.Text(u8(w)) end
        end
    end
    render_text(text)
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

function isCursorActive()
    local pci = ffi.new("CURSORINFO")
    pci.cbSize = ffi.sizeof("CURSORINFO")
    ffi.C.GetCursorInfo(pci)
    return (pci.flags == 1)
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

function renderFontDrawTextAlign(font, text, x, y, color, align)
    if not align or align == 0 then -- автоматическое
        local sw, sh = getScreenResolution()
        if x <= sw/3 then renderFontDrawText(font, text, x, y, color)
        elseif x <= sw/1.5 then renderFontDrawText(font, text, x - renderGetFontDrawTextLength(font, text) / 2, y, color)
        else renderFontDrawText(font, text, x - renderGetFontDrawTextLength(font, text), y, color)
        end
    end
    if align == 1 then -- слева
        renderFontDrawText(font, text, x, y, color)
    end

    if align == 2 then -- по центру
        renderFontDrawText(font, text, x - renderGetFontDrawTextLength(font, text) / 2, y, color)
    end

    if align == 3 then -- справа
        renderFontDrawText(font, text, x - renderGetFontDrawTextLength(font, text), y, color)
    end
end

function onWindowMessage(msg, wparam, lparam)
    if wparam == 27 then
        if renderWindow[0] or renderWindow[0] then
            if msg == wm.WM_KEYDOWN then
                consumeWindowMessage(true, false)
            end
            if msg == wm.WM_KEYUP then
                renderWindow[0] = false
            end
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