this.tk_token_vulnerable <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.vulnerable");
		this.m.Description = "Increases incoming HP and armor damage from the next hit by 50%. Consumed on hit. Cancels Block 1-for-1 and downgrades Block+ to Block.";
	}

	function onBeingAttacked( _attacker, _skill, _properties )
	{
		if (!_skill.isAttack()) return;
		_properties.DamageReceivedTotalMult *= ::Tokenized.Const.Combat.VulnerableDamageMult;
	}
});
