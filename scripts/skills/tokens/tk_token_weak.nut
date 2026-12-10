this.tk_token_weak <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.weak");
		this.m.Description = "Reduces damage dealt by the next attack by 50%. Consumed on attack. Ignored by Crit. Cancelled 1-for-1 by Strength.";
	}

	function onAnySkillUsed( _skill, _targetEntity, _properties )
	{
		if (!_skill.isAttack()) return;
		// Crit overrides/ignores Weak
		if (::Tokenized.Tokens.hasToken(this.getContainer().getActor(), "tk.crit")) return;
		_properties.DamageTotalMult *= ::Tokenized.Const.Combat.WeakDamageMult;
	}
});
