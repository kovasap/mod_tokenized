this.tk_token_crit <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.crit");
		this.m.Description = "Next attack deals guaranteed maximum damage multiplied by 1.5x, strikes the head, pierces +20% token resistance, and ignores Weak. Consumed on attack.";
	}

	function onAnySkillUsed( _skill, _targetEntity, _properties )
	{
		if (!_skill.isAttack()) return;
		_properties.DamageTotalMult *= ::Tokenized.Const.Combat.CritDamageMult;
		_properties.HitChance[::Const.BodyPart.Head] = 100;
		_properties.DamageRegularMin = _properties.DamageRegularMax;
	}
});
