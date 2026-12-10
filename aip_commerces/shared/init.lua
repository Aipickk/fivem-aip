RES = GetCurrentResourceName()
Config = require 'config'
lib.locale(Config.Locale)

-- EN: Ranks inside a shop / FR : Rangs dans un commerce
RANKS = { employee = 1, manager = 2, owner = 3 }
GRADE_EMPLOYEE, GRADE_MANAGER = 1, 2
