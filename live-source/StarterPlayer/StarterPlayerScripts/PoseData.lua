-- Pose tables for ClientMain, split out to stay under Roblox's 200000-char script limit.
-- Returns ANIMS, SKILL_ANIMS (same frame format as before).
local ANIMS = {
	-- Sword slash: wind back, raise, snap down, overshoot, settle
	Melee = {
		{ t = 0.07, e = "out", pose = { rx = -0.5, re = 0.3, wy = -0.4, wx = 0.1, dp = -0.3, rk = -0.3, lk = -0.3, rp = 0.1, ny = -0.2 } },
		{ t = 0.09, e = "out", pose = { rx = 2.9, re = 0.4, rw = -0.4, wy = 0.7, ny = 0.35, wx = 0.2, lh = 0.5, lk = -0.5, rh = -0.3, rp = 0.15, dp = -0.25 } },
		{ t = 0.07, e = "in", pose = { rx = 0.5, re = 0.7, rw = 0.6, wy = -0.9, wx = -0.4, ny = -0.4, lh = 1.0, lk = -0.4, rh = -0.5, rp = -0.25, ry = -0.3, dp = -0.45 } },
		{ t = 0.05, e = "snap", hold = 0.06, pose = { rx = 0.2, re = 0.5, rw = 0.3, wy = -1.0, wx = -0.45, ny = -0.45, lh = 1.05, lk = -0.45, rh = -0.55, rp = -0.3, ry = -0.35, dp = -0.5 } },
		{ t = 0.22, e = "io", pose = {} },
	},
	-- Combo finisher: big two-handed overhead smash
	Finisher = {
		{ t = 0.1, e = "out", pose = { rx = 1.2, lx = 1.2, re = 0.6, le = 0.6, wx = 0.3, rp = 0.2, dp = -0.5, rk = -0.6, lk = -0.6, rh = 0.3, lh = 0.3 } },
		{ t = 0.14, e = "out", pose = { rx = 3.1, lx = 3.1, re = 0.4, le = 0.4, wy = 1.0, wx = 0.45, ny = 0.4, rh = -0.4, lh = 0.2, rp = 0.3, dp = -0.15 } },
		{ t = 0.08, e = "in", pose = { rx = 0.3, lx = 0.5, re = 0.9, le = 0.9, rw = 0.5, lw = 0.5, wy = -0.9, wx = -0.65, ny = -0.4, lh = 1.1, lk = -0.7, rh = -0.5, rp = -0.35, dp = -0.8 } },
		{ t = 0.05, e = "snap", hold = 0.14, pose = { rx = 0.1, lx = 0.3, re = 1.0, le = 1.0, wy = -1.0, wx = -0.7, ny = -0.45, lh = 1.15, lk = -0.8, rh = -0.55, rp = -0.4, dp = -0.9 } },
		{ t = 0.3, e = "io", pose = {} },
	},
	-- Bow: turn side-on, extend, draw, hold, release with a recoil
	Ranged = {
		{ t = 0.1, e = "out", pose = { lx = 1.55, rx = 1.0, re = 0.8, wy = 0.4, ny = -0.4, rh = 0.15, lh = -0.15, dp = -0.1 } },
		{ t = 0.14, e = "io", hold = 0.04, pose = { lx = 1.55, rx = 1.5, re = 2.0, rw = -0.3, wy = 0.55, ny = -0.55, rh = 0.2, lh = -0.2, dp = -0.15, wx = 0.1 } }, -- draw, then a beat at anchor (PlayerBowFX looses at 0.30s)
		{ t = 0.05, e = "snap", hold = 0.1, pose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, wx = 0.15, rp = 0.08 } },
		{ t = 0.24, e = "io", pose = {} },
	},
	-- Staff cast: crouch, raise, lean back, thrust
	Magic = {
		{ t = 0.1, e = "out", pose = { rx = 1.0, lx = 0.8, re = 0.6, le = 0.6, rk = -0.4, lk = -0.4, rh = 0.25, lh = 0.25, dp = -0.4, wx = 0.1 } },
		{ t = 0.15, e = "out", pose = { rx = 2.9, lx = 2.2, re = 0.5, le = 0.5, wx = 0.3, ny = 0.2, nx = 0.2, rk = -0.2, lk = -0.2, rp = 0.15 } },
		{ t = 0.07, e = "in", hold = 0.1, pose = { rx = 1.5, lx = 1.5, re = 0.1, le = 0.1, rw = 0.4, lw = 0.4, wx = -0.4, lh = 0.6, lk = -0.4, rp = -0.2, dp = -0.3, nx = -0.1 } },
		{ t = 0.25, e = "io", pose = {} },
	},
	-- Crouch, arms overhead, slam down hard
	Self = {
		{ t = 0.18, e = "out", pose = { rx = 3.1, lx = 3.1, re = 0.3, le = 0.3, wx = 0.4, rh = 0.55, lh = 0.55, rk = -0.95, lk = -0.95, dp = -1.0, nx = 0.25, rp = 0.2 } },
		{ t = 0.08, e = "in", pose = { rx = 0.2, lx = 0.2, re = 0.9, le = 0.9, rw = 0.5, lw = 0.5, wx = -0.65, rh = 0.8, lh = 0.8, rk = -1.1, lk = -1.1, dp = -1.3, nx = -0.3, rp = -0.45 } },
		{ t = 0.04, e = "snap", hold = 0.18, pose = { rx = 0.0, lx = 0.0, re = 1.0, le = 1.0, wx = -0.7, rh = 0.85, lh = 0.85, rk = -1.15, lk = -1.15, dp = -1.4, nx = -0.35, rp = -0.5 } },
		{ t = 0.35, e = "io", pose = {} },
	},
	Aim = {
		{ t = 0.1, e = "out", pose = { rx = -0.8, re = 0.6, wy = 0.8, wx = 0.15, ny = -0.3, rh = -0.2, lh = 0.3, dp = -0.3, rk = -0.3, lk = -0.3 } },
		{ t = 0.12, e = "out", pose = { rx = 2.8, re = 0.6, wy = 0.6, wx = 0.3, ny = -0.3, lh = 0.5, lk = -0.4, rp = 0.15, dp = -0.1 } },
		{ t = 0.07, e = "in", hold = 0.1, pose = { rx = 1.4, re = 0.1, rw = 0.5, wy = -0.7, wx = -0.45, ny = -0.3, lh = 0.9, lk = -0.5, rh = -0.3, rp = -0.3, dp = -0.5 } },
		{ t = 0.25, e = "io", pose = {} },
	},
	Line = {
		{ t = 0.12, e = "out", pose = { lx = 1.55, rx = 1.0, re = 0.8, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.2, rk = -0.3, lk = -0.2 } },
		{ t = 0.2, e = "io", pose = { lx = 1.55, rx = 1.5, re = 2.1, rw = -0.3, wy = 0.65, ny = -0.65, rh = 0.25, lh = -0.25, dp = -0.3, wx = 0.15, rk = -0.4, lk = -0.3 } },
		{ t = 0.05, e = "snap", hold = 0.16, pose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.5, ny = -0.55, rh = 0.25, lh = -0.25, wx = 0.2, rp = 0.12, dp = -0.25 } },
		{ t = 0.22, e = "io", pose = {} },
	},
	Buff = {
		{ t = 0.12, e = "out", pose = { rx = 0.6, lx = 0.6, re = 1.8, le = 1.8, wx = -0.2, dp = -0.5, rk = -0.5, lk = -0.5, rh = 0.3, lh = 0.3 } },
		{ t = 0.2, e = "out", pose = { rz = 2.7, lz = -2.7, wx = 0.4, nx = 0.4, rk = -0.1, lk = -0.1, dp = 0.1, rp = 0.2 } },
		{ t = 0.1, e = "io", hold = 0.4, pose = { rz = 2.9, lz = -2.9, re = 0.8, le = 0.8, wx = 0.45, nx = 0.45, rp = 0.25, dp = 0.15 } },
		{ t = 0.25, e = "io", pose = {} },
	},
	Dash = {
		{ t = 0.06, e = "out", pose = { wx = -0.3, rx = -0.6, lx = -0.6, dp = -0.3, rk = -0.4, lk = -0.4 } },
		{ t = 0.08, e = "out", pose = { rp = -0.5, wx = -0.5, rx = -1.4, lx = -1.4, re = 0.4, le = 0.4, rh = 0.9, lh = -0.5, lk = -1.0, rk = -0.2, dp = -0.4, nx = 0.2 } },
		{ t = 0.1, e = "io", hold = 0.05, pose = { rp = -0.5, wx = -0.5, rx = -1.4, lx = -1.4, re = 0.4, le = 0.4, rh = -0.5, lh = 0.9, rk = -1.0, lk = -0.2, dp = -0.4, nx = 0.2 } },
		{ t = 0.2, e = "io", pose = {} },
	},
}

-- One animation per skill (falls back to the shared ones above by skill kind)
local SKILL_ANIMS = {
	["Cleave"] = {
		{ t = 0.08, e = "out", pose = { rz = 0.8, rx = -0.4, re = 0.3, wy = -0.5, ny = -0.3, dp = -0.3, rk = -0.3, lk = -0.3, rh = -0.2 } },
		{ t = 0.1, e = "out", pose = { rz = 1.7, rx = 0.5, re = 0.2, wy = 1.3, ny = 0.55, lh = 0.5, lk = -0.4, rh = -0.3, ry = 0.3, dp = -0.3 } },
		{ t = 0.1, e = "in", pose = { rz = 0.2, rx = 1.5, rw = 0.5, wy = -1.5, wx = -0.25, ny = -0.55, lh = 0.8, lk = -0.5, rh = -0.4, ry = -0.5, rp = -0.2, dp = -0.5 } },
		{ t = 0.05, e = "snap", hold = 0.12, pose = { rz = 0.1, rx = 1.6, wy = -1.6, wx = -0.3, ny = -0.6, lh = 0.85, lk = -0.5, rh = -0.45, ry = -0.55, rp = -0.25, dp = -0.55 } },
		{ t = 0.28, e = "io", pose = {} },
	},
	["Ground Slam"] = ANIMS.Self,
	["Berserk"] = {
		{ t = 0.12, e = "out", pose = { rx = -0.4, lx = -0.4, re = 1.6, le = 1.6, wx = -0.3, dp = -0.5, rk = -0.5, lk = -0.5, rh = 0.3, lh = 0.3, ny = 0 } },
		{ t = 0.12, e = "out", pose = { rz = 1.0, lz = -1.0, re = 1.4, le = 1.4, rw = 0.5, lw = 0.5, wx = 0.5, nx = 0.5, rk = -0.3, lk = -0.3, rh = 0.2, lh = 0.2, rp = 0.25, dp = 0.1 } },
		{ t = 0.06, e = "snap", hold = 0.1, pose = { rz = 1.25, lz = -1.25, re = 1.75, le = 1.75, wx = 0.6, nx = 0.6, rk = -0.4, lk = -0.4, rh = 0.25, lh = 0.25, rp = 0.3, dp = 0.15 } },
		{ t = 0.06, e = "snap", hold = 0.1, pose = { rz = 0.9, lz = -0.9, re = 1.4, le = 1.4, wx = 0.4, nx = 0.4, rk = -0.3, lk = -0.3, rh = 0.2, lh = 0.2, rp = 0.2, dp = 0.0 } },
		{ t = 0.06, e = "snap", hold = 0.2, pose = { rz = 1.25, lz = -1.25, re = 1.75, le = 1.75, wx = 0.6, nx = 0.6, rk = -0.4, lk = -0.4, rh = 0.25, lh = 0.25, rp = 0.3, dp = 0.15 } },
		{ t = 0.3, e = "io", pose = {} },
	},
	["Power Shot"] = ANIMS.Line,
	["Arrow Volley"] = {
		{ t = 0.1, e = "out", pose = { lx = 1.5, rx = 1.0, re = 0.8, wx = 0.1, dp = -0.3, rk = -0.4, lk = -0.4, rh = 0.2, lh = 0.2 } },
		{ t = 0.16, e = "io", pose = { lx = 2.6, rx = 2.2, re = 2.0, rw = -0.3, wx = 0.45, nx = 0.4, ny = -0.2, rk = -0.2, lk = -0.2, rp = 0.25, dp = -0.1 } },
		{ t = 0.05, e = "snap", hold = 0.2, pose = { lx = 2.6, rx = 2.3, re = 0.2, rw = 0.5, wx = 0.5, nx = 0.45, rk = -0.2, lk = -0.2, rp = 0.3 } },
		{ t = 0.28, e = "io", pose = {} },
	},
	["Rapid Fire"] = {
		{ t = 0.08, e = "out", pose = { lx = 1.55, rx = 1.5, re = 2.0, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.2 } },
		{ t = 0.04, e = "snap", pose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, rp = 0.1, dp = -0.15 } },
		{ t = 0.07, e = "out", pose = { lx = 1.55, rx = 1.5, re = 2.0, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.2 } },
		{ t = 0.04, e = "snap", pose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, rp = 0.1, dp = -0.15 } },
		{ t = 0.07, e = "out", pose = { lx = 1.55, rx = 1.5, re = 2.0, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.2 } },
		{ t = 0.04, e = "snap", pose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, rp = 0.1, dp = -0.15 } },
		{ t = 0.07, e = "out", pose = { lx = 1.55, rx = 1.5, re = 2.0, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.2 } },
		{ t = 0.04, e = "snap", hold = 0.1, pose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, rp = 0.12, dp = -0.15 } },
		{ t = 0.25, e = "io", pose = {} },
	},
	["Fireball"] = {
		{ t = 0.1, e = "out", pose = { rx = 0.8, lx = 0.8, re = 0.5, le = 0.5, dp = -0.2, rk = -0.2, lk = -0.2 } },
		{ t = 0.12, e = "out", pose = { rx = -0.9, re = 0.7, rw = -0.4, lx = 1.0, wy = 0.9, wx = 0.2, ny = -0.35, rh = -0.2, lh = 0.3, dp = -0.35, rk = -0.3, lk = -0.4, rp = 0.15 } },
		{ t = 0.07, e = "in", pose = { rx = 1.65, re = 0.1, rw = 0.6, lx = 0.8, wy = -0.7, wx = -0.4, ny = -0.2, lh = 0.8, lk = -0.5, rh = -0.3, rp = -0.3, dp = -0.5 } },
		{ t = 0.04, e = "snap", hold = 0.12, pose = { rx = 1.75, re = 0.05, rw = 0.7, lx = 0.7, wy = -0.8, wx = -0.45, ny = -0.2, lh = 0.85, lk = -0.5, rh = -0.3, rp = -0.35, dp = -0.55 } },
		{ t = 0.25, e = "io", pose = {} },
	},
	["Frost Nova"] = {
		{ t = 0.18, e = "out", pose = { rx = 1.3, lx = 1.3, rz = -0.7, lz = 0.7, re = 1.7, le = 1.7, rw = -0.3, lw = -0.3, wx = 0.25, rk = -0.4, lk = -0.4, rh = 0.25, lh = 0.25, dp = -0.5, nx = -0.1 } },
		{ t = 0.07, e = "snap", pose = { rz = 2.5, lz = -2.5, re = 0, le = 0, rw = 0.4, lw = 0.4, wx = -0.3, nx = 0.4, rk = -0.1, lk = -0.1, dp = 0.1, rp = 0.15 } },
		{ t = 0.1, e = "io", hold = 0.25, pose = { rz = 2.7, lz = -2.7, wx = -0.35, nx = 0.45, rp = 0.2, dp = 0.15 } },
		{ t = 0.32, e = "io", pose = {} },
	},
	["Meteor"] = {
		{ t = 0.15, e = "out", pose = { rx = 1.2, lx = 1.2, re = 0.6, le = 0.6, dp = -0.5, rk = -0.5, lk = -0.5, rh = 0.3, lh = 0.3 } },
		{ t = 0.25, e = "io", hold = 0.35, pose = { rx = 3.1, lx = 3.1, re = 0.2, le = 0.2, wx = 0.55, nx = 0.4, rk = -0.2, lk = -0.2, rp = 0.3, dp = 0.2 } },
		{ t = 0.08, e = "in", pose = { rx = 1.6, lx = 1.6, re = 0.1, le = 0.1, rw = 0.5, lw = 0.5, wx = -0.75, nx = -0.2, lh = 0.85, lk = -0.65, rh = -0.3, rp = -0.45, dp = -0.8 } },
		{ t = 0.04, e = "snap", hold = 0.18, pose = { rx = 1.7, lx = 1.7, wx = -0.8, lh = 0.9, lk = -0.7, rh = -0.3, rp = -0.5, dp = -0.9 } },
		{ t = 0.3, e = "io", pose = {} },
	},
}

-- ===== WEAPON STYLES: swing variants, draw + idle flourishes =====
ANIMS.Melee2 = { -- backhand sweep
	{ t = 0.07, e = "out", pose = { rx = 1.0, re = 0.5, rz = 0.2, wy = 0.9, ny = 0.5, dp = -0.2, rh = 0.2, lh = -0.1 } },
	{ t = 0.08, e = "in", pose = { rx = 1.5, rz = 1.0, rw = 0.3, wy = -1.3, ny = -0.6, lh = 0.7, lk = -0.4, rh = -0.3, ry = -0.4, dp = -0.4 } },
	{ t = 0.05, e = "snap", hold = 0.06, pose = { rx = 1.5, rz = 1.2, wy = -1.45, ny = -0.65, lh = 0.75, lk = -0.4, rh = -0.3, ry = -0.45, dp = -0.45 } },
	{ t = 0.22, e = "io", pose = {} },
}
-- Supplied visual references: anime void runner and lower wooden-katana guard.
-- Cosmetic-only procedural R15 poses; server combat remains unchanged.
ANIMS.VoidMelee={
 {t=.07,e="out",pose={rx=-.92,rz=-.28,re=.75,wy=.50,wx=-.42,rp=-.20,dp=-.40,rk=-.60,lk=-.40,lx=.65,le=.45}},
 {t=.065,e="snap",pose={rx=1.54,rz=.95,rw=.75,re=.16,wy=-1.00,wx=-.48,rp=-.25,dp=-.58,rh=-.44,lh=.65,lk=-.60}},
 {t=.06,e="snap",hold=.07,pose={rx=1.75,rz=1.12,rw=.92,wy=-1.18,wx=-.38,rp=-.18,dp=-.40,lh=.85,lk=-.57,lx=-.30}},
 {t=.17,e="io",pose={}},
}
ANIMS.VoidMelee2={
 {t=.07,e="out",pose={rx=1.68,rz=.85,re=.62,rw=-.55,wy=-.85,wx=-.35,dp=-.46,rk=-.48,lk=-.42}},
 {t=.07,e="in",pose={rx=-.34,rz=-1.16,re=.22,rw=.68,wy=1.18,wx=-.56,rp=-.33,dp=-.65,lh=.65,rh=-.44}},
 {t=.05,e="snap",hold=.075,pose={rx=-.70,rz=-1.28,wy=1.38,wx=-.60,rp=-.36,dp=-.64,lh=.75,rh=-.50}},
 {t=.20,e="io",pose={}},
}
ANIMS.VoidFinisher={
 {t=.12,e="out",pose={rx=-1.25,rz=-.45,lx=.55,re=.9,le=.25,wx=-.35,wy=.85,dp=-.80,rk=-.80,lk=-.80,rp=-.34}},
 {t=.12,e="out",pose={rx=2.7,lx=.8,re=.3,wy=-1.0,wx=-.15,dp=-.40,rh=-.40,lh=.9,rk=-.5,lk=-.75}},
 {t=.07,e="snap",hold=.13,pose={rx=.18,rz=1.3,rw=.95,re=.5,wy=-1.45,wx=-.75,rp=-.55,dp=-1.0,lh=1.1,lk=-.8,rh=-.65}},
 {t=.27,e="io",pose={}},
}
ANIMS.WoodMelee={
 {t=.12,e="out",pose={rx=.95,rz=-.24,re=.65,lx=.60,le=.6,wy=.34,dp=-.38,rk=-.65,lk=-.55}},
 {t=.075,e="in",pose={rx=1.9,rz=.30,re=.22,rw=.50,wy=-.70,wx=-.3,dp=-.50,lh=.68,lk=-.6}},
 {t=.06,e="snap",hold=.08,pose={rx=.8,rz=.50,wy=-.86,wx=-.50,rp=-.3,dp=-.75,lx=-.05}},
 {t=.20,e="io",pose={}},
}
ANIMS.WoodFinisher={
 {t=.14,e="out",pose={rx=1.5,lx=.75,re=.85,le=.70,wy=.45,wx=.24,dp=-.40,rk=-.70,lk=-.70}},
 {t=.10,e="in",pose={rx=3.0,lx=1.55,re=.22,le=.65,wy=-.45,wx=.12,dp=-.35,rh=-.35,lh=.68}},
 {t=.09,e="snap",hold=.12,pose={rx=.4,lx=.2,re=.85,le=.55,wy=-.80,wx=-.60,rp=-.45,dp=-.95,lh=.90,lk=-.85,rh=-.48}},
 {t=.28,e="io",pose={}},
}
ANIMS.Thrust = { -- lunge and stab
	{ t = 0.1, e = "out", pose = { rx = 1.2, re = 1.7, wy = 0.5, dp = -0.5, rk = -0.6, lk = -0.3, lh = -0.3, rh = 0.4, rp = 0.1, lx = -0.4 } },
	{ t = 0.06, e = "in", pose = { rx = 1.55, re = 0.05, rw = 0.2, wy = -0.3, wx = -0.5, lh = 1.1, lk = -0.2, rh = -0.8, rp = -0.4, dp = -0.7, lx = -0.7 } },
	{ t = 0.04, e = "snap", hold = 0.16, pose = { rx = 1.6, re = 0, wy = -0.35, wx = -0.55, lh = 1.2, lk = -0.2, rh = -0.85, rp = -0.45, dp = -0.75, lx = -0.8 } },
	{ t = 0.26, e = "io", pose = {} },
}
ANIMS.Spin = { -- spinning slash
	{ t = 0.1, e = "out", pose = { rx = 1.4, rz = 1.2, wy = 1.2, ry = 0.6, dp = -0.4, rk = -0.4, lk = -0.4, ny = 0.5 } },
	{ t = 0.14, e = "in", pose = { rx = 1.0, rz = 1.5, wy = -1.8, ry = -2.4, lh = 0.6, dp = -0.4, rk = -0.4, lk = -0.4, ny = -0.6 } },
	{ t = 0.06, e = "snap", hold = 0.08, pose = { rx = 0.9, rz = 1.6, wy = -2.0, ry = -3.0, lh = 0.6, dp = -0.4, ny = -0.6 } },
	{ t = 0.28, e = "io", pose = {} },
}
ANIMS.Heavy = { -- slow, weighty overhead cleave
	{ t = 0.14, e = "out", pose = { rx = 1.8, lx = 1.8, re = 0.8, le = 0.8, wx = 0.3, dp = -0.6, rk = -0.7, lk = -0.7, rh = 0.3, lh = 0.3 } },
	{ t = 0.18, e = "out", pose = { rx = 3.1, lx = 3.1, re = 0.3, le = 0.3, wx = 0.5, rp = 0.3, dp = -0.1, rh = -0.3, lh = -0.3 } },
	{ t = 0.08, e = "in", pose = { rx = 0.3, lx = 0.3, re = 1.0, le = 1.0, rw = 0.5, wx = -0.7, rp = -0.4, dp = -1.0, lh = 0.9, lk = -0.7, rh = -0.4 } },
	{ t = 0.04, e = "snap", hold = 0.16, pose = { rx = 0.2, lx = 0.2, re = 1.1, le = 1.1, wx = -0.75, rp = -0.45, dp = -1.1, lh = 0.95, lk = -0.75, rh = -0.45 } },
	{ t = 0.32, e = "io", pose = {} },
}
ANIMS.AirStrike = { -- airborne diving slash
	{ t = 0.08, e = "out", pose = { rx = 2.2, lx = 0.5, re = 0.6, wy = 0.7, wx = 0.25, rk = -0.7, lk = -0.3, rh = 0.6, lh = 0.2, dp = -0.2 } },
	{ t = 0.07, e = "in", pose = { rx = 0.3, lx = -0.5, re = 1.2, rw = 0.8, wy = -0.9, wx = -0.65, rk = 0.2, lk = 0.5, rh = -0.6, lh = -0.3, dp = -0.85 } },
	{ t = 0.04, e = "snap", hold = 0.09, pose = { rx = 0.1, lx = -0.7, re = 1.3, rw = 0.9, wy = -1.0, wx = -0.7, rk = 0.25, lk = 0.55, rh = -0.65, lh = -0.35, dp = -0.9 } },
	{ t = 0.22, e = "io", pose = {} },
}
ANIMS.Snap = { -- quick-draw bow
	{ t = 0.07, e = "out", pose = { lx = 1.55, rx = 1.5, re = 2.0, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.15 } },
	{ t = 0.04, e = "snap", hold = 0.05, pose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, rp = 0.1 } },
	{ t = 0.14, e = "io", pose = {} },
}
ANIMS.Slam = { -- staff driven down
	{ t = 0.12, e = "out", pose = { rx = 2.8, lx = 2.4, re = 0.4, wx = 0.3, dp = -0.2, nx = 0.2 } },
	{ t = 0.07, e = "in", pose = { rx = 0.8, lx = 0.8, re = 0.6, wx = -0.5, dp = -0.6, lh = 0.6, lk = -0.4, nx = -0.2 } },
	{ t = 0.04, e = "snap", hold = 0.15, pose = { rx = 0.7, lx = 0.7, wx = -0.55, dp = -0.65, lh = 0.65, lk = -0.45 } },
	{ t = 0.25, e = "io", pose = {} },
}
ANIMS.Twirl = { -- staff twirl into a cast
	{ t = 0.1, e = "out", pose = { rx = 1.2, re = 1.4, rw = -0.8, lx = 0.8, le = 1.0, wy = 0.5, dp = -0.1 } },
	{ t = 0.1, e = "io", pose = { rx = 1.6, re = 1.2, rw = 0.9, lx = 0.8, le = 0.8, wy = -0.6 } },
	{ t = 0.1, e = "io", pose = { rx = 1.2, re = 1.4, rw = -0.8, lx = 0.8, le = 1.0, wy = 0.5 } },
	{ t = 0.07, e = "in", hold = 0.1, pose = { rx = 1.6, lx = 1.5, re = 0.1, rw = 0.5, wx = -0.4, lh = 0.5, lk = -0.3, dp = -0.3 } },
	{ t = 0.25, e = "io", pose = {} },
}

-- ===== COMBAT POSES v2 =====
-- Same frame format as above, rebuilt with real fighting mechanics:
--   anticipation (sink + counter-move) -> load on the back leg -> hips fire first, torso follows,
--   arm arrives last (kinetic chain) -> impact hold -> overshoot -> damped rebound -> recover.
-- Off-hand counterbalances every swing, and rebound frames are scaled copies of the strike pose
-- so the body decays into rest instead of snapping to neutral.
do
	local function sc(p, k, extra)
		local o = {}
		for key, v in pairs(p) do
			o[key] = v * k
		end
		if extra then
			for key, v in pairs(extra) do
				o[key] = v
			end
		end
		return o
	end

	-- one-handed sword slash
	local mS = { rx = 0.25, re = 0.5, rw = 0.3, wy = -1.0, wx = -0.45, ny = -0.45, lh = 1.05, lk = -0.45, rh = -0.55, rk = -0.2, rp = -0.3, ry = -0.35, dp = -0.5, lx = -0.45, lz = -0.2 }
	ANIMS.Melee = {
		{ t = 0.06, e = "out", pose = { rx = -0.35, re = 0.35, wy = -0.3, wx = 0.12, ny = -0.2, dp = -0.3, rk = -0.35, lk = -0.3, rh = 0.1, lh = -0.1, rp = 0.1, lx = 0.3 } },
		{ t = 0.09, e = "out", pose = { rx = 2.9, re = 0.4, rw = -0.4, wy = 0.75, wx = 0.22, ny = 0.35, lh = 0.5, lk = -0.5, rh = -0.3, rk = -0.15, rp = 0.15, dp = -0.25, lx = -0.3, lz = -0.3 } },
		{ t = 0.04, e = "io", pose = { rx = 2.6, re = 0.55, rw = -0.2, wy = 0.25, wx = 0.05, ny = 0.05, lh = 0.85, lk = -0.45, rh = -0.45, rk = -0.2, rp = 0, ry = -0.22, dp = -0.4, lx = -0.4, lz = -0.25 } },
		{ t = 0.055, e = "in", pose = sc(mS, 0.8, { rx = 1.0, re = 0.8, rw = 0.6 }) },
		{ t = 0.04, e = "snap", hold = 0.05, pose = mS },
		{ t = 0.07, e = "out", pose = sc(mS, 1.12, { rx = 0.1 }) },
		{ t = 0.07, e = "io", pose = sc(mS, 0.45) },
		{ t = 0.2, e = "io", pose = {} },
	}

	-- backhand sweep, opposite twist with a follow-through spin of the shoulders
	local m2S = { rx = 1.5, rz = 1.2, rw = 0.3, wy = -1.45, wx = -0.2, ny = -0.65, lh = 0.75, lk = -0.4, rh = -0.3, ry = -0.45, dp = -0.45, lx = 0.4, lz = -0.5 }
	ANIMS.Melee2 = {
		{ t = 0.06, e = "out", pose = { rx = 1.0, re = 0.6, rz = 0.1, wy = 0.5, wx = 0.1, ny = 0.3, dp = -0.35, rk = -0.35, lk = -0.3, lx = -0.3 } },
		{ t = 0.08, e = "out", pose = { rx = 1.1, re = 0.5, rz = 0.3, rw = -0.3, wy = 1.0, ny = 0.55, lh = 0.2, rh = 0.25, ry = 0.25, dp = -0.25, lx = 0.3, lz = -0.2 } },
		{ t = 0.04, e = "io", pose = { rx = 1.3, rz = 0.7, wy = -0.2, ny = -0.1, lh = 0.55, lk = -0.4, rh = -0.15, ry = -0.2, dp = -0.4, lz = -0.35 } },
		{ t = 0.05, e = "snap", hold = 0.05, pose = m2S },
		{ t = 0.07, e = "out", pose = sc(m2S, 1.1) },
		{ t = 0.08, e = "io", pose = sc(m2S, 0.4) },
		{ t = 0.2, e = "io", pose = {} },
	}

	-- big two-handed smash: coil high, drive through the legs, hammer down, rebound off the ground
	local fS = { rx = 0.1, lx = 0.3, re = 1.0, le = 1.0, rw = 0.4, lw = 0.4, wy = -1.0, wx = -0.7, ny = -0.45, lh = 1.15, lk = -0.8, rh = -0.55, rk = -0.2, rp = -0.4, ry = -0.2, dp = -0.9 }
	ANIMS.Finisher = {
		{ t = 0.09, e = "out", pose = { rx = 1.2, lx = 1.2, re = 0.7, le = 0.7, wx = 0.3, rp = 0.2, dp = -0.55, rk = -0.65, lk = -0.65, rh = 0.3, lh = 0.3, nx = 0.15 } },
		{ t = 0.13, e = "out", pose = { rx = 3.1, lx = 3.1, re = 0.35, le = 0.35, wy = 1.0, wx = 0.5, ny = 0.4, nx = 0.25, rh = -0.45, lh = 0.2, rk = -0.2, lk = -0.3, rp = 0.35, dp = -0.1 } },
		{ t = 0.05, e = "io", hold = 0.04, pose = { rx = 3.0, lx = 3.05, re = 0.4, le = 0.4, wy = 0.7, wx = 0.35, ny = 0.2, rh = -0.5, lh = 0.6, lk = -0.6, rp = 0.2, ry = -0.2, dp = -0.5 } },
		{ t = 0.07, e = "in", pose = sc(fS, 0.75, { rx = 1.2, lx = 1.3 }) },
		{ t = 0.045, e = "snap", hold = 0.1, pose = fS },
		{ t = 0.09, e = "out", pose = sc(fS, 0.8, { rp = -0.25, dp = -0.6, nx = 0.1 }) },
		{ t = 0.1, e = "io", pose = sc(fS, 0.55, { dp = -0.45 }) },
		{ t = 0.28, e = "io", pose = {} },
	}

	-- slow weighty cleave
	local hS = { rx = 0.2, lx = 0.2, re = 1.1, le = 1.1, rw = 0.5, wx = -0.75, wy = -0.3, rp = -0.45, dp = -1.1, lh = 0.95, lk = -0.75, rh = -0.45, rk = -0.25, ny = -0.2 }
	ANIMS.Heavy = {
		{ t = 0.14, e = "out", pose = { rx = 1.8, lx = 1.8, re = 0.9, le = 0.9, wx = 0.3, dp = -0.65, rk = -0.75, lk = -0.75, rh = 0.3, lh = 0.3, nx = 0.15 } },
		{ t = 0.17, e = "out", pose = { rx = 3.1, lx = 3.1, re = 0.3, le = 0.3, wx = 0.55, rp = 0.35, dp = -0.15, rh = -0.35, lh = -0.3, rk = -0.1, lk = -0.1, nx = 0.3, wy = 0.25 } },
		{ t = 0.05, e = "io", hold = 0.05, pose = { rx = 3.0, lx = 3.0, re = 0.4, le = 0.4, wx = 0.3, rp = 0.2, dp = -0.5, lh = 0.5, lk = -0.5, rh = -0.45, wy = 0.1 } },
		{ t = 0.07, e = "in", pose = sc(hS, 0.7, { rx = 1.4, lx = 1.4 }) },
		{ t = 0.04, e = "snap", hold = 0.14, pose = hS },
		{ t = 0.12, e = "out", pose = sc(hS, 0.85, { dp = -0.75 }) },
		{ t = 0.3, e = "io", pose = {} },
	}

	-- lunge and stab: back foot drives, whole body extends on one line
	local tS = { rx = 1.6, re = 0, rw = 0.2, wy = -0.35, wx = -0.55, lh = 1.2, lk = -0.2, rh = -0.85, rk = -0.1, rp = -0.45, dp = -0.75, lx = -0.8, lz = -0.2, ny = -0.2 }
	ANIMS.Thrust = {
		{ t = 0.1, e = "out", pose = { rx = 1.2, re = 1.9, wy = 0.6, wx = 0.1, dp = -0.55, rk = -0.65, lk = -0.35, lh = -0.3, rh = 0.4, rp = 0.1, lx = -0.4, ny = 0.3 } },
		{ t = 0.045, e = "io", hold = 0.03, pose = { rx = 1.3, re = 2.0, wy = 0.7, wx = 0.15, dp = -0.62, rk = -0.75, lk = -0.4, lh = -0.35, rh = 0.45, rp = 0.15, lx = -0.5, ny = 0.35 } },
		{ t = 0.055, e = "in", pose = sc(tS, 0.7, { rx = 1.5, re = 0.7, lh = 0.85, rh = -0.6 }) },
		{ t = 0.035, e = "snap", hold = 0.14, pose = tS },
		{ t = 0.08, e = "out", pose = sc(tS, 1.06, { re = 0.2 }) },
		{ t = 0.12, e = "io", pose = sc(tS, 0.4, { re = 0.6 }) },
		{ t = 0.24, e = "io", pose = {} },
	}

	-- spinning slash: wind the body one way, unwind through a full turn, brake with the lead leg
	ANIMS.Spin = {
		{ t = 0.1, e = "out", pose = { rx = 1.4, rz = 1.2, wy = 1.3, ry = 0.7, dp = -0.5, rk = -0.5, lk = -0.5, ny = 0.5, lx = 0.6, lz = -1.0, rp = -0.1 } },
		{ t = 0.07, e = "in", pose = { rx = 1.2, rz = 1.4, wy = -0.6, ry = -1.1, lh = 0.4, rh = -0.2, dp = -0.35, rk = -0.45, lk = -0.35, ny = -0.2, lx = 0.8, lz = -1.3, rp = -0.15 } },
		{ t = 0.08, e = "io", pose = { rx = 1.0, rz = 1.55, wy = -1.8, ry = -2.5, lh = 0.6, rh = -0.3, dp = -0.4, rk = -0.4, lk = -0.4, ny = -0.6, lx = 0.7, lz = -1.4, rp = -0.2 } },
		{ t = 0.05, e = "snap", hold = 0.08, pose = { rx = 0.9, rz = 1.6, wy = -2.0, ry = -3.0, lh = 0.6, rh = -0.3, dp = -0.5, rk = -0.5, lk = -0.4, ny = -0.6, lx = 0.5, lz = -1.0, rp = -0.25 } },
		{ t = 0.1, e = "out", pose = { rx = 0.8, rz = 1.2, wy = -1.4, ry = -3.25, lh = 0.4, rh = -0.2, dp = -0.55, rk = -0.5, lk = -0.4, ny = -0.4, lx = 0.3, lz = -0.6 } },
		{ t = 0.26, e = "io", pose = {} },
	}

	-- airborne dive: tuck, arch, then strike with the legs trailing
	local aS = { rx = 0.1, lx = -0.7, re = 1.3, rw = 0.9, wy = -1.0, wx = -0.7, rk = 0.25, lk = 0.55, rh = -0.65, lh = -0.35, dp = -0.9, rp = -0.35, ny = -0.4 }
	ANIMS.AirStrike = {
		{ t = 0.07, e = "out", pose = { rx = 2.4, lx = 0.7, re = 0.6, wy = 0.8, wx = 0.35, rk = -0.8, lk = -0.4, rh = 0.7, lh = 0.3, dp = -0.1, nx = 0.2, rp = 0.15 } },
		{ t = 0.06, e = "in", pose = sc(aS, 0.6, { rx = 1.4, wy = -0.2, rk = -0.2, lk = 0.1 }) },
		{ t = 0.04, e = "snap", hold = 0.08, pose = aS },
		{ t = 0.1, e = "out", pose = sc(aS, 0.8, { rk = -0.3, lk = -0.1, lh = 0.1 }) },
		{ t = 0.2, e = "io", pose = {} },
	}

	-- bow: shoulders square to the target, bow arm locked, draw to the anchor, loose, bow arm drops
	local bS = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, wx = 0.18, rp = 0.08, dp = -0.15, rk = -0.2, lk = -0.1 }
	ANIMS.Ranged = {
		{ t = 0.09, e = "out", pose = { lx = 1.55, rx = 0.9, re = 0.9, wy = 0.4, ny = -0.4, rh = 0.15, lh = -0.15, dp = -0.15, rk = -0.2, lk = -0.1 } },
		{ t = 0.14, e = "io", hold = 0.04, pose = { lx = 1.55, rx = 1.5, re = 2.0, rw = -0.3, wy = 0.58, ny = -0.58, rh = 0.22, lh = -0.2, dp = -0.2, wx = 0.1, rk = -0.3, lk = -0.15 } }, -- PlayerBowFX looses at the anchor
		{ t = 0.045, e = "snap", hold = 0.09, pose = bS },
		{ t = 0.09, e = "out", pose = sc(bS, 0.8, { lx = 1.3, rx = 0.9, re = 0.9 }) },
		{ t = 0.2, e = "io", pose = {} },
	}
	ANIMS.Snap = {
		{ t = 0.07, e = "out", pose = { lx = 1.55, rx = 1.5, re = 2.0, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.2, rk = -0.25, lk = -0.1 } },
		{ t = 0.04, e = "snap", hold = 0.05, pose = bS },
		{ t = 0.08, e = "out", pose = sc(bS, 0.7, { lx = 1.2 }) },
		{ t = 0.12, e = "io", pose = {} },
	}
	ANIMS.Line = {
		{ t = 0.12, e = "out", pose = { lx = 1.55, rx = 1.0, re = 0.8, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.25, rk = -0.35, lk = -0.2 } },
		{ t = 0.2, e = "io", pose = { lx = 1.55, rx = 1.5, re = 2.1, rw = -0.3, wy = 0.68, ny = -0.68, rh = 0.25, lh = -0.25, dp = -0.35, wx = 0.15, rk = -0.45, lk = -0.3 } },
		{ t = 0.045, e = "snap", hold = 0.16, pose = sc(bS, 1.1, { dp = -0.3, rp = 0.14 }) },
		{ t = 0.1, e = "out", pose = sc(bS, 0.7) },
		{ t = 0.2, e = "io", pose = {} },
	}

	-- staff cast: gather, rise on the toes, thrust forward with a lean from the hips
	local cS = { rx = 1.5, lx = 1.5, re = 0.1, le = 0.1, rw = 0.4, lw = 0.4, wx = -0.45, lh = 0.6, lk = -0.4, rh = -0.25, rp = -0.2, dp = -0.35, nx = -0.1 }
	ANIMS.Magic = {
		{ t = 0.1, e = "out", pose = { rx = 1.0, lx = 0.8, re = 0.7, le = 0.7, rk = -0.45, lk = -0.45, rh = 0.25, lh = 0.25, dp = -0.45, wx = 0.1, nx = 0.1 } },
		{ t = 0.15, e = "out", pose = { rx = 2.9, lx = 2.3, re = 0.5, le = 0.5, wx = 0.35, ny = 0.2, nx = 0.25, rk = -0.1, lk = -0.1, rp = 0.2, dp = 0.05, rh = -0.1, lh = 0.1 } },
		{ t = 0.06, e = "in", pose = sc(cS, 0.6, { rx = 2.2, lx = 2.0 }) },
		{ t = 0.045, e = "snap", hold = 0.1, pose = cS },
		{ t = 0.1, e = "out", pose = sc(cS, 0.8, { rx = 1.8, lx = 1.8 }) },
		{ t = 0.24, e = "io", pose = {} },
	}

	-- staff driven into the ground, impact travels up through the knees
	local sS = { rx = 0.7, lx = 0.7, re = 0.1, wx = -0.55, dp = -0.65, lh = 0.65, lk = -0.45, rp = -0.3, nx = -0.2 }
	ANIMS.Slam = {
		{ t = 0.12, e = "out", pose = { rx = 2.8, lx = 2.4, re = 0.4, wx = 0.35, dp = -0.15, nx = 0.25, rp = 0.2, rk = -0.2, lk = -0.2 } },
		{ t = 0.06, e = "in", pose = sc(sS, 0.6, { rx = 1.6, lx = 1.5, dp = -0.5 }) },
		{ t = 0.04, e = "snap", hold = 0.14, pose = sS },
		{ t = 0.1, e = "out", pose = sc(sS, 0.8, { dp = -0.45 }) },
		{ t = 0.24, e = "io", pose = {} },
	}
	ANIMS.Twirl = {
		{ t = 0.1, e = "out", pose = { rx = 1.2, re = 1.4, rw = -0.8, lx = 0.8, le = 1.0, wy = 0.5, dp = -0.15, rk = -0.2, lk = -0.2 } },
		{ t = 0.1, e = "io", pose = { rx = 1.6, re = 1.2, rw = 0.9, lx = 0.8, le = 0.8, wy = -0.6, dp = -0.1, ry = -0.15 } },
		{ t = 0.1, e = "io", pose = { rx = 1.2, re = 1.4, rw = -0.8, lx = 0.8, le = 1.0, wy = 0.5, dp = -0.15, ry = 0.15 } },
		{ t = 0.06, e = "in", pose = { rx = 1.6, lx = 1.5, re = 0.1, rw = 0.5, wx = -0.4, lh = 0.5, lk = -0.35, dp = -0.35, rp = -0.2 } },
		{ t = 0.045, e = "snap", hold = 0.08, pose = { rx = 1.7, lx = 1.6, re = 0.05, rw = 0.6, wx = -0.45, lh = 0.55, lk = -0.4, dp = -0.4, rp = -0.25 } },
		{ t = 0.24, e = "io", pose = {} },
	}

	-- ground slam / self buff: deep squat, rise with the arms, crash down on one knee line
	local gS = { rx = 0.0, lx = 0.0, re = 1.0, le = 1.0, wx = -0.7, rh = 0.85, lh = 0.85, rk = -1.15, lk = -1.15, dp = -1.4, nx = -0.35, rp = -0.5 }
	ANIMS.Self = {
		{ t = 0.16, e = "out", pose = { rx = 0.8, lx = 0.8, re = 0.7, le = 0.7, wx = 0.1, rh = 0.6, lh = 0.6, rk = -1.0, lk = -1.0, dp = -1.1, nx = 0.1, rp = 0.1 } },
		{ t = 0.16, e = "out", pose = { rx = 3.1, lx = 3.1, re = 0.3, le = 0.3, wx = 0.45, rh = 0.1, lh = 0.1, rk = -0.2, lk = -0.2, dp = 0.1, nx = 0.3, rp = 0.25 } },
		{ t = 0.07, e = "in", pose = sc(gS, 0.55, { rx = 1.4, lx = 1.4, dp = -0.8 }) },
		{ t = 0.04, e = "snap", hold = 0.16, pose = gS },
		{ t = 0.1, e = "out", pose = sc(gS, 0.85, { dp = -1.2 }) },
		{ t = 0.33, e = "io", pose = {} },
	}
	SKILL_ANIMS["Ground Slam"] = ANIMS.Self

	-- dash: explosive lean, driving stride, long low glide, planted brake
	ANIMS.Dash = {
		{ t = 0.05, e = "out", pose = { wx = 0.2, rx = 0.5, lx = 0.5, dp = -0.4, rk = -0.5, lk = -0.5, rh = -0.1, lh = -0.1, rp = 0.1 } },
		{ t = 0.07, e = "out", pose = { rp = -0.55, wx = -0.55, rx = -1.5, lx = -1.5, re = 0.4, le = 0.4, rh = 0.95, lh = -0.55, lk = -1.05, rk = -0.2, dp = -0.45, nx = 0.3, wy = 0.15 } },
		{ t = 0.09, e = "io", pose = { rp = -0.6, wx = -0.55, rx = -1.5, lx = -1.4, re = 0.4, le = 0.4, rh = -0.55, lh = 0.95, rk = -1.05, lk = -0.2, dp = -0.45, nx = 0.3, wy = -0.15 } },
		{ t = 0.06, e = "io", hold = 0.03, pose = { rp = -0.45, wx = -0.35, rx = -1.2, lx = -1.0, re = 0.5, le = 0.5, rh = 0.5, lh = -0.2, rk = -0.5, lk = -0.4, dp = -0.5, nx = 0.25 } },
		{ t = 0.07, e = "out", pose = { rp = 0.1, wx = 0.2, rx = 0.4, lx = 0.8, rh = 0.5, lh = -0.3, rk = -0.5, lk = -0.2, dp = -0.55, nx = -0.1 } },
		{ t = 0.2, e = "io", pose = {} },
	}

	-- ===== signature skills =====
	SKILL_ANIMS["Cleave"] = {
		{ t = 0.08, e = "out", pose = { rz = 0.8, rx = -0.4, re = 0.3, wy = -0.55, ny = -0.3, dp = -0.35, rk = -0.35, lk = -0.3, rh = -0.2, lx = 0.4 } },
		{ t = 0.09, e = "out", pose = { rz = 1.7, rx = 0.5, re = 0.2, wy = 1.35, ny = 0.55, lh = 0.5, lk = -0.4, rh = -0.3, ry = 0.3, dp = -0.3, lx = -0.4, lz = -0.5 } },
		{ t = 0.04, e = "io", pose = { rz = 1.4, rx = 0.8, wy = 0.4, lh = 0.65, lk = -0.45, rh = -0.35, ry = -0.2, dp = -0.4, lz = -0.4 } },
		{ t = 0.07, e = "in", pose = { rz = 0.4, rx = 1.45, rw = 0.5, wy = -1.2, wx = -0.2, ny = -0.5, lh = 0.8, lk = -0.5, rh = -0.4, ry = -0.45, rp = -0.18, dp = -0.5 } },
		{ t = 0.045, e = "snap", hold = 0.1, pose = { rz = 0.1, rx = 1.6, wy = -1.65, wx = -0.3, ny = -0.6, lh = 0.85, lk = -0.5, rh = -0.45, ry = -0.58, rp = -0.25, dp = -0.55, lx = 0.3, lz = -0.7 } },
		{ t = 0.1, e = "out", pose = { rz = 0.1, rx = 1.5, wy = -1.9, ny = -0.65, lh = 0.7, lk = -0.5, rh = -0.4, ry = -0.7, dp = -0.5, lx = 0.2, lz = -0.5 } },
		{ t = 0.28, e = "io", pose = {} },
	}
	SKILL_ANIMS["Berserk"] = {
		{ t = 0.12, e = "out", pose = { rx = -0.5, lx = -0.5, re = 1.7, le = 1.7, wx = -0.45, dp = -0.6, rk = -0.6, lk = -0.6, rh = 0.3, lh = 0.3, nx = -0.3, rp = -0.2 } },
		{ t = 0.1, e = "snap", pose = { rz = 1.1, lz = -1.1, re = 1.4, le = 1.4, rw = 0.5, lw = 0.5, wx = 0.55, nx = 0.55, rk = -0.3, lk = -0.3, rh = 0.15, lh = 0.15, rp = 0.28, dp = 0.12 } },
		{ t = 0.06, e = "snap", hold = 0.08, pose = { rz = 1.3, lz = -1.3, re = 1.8, le = 1.8, wx = 0.65, nx = 0.6, rk = -0.4, lk = -0.4, rh = 0.25, lh = 0.25, rp = 0.32, dp = 0.18, wy = 0.1 } },
		{ t = 0.06, e = "snap", hold = 0.07, pose = { rz = 0.85, lz = -0.85, re = 1.4, le = 1.4, wx = 0.35, nx = 0.35, rk = -0.5, lk = -0.5, rh = 0.2, lh = 0.2, rp = 0.15, dp = -0.1, wy = -0.1 } },
		{ t = 0.06, e = "snap", hold = 0.07, pose = { rz = 1.3, lz = -1.3, re = 1.8, le = 1.8, wx = 0.65, nx = 0.6, rk = -0.4, lk = -0.4, rh = 0.25, lh = 0.25, rp = 0.32, dp = 0.18, wy = 0.1 } },
		{ t = 0.06, e = "snap", hold = 0.12, pose = { rz = 0.85, lz = -0.85, re = 1.4, le = 1.4, wx = 0.35, nx = 0.35, rk = -0.5, lk = -0.5, rh = 0.2, lh = 0.2, rp = 0.15, dp = -0.1, wy = -0.1 } },
		{ t = 0.32, e = "io", pose = {} },
	}
	SKILL_ANIMS["Power Shot"] = ANIMS.Line
	SKILL_ANIMS["Arrow Volley"] = {
		{ t = 0.1, e = "out", pose = { lx = 1.5, rx = 1.0, re = 0.8, wx = 0.1, dp = -0.35, rk = -0.45, lk = -0.45, rh = 0.2, lh = 0.2 } },
		{ t = 0.16, e = "io", pose = { lx = 2.6, rx = 2.2, re = 2.0, rw = -0.3, wx = 0.5, nx = 0.45, ny = -0.2, rk = -0.25, lk = -0.2, rp = 0.28, dp = -0.1 } },
		{ t = 0.045, e = "snap", hold = 0.2, pose = { lx = 2.6, rx = 2.3, re = 0.2, rw = 0.5, wx = 0.55, nx = 0.5, rk = -0.2, lk = -0.2, rp = 0.34 } },
		{ t = 0.1, e = "out", pose = { lx = 2.2, rx = 1.6, re = 0.7, wx = 0.3, nx = 0.3, rp = 0.2, dp = -0.2, rk = -0.3, lk = -0.3 } },
		{ t = 0.26, e = "io", pose = {} },
	}
	do -- rapid fire: each shot recoils the bow shoulder, string hand re-anchors in a smaller arc
		local pull = { lx = 1.55, rx = 1.5, re = 2.0, wy = 0.5, ny = -0.5, rh = 0.2, lh = -0.2, dp = -0.2, rk = -0.25, lk = -0.15 }
		local loose = { lx = 1.5, rx = 1.2, re = 0.2, rw = 0.5, wy = 0.45, ny = -0.5, rh = 0.2, lh = -0.2, rp = 0.1, dp = -0.15, wx = 0.1, rk = -0.2, lk = -0.1 }
		local fr = { { t = 0.08, e = "out", pose = pull } }
		for i = 1, 4 do
			fr[#fr + 1] = { t = 0.04, e = "snap", pose = sc(loose, 1 + i * 0.03) }
			if i < 4 then
				fr[#fr + 1] = { t = 0.07, e = "out", pose = pull }
			end
		end
		fr[#fr].hold = 0.08
		fr[#fr + 1] = { t = 0.1, e = "out", pose = sc(loose, 0.6) }
		fr[#fr + 1] = { t = 0.22, e = "io", pose = {} }
		SKILL_ANIMS["Rapid Fire"] = fr
	end
	SKILL_ANIMS["Fireball"] = {
		{ t = 0.1, e = "out", pose = { rx = 0.8, lx = 0.8, re = 0.5, le = 0.5, dp = -0.25, rk = -0.25, lk = -0.25, wx = 0.1 } },
		{ t = 0.11, e = "out", pose = { rx = -1.0, re = 0.7, rw = -0.4, lx = 1.0, wy = 0.95, wx = 0.2, ny = -0.35, rh = -0.25, lh = 0.3, dp = -0.4, rk = -0.35, lk = -0.4, rp = 0.15 } },
		{ t = 0.04, e = "io", pose = { rx = 0.3, re = 0.5, lx = 0.9, wy = 0.2, wx = 0.0, ny = -0.2, lh = 0.6, lk = -0.45, rh = -0.3, dp = -0.45, rp = -0.1 } },
		{ t = 0.05, e = "in", pose = { rx = 1.5, re = 0.15, rw = 0.5, lx = 0.8, wy = -0.65, wx = -0.4, ny = -0.2, lh = 0.8, lk = -0.5, rh = -0.3, rp = -0.3, dp = -0.5 } },
		{ t = 0.04, e = "snap", hold = 0.12, pose = { rx = 1.75, re = 0.05, rw = 0.75, lx = 0.7, wy = -0.8, wx = -0.45, ny = -0.2, lh = 0.85, lk = -0.5, rh = -0.3, rp = -0.35, dp = -0.55 } },
		{ t = 0.1, e = "out", pose = { rx = 1.5, re = 0.2, rw = 0.4, lx = 0.5, wy = -0.55, wx = -0.3, lh = 0.65, lk = -0.4, rh = -0.2, rp = -0.2, dp = -0.4 } },
		{ t = 0.24, e = "io", pose = {} },
	}
	SKILL_ANIMS["Frost Nova"] = {
		{ t = 0.18, e = "out", pose = { rx = 1.3, lx = 1.3, rz = -0.7, lz = 0.7, re = 1.7, le = 1.7, rw = -0.3, lw = -0.3, wx = 0.25, rk = -0.5, lk = -0.5, rh = 0.25, lh = 0.25, dp = -0.6, nx = -0.1 } },
		{ t = 0.05, e = "snap", pose = { rz = 2.5, lz = -2.5, re = 0, le = 0, rw = 0.4, lw = 0.4, wx = -0.3, nx = 0.4, rk = -0.1, lk = -0.1, dp = 0.12, rp = 0.15 } },
		{ t = 0.08, e = "io", hold = 0.22, pose = { rz = 2.7, lz = -2.7, wx = -0.35, nx = 0.45, rp = 0.2, dp = 0.15, rk = -0.05, lk = -0.05 } },
		{ t = 0.1, e = "out", pose = { rz = 2.0, lz = -2.0, re = 0.2, le = 0.2, wx = -0.2, nx = 0.25, rp = 0.1, dp = 0.0 } },
		{ t = 0.3, e = "io", pose = {} },
	}
	SKILL_ANIMS["Meteor"] = {
		{ t = 0.15, e = "out", pose = { rx = 1.2, lx = 1.2, re = 0.6, le = 0.6, dp = -0.55, rk = -0.55, lk = -0.55, rh = 0.3, lh = 0.3, wx = 0.1 } },
		{ t = 0.25, e = "io", hold = 0.35, pose = { rx = 3.1, lx = 3.1, re = 0.2, le = 0.2, wx = 0.6, nx = 0.45, rk = -0.1, lk = -0.1, rp = 0.35, dp = 0.25, rh = 0.0, lh = 0.0 } },
		{ t = 0.07, e = "in", pose = { rx = 1.7, lx = 1.7, re = 0.15, le = 0.15, rw = 0.5, lw = 0.5, wx = -0.5, nx = -0.1, lh = 0.6, lk = -0.5, rh = -0.2, rp = -0.3, dp = -0.5 } },
		{ t = 0.045, e = "snap", hold = 0.16, pose = { rx = 1.7, lx = 1.7, wx = -0.85, nx = -0.25, lh = 0.95, lk = -0.75, rh = -0.3, rp = -0.5, dp = -0.95 } },
		{ t = 0.12, e = "out", pose = { rx = 1.5, lx = 1.5, wx = -0.6, lh = 0.7, lk = -0.55, rp = -0.35, dp = -0.7 } },
		{ t = 0.3, e = "io", pose = {} },
	}
end

return { ANIMS = ANIMS, SKILL_ANIMS = SKILL_ANIMS }
