local imgui = require('mimgui')
local encoding = require('encoding')
local wm = require('lib.windows.message')
local inicfg = require 'inicfg'
local ffi = require('ffi')

encoding.default = 'CP1251'
u8 = encoding.UTF8

local orgColor = {
    [2147502591] = "Полицай",
    [2147503871] = "СФПД",
    [0368966908] = "Без орги",
    [2164227710] = "Болька",
    [2160918272] = "Мэрия",
    [2164221491] = "Автошкола",
    [2164212992] = "Пожарка",
    [2159918525] = "ТСР",
    [2157536819] = "Армия",
    [2164228096] = "СМИ",
    [2566951719] = "Грув",
    [2580667164] = "Вагос",
    [2580283596] = "Баллас",
    [2566979554] = "Ацтек",
    [2573625087] = "Рифа",
    [2158524536] = "Ночной волк",
    [4285962201] = "Русская мафия",
    [2157314562] = "Якудза",
    [2157523814] = "ЛКН",
    [2159694877] = "Варлок",
    [2161094470] = "Байкер",
    [4278734699] = "СТК",
    [0023486046] = "В маске",
    [0016777215] = "Неизвестно"
}

local directIni = "streamzone.ini"
local config = inicfg.load({
    streamZoneSettings = {
        enable = false,
        x = 1000,
        y = 1000,
        lines = 20,
        font = 'Arial',
        font_size = 12,
        bold = false,
        shadow = false,
        border = false,
        italics = false,
        org = false,
        speed = false,
        dist = false,
        align = 0,
        normalTextColor = 0xFF8e9c96,
        warnTextColor = 0xFFa83232,
        headerTextColor = 0xFFFFFFFF
    },
    mimgui = {
        style = 0
    }
    
}, directIni)
inicfg.save(config, directIni)

local streamZone = {
    enable = imgui.new.bool(config.streamZoneSettings.enable),
    lines = imgui.new.int(config.streamZoneSettings.lines),
    font = imgui.new.char[128](config.streamZoneSettings.font),
    font_size = imgui.new.int(config.streamZoneSettings.font_size),
    bold = imgui.new.bool(config.streamZoneSettings.bold),
    shadow = imgui.new.bool(config.streamZoneSettings.shadow),
    border = imgui.new.bool(config.streamZoneSettings.border),
    italics = imgui.new.bool(config.streamZoneSettings.italics),
    org = imgui.new.bool(config.streamZoneSettings.org),
    speed = imgui.new.bool(config.streamZoneSettings.speed),
    dist = imgui.new.bool(config.streamZoneSettings.dist),
    align = imgui.new.int(config.streamZoneSettings.align),
    normalTextColor = imgui.new.int(config.streamZoneSettings.normalTextColor),
    warnTextColor = imgui.new.int(config.streamZoneSettings.warnTextColor),
    headerTextColor = imgui.new.int(config.streamZoneSettings.headerTextColor),

    style = imgui.new.int(config.mimgui.style)
}

local streamPos = {
    x = config.streamZoneSettings.x,
    y = config.streamZoneSettings.y
}

function explode_argb(argb)
    local a = bit.band(bit.rshift(argb, 24), 0xFF)
    local r = bit.band(bit.rshift(argb, 16), 0xFF)
    local g = bit.band(bit.rshift(argb, 8), 0xFF)
    local b = bit.band(argb, 0xFF)
    return a, r, g, b
end

function save()
    config.streamZoneSettings.enable = streamZone.enable[0]
    config.streamZoneSettings.lines = streamZone.lines[0]
    config.streamZoneSettings.font = ffi.string(streamZone.font)
    config.streamZoneSettings.font_size = streamZone.font_size[0]
    config.streamZoneSettings.bold = streamZone.bold[0]
    config.streamZoneSettings.shadow = streamZone.shadow[0]
    config.streamZoneSettings.border = streamZone.border[0]
    config.streamZoneSettings.italics = streamZone.italics[0]
    config.streamZoneSettings.org = streamZone.org[0]
    config.streamZoneSettings.speed = streamZone.speed[0]
    config.streamZoneSettings.dist = streamZone.dist[0]
    config.streamZoneSettings.align = streamZone.align[0]
    config.streamZoneSettings.headerTextColor = streamZone.headerTextColor[0]
    config.streamZoneSettings.normalTextColor = streamZone.normalTextColor[0]
    config.streamZoneSettings.warnTextColor = streamZone.warnTextColor[0]
    config.streamZoneSettings.x = streamPos.x
    config.streamZoneSettings.y = streamPos.y

    config.mimgui.style = streamZone.style[0]
    inicfg.save(config, directIni)
end

colorPicker = {}

setmetatable(colorPicker, {
	__call = function(_, color)
		local a, r, g, b = explode_argb(color)
		return imgui.new.float[4](r / 255, g / 255, b / 255, a / 255)
	end
})

local headerColor = colorPicker(streamZone.headerTextColor[0])
local normalTextColor = colorPicker(streamZone.normalTextColor[0])
local warnTextColor = colorPicker(streamZone.warnTextColor[0])
local aligns = {u8"Автоматическое", u8"Слева", u8"По центру", u8"Справа"}
local ImAligns = imgui.new['const char*'][#aligns](aligns)
local theme_list = {u8"Классика", u8"Серая"}
local ImThemeList = imgui.new['const char*'][#theme_list](theme_list)

function updateFont()
    if font then
        renderReleaseFont(font)
    end
    streamZoneFont = renderCreateFont(ffi.string(streamZone.font), streamZone.font_size[0], (streamZone.bold[0] and 1 or 0) + (streamZone.italics[0] and 2 or 0) + (streamZone.border[0] and 4 or 0) + (streamZone.shadow[0] and 8 or 0))
end
updateFont()

local renderWindow = imgui.new.bool(false)
local tab = 1
local streamPosEdit = false

imgui.OnInitialize(function()
    imgui.GetIO().IniFilename = nil
    theme(streamZone.style[0])
end)

imgui.OnFrame(function() return renderWindow[0] end, function(player)
        local resX, resY = getScreenResolution()
        local sizeX, sizeY = 490, 530
        imgui.SetNextWindowPos(imgui.ImVec2(resX / 2, resY / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
        imgui.SetNextWindowSize(imgui.ImVec2(sizeX, sizeY), imgui.Cond.FirstUseEver)
        if imgui.Begin(u8'Чекер зоны стрима', renderWindow, imgui.WindowFlags.NoCollapse + imgui.WindowFlags.NoResize) then
            if imgui.BeginChild('Child', imgui.ImVec2(-1, 470), true) then
                if tab == 1 then
                    if imgui.Checkbox(u8(string.format("Состояние - [%s]", streamZone.enable[0] and "Включен" or "Выключен")), streamZone.enable) then save() end                 
                    if imgui.InputInt(u8'Строки', streamZone.lines) then updateFont() save() end
                    imgui.Separator()
                    imgui.Text(u8'Настройки шрифта')
                    if imgui.InputText(u8'Название шрифта', streamZone.font, 128) then updateFont() save() end
                    if imgui.InputInt(u8'Размер шрифта', streamZone.font_size) then updateFont() save() end
                    if imgui.Checkbox(u8'Жирный', streamZone.bold) then updateFont() save() end
                    if imgui.Checkbox(u8'Тень', streamZone.shadow) then updateFont() save() end
                    if imgui.Checkbox(u8'Обводка', streamZone.border) then updateFont() save() end
                    if imgui.Checkbox(u8'Италик', streamZone.italics) then updateFont() save() end
                    imgui.Separator()
                    imgui.Text(u8"Настройки цвета")
                    if imgui.ColorEdit4(u8"Цвет заголовка", headerColor) then
                        streamZone.headerTextColor[0] = rgba_to_argb(headerColor[0], headerColor[1], headerColor[2], headerColor[3])
                        save()
                    end
                    if imgui.ColorEdit4(u8"Цвет игроков >10 уровня", normalTextColor) then
                        streamZone.normalTextColor[0] = rgba_to_argb(normalTextColor[0], normalTextColor[1], normalTextColor[2], normalTextColor[3])
                        save()
                    end
                    if imgui.ColorEdit4(u8"Цвет игроков <10 уровня", warnTextColor) then
                        streamZone.warnTextColor[0] = rgba_to_argb(warnTextColor[0], warnTextColor[1], warnTextColor[2], warnTextColor[3])
                        save()
                    end                    
                    imgui.Separator()
                    imgui.Text(u8'Настройки инфы')
                    if imgui.Checkbox(u8'Отображение организации', streamZone.org) then updateFont() save() end 
                    if imgui.Checkbox(u8'Отображение скорости', streamZone.speed) then updateFont() save() end
                    if imgui.Checkbox(u8'Отображение расстояния', streamZone.dist) then updateFont() save() end
                    imgui.Separator()
                    if imgui.Combo(u8'Выравнивание', streamZone.align, ImAligns, #aligns) then save() end
                    imgui.Separator()                    
                    if imgui.Button(u8'Позиция', imgui.ImVec2(-1, -1)) then
                        renderWindow[0] = not renderWindow[0] 
                        streamPosEdit = not streamPosEdit 
                    end
                end            
                imgui.EndChild()
            end
            imgui.TextWrapped(u8'Источник:')
            imgui.SameLine()
            imgui.Link('https://github.com/syyaaxxlocker/adminScripts', 'github.com/syyaaxxlocker/adminScripts')            
            imgui.SameLine()
            imgui.SetCursorPosX(310)
            imgui.PushItemWidth(100)
            if imgui.Combo(u8"Тема окна", streamZone.style, ImThemeList, #theme_list) then
                theme(streamZone.style[0])
                save()
            end
            imgui.PopItemWidth()                   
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

function main()
    while not isSampAvailable() do wait(0) end

    sampRegisterChatCommand('szone', function()
        renderWindow[0] = not renderWindow[0]
    end)

    sampRegisterChatCommand('ss', function(arg)
        sampAddChatMessage(sampGetPlayerColor(arg), -1)
    end)
    while true do
        wait(0)

        if streamZone.enable[0] then
            streamzone()

            if streamPosEdit then
                showCursor(true, true)
                streamPos.x, streamPos.y = getCursorPos()

                if wasKeyPressed(0x01) then
                    streamPosEdit = not streamPosEdit
                    renderWindow[0] = not renderWindow[0]
                    showCursor(false, false)
                    save()
                end
            end
        end
    end
end

function streamzone()
    if not isPauseMenuActive() then
        local x, y = streamPos.x, streamPos.y
        local players = {}

        for _, v in pairs(getAllChars()) do
            local res, id = sampGetPlayerIdByCharHandle(v)
            
            if res and v ~= PLAYER_PED then
                local px, py, pz = getCharCoordinates(PLAYER_PED)
                local vx, vy, vz = getCharCoordinates(v)
                local dist = getDistanceBetweenCoords3d(vx, vy, vz + 0.5, px, py, pz + 0.5)
                table.insert(players, {
                    id = id, 
                    nick = sampGetPlayerNickname(id),
                    onfoot = isCharOnFoot(v),
                    lvl = sampGetPlayerScore(id),
                    speed = getCharSpeed(v),
                    distance = dist,
                    org = orgColor[sampGetPlayerColor(id)] or 'Неизвестно'
                }) 
            end
        end

        renderFontDrawTextAlign(streamZoneFont, string.format("Зона стрима[Игроков: %d]:", #players), x, y - 15, streamZone.headerTextColor[0], streamZone.align[0])

        table.sort(players, function(a, b)
            return a.lvl < b.lvl
        end)

        for i = #players - streamZone.lines[0] + 1, #players do
            if players[i] ~= nil then
                if players[i].lvl < 10 then
                    renderFontDrawTextAlign(
                        streamZoneFont,
                        ("%s[%s] [LVL: %s]%s%s%s"):format(
                            players[i].nick,
                            players[i].id,
                            players[i].lvl,
                            streamZone.org[0] and (" [" .. players[i].org .. "]") or "",
                            streamZone.speed[0] and (("- %0.1f km/h"):format(players[i].speed)) or "",
                            streamZone.dist[0] and (("- %0.1f m"):format(players[i].distance)) or ""
                        ),
                        x, y,
                        streamZone.warnTextColor[0],
                        streamZone.align[0]
                    )
                else
                    renderFontDrawTextAlign(
                        streamZoneFont,
                        ("%s[%s] [LVL: %s]%s%s%s"):format(
                            players[i].nick,
                            players[i].id,
                            players[i].lvl,
                            streamZone.org[0] and (" [" .. players[i].org .. "]") or "",
                            streamZone.speed[0] and ((" - %0.1f km/h"):format(players[i].speed)) or "",
                            streamZone.dist[0] and ((" - %0.1f m"):format(players[i].distance)) or ""
                        ),
                        x, y,
                        streamZone.normalTextColor[0],
                        streamZone.align[0]
                    )
                end
                y = y + 15
            end
        end
    end
end

function rgba_to_argb(r, g, b, a)
    local A = math.floor(a * 255 + 0.5)
    local R = math.floor(r * 255 + 0.5)
    local G = math.floor(g * 255 + 0.5)
    local B = math.floor(b * 255 + 0.5)

    return bit.bor(
        bit.lshift(A, 24),
        bit.lshift(R, 16),
        bit.lshift(G, 8),
        B
    )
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