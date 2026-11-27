-- Pure, shared combat-mastery progression rules. Server decides when kills count.
local Rules={}
Rules.Thresholds={12,36,80,150,240}
Rules.MaxPoints=240
function Rules.Rank(points)
 points=math.clamp(math.floor(tonumber(points) or 0),0,Rules.MaxPoints)
 local rank=0
 for _,threshold in ipairs(Rules.Thresholds)do
  if points>=threshold then rank+=1 else break end
 end
 return rank
end
function Rules.Earn(points,bonus)
 points=math.clamp(math.floor(tonumber(points) or 0),0,Rules.MaxPoints)
 bonus=math.clamp(math.floor(tonumber(bonus) or 0),0,40)
 return math.min(Rules.MaxPoints,points+bonus)
end
function Rules.PointsForEnemy(config,enemyId)
 if type(enemyId)~="string" or #enemyId>70 then return 0 end
 local enemy=config and config.Enemies and config.Enemies[enemyId]
 if not enemy then return 0 end
 if enemy.Boss then return 24 end
 return math.clamp(3+math.floor((enemy.Health or 0)/260),3,12)
end
function Rules.NextThreshold(points)
 local rank=Rules.Rank(points)
 return Rules.Thresholds[rank+1] or Rules.MaxPoints
end
return Rules