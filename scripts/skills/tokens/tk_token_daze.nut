this.tk_token_daze <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.daze");
		this.m.Description = "Pushes this unit to the end of the turn order (-1000 Turn Order Initiative). Applying Daze again escalates into Stun! Cancelled 1-for-1 by Speed.";
	}

	function onUpdate( _properties )
	{
		_properties.InitiativeForTurnOrderAdditional -= 1000;
	}
});
