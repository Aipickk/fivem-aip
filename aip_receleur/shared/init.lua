RES = GetCurrentResourceName()
Config = require 'config'

lib.locale(Config.Locale ~= 'auto' and Config.Locale or nil)

-- EN: 1234567 -> "$1 234 567" / FR : 1234567 -> « 1 234 567 $ » selon le config
function FormatMoney(amount)
    local c = Config.Currency
    local text = tostring(math.floor(amount or 0))
    if c.separator and c.separator ~= '' then
        local k
        repeat
            text, k = text:gsub('^(-?%d+)(%d%d%d)', '%1' .. c.separator .. '%2')
        until k == 0
    end
    return c.after and (text .. ' ' .. c.symbol) or (c.symbol .. text)
end

-- EN: true if the in-game hour is inside the opening hours / FR : vrai si l'heure du jeu est dans les horaires
function IsOpenHour(hour, hours)
    if not hours or not hour then return true end
    local open, close = hours.open, hours.close
    if open == close then return true end
    if open < close then return hour >= open and hour < close end
    return hour >= open or hour < close
end
