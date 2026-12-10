this.tk_token_combo <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.combo");
		this.m.Description = "Neutral synergy mark (ignores Debuff Resistance and generic cleanses). Consumed by weapon skills and perks to unlock guaranteed payoffs (Stun, Crit, extra Bleed, or bonus damage).";
	}
});
