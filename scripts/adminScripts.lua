local cjc = require("carbJsonConfig")
local imgui = require("mimgui")
local ffi = require("ffi")
local encoding = require("encoding")
local wm = require("lib.windows.message")
local sampev = require("lib.samp.events")
local vk = require("vkeys")
local fa = require('fAwesome6_solid')

ffi.cdef[[
    typedef struct {int x; int y;} POINT;
    typedef struct {int cbSize; int flags; int hCursor; POINT ptScreenPos;} CURSORINFO, *PCURSORINFO;
    int GetCursorInfo(PCURSORINFO pci);
]]

encoding.default = 'CP1251'
u8 = encoding.UTF8

local font_flag = require('moonloader').font_flag
-->> str lib (https://www.blast.hk/threads/147968/) <<--
local mt = getmetatable("String") function mt.__index:insert(implant, pos)     if pos == nil then         return self .. implant     end     return self:sub(1, pos) .. implant .. self:sub(pos + 1) end  function mt.__index:extract(pattern)     self = self:gsub(pattern, "")     return self end  function mt.__index:array()     local array = {}     for s in self:sub(".") do         array[#array + 1] = s     end     return array end  function mt.__index:isEmpty()     return self:find("%S") == nil end  function mt.__index:isDigit()     return self:find("%D") == nil end  function mt.__index:isAlpha()     return self:find("[%d%p]") == nil end  function mt.__index:split(sep, plain)     assert(not sep:isEmpty(), "Empty separator")         result, pos = {}, 1     repeat         local s, f = self:find(sep or " ", pos, plain)         result[#result + 1] = self:sub(pos, s and s - 1)         pos = f and f + 1     until pos == nil     return result end  local orig_lower = string.lower function mt.__index:lower()     for i = 192, 223 do         self = self:gsub(string.char(i), string.char(i + 32))     end     self = self:gsub(string.char(168), string.char(184))     return orig_lower(self) end  local orig_upper = string.upper function mt.__index:upper()     for i = 224, 255 do         self = self:gsub(string.char(i), string.char(i - 32))     end     self = self:gsub(string.char(184), string.char(168))     return orig_upper(self) end  function mt.__index:isSpace()     return self:find("^[%s%c]+$") ~= nil end  function mt.__index:isUpper()     return self:upper() == self end  function mt.__index:isLower()     return self:lower() == self end  function mt.__index:isSimilar(str)     return self == str end  function mt.__index:isTitle()     local p = self:find("[A-zА-яЁё]")     local let = self:sub(p, p)     return let:isSimilar(let:upper()) end  function mt.__index:startsWith(str)     return self:sub(1, #str):isSimilar(str) end  function mt.__index:endsWith(str)     return self:sub(#self - #str + 1, #self):isSimilar(str) end  function mt.__index:capitalize()     local cap = self:sub(1, 1):upper()     self = self:gsub("^.", cap)     return self end  function mt.__index:tabsToSpace(count)     local spaces = (" "):rep(count or 4)     self = self:gsub("\t", spaces)     return self end  function mt.__index:spaceToTabs(count)     local spaces = (" "):rep(count or 4)     self = self:gsub(spaces, "t")     return self end  function mt.__index:center(width, char)     local len = width - #self     local s = string.rep(char or " ", len)      return s:insert(self, math.ceil(len / 2)) end  function mt.__index:count(search, p1, p2)     assert(not search:isEmpty(), "Empty search")     local area = self:sub(p1 or 1, p2 or #self)     local count, pos = 0, p1 or 1     repeat         local s, f = area:find(search, pos, true)         count = s and count + 1 or count         pos = f and f + 1     until pos == nil     return count end  function mt.__index:trimEnd()     self = self:gsub("%s*$", "")     return self end  function mt.__index:trimStart()     self = self:gsub("^%s*", "")     return self end  function mt.__index:trim()     self = self:match("^%s*(.-)%s*$")     return self end  function mt.__index:swapCase()     local result = {}     for s in self:gmatch(".") do         if s:isAlpha() then             s = s:isLower() and s:upper() or s:lower()         end         result[#result + 1] = s     end     return table.concat(result) end  function mt.__index:splitEqually(width)     assert(width > 0, "Width less than zero")     assert(width <= self:len(), "Width is greater than the string length")     local result, i = {}, 1     repeat         if #result == 0 or #result[#result] >= width then             result[#result + 1] = ""         end         result[#result] = result[#result] .. self:sub(i, i)         i = i + 1     until i > #self     return result end  function mt.__index:rFind(pattern, pos, plain)     local i = pos or #self     repeat         local result = { self:find(pattern, i, plain) }         if next(result) ~= nil then             return table.unpack(result)         end         i = i - 1     until i <= 0     return nil end  function mt.__index:wrap(width)     assert(width > 0, "Width less than zero")     assert(width < self:len(), "Width is greater than the string length")     local pos = 1     self = self:gsub("(%s+)()(%S+)()", function(sp, st, word, fi)         if fi - pos > (width or 72) then             pos = st             return "\n" .. word         end     end)        return self end  function mt.__index:levDist(str)     if #self == 0 then         return #str     elseif #str == 0 then         return #self     elseif self == str then         return 0     end          local cost = 0     local matrix = {}     for i = 0, #self do matrix[i] = {}; matrix[i][0] = i end     for i = 0, #str do matrix[0][i] = i end     for i = 1, #self, 1 do         for j = 1, #str, 1 do             cost = self:byte(i) == str:byte(j) and 0 or 1             matrix[i][j] = math.min(                 matrix[i - 1][j] + 1,                 matrix[i][j - 1] + 1,                 matrix[i - 1][j - 1] + cost             )         end     end     return matrix[#self][#str] end  function mt.__index:getSimilarity(str)     local dist = self:levDist(str)     return 1 - dist / math.max(#self, #str) end

local font_flags = {
	shadow = 8,
	strikeout = 32,
	underline = 16,
	border = 4,
	italic = 2,
	bold = 1,
	none = 0
}

local configPath = "config\\adminScripts.json"
local config = {
    mimgui = {
        style = imgui.new.int(1)
    },
    checkupbiz = {
        bizIds = {
            0, 1, 2, 7, 19, 20, 21, 23, 25, 28, 29, 31, 42, 48, 58, 59, 65, 66, 67,
            87, 96, 98, 101, 115, 116, 117, 118, 121, 126, 136, 137, 159, 165, 174,
            175, 176, 177, 211, 212, 213, 220, 221, 222, 227, 232, 237, 238, 239,
            262, 264, 265, 268, 275, 276, 277, 278, 281, 282, 283, 284, 286, 287,
            291, 293, 300, 316, 317, 318, 319, 331, 332, 333, 334, 335, 336, 337,
            338, 339, 340, 341, 342, 343, 344, 345, 346, 348, 354, 359, 429, 430,
            431, 432, 433, 434, 435, 436, 437, 439, 440, 441, 442, 460
        },
    },
    adminChecker = {
        enabled     = imgui.new.bool(true),
        x           = 500,
        y           = 500,
        font        = imgui.new.char[128]('Arial'),
        font_size   = imgui.new.int(12),
        flag        = font_flags.bold + font_flags.border,
        align       = imgui.new.int(1),
        hideInSpec  = imgui.new.bool(false)
    },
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
        hideInRecon     = imgui.new.bool(false),
        normalTextColor = imgui.new.float[4](0.5569, 0.6118, 0.5882, 1.0),
        warnTextColor   = imgui.new.float[4](0.6588, 0.1961, 0.1961, 1.0),
        headerTextColor = imgui.new.float[4](1.0, 1.0, 1.0, 1.0)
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
    },
    farchatRender = {
        enabled     = imgui.new.bool(false),
        x           = 1000,
        y           = 1000,
        lines       = imgui.new.int(20),
        font        = imgui.new.char[128]('Arial'),
        font_size   = imgui.new.int(12),
        flag        = 0,
        align       = imgui.new.int(1),
        hideInSpec  = imgui.new.bool(false),
        format      = imgui.new.int(0),
        blacklist   = {"Отошёл"}
    },
    adcalling = {
        beforeMsg   = "Всем привет! На форуме открыты обзвоны на посты лидеров следующих фракций:",
        afterMsg    = "За успешный срок на лидерке - 1500+ AZ. За достижение 3 уровня адм. - 10k AZ. Ждем Ваc!"
    },
    airbrake_speed = 5, --TODO
    anything = {
        beautifulcp = imgui.new.bool(false),
        apass = ""
    }
}

cjc.load(configPath, config)

invisibleFont = renderCreateFont("Trebuchet MS", 20, font_flags.shadow + font_flags.border)

chatQueue = {}
chatQueue.queue = {}
chatQueue.timer = 0

setmetatable(chatQueue, {
	__call = function(chatQueue, text, ...)
		local text = tostring(text)

		table.insert(chatQueue.queue, string.format(text, ...))
	end
})

local resX, resY= getScreenResolution()
local isAirBrakeActive = false
local player_last_set_pos = -1

local airbrake = {}
airbrake.vec = {}
airbrake.tSync = 0
airbrake.update_delay = 1

local notify = {}

notify.push = nil

function notify.show(text, ...)
	notify.push = {
		text = string.format(text, ...),
		start = os.clock()
	}
end

local recon = {}
recon.isSpectate = false
recon.playerId = nil
recon.vehicleId = nil
recon.isCar = false

local adminChecker = {
    list = {
        {},
        {},
        {},
        {},
        {},
        {},
        {},
        {},
    },
	levels = {
		{
			color = "64C9DD",
			name = "Мл. Модератор"
		},
		{
			color = "479EC3",
			name = "Модератор"
		},
		{
			color = "D68A52",
			name = "Ст. Модератор"
		},
		{
			color = "4758CC",
			name = "Администратор"
		},
		{
			color = "A85DF3",
			name = "Куратор"
		},
		{
			color = "53CC7A",
			name = "Заместитель ГА"
		},
		{
			color = "42BC39",
			name = "Главный Администратор"
		},
		{
			color = "FFCC00",
			name = "Основатель"
		}
	},
    total = 0,
    total_afk = 0,
    collected = 0,
    last_update = -1,
    update_delay = 10,
    report_count = 0,
    processing_update = false,
    pos_edit = false
}

setmetatable(adminChecker.list, {
	__call = function(searchTable, searchParam)
		if searchParam == "self" or searchParam == "me" then
			searchParam = "1"
		end

		local playerId = tonumber(searchParam)
		if playerId ~= nil and sampIsPlayerConnected(playerId) then
			searchParam = sampGetPlayerNickname(playerId)
		end

		if type(searchParam) == "string" then
			for levelIndex, levelTable in ipairs(searchTable) do
				for adminIndex, adminData in ipairs(levelTable) do
					if adminData.nick == searchParam then
						return adminData
					end
				end
			end
		end

		return nil
	end,
    __index = function(table, key)
        if key == "afk_all" then
            return function(self)
                local count = 0
                for _, levelTable in ipairs(self) do
                    for _, adminData in ipairs(levelTable) do
                        if adminData.afk > 0 then
                            count = count + 1
                        end
                    end
                end
                return count
            end
        end

        return rawget(table, key)
    end
})

local fractions = {
    ["Государственные"] = {
        'Армия ЛС', 'Армия СФ', 'ТСР',
        'СФПД', 'ЛСПД', 'РКШД', 'ЛВПД', 'FBI',
        'Больница ЛС', 'Больница ЛВ', 'Пожарная часть',
        'СМИ ЛС', 'Судья', "Центр лицензирования"
    },
    ["Нелегальные"] = {
        'LCN', 'TRB', 'Russian Mafia', 'Yakuza', 'Warlock MC',
        'Grove', 'Ballas', 'Vagos', 'Aztec', 'Rifa', 'Night Wolves'
    }
}
local categories = {"Государственные", "Нелегальные"}
local selected = {}
for _, category in ipairs(categories) do
    selected[category] = {}
    for i = 1, #fractions[category] do
        selected[category][i] = imgui.new.bool(false)
    end
end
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
local fuckArzDevelopers = {
    ["2632.2126464844 1184.82421875 10.820300102234"] = "[LV] Радиостанция",
    ["-1964.3048095703 463.46530151367 35.171901702881"] = "[SF] Радиостанция"
}
local grayLinePatterns      = {'выговор', 'уволил', 'выгнал', 'отобрал', 'повестку'}
local blueLinePatterns      = {'КПЗ', 'занёс игрока'}
local storages              = {}
local farchat               = {}
local flats                 = {}
local banners               = {}
local checkedBanners        = {}
local isCheckingBanners     = false
local mafiaWars             = {}
local ghettoWars            = {}
local isInvisible           = false
local mafiaPosEdit          = false
local capturePosEdit        = false
local farchatPosEdit        = false
local isCaptureChecked      = false
local isMafiaChecked        = false
local bizIds                = {}
local checkedBiz            = {}
local orgs                  = {}
local checkBizState         = false
local checkFamState         = false
local bizChecked            = 0
local famChecked            = 0
local lastDialogWasActive   = 0
local tab                   = 1
local checkupTab            = 1
local isSpectate            = false
local propertiesTab         = 1
local blacklistSelect       = 0
local addInBlacklistField   = imgui.new.char[128]()
local beforeMsgField        = imgui.new.char[512](u8(config.adcalling.beforeMsg))
local afterMsgField         = imgui.new.char[512](u8(config.adcalling.afterMsg))
local apassField            = imgui.new.char[32](u8(config.anything.apass))
local checkFamily           = ""
local streamPosEdit         = false
local aligns                = {u8"Автоматическое", u8"Слева", u8"По центру", u8"Справа"}
local formats               = {u8"[Время]: текст - ник(id)", u8"[Время]: текст - ник[id]", u8"[Время]: текст - ник(id) (дистанция)", u8"[Время]: текст - ник[id] (дистанция)", u8"[Время] ник(id): текст", u8"[Время] ник[id]: текст", u8"[Время] (дистанция) ник(id): текст", u8"[Время] (дистанция) ник[id]: текст"}
local ImFormats             = imgui.new['const char*'][#formats](formats)
local ImAligns              = imgui.new['const char*'][#aligns](aligns)
local WinState              = imgui.new.bool()
local bizInputText          = imgui.new.char[4096](table.concat(config.checkupbiz.bizIds, ", "))
local selected_theme        = imgui.new.int(config.mimgui.style)
local theme_list            = {u8"Классика", u8"Серая"}
local ImThemeList           = imgui.new['const char*'][#theme_list](theme_list)

function main()
    while not isSampAvailable() do wait(0) end
    
    if not doesFileExist(configPath) then
        cjc.save(configPath, config)
    end

    sampRegisterChatCommand('ass', function() WinState[0] = not WinState[0] end)
    RAK_CLIENT = sampGetRakclientInterface()
	IS_CONNECTED = sampIsLocalPlayerConnected()
    while not sampIsLocalPlayerSpawned() do wait(0) end
    wait(3000)
    sampSendChat("/apanel")

    lua_thread.create(mafiaFlooder)
    lua_thread.create(captureFlooder)    
     
    cheatAB()

    while true do wait(0) 
        if #chatQueue.queue > 0 and os.clock() - chatQueue.timer >= 1.3 then
            sampSendChat(chatQueue.queue[1], -1)
            table.remove(chatQueue.queue, 1)
            chatQueue.timer = os.clock()
        end
        
        if notify.push ~= nil then
            textWidth = renderGetFontDrawTextLength(defaultFont, notify.push.text)
            textHeight = renderGetFontDrawHeight(defaultFont)
            renderFontDrawText(defaultFont, notify.push.text, (resX - textWidth) / 2, resY - textHeight - 30, 0xFFFFFFFF)
            if os.clock() - notify.push.start > 2 then
                notify.push = nil
            end
        end
		
        local is_connected_now = sampIsLocalPlayerConnected()

		if IS_CONNECTED ~= is_connected_now then
			IS_CONNECTED = is_connected_now

			onConnectStateChanged(IS_CONNECTED)
		end
    
        if sampIsDialogActive() then
    		lastDialogWasActive = os.clock()
    	end
        
        if isKeyJustPressed(vk.VK_RSHIFT) then
            isAirBrakeActive = not isAirBrakeActive
            toggleAirbrake(isAirBrakeActive)
        end 
        
        if isInvisible then            
            textWidth = renderGetFontDrawTextLength(invisibleFont, "> НЕВИДИМКА <")
            textHeight = renderGetFontDrawHeight(invisibleFont)
            renderFontDrawText(invisibleFont, "> НЕВИДИМКА <", (resX - textWidth) / 2, resY - textHeight - 150, 0x4de9e9e9)
        end

        if config.adminChecker.enabled[0] then
            admins_render()
            
            if adminChecker.pos_edit then
                showCursor(true, true)
                config.adminChecker.x, config.adminChecker.y = getCursorPos()

                if wasKeyPressed(0x01) then
                    adminChecker.pos_edit = not adminChecker.pos_edit
                    WinState[0] = not WinState[0]
                    showCursor(false, false)
                    config()
                end
            end
        end

        if config.streamzone.enable[0] then
            streamzone()

            if streamPosEdit then
                showCursor(true, true)
                config.streamzone.x, config.streamzone.y = getCursorPos()

                if wasKeyPressed(0x01) then
                    streamPosEdit = not streamPosEdit
                    WinState[0] = not WinState[0]
                    showCursor(false, false)
                    config()
                end
            end
        end

        if config.mafiaRender.enabled[0] then
            mafiaRender()

            if mafiaPosEdit then
                showCursor(true, true)
                config.mafiaRender.x, config.mafiaRender.y = getCursorPos()

                if wasKeyPressed(0x01) then
                    mafiaPosEdit = not mafiaPosEdit
                    WinState[0] = not WinState[0]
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
                    WinState[0] = not WinState[0]
                    showCursor(false, false)
                    config()
                end
            end
        end
        
        if config.farchatRender.enabled[0] then
            farchatRender()

            if farchatPosEdit then
                showCursor(true, true)
                config.farchatRender.x, config.farchatRender.y = getCursorPos()

                if wasKeyPressed(0x01) then
                    farchatPosEdit = not farchatPosEdit
                    WinState[0] = not WinState[0]
                    showCursor(false, false)
                    config()
                end
            end
        end
    end
end

function onConnectStateChanged(arg_595_0)
	if arg_595_0 then
        print(1)
	else
		adminsChecker.update_timer = -1

		for iter_595_0 = 1, #adminsChecker.levels do
			adminsChecker.list[iter_595_0] = {}
		end

		recon.isSpec = false

		if isInvisible then
			isInvisible = false
		end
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
function updateFont()
    if font then
        renderReleaseFont(font)
    end
    streamZoneFont = renderCreateFont(ffi.string(config.streamzone.font), config.streamzone.font_size[0], config.streamzone.flag)
    mafiaFont = renderCreateFont(ffi.string(config.mafiaRender.font), config.mafiaRender.font_size[0], config.mafiaRender.flag)
    captureFont = renderCreateFont(ffi.string(config.captureRender.font), config.captureRender.font_size[0], config.captureRender.flag)
    farchatFont = renderCreateFont(ffi.string(config.farchatRender.font), config.farchatRender.font_size[0], config.farchatRender.flag)
    adminCheckerFont = renderCreateFont(ffi.string(config.adminChecker.font), config.adminChecker.font_size[0], config.adminChecker.flag)
    defaultFont = renderCreateFont("Trebuchet MS", 14, font_flags.shadow + font_flags.border)
end
updateFont()

imgui.OnInitialize(function()
    imgui.GetIO().IniFilename = nil
    fa.Init()
    theme(selected_theme[0])
end)

imgui.OnFrame(function() return WinState[0] end, function(player)
        imgui.SetNextWindowPos(imgui.ImVec2(resX / 2, resY / 2), imgui.Cond.FirstUseEver, imgui.ImVec2(0.5, 0.5))
        imgui.SetNextWindowSize(imgui.ImVec2(900, 600), imgui.Cond.Always + imgui.WindowFlags.NoScrollbar)
        if imgui.Begin('Check-up Top-Bussiness', WinState, imgui.WindowFlags.NoResize + imgui.WindowFlags.NoCollapse) then
            for numberTab, nameTab in pairs({'Топовое имущество', 'Имущ. без налогов', 'Рендеры', 'Админ Чекер', 'Чекер стрима', 'Баннеры', 'Реклама обзвонов', 'Прочее'}) do 
                if imgui.ButtonActivated(tab == numberTab, u8(nameTab), imgui.ImVec2(135,24)) then 
                    tab = numberTab
                end
            end
            imgui.SetCursorPos(imgui.ImVec2(150, 28))
            if imgui.BeginChild("checker", imgui.ImVec2(-1, -1), true) then
                if tab == 1 then
                    for checkupNumberTab, checkupNameTab in pairs({"Бизнесы", "Частные орги", "Скопировать всё"}) do 
                        if imgui.ButtonActivated(checkupTab == checkupNumberTab, u8(checkupNameTab), imgui.ImVec2(135,24)) then 
                            checkupTab = checkupNumberTab
                        end
                        imgui.SameLine()
                    end
                    imgui.NewLine()
                    imgui.Separator()
                    if checkupTab == 1 then
                        imgui.Columns(3, 'Biz Table info', true)
                        imgui.Text(u8'Айди бизнеса') imgui.SetColumnWidth(-1, 250)
                        imgui.NextColumn()
                        imgui.Text(u8'Владелец') 
                        imgui.NextColumn()
                        imgui.Text(u8'Заместители') 
                        imgui.Columns(1)
                        imgui.Separator()
                        if imgui.BeginChild("bizinfo", imgui.ImVec2(-1, 488), true) then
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
                        if imgui.Button(string.format("%s (%s / %s)", checkBizState and u8"Остановить проверку" or u8"Запустить проверку", bizChecked, #config.checkupbiz.bizIds), imgui.ImVec2(0, 0)) then
                            checkBizState = not checkBizState
                            cbizinfo()
                        end
                        imgui.SameLine()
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
                    elseif checkupTab == 2 then
                        imgui.Columns(3, 'Fam Table info', true)
                        imgui.Text(u8'Название фракции') imgui.SetColumnWidth(-1, 250)
                        imgui.NextColumn()
                        imgui.Text(u8'Владелец') 
                        imgui.NextColumn()
                        imgui.Text(u8'Заместители') 
                        imgui.Columns(1)
                        imgui.Separator()
                        if imgui.BeginChild("faminfo", imgui.ImVec2(-1, 488), true) then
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
                        if imgui.Button(string.format("%s (%s / %s)", checkFamState and u8"Выключить проверку" or u8"Запустить проверку", famChecked, #(getSortedOrgs())), imgui.ImVec2(0, 0)) then
                            checkFamState = not checkFamState
                            cfaminfo()
                        end
                        imgui.SameLine()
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
                    elseif checkupTab == 3 then
                        imgui.Text(u8'Предпросмотр')
                        imgui.SameLine()
                        imgui.Text("(?)")
                        imgui.Tooltip(u8'Данные предоставлены в csv формате. В таблице нажми Ctrl+V, затем - "Данные" > "Разделить текст на столбцы"')
                        imgui.SameLine()
                        if imgui.Button(u8'Скопировать') then imgui.SetClipboardText(u8(clipboardAllText)) end
                        if imgui.BeginChild('all', imgui.ImVec2(-1, 515), true) then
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
                    end
                elseif tab == 2 then
                    for propertiesNumberTab, propertiesNameTab in pairs({"Склады", "Квартиры", "Информация"}) do 
                        if imgui.ButtonActivated(propertiesTab == propertiesNumberTab, u8(propertiesNameTab), imgui.ImVec2(135,24)) then 
                            propertiesTab = propertiesNumberTab
                        end
                        imgui.SameLine()
                    end
                    imgui.NewLine()
                    if propertiesTab == 1 then
                        if imgui.BeginChild("storagesinfo", imgui.ImVec2(-1, 537), true) then
                            for _, v in ipairs(storages) do            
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
                            imgui.EndChild()
                        end
                    elseif propertiesTab == 2 then
                        if imgui.BeginChild("flatinfo", imgui.ImVec2(-1, 537), true) then                        
                            for _, v in ipairs(flats) do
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
                            imgui.EndChild()
                        end
                    elseif propertiesTab == 3 then
                        imgui.TextWrapped(u8"\nСкрипт создавался для удобного и быстрого просмотра владельцев имущества, на которое не капает налог.")
                        imgui.TextWrapped(u8"Нажав на первую колонку таблицы скопируется ник. С остальными колонками думаю всё понятно.\n\n")
                        imgui.Separator()
                        imgui.TextWrapped(u8"\n[Склады] Для того, чтобы они появились в окне скрипта необходимо телепортироваться(зайти) в интерьер складского помещения.")
                        imgui.TextWrapped(u8"\n[Квартиры] Для того, чтобы они появились в окне скрипта необходимо на ресепшене ЖК открыть информацию о квартирах.\n\n")                            
                    end
                elseif tab == 3 then
                    imgui.Columns(2, nil, false)
                    imgui.Text(u8("Рендер стрел"))
                    imgui.NextColumn()
                    imgui.Text(u8("Рендер каптов"))
                    imgui.NextColumn()
                    imgui.Separator()
                    if imgui.BeginChild("streli", imgui.ImVec2(350, 165), true) then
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
                        if imgui.Button(fa.ARROWS_UP_DOWN_LEFT_RIGHT, imgui.ImVec2(53.75, 20)) then WinState[0] = not WinState[0] mafiaPosEdit = not mafiaPosEdit end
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
                        imgui.EndChild()
                    end
                    imgui.SameLine()
                    imgui.NextColumn()
                    if imgui.BeginChild("captures", imgui.ImVec2(350, 165), true) then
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
                        if imgui.Button(fa.ARROWS_UP_DOWN_LEFT_RIGHT, imgui.ImVec2(53.75, 20)) then WinState[0] = not WinState[0] capturePosEdit = not capturePosEdit end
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
                        imgui.EndChild()
                    end
                    imgui.Columns(1)
                    imgui.Columns(2, nil, false)
                    imgui.Text(u8("Дальний чат"))
                    imgui.NextColumn()
                    imgui.Text(u8("Админ-чекер"))
                    imgui.NextColumn()
                    imgui.Separator()
                    if imgui.BeginChild("chatbubbles", imgui.ImVec2(350, 200), true) then
                        if imgui.Checkbox(u8(string.format("Состояние - [%s]", config.farchatRender.enabled[0] and "Включен" or "Выключен")), config.farchatRender.enabled) then config() end                 
                        imgui.SameLine()
                        if imgui.Checkbox(u8'Скрывать в реконе', config.farchatRender.hideInSpec) then config() end
                        if imgui.Combo(u8'Формат', config.farchatRender.format, ImFormats, #formats) then config() end
                        imgui.Separator()
                        if imgui.Button(u8'Исключаемые слова', imgui.ImVec2(150, 25)) then
                            imgui.OpenPopup(u8'Исключаемые слова')
                        end
                        imgui.Tooltip(u8'Если хотя бы одно слово из списка будет найдено в сообщении, то оно будет проигнорировано скриптом.\nПозволяет избежать флуда с текстом "Отошел", "Открыл инвентарь" и т.д.')
                        if imgui.BeginPopupModal(u8'Исключаемые слова', _, imgui.WindowFlags.NoResize) then
                            local popupSize = imgui.ImVec2(350, 500)
                            imgui.SetWindowSizeVec2(popupSize)
                            imgui.Text(u8"Текст")
                            imgui.SameLine(50)
                            imgui.PushItemWidth(popupSize.x - 55)
                            imgui.InputText(u8"##Текст", addInBlacklistField, 128)
                            imgui.PopItemWidth()
                            if imgui.Button(u8"Добавить", imgui.ImVec2(popupSize.x - 10, 20)) then
                                table.insert(config.farchatRender.blacklist, u8:decode(ffi.string(addInBlacklistField)))
                                config()
                            end
                            if imgui.Button(u8"Удалить выбранный", imgui.ImVec2(popupSize.x - 10, 20)) then
                               table.remove(config.farchatRender.blacklist, blacklistSelected)
                               config()
                            end
                            if imgui.BeginChild("Blacklist", imgui.ImVec2(popupSize.x - 12, popupSize.y - 132), true) then
                                for i = 1, #config.farchatRender.blacklist do
                                    if config.farchatRender.blacklist[i] ~= nil then
                                        if imgui.Selectable(u8(config.farchatRender.blacklist[i]), blacklistSelected == i) then 
                                            blacklistSelected = i
                                            config()
                                        end
                                    end
                                end
                                imgui.EndChild()
                            end
                            if imgui.Button(u8'Закрыть', imgui.ImVec2(popupSize.x - 10, 20)) then
                                config()
                                imgui.CloseCurrentPopup()
                            end
                            imgui.End()
                        end
                        imgui.Separator()
                        imgui.Text(u8"Настройка шрифта")
                        imgui.PushItemWidth(180)
                        if imgui.InputText(u8'##Название шрифта', config.farchatRender.font, 128) then updateFont() config() end
                        imgui.PopItemWidth()
                        imgui.SameLine()
                        imgui.PushItemWidth(85)
                        if imgui.InputInt(u8'##Размер шрифта', config.farchatRender.font_size) then updateFont() config() end
                        imgui.PopItemWidth()
                        imgui.SameLine()
                        if imgui.Button(fa.ARROWS_UP_DOWN_LEFT_RIGHT, imgui.ImVec2(53.75, 20)) then WinState[0] = not WinState[0] farchatPosEdit = not farchatPosEdit end
                        local bold_int = font_flags.bold
                        local bold_flag = bit.band(config.farchatRender.flag, bold_int) == bold_int

                        if imgui.StatusButton(bold_flag, fa.BOLD, imgui.ImVec2(25, 25)) then
                            config.farchatRender.flag = config.farchatRender.flag + (bold_flag and -bold_int or bold_int)
                            config()
                            updateFont()
                        end
                        imgui.SameLine() 
                        local border_int = font_flags.border
                        local border_flag = bit.band(config.farchatRender.flag, border_int) == border_int

                        if imgui.StatusButton(border_flag, fa.SQUARE, imgui.ImVec2(25, 25)) then
                            config.farchatRender.flag = config.farchatRender.flag + (border_flag and -border_int or border_int)
                            config()
                            updateFont()
                        end
                        imgui.SameLine()
                        local italic_int = font_flags.italic
                        local italic_flag = bit.band(config.farchatRender.flag, italic_int) == italic_int

                        if imgui.StatusButton(italic_flag, fa.ITALIC, imgui.ImVec2(25, 25)) then
                            config.farchatRender.flag = config.farchatRender.flag + (italic_flag and -italic_int or italic_int)
                            config()
                            updateFont()
                        end
                        imgui.SameLine()
                        local shadow_int = font_flags.shadow
                        local shadow_flag = bit.band(config.farchatRender.flag, shadow_int) == shadow_int

                        if imgui.StatusButton(shadow_flag, fa.EYE_LOW_VISION, imgui.ImVec2(25, 25)) then
                            config.farchatRender.flag = config.farchatRender.flag + (shadow_flag and -shadow_int or shadow_int)
                            config()
                            updateFont()
                        end
                        imgui.Separator()
                        imgui.PushItemWidth(125)
                        if imgui.Combo(u8'Выравнивание', config.farchatRender.align, ImAligns, #aligns) then config() end
                        imgui.PopItemWidth()
                        imgui.EndChild()
                    end
                    imgui.SameLine()
                    imgui.NextColumn()
                    if imgui.BeginChild("admin_checker", imgui.ImVec2(350, 200), true) then
                        if imgui.Checkbox(u8(string.format("Состояние - [%s]", config.adminChecker.enabled[0] and "Включен" or "Выключен")), config.adminChecker.enabled) then config() end                 
                        imgui.SameLine()
                        if imgui.Checkbox(u8'Скрывать в реконе', config.adminChecker.hideInSpec) then config() end
                        imgui.Separator()
                        imgui.Text(u8"Настройка шрифта")
                        imgui.PushItemWidth(180)
                        if imgui.InputText(u8'##Название шрифта', config.adminChecker.font, 128) then updateFont() config() end
                        imgui.PopItemWidth()
                        imgui.SameLine()
                        imgui.PushItemWidth(85)
                        if imgui.InputInt(u8'##Размер шрифта', config.adminChecker.font_size) then updateFont() config() end
                        imgui.SameLine()
                        if imgui.Button(fa.ARROWS_UP_DOWN_LEFT_RIGHT, imgui.ImVec2(53.75, 20)) then WinState[0] = not WinState[0] adminChecker.pos_edit  = not adminChecker.pos_edit end
                        imgui.PopItemWidth()
                        local bold_int = font_flags.bold
                        local bold_flag = bit.band(config.adminChecker.flag, bold_int) == bold_int

                        if imgui.StatusButton(bold_flag, fa.BOLD, imgui.ImVec2(25, 25)) then
                            config.adminChecker.flag = config.adminChecker.flag + (bold_flag and -bold_int or bold_int)
                            config()
                            updateFont()
                        end
                        imgui.SameLine() 
                        local border_int = font_flags.border
                        local border_flag = bit.band(config.adminChecker.flag, border_int) == border_int

                        if imgui.StatusButton(border_flag, fa.SQUARE, imgui.ImVec2(25, 25)) then
                            config.adminChecker.flag = config.adminChecker.flag + (border_flag and -border_int or border_int)
                            config()
                            updateFont()
                        end
                        imgui.SameLine()
                        local italic_int = font_flags.italic
                        local italic_flag = bit.band(config.adminChecker.flag, italic_int) == italic_int

                        if imgui.StatusButton(italic_flag, fa.ITALIC, imgui.ImVec2(25, 25)) then
                            config.adminChecker.flag = config.adminChecker.flag + (italic_flag and -italic_int or italic_int)
                            config()
                            updateFont()
                        end
                        imgui.SameLine()
                        local shadow_int = font_flags.shadow
                        local shadow_flag = bit.band(config.adminChecker.flag, shadow_int) == shadow_int

                        if imgui.StatusButton(shadow_flag, fa.EYE_LOW_VISION, imgui.ImVec2(25, 25)) then
                            config.adminChecker.flag = config.adminChecker.flag + (shadow_flag and -shadow_int or shadow_int)
                            config()
                            updateFont()
                        end
                        imgui.Separator()
                        imgui.PushItemWidth(125)
                        if imgui.Combo(u8'Выравнивание', config.adminChecker.align, ImAligns, #aligns) then config() end
                        imgui.PopItemWidth()

                        imgui.EndChild()
                    end
                elseif tab == 4 then
                elseif tab == 5 then
                    if imgui.Checkbox(u8(string.format("Состояние - [%s]", config.streamzone.enable[0] and "Включен" or "Выключен")), config.streamzone.enable) then config() end                 
                    if imgui.InputInt(u8'Строки', config.streamzone.lines) then updateFont() config() end
                    imgui.Separator()
                    imgui.Text(u8'Настройки шрифта')
                    if imgui.InputText(u8'Название шрифта', config.streamzone.font, 128) then updateFont() config() end
                    if imgui.InputInt(u8'Размер шрифта', config.streamzone.font_size) then updateFont() config() end
                    if imgui.Checkbox(u8'Жирный', config.streamzone.bold) then updateFont() config() end
                    if imgui.Checkbox(u8'Тень', config.streamzone.shadow) then updateFont() config() end
                    if imgui.Checkbox(u8'Обводка', config.streamzone.border) then updateFont() config() end
                    if imgui.Checkbox(u8'Италик', config.streamzone.italics) then updateFont() config() end
                    imgui.Separator()
                    imgui.Text(u8"Настройки цвета")
                    if imgui.ColorEdit4(u8"Цвет заголовка", config.streamzone.headerTextColor) then config() end
                    if imgui.ColorEdit4(u8"Цвет игроков >10 уровня", config.streamzone.normalTextColor) then config() end
                    if imgui.ColorEdit4(u8"Цвет игроков <10 уровня", config.streamzone.warnTextColor) then config() end                    
                    imgui.Separator()
                    imgui.Text(u8'Настройки инфы')
                    if imgui.Checkbox(u8'Отображение организации', config.streamzone.org) then config() end 
                    if imgui.Checkbox(u8'Отображение скорости', config.streamzone.speed) then config() end
                    if imgui.Checkbox(u8'Отображение расстояния', config.streamzone.dist) then config() end
                    imgui.Separator()
                    if imgui.Combo(u8'Выравнивание', config.streamzone.align, ImAligns, #aligns) then config() end
                    imgui.Separator()                    
                    if imgui.Button(u8'Позиция', imgui.ImVec2(-1, -1)) then
                        WinState[0] = not WinState[0] 
                        streamPosEdit = not streamPosEdit 
                    end                    
                elseif tab == 6 then
                    if imgui.Button(u8(string.format("%s (Проверено: %s)", isCheckingBanners and "Выключить" or "Включить", #checkedBanners)), imgui.ImVec2(0, 0)) then
                        isCheckingBanners = not isCheckingBanners
                        if isCheckingBanners then
                            checkedBanners = {}
                            sampSendChat("/apanel")
                        end
                    end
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
                    if imgui.BeginChild('Описания', imgui.ImVec2(-1, 517), true) then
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
                            imgui.Tooltip(u8'Нажмите, чтобы очистить баннер игрока.')
                            imgui.NextColumn()
                            imgui.SetColumnWidth(-1, 140)
                            if imgui.Button(u8'Посадить (Offline)##' .. data.id, imgui.ImVec2(140, 20)) then
                                sampSendChat(string.format("/jailoff %s 120 НРП Билборд %s", data.owner, data.id))
                                -- sampAddChatMessage(string.format("/jailoff %s 120 НРП Билборд №%s", data.owner, data.id), -1)
                            end
                            imgui.Tooltip(u8'Нажмите, чтобы посадить в деморган на 120 минут по правилу чата 5.23')
                            imgui.Columns(1)
                            imgui.Separator()
                        end
                        imgui.EndChild()
                    end        
                elseif tab == 7 then
                    imgui.TextColoredRGB('{FF0000}Сообщения отправляются в общий чат (/ao)!')
                    imgui.Separator()
                    imgui.Columns(2, nil, false)
                    imgui.Text(u8("Государственные"))
                    imgui.NextColumn()
                    imgui.Text(u8("Нелегальные"))
                    imgui.NextColumn()
                    imgui.Separator()
                    local maxCount = math.max(#fractions["Государственные"], #fractions["Нелегальные"])
                    for i = 1, maxCount do
                        if fractions["Государственные"][i] then
                            local name = fractions["Государственные"][i]
                            local label = string.format("%s##state_%d", name, i)
                            imgui.Checkbox(u8(label), selected["Государственные"][i])
                        end
                        imgui.NextColumn()
                        if fractions["Нелегальные"][i] then
                            local name = fractions["Нелегальные"][i]
                            local label = string.format("%s##illegal_%d", name, i)
                            imgui.Checkbox(u8(label), selected["Нелегальные"][i])
                        end
                        imgui.NextColumn()
                    end
                    imgui.Columns(1)
                    imgui.Separator()
                    local data = getSelectedText()
                    imgui.Text(u8'Предпросмотр:')
                    if imgui.BeginChild("previewcalling", imgui.ImVec2(-1, 65), true) then
                        imgui.TextWrapped(u8(config.adcalling.beforeMsg))
                        for _, category in ipairs(categories) do
                            if data[category] ~= "" then
                                imgui.TextWrapped(u8(data[category]))
                            end
                        end
                        imgui.TextWrapped(u8(config.adcalling.afterMsg))
                        imgui.EndChild()
                    end                    
                    imgui.Separator()
                    local hasSelection = (data["Государственные"] ~= "" or data["Нелегальные"] ~= "")
                    if imgui.Button(u8("Отправить в /ao"), imgui.ImVec2(-1, 20)) and hasSelection then
                        chatQueue(string.format("/ao %s", config.adcalling.beforeMsg))
                        for _, category in ipairs(categories) do
                            if data[category] ~= "" then
                                chatQueue(string.format("/ao %s", data[category]))
                            end
                        end
                        chatQueue(string.format("/ao %s", config.adcalling.afterMsg))
                    end
                    imgui.PushItemWidth(325)
                    if imgui.InputText(u8"Сообщение до перечисления лидерок", beforeMsgField, ffi.sizeof(beforeMsgField)) then 
                        config.adcalling.beforeMsg = u8:decode(ffi.string(beforeMsgField))
                        config()
                    end
                    imgui.PopItemWidth()
                    imgui.PushItemWidth(325)
                    if imgui.InputText(u8"Сообщение после перечисления лидерок", afterMsgField, ffi.sizeof(afterMsgField)) then
                        config.adcalling.afterMsg = u8:decode(ffi.string(afterMsgField))
                        config()
                    end
                    imgui.PopItemWidth()
                elseif tab == 8 then
                    imgui.PushItemWidth(125)
                    if imgui.Combo(u8"Тема окна", config.mimgui.style, ImThemeList, #theme_list) then
                        theme(config.mimgui.style[0])
                        config()
                    end
                    imgui.PopItemWidth()                    
                    if imgui.Checkbox(u8"Изменить цвет элементов диалога истории наказаний", config.anything.beautifulcp) then config() end
                    if imgui.InputText(u8"Админ-пароль", apassField, ffi.sizeof(apassField)) then
                        config.anything.apass = u8:decode(ffi.string(apassField)) 
                        config()
                    end
                    imgui.Text(fa.CIRCLE_QUESTION)
                    imgui.Tooltip("Будет использоваться для автоматического входа в /apanel")
                end
            end
            imgui.End()
        end
    end
)

function imgui.VerticalSeparator()
     local draw_list = imgui.GetWindowDrawList()
     local pos = imgui.GetCursorScreenPos()
     local window_height = imgui.GetWindowHeight()
     local separator_x = pos.x
     local separator_color = imgui.GetColorU32(imgui.Col.Border)
    
     draw_list:AddLine(
         {separator_x, pos.y},
         {separator_x, pos.y + window_height},
         separator_color,
         1.0
     )
     imgui.Dummy({0, window_height})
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
            for i, id in ipairs(config.checkupbiz.bizIds) do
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

function totab(struct) 
  local t = {}
  for refct in reflect.typeof(struct):members() do
    t[refct.name] = struct[refct.name]
  end
  return t
end

function isCursorActive()
    local pci = ffi.new("CURSORINFO")
    pci.cbSize = ffi.sizeof("CURSORINFO")
    ffi.C.GetCursorInfo(pci)
    return (pci.flags == 1)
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

function sampev.onShowDialog(dialog_id, style, title, bt0, bt1, text)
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
            sampSendDialogResponse(dialog_id, 0, 0, "")
            return false
        end
    end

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
        sampSendDialogResponse(dialog_id, 0, 0, "")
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

    if title:find("Панель администратора") then
        if currentFlooderType then
            local pattern = ''
            if currentFlooderType == 'mafia' then pattern = 'Общий список сражений мафий' else pattern = 'Общий список сражений банд' end
            
            local selectedIndex = findListInDialog(text, style, pattern, false)

            sampSendDialogResponse(dialog_id, 1, selectedIndex, "")
            
            return false
        elseif isProcessingDialog then
            currentFlooderType = nil
            isProcessingDialog = false
            sampSendDialogResponse(dialog_id, 0, 0, "")
            return false
        end

        if isCheckingBanners then 
            local selectedIndex = findListInDialog(text, style, "Мониторинг баннеров")
            
            if selectedIndex ~= nil then
                sampSendDialogResponse(dialog_id, 1, selectedIndex, '')
            else
                sampAddChatMessage("Мониторинг баннеров в панели администратора не найден!", -1)
                isCheckingBanners = not isCheckingBanners
                sampSendDialogResponse(dialog_id, 0, 0, '')
            end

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
        sampSendDialogResponse(dialog_id, 0, 0, "")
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
        sampSendDialogResponse(dialog_id, 0, 0, "")
        return false
    end
    
    if isCheckingBanners and title:find("Просмотр занятых баннеров") then
        text = text:gsub("{......}", "")
        local bannerId = tonumber(text:match("Баннер%s№(%d+)"))
        local bannerOwner = text:match("Арендатор:%s([A-z0-9_]+)\n")
        local bannerDesc = text:match("Арендатор:%s[A-z0-9_]+\n\n(.*)")
        
        if bannerId then
            if checkedBanners[bannerId] then
                isCheckingBanners = not isCheckingBanners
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
        
    if config.anything.beautifulcp[0] and title:find("История наказаний") then
        local lines = {}
        local newText = ''

        for line in text:gmatch('[^\r\n]+') do        
            line = line:gsub('{......}', '')
            
            if line:find('A:.*') then
                local punish, reason = line:match('(.*[Пп]ричина:)(.*)')
                line = string.format("{FF6347}%s{FFFFFF}%s{FFFFFF}", punish, reason)
            end
            
            for _, grayLinePattern in pairs(grayLinePatterns) do
                if line:find(grayLinePattern) then
                    line = string.format("{808080}%s{FFFFFF}", line)
                end
            end
            
            for _, blueLinePattern in pairs(blueLinePatterns) do
                if line:find(blueLinePattern) then
                    line = string.format("{5060e6}%s{FFFFFF}", line)
                end
            end
            
            table.insert(lines, line)
        end

        for _, line in ipairs(lines) do
            newText = newText .. line .. '\n'
        end
        
        return {dialog_id, style, title, bt0, bt1, newText}
    end

    if title:find("Админ%-панель") then
        if #config.anything.apass ~= 0 then
            sampSendDialogResponse(dialog_id, 1, nil, config.anything.apass)
            return false
        end
        sampAddChatMessage("Вы можете указать админ-пароль в настройках!", -1)
    end
    return {dialog_id, style, string.format("%s[%d]", title, dialog_id), bt0, bt1, text}
end

--INCOMING_RPCS[RPC.CHATBUBBLE]                 = {'onPlayerChatBubble', {playerId = 'uint16'}, {color = 'int32'}, {distance = 'float'}, {duration = 'int32'}, {message = 'string8'}}
local lu_rus, ul_rus = {}, {}
for i = 192, 223 do
    local A, a = string.char(i), string.char(i + 32)
    ul_rus[A] = a
    lu_rus[a] = A
end
local E, e = string.char(168), string.char(184)
ul_rus[E] = e
lu_rus[e] = E

function string.nlower(s)
    s = string.lower(s)
    local len, res = #s, {}
    for i = 1, len do
        local ch = string.sub(s, i, i)
        res[i] = ul_rus[ch] or ch
    end
    return table.concat(res)
end

function isBlacklisted(text)
    for i = 1, #config.farchatRender.blacklist do
        local t = string.nlower(config.farchatRender.blacklist[i])
        if string.nlower(text):find(t) then
            return true
        end
    end
    return false
end

function sampev.onPlayerChatBubble(playerId, color, distance, duration, message)
    if not isBlacklisted(message) and sampIsPlayerConnected(playerId) or playerId == select(2, sampGetPlayerIdByCharHandle(PLAYER_PED)) then
        name = string.format("{%s}%s", string.sub(bit.tohex(sampGetPlayerColor(playerId)), 3, 8), sampGetPlayerNickname(playerId))
        text = string.format("{%s}%s", string.sub(bit.tohex(color), 1, 6), message)
        index = #farchat + 1
        table.insert(farchat, {index = index, name = name, id = playerId, text = text, dist = distance, time = os.date("%X")})
    end
end

function farchatRender()
    if not isPauseMenuActive() then
        if config.farchatRender.hideInSpec[0] and isSpectate then
            return
        end

        local x, y = config.farchatRender.x, config.farchatRender.y
        local format = config.farchatRender.format[0]
        local align = config.farchatRender.align[0]
        
        renderFontDrawTextAlign(farchatFont, "Chat Bubbles:", x, y - 15, 0xFFFFFFFF, align)
        
        table.sort(farchat, function(a, b) 
            return a.index > b.index
        end)

        if #farchat > 0 then
            for i = #farchat - config.farchatRender.lines[0] + 1, #farchat do
                if farchat[i] ~= nil then
                    if format == 0 then
                        renderFontDrawTextAlign(farchatFont, string.format("[%s]: %s - %s(%s)", farchat[i].time, farchat[i].text, farchat[i].name, farchat[i].id), x, y, 0xFFFFFFFF, align)
                    elseif format == 1 then
                        renderFontDrawTextAlign(farchatFont, string.format("[%s]: %s - %s[%s]", farchat[i].time, farchat[i].text, farchat[i].name, farchat[i].id), x, y, 0xFFFFFFFF, align)
                    elseif format == 2 then
                        renderFontDrawTextAlign(farchatFont, string.format("[%s]: %s - %s(%s) (%sм)", farchat[i].time, farchat[i].text, farchat[i].name, farchat[i].id, farchat[i].dist), x, y, 0xFFFFFFFF, align)
                    elseif format == 3 then
                        renderFontDrawTextAlign(farchatFont, string.format("[%s]: %s - %s[%s] (%sм)", farchat[i].time, farchat[i].text, farchat[i].name, farchat[i].id, farchat[i].dist), x, y, 0xFFFFFFFF, align) 
                    elseif format == 4 then
                        renderFontDrawTextAlign(farchatFont, string.format("[%s] %s(%s): %s", farchat[i].time, farchat[i].name, farchat[i].id, farchat[i].text), x, y, 0xFFFFFFFF, align)
                    elseif format == 5 then
                        renderFontDrawTextAlign(farchatFont, string.format("[%s] %s[%s]: %s", farchat[i].time, farchat[i].name, farchat[i].id, farchat[i].text), x, y, 0xFFFFFFFF, align)
                    elseif format == 6 then
                        renderFontDrawTextAlign(farchatFont, string.format("[%s] (%sм) %s(%s): %s", farchat[i].time, farchat[i].dist, farchat[i].name, farchat[i].id, farchat[i].text), x, y, 0xFFFFFFFF, align)
                    elseif format == 7 then
                        renderFontDrawTextAlign(farchatFont, string.format("[%s] (%sм) %s[%s]: %s", farchat[i].time, farchat[i].dist, farchat[i].name, farchat[i].id, farchat[i].text), x, y, 0xFFFFFFFF, align)
                    end
                    y = y + 15
                end
            end            
        else
            renderFontDrawTextAlign(farchatFont, 'Пусто :(', x, y, 0xFFFFFFFF, align)
        end
    end
end

function admins_render()
    if isPauseMenuActive() then
        return
    end

    if adminChecker.last_update < 0 or os.clock() - adminChecker.last_update >= adminChecker.update_delay then
        adminChecker.last_update = os.clock()
        sampAddChatMessage("Admins Updating", -1)
        adminChecker.processing_update = true
        sampSendChat("/admins")
    end
    
    local x, y = config.adminChecker.x, config.adminChecker.y
    local fontHeigth = renderGetFontDrawHeight(adminCheckerFont)

    renderFontDrawTextAlign(adminCheckerFont, string.format("Администрация онлайн: %d [AFK: %d | Report: %d]", adminChecker.total, adminChecker.list:afk_all(), adminChecker.report_count), x, y - fontHeigth, 0xFFFFFFFF, config.adminChecker.align[0])
    if #adminChecker.list ~= nil then
        for levelIndex = #adminChecker.list, 1, -1 do
            for _, data in ipairs(adminChecker.list[levelIndex]) do
                table.sort(adminChecker.list[levelIndex], function(a, b)
                    return a.id > b.id
                end)

                local levelColor = adminChecker.levels[levelIndex].color
                
                local mediaLabel = ""
                if data.isYoutuber then
                    mediaLabel = " (Media)"
                end

                if data.recon_id ~= nil then
                    renderFontDrawTextAlign(adminCheckerFont, string.format("{%s}%s[%s]{FF0000}%s{FFFFFF} - AFK: %d - /re %s[%s] - Rep: %d", levelColor, data.nick, data.id, mediaLabel, data.afk, data.recon_nick, data.recon_id, data.rep), x, y, 0xFFFFFFFF, config.adminChecker.align[0])
                else
                    renderFontDrawTextAlign(adminCheckerFont, string.format("{%s}%s[%s]{FF0000}%s{FFFFFF} - AFK: %d - Rep: %d", levelColor, data.nick, data.id, mediaLabel, data.afk, data.rep), x, y, 0xFFFFFFFF, config.adminChecker.align[0])
                end
                y = y + fontHeigth
            end
        end
    end
end

function mafiaRender()
    if not isPauseMenuActive() then
        if config.mafiaRender.hideInSpec[0] and isSpectate then
            return
        end

        local x, y = config.mafiaRender.x, config.mafiaRender.y

        renderFontDrawTextAlign(mafiaFont, "Забитые стрелы:", x, y - 15, 0xFFFFFFFF, config.mafiaRender.align[0])
        if #mafiaWars ~= 0 then
            for k, v in ipairs(mafiaWars) do
                renderFontDrawTextAlign(mafiaFont, ("%s - %s"):format(v.date, v.mafias), x, y, 0xFFFFFFFF, config.mafiaRender.align[0])
                y = y + 17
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

        renderFontDrawTextAlign(captureFont, "Забитые капты:", x, y - 15, 0xFFFFFFFF, config.captureRender.align[0])
        if #ghettoWars ~= 0 then
            for k, v in ipairs(ghettoWars) do
                
                renderFontDrawTextAlign(captureFont, ("%s - %s"):format(v.date, v.bands), x, y, 0xFFFFFFFF, config.captureRender.align[0])
                y = y + 17
            end
        else
            renderFontDrawTextAlign(captureFont, 'Отсутствуют', x, y, 0xFFFFFFFF, config.captureRender.align[0])
        end
    end
end

function mafiaFlooder() 
    while true do 
        wait(0)
        -- if sampIsLocalPlayerSpawned() and not isGamePaused() and not isCursorActive() then
        if sampIsLocalPlayerSpawned() and not isGamePaused() then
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
        -- if sampIsLocalPlayerSpawned() and not isGamePaused() and not isCursorActive() then
        if sampIsLocalPlayerSpawned() and not isGamePaused() then
            while (os.clock() - lastDialogWasActive) < 10.00 do wait(0) end
            
            while currentFlooderType do wait(0) end
            currentFlooderType = "capture"
            
            sampSendChat("/apanel")
            wait(config.captureRender.delay[0] * 60 * 1000)
        end
    end
end

function sampev.onCreate3DText(id, color, position, distance, testLOS, attachedPlayerId, attachedVehicleId, text)
    text = text:gsub('{......}', '')
    
    if checkFamState then
        if text:find("%[ Частная организация %]") then
            local coords = string.format("%s %s %s", position.x, position.y, position.z)
            local orgName = fuckArzDevelopers[coords]
            local familyName = text:match("%[ Частная организация %]\n\nОрганизация под контролем семьи: (%S+)")

            orgs[familyName] = {orgName = orgName, familyName = familyName}
        end
    end

    if text:find('Склад%s%№%d+%s%(uid%s%d+%)') then
        local storageId, storageOwner = text:match('Склад%s%№%d+%s%(uid%s(%d+)%)\n\nВладелец:%s([A-z0-9_]+)')

        if not storageId then
            storageId = text:match('Склад%s%№%d+%s%(uid%s(%d+)%)\n\nСтоимость:%s%$%d+')
        end
        
        if not storageOwner then storageOwner = 'The State' end
        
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
    
    if text:find("Администрация онлайн") then
        adminChecker.total = text:match("Администрация онлайн: %(в сети: (%d+).*%)")
        if adminChecker.processing_update then
            return false
        end
    end
    
    local isRedAdmin = text:match("Начальник") ~= nil
    local nickname, id = text:match("^{%x+}([A-Za-z0-9_]+)%[(%d+)%]")
    local adminLvl = isRedAdmin and "8" or text:match("%[(%d+) lvl%]")
    local isYoutuber = text:match("%[YouTuber%]", 1, true) ~= nil
    local reconId = text:match("/re (%d+)")
    local afk = text:match("%[AFK: (%d+)%]")
    local reputation = text:match("Репутация: ([%-%d]+)")

    if nickname and adminLvl and afk and reputation then
        local number_id = tonumber(id)
        local number_adminlvl = tonumber(adminLvl)
        local number_afk = tonumber(afk)
        local number_reconid = tonumber(reconId)
        local number_reputation = tonumber(reputation)
        
        if number_adminlvl <= 0 or number_adminlvl > 8 then
            return false
        end

        local existAdmin = adminChecker.list(nickname)

        if not existAdmin then
            table.insert(adminChecker.list[number_adminlvl], {
                isRed = isRedAdmin,
                nick = nickname,
                id = number_id,
                lvl = number_adminlvl,
                isYoutuber = isYoutuber,
                recon_id = number_reconid,
                afk = number_afk,
                rep = number_reputation
            })
        else
            existAdmin.id = number_id
            existAdmin.afk = number_afk
            existAdmin.rep = number_reputation
            existAdmin.lvl = number_adminlvl
            existAdmin.recon_id = number_reconid
        end

        adminChecker.collected = adminChecker.collected + 1

        if adminChecker.processing_update then
            return false
        end
    end
    
    if text:find("Не флуди!") then
        notify.show("Не флуди!")
        return false
    end

    if text:find("%[Жалоба%] от [A-Za-z0-9_]+%[%d+%]:.*") then
        adminChecker.report_count = tonumber(text:match("%[Жалоба%] от [A-Za-z0-9_]+%[%d+%]:.*Уже (%d+) жалоб"))
        if adminChecker.report_count >= 4 then
            notify.show("Уже {FF0000}%d{FF0000} репорта!", adminChecker.report_count)
        end
    end

    --[A] Вы успешно авторизовались как Куратор
    if text:find("%[A%] Вы успешно авторизовались как.*") then
        notify.show(text:extract("%[A%]"))
        return false
    end
    --Вы отключили  режим невидимки
    --Вы включили режим невидимки
    if text:match("^Вы включили режим невидимки") and color == -1347440641 then
        isInvisible = true
    end

    if text:match("^Вы отключили режим невидимки") and color == -1347440641 then
        isInvisible = false
    end
end

function sampev.onSendChat(message)
    if recon.isSpectate then
        sampSendChat(string.format("/pm %s 0 %s", recon.playerId, message))
        return false
    end

    return message
end

function sampev.onSendCommand(command)
    local args = command:trimEnd():split("%s+")

    if args[1] == "/bank" then
        command = "/abankmenu"
    end

    return {command}
end

function sampev.onShowTextDraw(id, textdraw)
    local textdrawPos = string.format("%0.1f:%0.1f", textdraw.position.x, textdraw.position.y)

    if textdrawPos == "585.2:186.1" then
        recon.playerId = textdraw.text:match("(%d+)"):match("(%d+)")
        sampAddChatMessage(recon.playerId, -1)
    end
end

function sampev.onSpectateVehicle(vehicleId, camType)
    recon.vehicleId = vehicleId
    recon.isCar = true
end

function sampev.onSpectatePlayer(playerId, camType)
    recon.isCar = false
end

function sampev.onTogglePlayerSpectating(state)
    recon.isSpectate = state

    if not state then
        recon.playerId = nil
        recon.vehicleId = nil
        recon.isCar = false
    end
end

function toggleAirbrake(state)
	notify.show("AirBrake: %s", (state and "{90FF90}ON" or "{FF9090}OFF"))
    
	if state then
		local px, py, pz = getCharCoordinates(PLAYER_PED)
		local pAngle = getCharHeading(PLAYER_PED)

		airbrake.vec = {
			px,
			py,
			pz,
			0,
			0,
			pAngle
		}
    end
end

function getNearestRoadCoordinates(radius)
    local A = { getCharCoordinates(PLAYER_PED) }
    local B = { getClosestStraightRoad(A[1], A[2], A[3], 0, radius or 600) }
    if B[1] ~= 0 and B[2] ~= 0 and B[3] ~= 0 then
        return true, B[1], B[2], B[3]
    end
    return false
end

function cheatAB()
	if isAirBrakeActive and not recon.isSpectate then
		local realActCamX, realActCamY, realActCamZ = getRealActiveCameraCoordinates()
		local actCamPointX, actCamPointY, actCamPointZ = getActiveCameraPointAt()
		local zAngle = getHeadingFromVector2d(actCamPointX - realActCamX, actCamPointY - realActCamY)

		if isInCar() then
			local carHandle = getCarCharIsUsing(PLAYER_PED)

			setCarHeading(carHandle, zAngle)
		else
		    setCharHeading(PLAYER_PED, zAngle)
		end

		local airbrakeSpeed = tonumber(config.airbrake_speed) or 0.25

        airbrakeSpeed = airbrakeSpeed / (getFrameRate() / 100)

		if not sampIsChatInputActive() and not sampIsDialogActive() then
			if isKeyDown(vk.VK_MENU) then
				airbrakeSpeed = airbrakeSpeed * 10
			end

			if isKeyDown(vk.VK_W) then
				airbrake.vec[1] = airbrake.vec[1] + airbrakeSpeed * math.sin(-math.rad(zAngle))
				airbrake.vec[2] = airbrake.vec[2] + airbrakeSpeed * math.cos(-math.rad(zAngle))
			elseif isKeyDown(vk.VK_S) then
				airbrake.vec[1] = airbrake.vec[1] - airbrakeSpeed * math.sin(-math.rad(zAngle))
				airbrake.vec[2] = airbrake.vec[2] - airbrakeSpeed * math.cos(-math.rad(zAngle))
			end

			if isKeyDown(vk.VK_A) then
				airbrake.vec[1] = airbrake.vec[1] - airbrakeSpeed * math.sin(-math.rad(zAngle - 90))
				airbrake.vec[2] = airbrake.vec[2] - airbrakeSpeed * math.cos(-math.rad(zAngle - 90))
			elseif isKeyDown(vk.VK_D) then
				airbrake.vec[1] = airbrake.vec[1] - airbrakeSpeed * math.sin(-math.rad(zAngle + 90))
				airbrake.vec[2] = airbrake.vec[2] - airbrakeSpeed * math.cos(-math.rad(zAngle + 90))
			end

			if isKeyDown(vk.VK_SPACE) then
				airbrake.vec[3] = airbrake.vec[3] + airbrakeSpeed / 1.5
			elseif isKeyDown(vk.VK_LSHIFT) and airbrake.vec[3] > -95 then
				airbrake.vec[3] = airbrake.vec[3] - airbrakeSpeed / 1.5
			end

			if true then
				local delta = getMousewheelDelta()
				local stringColor = "~g~~h~~h~"

				if delta > 0 then
					if config.airbrake_speed <= 0.25 then
						config.airbrake_speed = config.airbrake_speed - 0.01
						stringColor = "~y~Low "
					else
						config.airbrake_speed = config.airbrake_speed - 0.25
					end

					config.airbrake_speed = limit(config.airbrake_speed, 0.01, 100)

					config()
					printStringNow(("AirBrake: %sSpeed - %.2f"):format(stringColor, config.airbrake_speed), 500)
				elseif delta < 0 then
					if config.airbrake_speed < 0.25 then
						config.airbrake_speed = config.airbrake_speed + 0.01
						stringColor = "~y~Low "
					else
						config.airbrake_speed = config.airbrake_speed + 0.25
					end

					config.airbrake_speed = limit(config.airbrake_speed, 0.01, 100)

					config()
					printStringNow(("AirBrake: %sSpeed - %.2f"):format(stringColor, config.airbrake_speed), 500)
				end
			end
		end

        _setCharCoordinates(PLAYER_PED, airbrake.vec[1], airbrake.vec[2], airbrake.vec[3] - 1)
		if os.clock() - airbrake.tSync >= airbrake.update_delay then
			sampSendChat(string.format("/aplpos %0.2f %0.2f %0.2f", airbrake.vec[1], airbrake.vec[2], airbrake.vec[3]))
			airbrake.tSync = os.clock()
		end
	end
end

function sampev.onSendPassengerSync(data)
	if recon.isSpectate then
		recon.isSpectate = false
	end

	if isAirBrakeActive then
        return false
	elseif os.clock() - airbrake.tSync <= airbrake.update_delay * 2 then
		sampSendChat(string.format("/aplpos %0.2f %0.2f %0.2f", data.position.x, data.position.y, data.position.z))

		airbrake.tSync = 0

		return false
	end
end

function sampev.onSendPlayerSync(data)
	if recon.isSpectate then
		recon.isSpectate = false
	end

	if isAirBrakeActive then
        return false
	elseif os.clock() - airbrake.tSync <= airbrake.update_delay * 2 then
		sampSendChat(string.format("/aplpos %0.2f %0.2f %0.2f", data.position.x, data.position.y, data.position.z))

		airbrake.tSync = 0

		return false
	end

	return data
end

function sampev.onSendVehicleSync(data)
	if recon.isSpectate then
		recon.isSpectate = false
	end
    
	if isAirBrakeActive then
        return false
	elseif os.clock() - airbrake.tSync <= airbrake.update_delay * 2 then
		sampSendChat(string.format("/aplpos %0.2f %0.2f %0.2f", data.position.x, data.position.y, data.position.z))

		airbrake.tSync = 0

		return false
	end
	
    return data
end

_setCharCoordinates = setCharCoordinates

function setCharCoordinates(ped, posX, posY, posZ)
	if ped == PLAYER_PED then
		sampSendChat(string.format("/aplpos %0.2f %0.2f %0.2f", posX, posY, posZ))

		return
	end

	return _setCharCoordinates(ped, posX, posY, posZ)
end

_setCarCoordinates = setCarCoordinates

function setCarCoordinates(car, atX, atY, atZ)
	if isCarDrivenByMe(car) then
		sampSendChat(string.format("/aplpos %0.2f %0.2f %0.2f", atX, atY, atZ))

		return
	end

	return _setCarCoordinates(car, atX, atY, atZ)
end

function sampev.onSetCameraBehind()
	if os.clock() - player_last_set_pos < 0.2 then
		player_last_set_pos = -1

		return false
	end
end

function isCarDrivenByMe(car)
	if doesVehicleExist(car) then
		return getDriverOfCar(car) == PLAYER_PED
	end

	return false
end

function sampev.onSetPlayerPos(pos)
	player_last_set_pos = os.clock()
end

function sampev.onSetPlayerPosFindZ(pos)
	player_last_set_pos = os.clock()
end

function limit(number, min, max)
	min = min or 0
	max = max or 1

	return number < min and min or max < number and max or number
end

function getFrameRate()
	return ffi.cast("float*", 12045136)[0]
end

function isOnFoot()
	return not recon.isSpectate and isCharOnFoot(PLAYER_PED)
end

function isInCar()
	return not recon.isSpectate and isCharInAnyCar(PLAYER_PED)
end

function getRealActiveCameraCoordinates()
	local var_1062_0 = 11989032
	local var_1062_1 = var_1062_0 + 2312
	local x = memory.getfloat(var_1062_1 + 0)
	local y = memory.getfloat(var_1062_1 + 4)
	local z = memory.getfloat(var_1062_1 + 8)

	return x, y, z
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

function streamzone()
    if not isPauseMenuActive() then
        local x, y = config.streamzone.x, config.streamzone.y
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

        renderFontDrawTextAlign(streamZoneFont, string.format("Зона стрима[Игроков: %d]:", #players), x, y - 15, Float4ToU32(config.streamzone.headerTextColor), config.streamzone.align[0])

        table.sort(players, function(a, b)
            return a.lvl < b.lvl
        end)

        for i = #players - config.streamzone.lines[0] + 1, #players do
            if players[i] ~= nil then
                if players[i].lvl < 10 then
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
                y = y + 15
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

function getSelectedText()
    local result = {}

    for _, category in ipairs(categories) do
        local selectedList = {}

        for i, name in ipairs(fractions[category]) do
            if selected[category][i][0] then
                table.insert(selectedList, name)
            end
        end

        if #selectedList > 0 then
            result[category] = string.format("%s: %s", category, table.concat(selectedList, ", "))
        else
            result[category] = ""
        end
    end

    return result
end

function imgui.Tooltip(text)
    if imgui.IsItemHovered() then
        imgui.BeginTooltip()
        imgui.Text(text)
        imgui.EndTooltip()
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
