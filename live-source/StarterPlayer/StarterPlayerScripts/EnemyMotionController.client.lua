-- Retired: enemy and pet joints are now driven by the single "ENEMY ANIMATION v2" controller in ClientMain.
-- Two scripts writing the same Motor6Ds made them fight each frame. This stub only keeps the ready flag.
game:GetService("Players").LocalPlayer:SetAttribute("EnemyMotionReady",true)
print("[Ascension] Enemy motion handled by ClientMain v2")
