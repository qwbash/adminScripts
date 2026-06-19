local sampev = require('lib.samp.events')

local grayLinePatterns = {'выговор', 'уволил', 'выгнал', 'отобрал', 'повестку'}
local blueLinePatterns = {'КПЗ', 'занёс игрока'}

function sampev.onShowDialog(dialogId, style, title, button1, button2, text)
    if title:find("История наказаний") then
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
        
        return {dialogId, style, title, button1, button2, newText}
    end
end