local E = {}

E.Paths = {
 Warrior = {
  { Name = "Vanguard", Level = 10, Gold = 1000, Damage = 1.08, Health = 1.12, Speed = 1.02, Description = "A hardened frontline specialist with greater durability and striking power." },
  { Name = "Warlord", Level = 25, Gold = 5000, Damage = 1.15, Health = 1.20, Speed = 1.04, Description = "A battlefield commander built to survive and dominate close combat." },
 },
 Archer = {
  { Name = "Hunter", Level = 10, Gold = 1000, Damage = 1.08, Health = 1.05, Speed = 1.05, Description = "A mobile marksman with sharper damage and improved movement." },
  { Name = "Phantom Ranger", Level = 25, Gold = 5000, Damage = 1.16, Health = 1.10, Speed = 1.10, Description = "An elite ranged fighter who overwhelms enemies with speed and precision." },
 },
 Mage = {
  { Name = "Arcanist", Level = 10, Gold = 1000, Damage = 1.10, Health = 1.03, Speed = 1.02, Description = "A refined spellcaster with stronger arcane output." },
  { Name = "Archmage", Level = 25, Gold = 5000, Damage = 1.22, Health = 1.08, Speed = 1.05, Description = "A master of destructive magic with exceptional spell power." },
 },
}

function E.Get(role, stage)
 local path = E.Paths[role]
 return path and path[stage] or nil
end

function E.MaxStage(role)
 local path = E.Paths[role]
 return path and #path or 0
end

return E
