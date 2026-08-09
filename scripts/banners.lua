local sampev = require('lib.samp.events')
local imgui = require 'mimgui'
local encoding = require 'encoding'
local wm = require("lib.windows.message")
local inicfg = require("inicfg")

encoding.default = 'CP1251'
u8 = encoding.UTF8

local directIni = "banners.ini"
local ini = inicfg.load({
    mimgui = {
        style = 0
    }
}, directIni)

inicfg.save(ini, directIni)

local banners = {}
local checkedBanners = {}
local isChecking = false
local renderWindow = imgui.new.bool(false)
local selected_theme = imgui.new.int(ini.mimgui.style)
local theme_list = {u8"Классика", u8"Серая"}
local ImThemeList = imgui.new['const char*'][#theme_list](theme_list)


imgui.OnInitialize(function()
    imgui.GetIO().IniFilename = nil
    theme(selected_theme[0])
end)

imgui.OnFrame(function() return renderWindow[0] end, function(player)
        local resX, resY = getScreenResolution()
        local sizeX, sizeY = 750, 525
        imgui.SetNextWindowPos(imgui.ImVec2(resX / 2, resY / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
        imgui.SetNextWindowSize(imgui.ImVec2(sizeX, sizeY), imgui.Cond.FirstUseEver)
        if imgui.Begin(u8'Проверка баннеров', renderWindow, imgui.WindowFlags.NoResize + imgui.WindowFlags.NoCollapse) then
            if imgui.Button(isChecking and u8"Выключить" or u8"Включить", imgui.ImVec2(100, 20)) then
                isChecking = not isChecking
                if isChecking then
                    checkedBanners = {}
                    sampSendChat("/apanel")
                end
            end
            imgui.SameLine()
            imgui.Text(u8(string.format("| Проверено: %s", #checkedBanners)))
            imgui.SameLine()
            imgui.SetCursorPosX(595)
            imgui.PushItemWidth(110)
            if imgui.Combo(u8"Тема", selected_theme, ImThemeList, #theme_list) then
                theme(selected_theme[0])
                ini.mimgui.style = selected_theme[0]
                inicfg.save(ini, directIni)
            end
            imgui.PopItemWidth()
            imgui.Separator()
            imgui.Columns(4, 'Table info', true)
            imgui.SetColumnWidth(-1, 40)
            imgui.Text(u8'ID') 
            imgui.NextColumn()
            imgui.SetColumnWidth(-1, 150)
            imgui.Text(u8'Арендатор')
            imgui.NextColumn()
            imgui.SetColumnWidth(-1, 300)
            imgui.Text(u8'Содержимое')
            imgui.NextColumn()
            imgui.SetColumnWidth(-1, 180)
            imgui.SetCursorPosX(imgui.GetCursorPosX() + (imgui.GetColumnWidth() - imgui.CalcTextSize("Взаимодействие").x) * 0.5)
            imgui.Text(u8'Взаимодействие')
            imgui.Columns(1)
            imgui.Separator()
            if imgui.BeginChild('Описания', imgui.ImVec2(-1, 420), true) then
                for _, data in pairs(banners) do
                    imgui.Columns(5, 'banners', true)
                    imgui.SetColumnWidth(-1, 40)
                    imgui.Text(tostring(data.id))
                    imgui.NextColumn()
                    imgui.SetColumnWidth(-1, 150)
                    imgui.Text(data.owner)
                    if imgui.IsItemClicked() then
                        imgui.LogToClipboard()
                        imgui.LogText(data.owner)
                        imgui.LogFinish()
                    end                        
                    imgui.NextColumn()
                    imgui.SetColumnWidth(-1, 300)
                    imgui.Text(u8(data.desc))
                    imgui.NextColumn()
                    imgui.SetColumnWidth(-1, 90)
                    if imgui.Button(u8'Удалить##' .. data.id, imgui.ImVec2(80, 20)) then
                        sampSendChat(string.format("/clearad %s", data.id))
                        -- sampAddChatMessage(string.format("/clearad %s", data.id), -1)
                    end 
                    if imgui.IsItemHovered() then
                        imgui.BeginTooltip()
                        imgui.Text(u8'Нажмите, чтобы очистить баннер игрока.')
                        imgui.EndTooltip()
                    end
                    imgui.NextColumn()
                    imgui.SetColumnWidth(-1, 140)
                    if imgui.Button(u8'Посадить (Offline)##' .. data.id, imgui.ImVec2(140, 20)) then
                        sampSendChat(string.format("/jailoff %s 120 НРП Билборд %s", data.owner, data.id))
                        -- sampAddChatMessage(string.format("/jailoff %s 120 НРП Билборд №%s", data.owner, data.id), -1)
                    end
                    if imgui.IsItemHovered() then
                        imgui.BeginTooltip()
                        imgui.Text(u8'Нажмите, чтобы посадить в деморган на 120 минут по правилу чата 5.23')
                        imgui.EndTooltip()
                    end
                    imgui.Columns(1)
                    imgui.Separator()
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
    
    sampRegisterChatCommand('banners', function() renderWindow[0] = not renderWindow[0] end)

    while true do wait(0) end
end

function sampev.onShowDialog(dialog_id, style, title, bt0, bt1, text)
	if isChecking and title:find("Панель администратора") then
        local pattern = "Мониторинг баннеров"
        
        local selectedIndex = findListInDialog(text, style, pattern, false)

		sampSendDialogResponse(dialog_id, 1, selectedIndex, '')
		return false
	end

    if isChecking and title:find("Просмотр занятых баннеров") then
        text = text:gsub("{......}", "")
        local bannerId = tonumber(text:match("Баннер%s№(%d+)"))
        local bannerOwner = text:match("Арендатор:%s([A-z0-9_]+)\n")
        local bannerDesc = text:match("Арендатор:%s[A-z0-9_]+\n\n(.*)")
        
        if bannerId then
            if checkedBanners[bannerId] then
                isChecking = not isChecking
                sampSendDialogResponse(dialog_id, 0, 0, "")
                return false
            end
            
            local badStringCount = 0
            for _ in bannerDesc:gmatch("Строка") do
                badStringCount = badStringCount + 1
            end
            
            if badStringCount ~= 3 then
                table.insert(banners, {id = bannerId, owner = bannerOwner, desc = bannerDesc})
            end
            
            checkedBanners[bannerId] = true

            sampSendDialogResponse(dialog_id, 1, 0, "")
            return false
        end
    end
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