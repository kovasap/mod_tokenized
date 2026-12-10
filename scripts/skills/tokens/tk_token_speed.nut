this.tk_token_speed <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.speed");
		this.m.Description = "Guarantees acting at the front of the turn order (+1000 Turn Order Initiative). Consumed at turn start. Cancelled 1-for-1 by Daze.";
	}

	function onUpdate( _properties )
	{
		_properties.InitiativeForTurnOrderAdditional += 1000;
	}
});
