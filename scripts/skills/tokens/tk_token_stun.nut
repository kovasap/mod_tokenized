this.tk_token_stun <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {},
	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.stun");
		this.m.Description = "Skips next turn (0 AP, loses Zone of Control, strips Riposte, Guarded, and Spearwall). Grants Stun Immunity upon expiring.";
	}

	function onUpdate( _properties )
	{
		_properties.IsStunned = true;
	}

	function onTurnStart()
	{
		this.getContainer().getActor().setActionPoints(0);
	}

	function onResumeTurn()
	{
		this.getContainer().getActor().setActionPoints(0);
	}

	function onRemoved()
	{
		local actor = this.getContainer().getActor();
		local mgr = ::Tokenized.Tokens.getManager(actor);
		if (mgr != null)
		{
			// Resilient (Hold Out) grants 2 turns of Stun Immunity
			local turns = actor.getSkills().hasSkill("perk.hold_out") ? 2 : 1;
			mgr.grantStunImmunity(turns);
		}
	}
});
