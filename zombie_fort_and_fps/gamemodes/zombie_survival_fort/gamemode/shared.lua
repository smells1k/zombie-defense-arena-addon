DeriveGamemode("sandbox")

GM.Name     = "Zombie Defense: Survival"
GM.Author   = "Zombie Defense"
GM.Email    = ""
GM.Website  = ""

ZDF_SURV_CLASSES = {
    engineer = {
        id = "engineer",
        name = "Инженер-Строитель",
        desc = "Скидка 15% на все постройки и апгрейды • Сварка в 2 раза быстрее • +1 лента турели",
        hp = 100, armor = 25,
    },
    assault = {
        id = "assault",
        name = "Штурмовик",
        desc = "+20% урона огнестрельного оружия • 125 макс. HP • Доп. патроны на старте",
        hp = 125, armor = 25,
    },
    medic = {
        id = "medic",
        name = "Полевой Медик",
        desc = "Скидка 20% на всю медицину • Аура лечения союзников (+3 HP / 4 сек) • Быстрый подъём союзников",
        hp = 110, armor = 20,
    },
    specops = {
        id = "specops",
        name = "Спецназ / Снайпер",
        desc = "+30% урона в голову и взрывами • 60 стартовой брони HEV • Осколочная граната",
        hp = 105, armor = 60,
    },
}

function GM:IsSandboxAllowed()
    return GetGlobalBool("ZDF_SandboxUnlocked", false)
end
