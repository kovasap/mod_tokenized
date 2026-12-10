::Tokenized.Const.TokenCategory <- {
	Positive = "positive",
	Negative = "negative",
	Stealth = "stealth",
	Special = "special"
};

::Tokenized.Const.TokenColor <- {
	positive = "#e8b84b",
	negative = "#4ea8de",
	stealth = "#9b5de5",
	special = "#a0aab4"
};

::Tokenized.Const.ExpireMode <- {
	OnTurnEnd3 = "turn3",      // Each stack lasts 3 turns unless consumed earlier
	DecayOnePerTurn = "decay1", // Loses 1 stack at the end of each turn (Immobilize, Stealth, Winded)
	EndOfRound = "round",       // Consumed/expires at end of round or after turn (Daze, Speed, Stun)
	UntilTurnEnd = "turn1"      // Expires at end of actor's next turn (Stun, Stun Immunity)
};

// Master registry of all tokens
::Tokenized.Const.TokenDefs <- {
	["tk.block"] = {
		ID = "tk.block",
		Script = "scripts/skills/tokens/tk_token_block",
		Name = "Block",
		ShortLabel = "BLK",
		Category = "positive",
		MaxStacks = 3,
		DefaultTurns = 3,
		ExpireMode = "turn3",
		Icon = "ui/skills/tk_block.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_block.png",
		Opposites = ["tk.vulnerable"],
		UpgradeTo = "tk.block_plus",
		IsDebuff = false
	},
	["tk.block_plus"] = {
		ID = "tk.block_plus",
		Script = "scripts/skills/tokens/tk_token_block_plus",
		Name = "Block+",
		ShortLabel = "BLK+",
		Category = "positive",
		MaxStacks = 3,
		DefaultTurns = 3,
		ExpireMode = "turn3",
		Icon = "ui/skills/tk_block_plus.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_block_plus.png",
		Opposites = ["tk.vulnerable"],
		DowngradeTo = "tk.block",
		IsDebuff = false
	},
	["tk.dodge"] = {
		ID = "tk.dodge",
		Script = "scripts/skills/tokens/tk_token_dodge",
		Name = "Dodge",
		ShortLabel = "DDG",
		Category = "positive",
		MaxStacks = 3,
		DefaultTurns = 3,
		ExpireMode = "turn3",
		Icon = "ui/skills/tk_dodge.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_dodge.png",
		Opposites = [],
		UpgradeTo = "tk.dodge_plus",
		IsDebuff = false
	},
	["tk.dodge_plus"] = {
		ID = "tk.dodge_plus",
		Script = "scripts/skills/tokens/tk_token_dodge_plus",
		Name = "Dodge+",
		ShortLabel = "DDG+",
		Category = "positive",
		MaxStacks = 3,
		DefaultTurns = 3,
		ExpireMode = "turn3",
		Icon = "ui/skills/tk_dodge_plus.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_dodge_plus.png",
		Opposites = [],
		DowngradeTo = "tk.dodge",
		IsDebuff = false
	},
	["tk.strength"] = {
		ID = "tk.strength",
		Script = "scripts/skills/tokens/tk_token_strength",
		Name = "Strength",
		ShortLabel = "STR",
		Category = "positive",
		MaxStacks = 3,
		DefaultTurns = 3,
		ExpireMode = "turn3",
		Icon = "ui/skills/tk_strength.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_strength.png",
		Opposites = ["tk.weak"],
		IsDebuff = false
	},
	["tk.crit"] = {
		ID = "tk.crit",
		Script = "scripts/skills/tokens/tk_token_crit",
		Name = "Crit",
		ShortLabel = "CRT",
		Category = "positive",
		MaxStacks = 2,
		DefaultTurns = 3,
		ExpireMode = "turn3",
		Icon = "ui/skills/tk_crit.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_crit.png",
		Opposites = [],
		IsDebuff = false
	},
	["tk.riposte"] = {
		ID = "tk.riposte",
		Script = "scripts/skills/tokens/tk_token_riposte",
		Name = "Riposte",
		ShortLabel = "RIP",
		Category = "positive",
		MaxStacks = 3,
		DefaultTurns = 3,
		ExpireMode = "turn3",
		Icon = "ui/skills/tk_riposte.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_riposte.png",
		Opposites = [],
		IsDebuff = false
	},
	["tk.speed"] = {
		ID = "tk.speed",
		Script = "scripts/skills/tokens/tk_token_speed",
		Name = "Speed",
		ShortLabel = "SPD",
		Category = "positive",
		MaxStacks = 2,
		DefaultTurns = 2,
		ExpireMode = "round",
		Icon = "ui/skills/tk_speed.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_speed.png",
		Opposites = ["tk.daze"],
		IsDebuff = false
	},
	["tk.guarded"] = {
		ID = "tk.guarded",
		Script = "scripts/skills/tokens/tk_token_guarded",
		Name = "Guarded",
		ShortLabel = "GRD",
		Category = "positive",
		MaxStacks = 3,
		DefaultTurns = 3,
		ExpireMode = "turn3",
		Icon = "ui/skills/tk_guarded.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_guarded.png",
		Opposites = [],
		IsDebuff = false
	},
	["tk.stealth"] = {
		ID = "tk.stealth",
		Script = "scripts/skills/tokens/tk_token_stealth",
		Name = "Stealth",
		ShortLabel = "STL",
		Category = "stealth",
		MaxStacks = 2,
		DefaultTurns = 2,
		ExpireMode = "decay1",
		Icon = "ui/skills/tk_stealth.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_stealth.png",
		Opposites = ["tk.taunt"],
		IsDebuff = false
	},
	["tk.weak"] = {
		ID = "tk.weak",
		Script = "scripts/skills/tokens/tk_token_weak",
		Name = "Weak",
		ShortLabel = "WEK",
		Category = "negative",
		MaxStacks = 3,
		DefaultTurns = 3,
		ExpireMode = "turn3",
		Icon = "ui/skills/tk_weak.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_weak.png",
		Opposites = ["tk.strength"],
		IsDebuff = true,
		ResistanceType = "debuff"
	},
	["tk.vulnerable"] = {
		ID = "tk.vulnerable",
		Script = "scripts/skills/tokens/tk_token_vulnerable",
		Name = "Vulnerable",
		ShortLabel = "VLN",
		Category = "negative",
		MaxStacks = 3,
		DefaultTurns = 3,
		ExpireMode = "turn3",
		Icon = "ui/skills/tk_vulnerable.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_vulnerable.png",
		Opposites = ["tk.block", "tk.block_plus"],
		IsDebuff = true,
		ResistanceType = "debuff"
	},
	["tk.blind"] = {
		ID = "tk.blind",
		Script = "scripts/skills/tokens/tk_token_blind",
		Name = "Blind",
		ShortLabel = "BLD",
		Category = "negative",
		MaxStacks = 3,
		DefaultTurns = 3,
		ExpireMode = "turn3",
		Icon = "ui/skills/tk_blind.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_blind.png",
		Opposites = [],
		IsDebuff = true,
		ResistanceType = "debuff"
	},
	["tk.daze"] = {
		ID = "tk.daze",
		Script = "scripts/skills/tokens/tk_token_daze",
		Name = "Daze",
		ShortLabel = "DAZ",
		Category = "negative",
		MaxStacks = 1,
		DefaultTurns = 1,
		ExpireMode = "round",
		Icon = "ui/skills/tk_daze.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_daze.png",
		Opposites = ["tk.speed"],
		EscalatesTo = "tk.stun",
		IsDebuff = true,
		ResistanceType = "stun"
	},
	["tk.stun"] = {
		ID = "tk.stun",
		Script = "scripts/skills/tokens/tk_token_stun",
		Name = "Stun",
		ShortLabel = "STN",
		Category = "negative",
		MaxStacks = 1,
		DefaultTurns = 1,
		ExpireMode = "turn1",
		Icon = "ui/skills/tk_stun.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_stun.png",
		Opposites = [],
		IsDebuff = true,
		ResistanceType = "stun"
	},
	["tk.taunt"] = {
		ID = "tk.taunt",
		Script = "scripts/skills/tokens/tk_token_taunt",
		Name = "Taunt",
		ShortLabel = "TNT",
		Category = "negative",
		MaxStacks = 3,
		DefaultTurns = 3,
		ExpireMode = "turn3",
		Icon = "ui/skills/tk_taunt.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_taunt.png",
		Opposites = ["tk.stealth"],
		IsDebuff = false, // Self-applied buff/compulsion; not resisted on self
		ResistanceType = "none"
	},
	["tk.immobilize"] = {
		ID = "tk.immobilize",
		Script = "scripts/skills/tokens/tk_token_immobilize",
		Name = "Immobilize",
		ShortLabel = "IMB",
		Category = "negative",
		MaxStacks = 3,
		DefaultTurns = 3,
		ExpireMode = "decay1",
		Icon = "ui/skills/tk_immobilize.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_immobilize.png",
		Opposites = [],
		IsDebuff = true,
		ResistanceType = "debuff"
	},
	["tk.combo"] = {
		ID = "tk.combo",
		Script = "scripts/skills/tokens/tk_token_combo",
		Name = "Combo",
		ShortLabel = "CMB",
		Category = "special",
		MaxStacks = 1,
		DefaultTurns = 3,
		ExpireMode = "turn3",
		Icon = "ui/skills/tk_combo.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_combo.png",
		Opposites = [],
		IsDebuff = false, // Neutral synergy mark; ignores debuff res & cleanses
		ResistanceType = "none"
	},
	["tk.winded"] = {
		ID = "tk.winded",
		Script = "scripts/skills/tokens/tk_token_winded",
		Name = "Winded",
		ShortLabel = "WND",
		Category = "special",
		MaxStacks = 2,
		DefaultTurns = 2,
		ExpireMode = "decay1",
		Icon = "ui/skills/tk_winded.png",
		OverlayIcon = "gfx/ui/mods/mod_tokenized/tokens/tk_winded.png",
		Opposites = [],
		IsDebuff = false,
		ResistanceType = "none"
	}
};

// Display sort priority in tactical overlay (Gold -> Purple -> Grey/Special -> Blue)
::Tokenized.Const.TokenOrder <- [
	"tk.crit",
	"tk.strength",
	"tk.block_plus",
	"tk.block",
	"tk.dodge_plus",
	"tk.dodge",
	"tk.riposte",
	"tk.guarded",
	"tk.speed",
	"tk.taunt",
	"tk.stealth",
	"tk.combo",
	"tk.winded",
	"tk.stun",
	"tk.daze",
	"tk.vulnerable",
	"tk.weak",
	"tk.blind",
	"tk.immobilize"
];

// Combat tuning constants (reflecting finalized PLAN.md decisions)
::Tokenized.Const.Combat <- {
	// Decision 1: Faithful DD2 % evade/miss on 100% deterministic baseline
	DodgeMissChance = 50,
	DodgePlusMissChance = 75,
	BlindMissChance = 50,

	// Damage multipliers
	BlockDamageMult = 0.50,
	BlockPlusDamageMult = 0.25,
	VulnerableDamageMult = 1.50,
	StrengthDamageMult = 1.50,
	WeakDamageMult = 0.50,
	CritDamageMult = 1.50,
	CritResPierce = 20,

	// Ranged cover penalty (replaces 75% scatter RNG)
	CoverDamageMult = 0.50,

	// Winded penalty per stack
	WindedDamagePenalty = 0.20,
	WindedAPPenalty = 1,

	// Surround & Elevation deterministic bonuses
	SurroundDamagePerAlly = 0.10,
	SurroundComboThreshold = 3,
	HighGroundDamageBonus = 0.15,
	LowGroundDamagePenalty = 0.15,
	CrowdedDamagePenalty = 0.15,
	ReachAdvantageDamageBonus = 0.10
};
