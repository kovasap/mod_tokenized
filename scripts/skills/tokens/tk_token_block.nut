this.tk_token_block <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.block");
		this.m.Description = "Reduces incoming direct HP and armor damage from the next hit by 50%. Consumed on hit. Cancelled 1-for-1 by Vulnerable.";
	}

	function onBeingAttacked( _attacker, _skill, _properties )
	{
		if (!_skill.isAttack()) return;
		// Block+ takes priority over Block if both are present
		if (::Tokenized.Tokens.hasToken(this.getContainer().getActor(), "tk.block_plus")) return;
		if (::Tokenized.Combat.doesSkillIgnoreBlock(_attacker, _skill, this.getContainer().getActor(), false)) return;

		_properties.DamageReceivedTotalMult *= ::Tokenized.Const.Combat.BlockDamageMult;
	}
});
