// Attach innate tk_token_manager to every actor & override vanilla Riposte to avoid duplicate counterattacks
::Tokenized.HooksMod.hook("scripts/entity/tactical/actor", function(q) {
	q.onInit = @(__original) function()
	{
		__original();
		if (!this.m.Skills.hasSkill("special.tk_token_manager"))
		{
			this.m.Skills.add(::new("scripts/skills/special/tk_token_manager"));
		}
	};

	// Suppress vanilla miss-only Riposte trigger because Tokenized handles Riposte on hit OR miss via tk.riposte
	q.onMissed = @(__original) function( _attacker, _skill, _dontShake = false )
	{
		local wasRiposting = this.m.CurrentProperties.IsRiposting;
		this.m.CurrentProperties.IsRiposting = false;
		__original(_attacker, _skill, _dontShake);
		this.m.CurrentProperties.IsRiposting = wasRiposting;
	};

	// Remove 50-MDef softcap (Phase 2 Stat Overhaul: every point of MDef feeds the Defense Meter smoothly)
	q.getDefense = @(__original) function( _attackingEntity, _skill, _properties )
	{
		local d = _skill.isRanged() ? _properties.getRangedDefense() : _properties.getMeleeDefense();
		return d;
	};

	// On death, clear tokens cleanly and trigger overlay refresh
	q.onDeath = @(__original) function( _killer, _skill, _tile, _fatalityType )
	{
		__original(_killer, _skill, _tile, _fatalityType);
		if (!::MSU.isNull(_killer) && _killer.isAlive())
		{
			// Killing Frenzy grants 2x Strength on kill
			if (_killer.getSkills().hasSkill("perk.killing_frenzy"))
			{
				::Tokenized.Tokens.addToken(_killer, "tk.strength", 2, { IgnoreResistance = true });
			}
			// Double Grip grants +1 Strength on kill (Phase 2)
			local main = _killer.getMainhandItem();
			local off = _killer.getOffhandItem();
			if (!::MSU.isNull(main) && main.isItemType(::Const.Items.ItemType.OneHanded) && ::MSU.isNull(off))
			{
				::Tokenized.Tokens.addToken(_killer, "tk.strength", 1, { IgnoreResistance = true });
			}
		}
		::Tokenized.UI.TokenOverlay.setDirty();
	};
});
