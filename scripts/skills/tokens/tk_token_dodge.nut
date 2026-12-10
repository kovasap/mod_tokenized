this.tk_token_dodge <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.dodge");
		this.m.Description = "Grants a 50% chance to completely evade the next incoming attack. Consumed when targeted.";
	}
});
