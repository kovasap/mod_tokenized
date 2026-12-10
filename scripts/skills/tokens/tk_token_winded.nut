this.tk_token_winded <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.winded");
		this.m.Description = "Exhaustion from extreme burst skills: -20% damage and -1 Action Point per stack. Decays by 1 stack at turn end or is fully cleared by Recover.";
	}

	function onUpdate( _properties )
	{
		local stacks = this.getStacks();
		_properties.ActionPoints -= stacks * ::Tokenized.Const.Combat.WindedAPPenalty;
		_properties.DamageTotalMult *= ::Math.max(0.2, 1.0 - stacks * ::Tokenized.Const.Combat.WindedDamagePenalty);
	}
});
