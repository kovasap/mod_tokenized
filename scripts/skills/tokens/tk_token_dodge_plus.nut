this.tk_token_dodge_plus <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.dodge_plus");
		this.m.Description = "Grants a 75% chance to completely evade the next incoming attack. Consumed before Dodge.";
	}
});
