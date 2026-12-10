// Register Tokenized Nested Tooltip concepts & update repurposed stat tooltips
{
	local tooltips = ::Reforged.NestedTooltips.Tooltips;
	local c = tooltips.Concept;

	local registerConcept = function( _key, _title, _desc )
	{
		c[_key] <- ::MSU.Class.BasicTooltip(_title, ::Reforged.Mod.Tooltips.parseString(_desc));
	};

	// Positive Tokens
	registerConcept("TK_Block", "Block Token",
		"Positive Token (Max 3, lasts 3 turns).\n\nReduces incoming direct HP and armor damage from the next hit by " + ::MSU.Text.colorPositive("50%") + ". Consumed on hit.\n\nCancelled 1-for-1 by [Vulnerable|Concept.TK_Vulnerable].");
	registerConcept("TK_BlockPlus", "Block+ Token",
		"Positive Token (Max 3, lasts 3 turns).\n\nReduces incoming direct HP and armor damage from the next hit by " + ::MSU.Text.colorPositive("75%") + ". Consumed before [Block|Concept.TK_Block].\n\nDowngraded to [Block|Concept.TK_Block] by [Vulnerable|Concept.TK_Vulnerable].");
	registerConcept("TK_Dodge", "Dodge Token",
		"Positive Token (Max 3, lasts 3 turns).\n\nGrants a " + ::MSU.Text.colorPositive("50%") + " chance to completely evade the next incoming attack. Consumed when targeted.");
	registerConcept("TK_DodgePlus", "Dodge+ Token",
		"Positive Token (Max 3, lasts 3 turns).\n\nGrants a " + ::MSU.Text.colorPositive("75%") + " chance to completely evade the next incoming attack. Consumed before [Dodge|Concept.TK_Dodge].");
	registerConcept("TK_Strength", "Strength Token",
		"Positive Token (Max 3, lasts 3 turns).\n\nNext attack deals " + ::MSU.Text.colorPositive("+50%") + " damage. Consumed on attack.\n\nCancelled 1-for-1 by [Weak|Concept.TK_Weak].");
	registerConcept("TK_Crit", "Crit Token",
		"Positive Token (Max 2, lasts 3 turns).\n\nNext attack deals guaranteed maximum weapon damage multiplied by " + ::MSU.Text.colorPositive("1.5x") + ", strikes the head, pierces " + ::MSU.Text.colorPositive("+20%") + " token resistance, and ignores [Weak|Concept.TK_Weak]. Consumed on attack.");
	registerConcept("TK_Riposte", "Riposte Token",
		"Positive Token (Max 3, lasts 3 turns).\n\nWhen targeted by an adjacent melee attack (whether it hits or misses), consume 1 stack to immediately counterattack for free.");
	registerConcept("TK_Speed", "Speed Token",
		"Positive Token (Max 2).\n\nMoves this character to the front of the turn order next round (+1000 Turn Order Initiative). Consumed at turn start.\n\nCancelled 1-for-1 by [Daze|Concept.TK_Daze].");
	registerConcept("TK_Guarded", "Guarded Token",
		"Positive Token (Max 3, lasts 3 turns).\n\nRedirects the next single-target attack against this character to the adjacent guarding ally. Broken if the guardian moves away, dies, or is [Stunned|Concept.TK_Stun].");
	registerConcept("TK_Stealth", "Stealth Token",
		"Stealth Token (Max 2, decays 1/turn).\n\nCannot be directly targeted by single-target ranged or non-adjacent attacks. Broken immediately upon attacking or receiving [Taunt|Concept.TK_Taunt].");

	// Negative & Special Tokens
	registerConcept("TK_Weak", "Weak Token",
		"Negative Token (Max 3, lasts 3 turns).\n\nNext attack deals " + ::MSU.Text.colorNegative("-50%") + " damage. Consumed on attack.\n\nCancelled 1-for-1 by [Strength|Concept.TK_Strength].");
	registerConcept("TK_Vulnerable", "Vulnerable Token",
		"Negative Token (Max 3, lasts 3 turns).\n\nNext incoming hit deals " + ::MSU.Text.colorNegative("+50%") + " damage. Consumed on hit.\n\nCancels [Block|Concept.TK_Block] 1-for-1 or downgrades [Block+|Concept.TK_BlockPlus] to [Block|Concept.TK_Block].");
	registerConcept("TK_Blind", "Blind Token",
		"Negative Token (Max 3, lasts 3 turns).\n\nNext attack has a " + ::MSU.Text.colorNegative("50%") + " chance to miss entirely. Consumed on attack.");
	registerConcept("TK_Daze", "Daze Token",
		"Negative Token (Max 1).\n\nPushes this character to the end of the current round's turn order. Applying [Daze|Concept.TK_Daze] to an already Dazed character escalates into [Stun|Concept.TK_Stun]!\n\nCancelled 1-for-1 by [Speed|Concept.TK_Speed].");
	registerConcept("TK_Stun", "Stun Token",
		"Negative Token (Max 1).\n\nSkips the character's next turn (0 AP, loses Zone of Control, strips [Riposte|Concept.TK_Riposte], [Guarded|Concept.TK_Guarded], and Spearwall). Grants 1 turn of Stun Immunity upon expiring.");
	registerConcept("TK_Taunt", "Taunt Token",
		"Compulsion Token (Max 3, lasts 3 turns).\n\nForces nearby enemies to target this character with single-target attacks. Consumed when targeted. Strips [Stealth|Concept.TK_Stealth].");
	registerConcept("TK_Immobilize", "Immobilize Token",
		"Negative Token (Max 3, decays 1/turn).\n\nPrevents voluntary movement and forced displacement (knockback, hook, rotation).");
	registerConcept("TK_Combo", "Combo Token",
		"Special Synergy Token (Max 1, lasts 3 turns).\n\nNeutral mark that bypasses Debuff Resistance and generic cleanses. Consumed by weapon skills and perks to unlock guaranteed payoffs (such as guaranteed [Stun|Concept.TK_Stun], [Crit|Concept.TK_Crit], or bonus damage).");
	registerConcept("TK_Winded", "Winded Token",
		"Special Cost Token (Max 2, decays 1/turn or via Recover).\n\nReduces damage by " + ::MSU.Text.colorNegative("20%") + " and Action Points by " + ::MSU.Text.colorNegative("1") + " per stack.");
	registerConcept("TK_DefenseMeter", "Defense Meter",
		"At the start of battle (pre-charged to 2x Melee Defense) and at the start of every turn, your Melee Defense fills this deterministic meter. Every " + ::MSU.Text.colorPositive("100") + " points automatically grants +1 [Block|Concept.TK_Block] (with a Shield or Medium/Heavy armor) or +1 [Dodge|Concept.TK_Dodge] (in Light armor with no Shield).");

	// Repurposed Core Attribute Concepts
	c.MeleeSkill = ::MSU.Class.CustomTooltip(function(_data) {
		local ret = [
			{ id = 1, type = "title", text = "Melee Prowess (Melee Skill)" },
			{
				id = 2,
				type = "description",
				text = ::Reforged.Mod.Tooltips.parseString(
					"In Tokenized combat, standard attacks hit deterministically (100% baseline).\n\n" +
					"Melee Prowess instead scales:\n" +
					"• " + ::MSU.Text.colorPositive("+1% Melee Damage") + " per point above 50 (floor 75%).\n" +
					"• " + ::MSU.Text.colorPositive("+0.5% Token Resistance Pierce") + " per point above 50 when applying negative tokens in melee."
				)
			}
		];
		if ("entityId" in _data && "TooltipEvents" in this.getroottable())
			ret.extend(::TooltipEvents.getBaseAttributesTooltip(_data.entityId, _data.elementId, null));
		return ret;
	});

	c.RangedSkill = ::MSU.Class.CustomTooltip(function(_data) {
		local ret = [
			{ id = 1, type = "title", text = "Ranged Prowess (Ranged Skill)" },
			{
				id = 2,
				type = "description",
				text = ::Reforged.Mod.Tooltips.parseString(
					"In Tokenized combat, standard ranged attacks hit deterministically (100% baseline).\n\n" +
					"Ranged Prowess instead scales:\n" +
					"• " + ::MSU.Text.colorPositive("+1% Ranged Damage") + " per point above 50 (floor 75%).\n" +
					"• " + ::MSU.Text.colorPositive("+0.5% Token Resistance Pierce") + " per point above 50 when applying negative tokens at range."
				)
			}
		];
		if ("entityId" in _data && "TooltipEvents" in this.getroottable())
			ret.extend(::TooltipEvents.getBaseAttributesTooltip(_data.entityId, _data.elementId, null));
		return ret;
	});

	c.MeleeDefense = ::MSU.Class.CustomTooltip(function(_data) {
		local ret = [
			{ id = 1, type = "title", text = "Melee Guard (Melee Defense)" },
			{
				id = 2,
				type = "description",
				text = ::Reforged.Mod.Tooltips.parseString(
					"Drives your deterministic [Defense Meter|Concept.TK_DefenseMeter] and passive melee mitigation:\n" +
					"• Adds " + ::MSU.Text.colorPositive("+100% of Melee Guard") + " to your Defense Meter every turn (combat starts pre-charged at 2x). Every 100 points grants +1 [Block|Concept.TK_Block] or [Dodge|Concept.TK_Dodge] token.\n" +
					"• Grants " + ::MSU.Text.colorPositive("+0.4%") + " passive melee damage reduction per point (up to 25%)."
				)
			}
		];
		if ("entityId" in _data && "TooltipEvents" in this.getroottable())
			ret.extend(::TooltipEvents.getBaseAttributesTooltip(_data.entityId, _data.elementId, null));
		return ret;
	});

	c.RangedDefense = ::MSU.Class.CustomTooltip(function(_data) {
		local ret = [
			{ id = 1, type = "title", text = "Ranged Evasion (Ranged Defense)" },
			{
				id = 2,
				type = "description",
				text = ::Reforged.Mod.Tooltips.parseString(
					"Drives passive ranged mitigation and ranged Dodge generation:\n" +
					"• Adds " + ::MSU.Text.colorPositive("+100% of Ranged Evasion") + " to your Ranged Dodge Meter each turn (100 points = +1 [Dodge|Concept.TK_Dodge]).\n" +
					"• Grants " + ::MSU.Text.colorPositive("+0.5%") + " passive ranged damage reduction per point (up to 30%)."
				)
			}
		];
		if ("entityId" in _data && "TooltipEvents" in this.getroottable())
			ret.extend(::TooltipEvents.getBaseAttributesTooltip(_data.entityId, _data.elementId, null));
		return ret;
	});

	c.Reach = ::MSU.Class.CustomTooltip(function(_data) {
		local ret = [
			{ id = 1, type = "title", text = "Reach" },
			{
				id = 2,
				type = "description",
				text = ::Reforged.Mod.Tooltips.parseString(
					"When attacking a melee target with shorter Reach ([Reach Advantage|Concept.ReachAdvantage]):\n" +
					"• Gain " + ::MSU.Text.colorPositive("+10% Melee Damage") + ".\n" +
					"• Ignore " + ::MSU.Text.colorPositive("1 [Dodge|Concept.TK_Dodge]") + " token (and prevent [Riposte|Concept.TK_Riposte] at Reach difference >= 2)."
				)
			}
		];
		if ("entityId" in _data && "TooltipEvents" in this.getroottable())
			ret.extend(::TooltipEvents.getBaseAttributesTooltip(_data.entityId, _data.elementId, null));
		return ret;
	});
}
