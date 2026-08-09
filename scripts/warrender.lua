local cjc                   = require("carbJsonConfig")
local imgui                 = require('mimgui')
local encoding              = require('encoding')
local sampev                = require('lib.samp.events')
local ffi                   = require('ffi')
local wm                    = require('lib.windows.message')
local fa                    = require('fAwesome6_solid')

encoding.default            = 'CP1251'
u8                          = encoding.UTF8

local renderWindow          = imgui.new.bool(false)
local tab                   = 1
local lastDialogWasActive   = 0
local mafiaWars             = {}
local ghettoWars            = {}
local isSpectate            = false
local mafiaPosEdit          = false
local capturePosEdit        = false
local currentFlooderType    = nil
local aligns                = {u8"Автоматическое", u8"Слева", u8"По центру", u8"Справа"}
local themes                = {u8"Классика", u8"Серая"}
local ImAligns              = imgui.new['const char*'][#aligns](aligns)
local ImThemeList           = imgui.new['const char*'][#themes](themes)
local font_flags = {
	shadow = 8,
	strikeout = 32,
	underline = 16,
	border = 4,
	italic = 2,
	bold = 1,
	none = 0
}

ffi.cdef[[
    typedef struct {int x; int y;} POINT;
    typedef struct {int cbSize; int flags; int hCursor; POINT ptScreenPos;} CURSORINFO, *PCURSORINFO;
    int GetCursorInfo(PCURSORINFO pci);
]]

local configPath = "config\\warrender.json"
local config = {
    mimgui = {
        style = imgui.new.int(1)
    },
    mafiaRender = {
        enabled     = imgui.new.bool(false),
        x           = 1000,
        y           = 1000,
        font        = imgui.new.char[128]('Arial'),
        font_size   = imgui.new.int(12),
        flag        = 0,
        align       = imgui.new.int(1),
        delay       = imgui.new.int(5),
        hideInSpec  = imgui.new.bool(false)
    },
    captureRender = {
        enabled     = imgui.new.bool(false),
        x           = 1000,
        y           = 1000,
        font        = imgui.new.char[128]('Arial'),
        font_size   = imgui.new.int(12),
        flag        = 0,
        align       = imgui.new.int(1),
        delay       = imgui.new.int(5),
        hideInSpec  = imgui.new.bool(false)
    }
}

cjc.load(configPath, config)

function main()
    while not isSampAvailable() do wait(0) end

    RAK_CLIENT = sampGetRakclientInterface()

    sampRegisterChatCommand('wrender', function() renderWindow[0] = not renderWindow[0] end)

    while not sampIsLocalPlayerSpawned() do wait(0) end
    wait(3000)

    lua_thread.create(mafiaFlooder)
    lua_thread.create(captureFlooder)

    while true do wait(0) 
        if sampIsDialogActive() then
    		lastDialogWasActive = os.clock()
    	end

        local is_connected_now = sampIsLocalPlayerConnected()

		if IS_CONNECTED ~= is_connected_now then
			IS_CONNECTED = is_connected_now

			onConnectStateChanged(IS_CONNECTED)
		end

        if config.mafiaRender.enabled[0] then
            mafiaRender()

            if mafiaPosEdit then
                showCursor(true, true)
                config.mafiaRender.x, config.mafiaRender.y = getCursorPos()

                if wasKeyPressed(0x01) then
                    mafiaPosEdit = not mafiaPosEdit
                    renderWindow[0] = not renderWindow[0]
                    showCursor(false, false)
                    config()
                end
            end
        end

        if config.captureRender.enabled[0] then
            captureRender()

            if capturePosEdit then
                showCursor(true, true)
                config.captureRender.x, config.captureRender.y = getCursorPos()

                if wasKeyPressed(0x01) then
                    capturePosEdit = not capturePosEdit
                    renderWindow[0] = not renderWindow[0]
                    showCursor(false, false)
                    config()
                end
            end
        end
    end
end

function updateFont()
    if font then
        renderReleaseFont(font)
    end
    mafiaFont = renderCreateFont(ffi.string(config.mafiaRender.font), config.mafiaRender.font_size[0], config.mafiaRender.flag)
    captureFont = renderCreateFont(ffi.string(config.captureRender.font), config.captureRender.font_size[0], config.captureRender.flag)
end
updateFont()

imgui.OnInitialize(function()
    imgui.GetIO().IniFilename = nil
    fa.Init()
    theme(config.mimgui.style[0])
end)

imgui.OnFrame(function() return renderWindow[0] and not isGamePaused() end, function(player)
        local resX, resY = getScreenResolution()
        imgui.SetNextWindowPos(imgui.ImVec2(resX / 2, resY / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
        imgui.SetNextWindowSize(imgui.ImVec2(365, 250), imgui.Cond.FirstUseEver)
        if imgui.Begin(u8'Рендер сражений', renderWindow, imgui.WindowFlags.NoCollapse + imgui.WindowFlags.NoResize) then
            if imgui.ButtonActivated(tab == 1, u8'Стрелы') then tab = 1 end
            imgui.SameLine()
            if imgui.ButtonActivated(tab == 2, u8'Капты') then tab = 2 end
            imgui.SameLine()
            imgui.Text(fa.CIRCLE_QUESTION)
            imgui.Tooltip(u8 "Выделено - активно")
            imgui.SameLine()
            imgui.SetCursorPosX(230)
            imgui.PushItemWidth(90)
            if imgui.Combo(u8"Тема", config.mimgui.style, ImThemeList, #themes) then
                theme(config.mimgui.style[0])
                config()
            end
            imgui.PopItemWidth()
            if imgui.BeginChild('Child', imgui.ImVec2(-1, 165), true) then
                if tab == 1 then
                    if imgui.Checkbox(u8(string.format("Состояние - [%s]", config.mafiaRender.enabled[0] and "Включен" or "Выключен")), config.mafiaRender.enabled) then config() end
                    imgui.SameLine()
                    if imgui.Checkbox(u8'Скрывать в реконе', config.mafiaRender.hideInSpec) then config() end
                    imgui.PushItemWidth(210)
                    if imgui.InputInt(u8'Кулдаун (мин)', config.mafiaRender.delay) then config() end
                    imgui.PopItemWidth()
                    imgui.Separator()
                    imgui.Text(u8"Настройка шрифта")
                    imgui.PushItemWidth(180)
                    if imgui.InputText(u8'##Название шрифта', config.mafiaRender.font, 128) then updateFont() config() end
                    imgui.PopItemWidth()
                    imgui.SameLine()
                    imgui.PushItemWidth(85)
                    if imgui.InputInt(u8'##Размер шрифта', config.mafiaRender.font_size) then updateFont() config() end
                    imgui.PopItemWidth()
                    imgui.SameLine()
                    if imgui.Button(fa.ARROWS_UP_DOWN_LEFT_RIGHT, imgui.ImVec2(53.75, 20)) then renderWindow[0] = not renderWindow[0] mafiaPosEdit = not mafiaPosEdit end
                    local bold_int = font_flags.bold
                    local bold_flag = bit.band(config.mafiaRender.flag, bold_int) == bold_int

                    if imgui.StatusButton(bold_flag, fa.BOLD, imgui.ImVec2(25, 25)) then
                        config.mafiaRender.flag = config.mafiaRender.flag + (bold_flag and -bold_int or bold_int)
                        config()
                        updateFont()
                    end
                    imgui.SameLine() 
                    local border_int = font_flags.border
                    local border_flag = bit.band(config.mafiaRender.flag, border_int) == border_int

                    if imgui.StatusButton(border_flag, fa.SQUARE, imgui.ImVec2(25, 25)) then
                        config.mafiaRender.flag = config.mafiaRender.flag + (border_flag and -border_int or border_int)
                        config()
                        updateFont()
                    end
                    imgui.SameLine()
                    local italic_int = font_flags.italic
                    local italic_flag = bit.band(config.mafiaRender.flag, italic_int) == italic_int

                    if imgui.StatusButton(italic_flag, fa.ITALIC, imgui.ImVec2(25, 25)) then
                        config.mafiaRender.flag = config.mafiaRender.flag + (italic_flag and -italic_int or italic_int)
                        config()
                        updateFont()
                    end
                    imgui.SameLine()
                    local shadow_int = font_flags.shadow
                    local shadow_flag = bit.band(config.mafiaRender.flag, shadow_int) == shadow_int

                    if imgui.StatusButton(shadow_flag, fa.EYE_LOW_VISION, imgui.ImVec2(25, 25)) then
                        config.mafiaRender.flag = config.mafiaRender.flag + (shadow_flag and -shadow_int or shadow_int)
                        config()
                        updateFont()
                    end
                    imgui.Separator()
                    imgui.PushItemWidth(125)
                    if imgui.Combo(u8'Выравнивание', config.mafiaRender.align, ImAligns, #aligns) then config() end
                    imgui.PopItemWidth()
                elseif tab == 2 then 
                    if imgui.Checkbox(u8(string.format("Состояние - [%s]", config.captureRender.enabled[0] and "Включен" or "Выключен")), config.captureRender.enabled) then config() end
                    imgui.SameLine()
                    if imgui.Checkbox(u8'Скрывать в реконе', config.captureRender.hideInSpec) then config() end
                    imgui.PushItemWidth(210)
                    if imgui.InputInt(u8'Кулдаун (мин)', config.captureRender.delay) then config() end
                    imgui.PopItemWidth()
                    imgui.Separator()
                    imgui.Text(u8"Настройка шрифта")
                    imgui.PushItemWidth(180)
                    if imgui.InputText(u8'##Название шрифта', config.captureRender.font, 128) then updateFont() config() end
                    imgui.PopItemWidth()
                    imgui.SameLine()
                    imgui.PushItemWidth(85)
                    if imgui.InputInt(u8'##Размер шрифта', config.captureRender.font_size) then updateFont() config() end
                    imgui.PopItemWidth()
                    imgui.SameLine()
                    if imgui.Button(fa.ARROWS_UP_DOWN_LEFT_RIGHT, imgui.ImVec2(53.75, 20)) then renderWindow[0] = not renderWindow[0] capturePosEdit = not capturePosEdit end
                    local bold_int = font_flags.bold
                    local bold_flag = bit.band(config.captureRender.flag, bold_int) == bold_int

                    if imgui.StatusButton(bold_flag, fa.BOLD, imgui.ImVec2(25, 25)) then
                        config.captureRender.flag = config.captureRender.flag + (bold_flag and -bold_int or bold_int)
                        config()
                        updateFont()
                    end
                    imgui.SameLine() 
                    local border_int = font_flags.border
                    local border_flag = bit.band(config.captureRender.flag, border_int) == border_int

                    if imgui.StatusButton(border_flag, fa.SQUARE, imgui.ImVec2(25, 25)) then
                        config.captureRender.flag = config.captureRender.flag + (border_flag and -border_int or border_int)
                        config()
                        updateFont()
                    end
                    imgui.SameLine()
                    local italic_int = font_flags.italic
                    local italic_flag = bit.band(config.captureRender.flag, italic_int) == italic_int

                    if imgui.StatusButton(italic_flag, fa.ITALIC, imgui.ImVec2(25, 25)) then
                        config.captureRender.flag = config.captureRender.flag + (italic_flag and -italic_int or italic_int)
                        config()
                        updateFont()
                    end
                    imgui.SameLine()
                    local shadow_int = font_flags.shadow
                    local shadow_flag = bit.band(config.captureRender.flag, shadow_int) == shadow_int

                    if imgui.StatusButton(shadow_flag, fa.EYE_LOW_VISION, imgui.ImVec2(25, 25)) then
                        config.captureRender.flag = config.captureRender.flag + (shadow_flag and -shadow_int or shadow_int)
                        config()
                        updateFont()
                    end
                    imgui.Separator()
                    imgui.PushItemWidth(125)
                    if imgui.Combo(u8'Выравнивание', config.captureRender.align, ImAligns, #aligns) then config() end
                    imgui.PopItemWidth()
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
            local pattern = ''
            if currentFlooderType == 'mafia' then pattern = 'Общий список сражений мафий' else pattern = 'Общий список сражений банд' end
            
            local selectedIndex = findListInDialog(text, style, pattern, false)

            sampSendDialogResponse(dialogId, 1, selectedIndex, nil)
            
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
        if config.mafiaRender.hideInSpec[0] and isSpectate then
            return
        end
        
        local x, y = config.mafiaRender.x, config.mafiaRender.y
        local fontHeight = renderGetFontDrawHeight(mafiaFont)

        renderFontDrawTextAlign(mafiaFont, "Забитые стрелы:", x, y - fontHeight, 0xFFFFFFFF, config.mafiaRender.align[0])
        if #mafiaWars ~= 0 then
            for k, v in ipairs(mafiaWars) do
                renderFontDrawTextAlign(mafiaFont, string.format("%s - %s", v.date, v.mafias), x, y, 0xFFFFFFFF, config.mafiaRender.align[0])
                y = y + fontHeight
            end
        else
            renderFontDrawTextAlign(mafiaFont, 'Отсутствуют', x, y, 0xFFFFFFFF, config.mafiaRender.align[0])
        end
    end
end

function captureRender()
    if not isPauseMenuActive() then
        if config.captureRender.hideInSpec[0] and isSpectate then
            return
        end
        
        local x, y = config.captureRender.x, config.captureRender.y
        local fontHeight = renderGetFontDrawHeight(captureFont)

        renderFontDrawTextAlign(captureFont, "Забитые капты:", x, y - fontHeight, 0xFFFFFFFF, config.captureRender.align[0])
        if #ghettoWars ~= 0 then
            for k, v in ipairs(ghettoWars) do
                
                renderFontDrawTextAlign(captureFont, string.format("%s - %s", v.date, v.bands), x, y, 0xFFFFFFFF, config.captureRender.align[0])
                y = y + fontHeight
            end
        else
            renderFontDrawTextAlign(captureFont, 'Отсутствуют', x, y, 0xFFFFFFFF, config.captureRender.align[0])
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
            wait(config.mafiaRender.delay[0] * 60 * 1000)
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
            wait(config.captureRender.delay[0] * 60 * 1000)
        end
    end
end

function imgui.Tooltip(text)
    if imgui.IsItemHovered() then
        imgui.BeginTooltip()
        imgui.Text(text)
        imgui.EndTooltip()
    end
end

function imgui.StatusButton(status, ...)
	local button

	if status then
        imgui.PushStyleColor(imgui.Col.Button, imgui.GetStyle().Colors[imgui.Col.CheckMark])
        imgui.PushStyleColor(imgui.Col.ButtonHovered, imgui.GetStyle().Colors[imgui.Col.CheckMark])
        imgui.PushStyleColor(imgui.Col.ButtonActive, imgui.GetStyle().Colors[imgui.Col.CheckMark])

		button = imgui.Button(...)

		imgui.PopStyleColor(3)
	else
		imgui.PushStyleColor(imgui.Col.Button, imgui.GetStyle().Colors[imgui.Col.FrameBg])
		imgui.PushStyleColor(imgui.Col.ButtonHovered, imgui.GetStyle().Colors[imgui.Col.FrameBg])
		imgui.PushStyleColor(imgui.Col.ButtonActive, imgui.GetStyle().Colors[imgui.Col.FrameBg])

		button = imgui.Button(...)

		imgui.PopStyleColor(3)
	end

	return button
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

function onConnectStateChanged(state)
	if state then
        return
	else
		isSpectate = false
	end
end

local pRakClient__IsConnected

function sampIsLocalPlayerConnected()
	local status, err = pcall(function()
		if RAK_CLIENT == 0 then
			return false
		end

		if not pRakClient__IsConnected then
			pRakClient__IsConnected = sampGetRakclientFuncAddressByIndex(18)
		end

		return callMethod(pRakClient__IsConnected, RAK_CLIENT, 1, 0, RAK_CLIENT) == 1
	end)

	return status and err or false
end

function findListInDialog(text, style, linePattern, caseSensitive)
	if caseSensitive == false then
		text = text:lower()
		linePattern = linePattern:lower()
	end

	local lineIndex = 0

	for line in string.gmatch(text, "[^\r\n]+") do
		if string.find(line, linePattern, 1, true) then
			return lineIndex - (style == 5 and 1 or 0)
		end

		lineIndex = lineIndex + 1
	end
    
    return nil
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