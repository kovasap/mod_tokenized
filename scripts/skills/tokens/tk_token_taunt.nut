this.tk_token_taunt <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.taunt");
		this.m.Description = "Compels nearby enemies to target this character with single-target attacks. Consumed when targeted. Strips Stealth.";
	}

	function onUpdate( _properties )
	{
		_properties.TargetAttractionMult *= 3.0;
	}
});
