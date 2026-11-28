ENT.Type           = "anim"
ENT.Base           = "base_gmodentity"
ENT.PrintName      = "Спавнер НПС / Волн"
ENT.Author         = "Zombie Defense"
ENT.Category       = "Zombie NPC Spawners"
ENT.Spawnable      = true
ENT.AdminOnly      = false
ENT.RenderGroup    = RENDERGROUP_BOTH
ENT.IsZNSSpawner   = true

-- WavePhase: 0 = OFF/Paused, 1 = Initial Start Delay, 2 = Active Spawning, 3 = Wave Cooldown Pause
function ENT:SetupDataTables()
    self:NetworkVar("Bool",   0, "SpawnerEnabled")
    self:NetworkVar("Bool",   1, "PadVisible")
    self:NetworkVar("String", 0, "NPCSpec")
    self:NetworkVar("Float",  0, "SpawnInterval")
    self:NetworkVar("Float",  1, "ActiveDuration")
    self:NetworkVar("Float",  2, "WaveCooldown")
    self:NetworkVar("Float",  3, "PhaseEndTime")
    self:NetworkVar("Int",    0, "StartDelay")
    self:NetworkVar("Int",    1, "BatchCount")
    self:NetworkVar("Int",    2, "MaxAlive")
    self:NetworkVar("Int",    3, "SpawnRadius")
    self:NetworkVar("Int",    4, "AliveCount")
    self:NetworkVar("Int",    5, "WavePhase")
    self:NetworkVar("Float",  4, "NextSpawnAt")
end
