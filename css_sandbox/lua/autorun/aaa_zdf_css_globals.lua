-- ============================================================================
-- ГАРД-ГЛОБАЛЫ ДЛЯ КАТАЛОГА CSS (грузится ПЕРВЫМ — имя aaa_* сортируется раньше)
-- sh_css_ammo_and_catalog.lua при загрузке использует TEAM_TERRORIST/TEAM_CT/
-- CSS_SLOT_*: в css_sandbox-гейммоде их задаёт гейммод, в остальных (например
-- Zombie Defense: Survival) они отсутствуют и файл каталога падал бы.
-- Этот файл задаёт нейтральные значения, чтобы CSS_CFG работал в любом
-- гейммоде (B-меню ZDF использует каталог CS:S).
-- ============================================================================
TEAM_TERRORIST = TEAM_TERRORIST or 1
TEAM_CT = TEAM_CT or 2
CSS_SLOT_PRIMARY = CSS_SLOT_PRIMARY or 1
CSS_SLOT_SECONDARY = CSS_SLOT_SECONDARY or 2
