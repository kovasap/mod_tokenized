this.tk_token_riposte <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.riposte");
		this.m.Description = "When targeted by an adjacent melee attack (hit or miss), consume 1 stack to immediately counterattack for free.";
	}

	function onUpdate( _properties )
	{
		_properties.IsRiposting = true;
	}
});
