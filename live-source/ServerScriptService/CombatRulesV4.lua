local Rules={}
function Rules.IsFiniteVector(v)
 if typeof(v)~="Vector3" then return false end
 return math.abs(v.X)<=100000 and math.abs(v.Y)<=100000 and math.abs(v.Z)<=100000
end
function Rules.ContinueCombo(c,now,window,weapon,character)
 return c~=nil and c.weapon==weapon and c.character==character and now-c.t<window
end
function Rules.LineHit(rel,dir,range)
 local along=rel:Dot(dir)
 local perp=rel-dir*along
 return along>0 and along<=range and Vector3.new(perp.X,0,perp.Z).Magnitude<=4 and math.abs(rel.Y)<=8
end
return Rules