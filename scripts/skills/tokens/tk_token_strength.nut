this.tk_token_strength <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.strength");
		this.m.Description = "Increases damage dealt by the next attack by 50%. Consumed on attack. Cancelled 1-for-1 by Weak.";
	}

	function onAnySkillUsed( _skill, _targetEntity, _properties )
	{
		if (!_skill.isAttack()) return;
		_properties.DamageTotalMult *= ::Tokenized.Const.Combat.StrengthDamageMult;
	}
});
