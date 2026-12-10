// Stat curves and conversion constants for the Phase 2 Stat Overhaul
::Tokenized.Const.Stats <- {
	// Melee & Ranged Skill -> Damage & Token Pierce
	SkillBaseline = 50,
	DamagePerSkillPoint = 0.01,        // +1% damage per point above 50 (e.g. 85 -> 1.35x)
	MinSkillDamageMult = 0.75,         // Floor at 25 skill
	TokenPiercePerSkillPoint = 0.5,    // +0.5% debuff/stun pierce per point above 50
	RangedFalloffPerTile = 0.05,       // -5% damage per tile past sweet spot, offset by RSk

	// Melee & Ranged Defense -> Deterministic Charge Meter + Flat Mitigation
	DefenseMeterThreshold = 100,       // Every 100 meter points = +1 Block or Dodge token
	DefenseMeterStartMult = 2.0,       // Combat starts pre-charged at MDef * 2
	LightArmorWeightThreshold = 15,    // Combined armor weight <= 15 & no shield -> Dodge, else Block
	MeleePassiveMitigationPerPoint = 0.004, // 0.4% passive melee DR per MDef
	MeleePassiveMitigationCap = 0.25,       // Max 25% passive melee DR
	RangedPassiveMitigationPerPoint = 0.005, // 0.5% passive ranged DR per RDef
	RangedPassiveMitigationCap = 0.30,       // Max 30% passive ranged DR

	// Resolve -> Debuff & Stun Resistance
	ResolveResBaseline = 30,           // DebuffRes = max(0, Resolve - 30)%
	ResolveResCap = 85,                // Hard cap before immunity
	HelmetStunResPerArmor = 0.15,      // e.g., 200 helm armor -> +30% Stun/Daze Res (capped)
	HelmetStunResCap = 40
};
