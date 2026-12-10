// Phase 5 Vertical Slice: Enemy Faction & Archetype Token Mixins
// Hooks tk_token_manager's combat/turn lifecycle to give enemy factions signature DD2 token profiles
// cleanly across all 156+ Hardened NPCs without brittle per-NPC overrides.
::Tokenized.HooksMod.hook("scripts/skills/special/tk_token_manager", function(q) {
	q.onCombatStarted = @(__original) function()
	{
		__original();
		local actor = this.getContainer().getActor();
		if (::MSU.isNull(actor) || !actor.isAlive() || actor.isPlayerControlled()) return;

		local t = actor.getType();

		// Geists: Ethereal Dodge+ barrier (must strip with whips/multi-hit/AoE/Precise!)
		if (t == ::Const.EntityType.Ghost)
		{
			::Tokenized.Tokens.addToken(actor, "tk.dodge_plus", 2, { IgnoreResistance = true });
		}
		// Schrats: Massive bark Block+ wall (counters: Axes, Hammers, Flails)
		else if (t == ::Const.EntityType.Schrat)
		{
			::Tokenized.Tokens.addToken(actor, "tk.block_plus", 3, { IgnoreResistance = true });
		}
		// Necrosavants: Predatory Dodge+ & Crit opener
		else if (t == ::Const.EntityType.Vampire)
		{
			::Tokenized.Tokens.addToken(actor, "tk.dodge_plus", 1, { IgnoreResistance = true });
			::Tokenized.Tokens.addToken(actor, "tk.crit", 1, { IgnoreResistance = true });
		}
		// Orc Warriors & Warlords: Heavy armored Block+
		else if (t == ::Const.EntityType.OrcWarrior || t == ::Const.EntityType.OrcWarlord)
		{
			::Tokenized.Tokens.addToken(actor, "tk.block_plus", 2, { IgnoreResistance = true });
		}
		// Orc Berserkers: High-risk Strength + Vulnerable
		else if (t == ::Const.EntityType.OrcBerserker)
		{
			::Tokenized.Tokens.addToken(actor, "tk.strength", 1, { IgnoreResistance = true });
			::Tokenized.Tokens.addToken(actor, "tk.vulnerable", 1, { IgnoreResistance = true });
		}
		// Goblins: Skirmisher Dodge & Stealth ambushers
		else if (t == ::Const.EntityType.GoblinAmbusher)
		{
			::Tokenized.Tokens.addToken(actor, "tk.stealth", 1, { IgnoreResistance = true });
			::Tokenized.Tokens.addToken(actor, "tk.dodge", 1, { IgnoreResistance = true });
		}
		else if (t == ::Const.EntityType.GoblinFighter || t == ::Const.EntityType.GoblinWolfrider)
		{
			::Tokenized.Tokens.addToken(actor, "tk.dodge", 1, { IgnoreResistance = true });
		}
		// Direwolves / Hyenas: Speed pack hunters
		else if (t == ::Const.EntityType.Direwolf || t == ::Const.EntityType.Hyena)
		{
			::Tokenized.Tokens.addToken(actor, "tk.speed", 1, { IgnoreResistance = true });
		}
		// Noble Knights / Hedge Knights / Ancient Honor Guard: elite starting Block
		else if (t == ::Const.EntityType.Knight || t == ::Const.EntityType.HedgeKnight || t == ::Const.EntityType.SkeletonHeavy)
		{
			::Tokenized.Tokens.addToken(actor, "tk.block", 2, { IgnoreResistance = true });
		}
	};

	q.onTurnStart = @(__original) function()
	{
		__original();
		local actor = this.getContainer().getActor();
		if (::MSU.isNull(actor) || !actor.isAlive() || actor.isPlayerControlled()) return;

		local t = actor.getType();

		// Recurring boss/special enemy token generation
		if (t == ::Const.EntityType.Ghost)
		{
			::Tokenized.Tokens.addToken(actor, "tk.dodge_plus", 2, { IgnoreResistance = true });
		}
		else if (t == ::Const.EntityType.Schrat)
		{
			::Tokenized.Tokens.addToken(actor, "tk.block_plus", 2, { IgnoreResistance = true });
		}
		else if (t == ::Const.EntityType.Unhold || t == ::Const.EntityType.UnholdFrost || t == ::Const.EntityType.UnholdBog || t == ::Const.EntityType.Lindwurm)
		{
			::Tokenized.Tokens.addToken(actor, "tk.block", 1, { IgnoreResistance = true });
		}
		else if (t == ::Const.EntityType.OrcBerserker && actor.getHitpointsPct() < 0.75)
		{
			::Tokenized.Tokens.addToken(actor, "tk.strength", 1, { IgnoreResistance = true });
		}
		// Brigand / Noble / Nomad / Ancient Officers grant tokens to nearby allies
		else if (t == ::Const.EntityType.BanditLeader || t == ::Const.EntityType.Sergeant || t == ::Const.EntityType.Officer || t == ::Const.EntityType.NomadLeader)
		{
			if (actor.isPlacedOnMap())
			{
				local buffed = 0;
				foreach (ally in ::Tactical.Entities.getInstancesOfFaction(actor.getFaction()))
				{
					if (buffed >= 2) break;
					if (ally.getID() != actor.getID() && ally.isAlive() && ally.isPlacedOnMap() && ally.getTile().getDistanceTo(actor.getTile()) <= 3)
					{
						::Tokenized.Tokens.addToken(ally, buffed == 0 ? "tk.strength" : "tk.block", 1, { IgnoreResistance = true });
						buffed++;
					}
				}
			}
		}
	};
});
