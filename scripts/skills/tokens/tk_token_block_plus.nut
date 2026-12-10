this.tk_token_block_plus <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.block_plus");
		this.m.Description = "Reduces incoming direct HP and armor damage from the next hit by 75%. Consumed before Block. Downgraded to Block by Vulnerable.";
	}

	function onBeingAttacked( _attacker, _skill, _properties )
	{
		if (!_skill.isAttack()) return;
		local ignoreLevel = ::Tokenized.Combat.getSkillBlockIgnoreLevel(_attacker, _skill, this.getContainer().getActor());
		if (ignoreLevel >= 2) return; // Fully ignores Block+ (e.g. Puncture, Flail vs Shield)
		if (ignoreLevel == 1)
		{
			// Downgraded to Block (50% DR) by Crossbow / Duelist
			_properties.DamageReceivedTotalMult *= ::Tokenized.Const.Combat.BlockDamageMult;
			return;
		}

		_properties.DamageReceivedTotalMult *= ::Tokenized.Const.Combat.BlockPlusDamageMult;
	}
});
