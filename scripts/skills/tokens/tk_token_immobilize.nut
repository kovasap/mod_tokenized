this.tk_token_immobilize <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.immobilize");
		this.m.Description = "Prevents voluntary movement and forced displacement (knockback, hook, rotation). Decays by 1 stack at turn end.";
	}

	function onUpdate( _properties )
	{
		_properties.IsRooted = true;
		_properties.IsImmuneToKnockBackAndGrab = true;
		_properties.IsImmuneToRotation = true;
	}
});
