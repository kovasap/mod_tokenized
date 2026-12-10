this.tk_token_blind <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.blind");
		this.m.Description = "Next attack has a 50% chance to miss entirely. Consumed on attack.";
	}
});
