local cjc = require("carbJsonConfig")
local imgui = require("mimgui")
local encoding = require("encoding")
local wm = require("lib.windows.message")
local sampev = require("lib.samp.events")
local ffi = require("ffi")
local fa = require("fAwesome6_solid")
local vk = require("vkeys")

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

local configPath = "config\\streamzone.json"
local config = {
    streamzone = {
        enable          = imgui.new.bool(false),
        x               = 1000,
        y               = 1000,
        lines           = imgui.new.int(20),
        font            = imgui.new.char[128]('Arial'),
        font_size       = imgui.new.int(12),
        flag            = 0,
        org             = imgui.new.bool(false),
        speed           = imgui.new.bool(false),
        dist            = imgui.new.bool(false),
        align           = imgui.new.int(0),
        hideInSpec      = imgui.new.bool(false),
        sort            = imgui.new.int(0),
        dangerLevel     = imgui.new.int(10),
        normalTextColor = imgui.new.float[4](0.5569, 0.6118, 0.5882, 1.0),
        warnTextColor   = imgui.new.float[4](0.6588, 0.1961, 0.1961, 1.0),
        headerTextColor = imgui.new.float[4](1.0, 1.0, 1.0, 1.0)
    },
    mimgui = {
        style = imgui.new.int(1)
    }
    
}
cjc.load(configPath, config)

local renderWindow = imgui.new.bool(false)
local streamPosEdit = false
local aligns = {u8"Автоматическое", u8"Слева", u8"По центру", u8"Справа"}
local sorts = {u8"В порядке убывания", u8"В порядке возрастания"}
local theme_list = {u8"Классика", u8"Серая"}
local ImAligns = imgui.new['const char*'][#aligns](aligns)
local ImSorts = imgui.new['const char*'][#sorts](sorts)
local ImThemeList = imgui.new['const char*'][#theme_list](theme_list)
local font_flags = {
	shadow = 8,
	strikeout = 32,
	underline = 16,
	border = 4,
	italic = 2,
	bold = 1,
	none = 0
}

function updateFont()
    if font then
        renderReleaseFont(font)
    end
    streamZoneFont = renderCreateFont(ffi.string(config.streamzone.font), config.streamzone.font_size[0], config.streamzone.flag)
end
updateFont()

imgui.OnInitialize(function()
    imgui.GetIO().IniFilename = nil
    fa.Init()
    theme(config.mimgui.style[0])
end)

imgui.OnFrame(function() return renderWindow[0] end, function(player)
        local resX, resY = getScreenResolution()
        imgui.SetNextWindowPos(imgui.ImVec2(resX / 2, resY / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
        imgui.SetNextWindowSize(imgui.ImVec2(490, 460), imgui.Cond.FirstUseEver)
        if imgui.Begin(u8'Чекер зоны стрима', renderWindow, imgui.WindowFlags.NoCollapse + imgui.WindowFlags.NoResize) then
            if imgui.BeginChild('Child', imgui.ImVec2(-1, 400), true) then
                if imgui.Checkbox(u8(string.format("Состояние - [%s]", config.streamzone.enable[0] and "Включен" or "Выключен")), config.streamzone.enable) then config() end                 
                imgui.SameLine()
                if imgui.Checkbox(u8"Скрывать в реконе", config.streamzone.hideInSpec) then config() end
                if imgui.InputInt(u8'Строки', config.streamzone.lines) then updateFont() config() end
                imgui.Separator()
                imgui.Text(u8"Настройка шрифта")
                imgui.PushItemWidth(180)
                if imgui.InputText(u8'##Название шрифта', config.streamzone.font, 128) then updateFont() config() end
                imgui.PopItemWidth()
                imgui.SameLine()
                imgui.PushItemWidth(85)
                if imgui.InputInt(u8'##Размер шрифта', config.streamzone.font_size) then updateFont() config() end
                imgui.SameLine()
                if imgui.Button(fa.ARROWS_UP_DOWN_LEFT_RIGHT, imgui.ImVec2(53.75, 20)) then renderWindow[0] = not renderWindow[0] streamPosEdit = not streamPosEdit end
                imgui.PopItemWidth()
                local bold_int = font_flags.bold
                local bold_flag = bit.band(config.streamzone.flag, bold_int) == bold_int

                if imgui.StatusButton(bold_flag, fa.BOLD, imgui.ImVec2(25, 25)) then
                    config.streamzone.flag = config.streamzone.flag + (bold_flag and -bold_int or bold_int)
                    config()
                    updateFont()
                end
                imgui.SameLine() 
                local border_int = font_flags.border
                local border_flag = bit.band(config.streamzone.flag, border_int) == border_int

                if imgui.StatusButton(border_flag, fa.SQUARE, imgui.ImVec2(25, 25)) then
                    config.streamzone.flag = config.streamzone.flag + (border_flag and -border_int or border_int)
                    config()
                    updateFont()
                end
                imgui.SameLine()
                local italic_int = font_flags.italic
                local italic_flag = bit.band(config.streamzone.flag, italic_int) == italic_int

                if imgui.StatusButton(italic_flag, fa.ITALIC, imgui.ImVec2(25, 25)) then
                    config.streamzone.flag = config.streamzone.flag + (italic_flag and -italic_int or italic_int)
                    config()
                    updateFont()
                end
                imgui.SameLine()
                local shadow_int = font_flags.shadow
                local shadow_flag = bit.band(config.streamzone.flag, shadow_int) == shadow_int

                if imgui.StatusButton(shadow_flag, fa.EYE_LOW_VISION, imgui.ImVec2(25, 25)) then
                    config.streamzone.flag = config.streamzone.flag + (shadow_flag and -shadow_int or shadow_int)
                    config()
                    updateFont()
                end
                imgui.Separator()
                imgui.Text(u8"Сортировка по уровню")
                imgui.SameLine()
                imgui.PushItemWidth(170)
                if imgui.Combo(u8'##Сортировка по уровню', config.streamzone.sort, ImSorts, #sorts) then config() end
                imgui.PopItemWidth()    
                imgui.Text(u8"Выравнивание")
                imgui.SameLine()
                imgui.PushItemWidth(170)
                if imgui.Combo(u8'##Выравнивание', config.streamzone.align, ImAligns, #aligns) then config() end
                imgui.PopItemWidth()
                imgui.Separator()
                imgui.Text(u8"Настройки цвета")
                if imgui.ColorEdit4(u8"Цвет заголовка", config.streamzone.headerTextColor) then config() end
                if imgui.ColorEdit4(u8(string.format("Цвет игроков >%d уровня", config.streamzone.dangerLevel[0])), config.streamzone.normalTextColor) then config() end
                if imgui.ColorEdit4(u8(string.format("Цвет игроков <%d уровня", config.streamzone.dangerLevel[0])), config.streamzone.warnTextColor) then config() end                    
                imgui.Separator()
                imgui.Text(u8'Настройки инфы')
                if imgui.InputInt(u8"Опасный уровень", config.streamzone.dangerLevel) then config() end
                imgui.SameLine()
                imgui.Text(fa.CIRCLE_QUESTION)
                imgui.Tooltip(u8"Уровень ниже этого числа будет выделяться заданным цветом")
                if imgui.Checkbox(u8'Отображение организации', config.streamzone.org) then config() end 
                if imgui.Checkbox(u8'Отображение скорости', config.streamzone.speed) then config() end
                if imgui.Checkbox(u8'Отображение расстояния', config.streamzone.dist) then config() end    
                imgui.EndChild()
            end
            imgui.TextWrapped(u8'Источник:')
            imgui.SameLine()
            imgui.Link('https://github.com/syyaaxxlocker/adminScripts', 'github.com/syyaaxxlocker/adminScripts')            
            imgui.SameLine()
            imgui.SetCursorPosX(310)
            imgui.PushItemWidth(100)
            if imgui.Combo(u8"Тема окна", config.mimgui.style, ImThemeList, #theme_list) then
                theme(config.mimgui.style[0])
                config()
            end
            imgui.PopItemWidth()                   
            imgui.End()
        end
    end
)

function imgui.Tooltip(text)
    if imgui.IsItemHovered() then
        imgui.BeginTooltip()
        imgui.Text(text)
        imgui.EndTooltip()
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
        if renderWindow[0] then
            if msg == wm.WM_KEYDOWN then
                consumeWindowMessage(true, false)
            end
            if msg == wm.WM_KEYUP and not sampIsChatInputActive() then
                renderWindow[0] = false
            end
        end
    end
end

function main()
    while not isSampAvailable() do wait(0) end

    RAK_CLIENT = sampGetRakclientInterface()

    sampRegisterChatCommand('szone', function()
        renderWindow[0] = not renderWindow[0]
    end)

    while true do
        wait(0)

        local is_connected_now = sampIsLocalPlayerConnected()

		if IS_CONNECTED ~= is_connected_now then
			IS_CONNECTED = is_connected_now

			onConnectStateChanged(IS_CONNECTED)
		end

        if config.streamzone.enable[0] then
            streamzone()

            if streamPosEdit then
                showCursor(true, true)
                config.streamzone.x, config.streamzone.y = getCursorPos()

                if wasKeyPressed(0x01) then
                    streamPosEdit = not streamPosEdit
                    renderWindow[0] = not renderWindow[0]
                    showCursor(false, false)
                    config()
                end
            end
        end
    end
end

function sampev.onTogglePlayerSpectating(state)
    isSpectate = state
end

function streamzone()
    if not isPauseMenuActive() then
        if config.streamzone.hideInSpec[0] and isSpectate then
            return
        end

        local x, y = config.streamzone.x, config.streamzone.y
        local fontHeight = renderGetFontDrawHeight(streamZoneFont)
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

        renderFontDrawTextAlign(streamZoneFont, string.format("Зона стрима[Игроков: %d]:", #players), x, y - fontHeight, Float4ToU32(config.streamzone.headerTextColor), config.streamzone.align[0])

        table.sort(players, function(a, b)
            if config.streamzone.sort[0] == 0 then
                return a.lvl > b.lvl
            elseif config.streamzone.sort[0] == 1 then
                return a.lvl < b.lvl
            end
        end)

        for i = #players - config.streamzone.lines[0] + 1, #players do
            if players[i] ~= nil then
                if players[i].lvl < config.streamzone.dangerLevel[0] then
                    renderFontDrawTextAlign(
                        streamZoneFont,
                        ("%s[%s] [LVL: %s]%s%s%s"):format(
                            players[i].nick,
                            players[i].id,
                            players[i].lvl,
                            config.streamzone.org[0] and (" [" .. players[i].org .. "]") or "",
                            config.streamzone.speed[0] and (("- %0.1f km/h"):format(players[i].speed)) or "",
                            config.streamzone.dist[0] and (("- %0.1f m"):format(players[i].distance)) or ""
                        ),
                        x, y,
                        Float4ToU32(config.streamzone.warnTextColor),
                        config.streamzone.align[0]
                    )
                else
                    renderFontDrawTextAlign(
                        streamZoneFont,
                        ("%s[%s] [LVL: %s]%s%s%s"):format(
                            players[i].nick,
                            players[i].id,
                            players[i].lvl,
                            config.streamzone.org[0] and (" [" .. players[i].org .. "]") or "",
                            config.streamzone.speed[0] and ((" - %0.1f km/h"):format(players[i].speed)) or "",
                            config.streamzone.dist[0] and ((" - %0.1f m"):format(players[i].distance)) or ""
                        ),
                        x, y,
                        Float4ToU32(config.streamzone.normalTextColor),
                        config.streamzone.align[0]
                    )
                end
                y = y + fontHeight
            end
        end
    end
end

function Float4ToU32(col)
    local r = math.floor(col[0] * 255 + 0.5)
    local g = math.floor(col[1] * 255 + 0.5)
    local b = math.floor(col[2] * 255 + 0.5)
    local a = math.floor(col[3] * 255 + 0.5)

    return bit.bor(
        bit.lshift(a, 24),
        bit.lshift(r, 16),
        bit.lshift(g, 8),
        b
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
