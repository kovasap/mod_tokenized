this.tk_token_guarded <- this.inherit("scripts/skills/tokens/tk_token_abstract", {
	m = {
		GuardianID = null
	},

	function create()
	{
		this.tk_token_abstract.create();
		this.initFromDef("tk.guarded");
		this.m.Description = "Redirects the next single-target attack against this unit to the adjacent guarding ally. Broken if the guardian moves away, dies, or is Stunned.";
	}

	function setGuardianID( _id )
	{
		this.m.GuardianID = _id;
	}

	function getGuardian()
	{
		if (this.m.GuardianID == null || !::Tactical.isActive()) return null;
		local guardian = ::Tactical.getEntityByID(this.m.GuardianID);
		if (::MSU.isNull(guardian) || !guardian.isAlive() || !guardian.isPlacedOnMap()) return null;
		if (guardian.getCurrentProperties().IsStunned || ::Tokenized.Tokens.hasToken(guardian, "tk.stun")) return null;

		local actor = this.getContainer().getActor();
		if (::MSU.isNull(actor) || !actor.isPlacedOnMap()) return null;
		if (guardian.getTile().getDistanceTo(actor.getTile()) > 1) return null;

		return guardian;
	}

	function validateGuardian()
	{
		if (this.getGuardian() == null)
		{
			this.removeSelf();
			::Tokenized.UI.TokenOverlay.setDirty();
			return false;
		}
		return true;
	}

	function getTooltip()
	{
		local ret = this.tk_token_abstract.getTooltip();
		local g = this.getGuardian();
		if (g != null)
		{
			ret.push({
				id = 11,
				type = "text",
				icon = "ui/icons/melee_defense.png",
				text = "Guarded by " + ::Const.UI.getColorizedEntityName(g)
			});
		}
		return ret;
	}

	function onUpdate( _properties )
	{
		if (::Tactical.isActive() && this.m.GuardianID != null)
		{
			this.validateGuardian();
		}
	}
});
