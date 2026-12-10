RES = GetCurrentResourceName()
Config = require 'config'

-- EN: 'auto' follows the ox:locale convar / FR : 'auto' suit la variable ox:locale
if Config.Locale and Config.Locale ~= 'auto' then lib.locale(Config.Locale) else lib.locale() end

-- EN: Formats an amount with Config.Currency / FR : Met en forme un montant avec Config.Currency
function FormatMoney(amount)
    local cur = Config.Currency or {}
    local s = tostring(math.floor((tonumber(amount) or 0) + 0.5))
    local sep = cur.separator or ''
    if sep ~= '' then
        local negative = s:sub(1, 1) == '-'
        if negative then s = s:sub(2) end
        local out = ''
        while #s > 3 do
            out = sep .. s:sub(-3) .. out
            s = s:sub(1, -4)
        end
        s = (negative and '-' or '') .. s .. out
    end
    local symbol = cur.symbol or '$'
    return cur.after and (s .. ' ' .. symbol) or (symbol .. s)
end
