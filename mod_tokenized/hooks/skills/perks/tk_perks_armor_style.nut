// Phase 4 Vertical Slice: Armor, Fighting Style & Core Shared/Exclusive Perk Overhauls

// === ARMOR PERKS ===
::Tokenized.HooksMod.hook("scripts/skills/perks/perk_relentless", function(q) {
	q.onCombatStarted = @(__original) function()
	{
		if (__original != null) __original();
		::Tokenized.Tokens.addToken(this.getContainer().getActor(), "tk.speed", 1, { IgnoreResistance = true });
	};
});

::Tokenized.HooksMod.hook("scripts/skills/perks/perk_rf_skirmisher", function(q) {
	q.onMovementFinished = @(__original) function()
	{
		if (__original != null) __original();
		local actor = this.getContainer().getActor();
		local mgr = ::Tokenized.Tokens.getManager(actor);
		if (mgr != null && mgr.m.TilesMovedThisTurn == 2)
		{
			::Tokenized.Tokens.addToken(actor, "tk.dodge", 1, { IgnoreResistance = true });
		}
	};
});

::Tokenized.HooksMod.hook("scripts/skills/perks/perk_rf_poise", function(q) {
	q.onUpdate = @(__original) function( _properties )
	{
		__original(_properties);
		_properties.TK_DebuffResistance += 25;
		_properties.TK_StunResistance += 25;
	};
});

// === FIGHTING STYLE: SHIELD ===
::Tokenized.HooksMod.hook("scripts/skills/perks/perk_hd_one_with_the_shield", function(q) {
	q.onCombatStarted = @(__original) function()
	{
		if (__original != null) __original();
		local actor = this.getContainer().getActor();
		local off = actor.getOffhandItem();
		if (!::MSU.isNull(off) && off.isItemType(::Const.Items.ItemType.Shield))
		{
			::Tokenized.Tokens.addToken(actor, "tk.block_plus", 1, { IgnoreResistance = true });
		}
	};
});

// === FIGHTING STYLE: POWER ===
::Tokenized.HooksMod.hook("scripts/skills/perks/perk_colossus", function(q) {
	q.onUpdate = @(__original) function( _properties )
	{
		__original(_properties);
		_properties.TK_DebuffResistance += 10;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/perks/perk_rf_vigorous_assault", function(q) {
	q.onMovementFinished = @(__original) function()
	{
		if (__original != null) __original();
		local actor = this.getContainer().getActor();
		local mgr = ::Tokenized.Tokens.getManager(actor);
		if (mgr != null && mgr.m.TilesMovedThisTurn == 2)
		{
			::Tokenized.Tokens.addToken(actor, "tk.strength", 1, { IgnoreResistance = true });
		}
	};
});

::Tokenized.HooksMod.hook("scripts/skills/perks/perk_rf_formidable_approach", function(q) {
	q.onTurnStart = @(__original) function()
	{
		if (__original != null) __original();
		::Tokenized.Tokens.addToken(this.getContainer().getActor(), "tk.strength", 1, { IgnoreResistance = true });
	};
});

// === FIGHTING STYLE: SWIFT ===
::Tokenized.HooksMod.hook("scripts/skills/perks/perk_hd_elusive", function(q) {
	q.onMovementFinished = @(__original) function()
	{
		if (__original != null) __original();
		local actor = this.getContainer().getActor();
		local mgr = ::Tokenized.Tokens.getManager(actor);
		if (mgr != null && mgr.m.TilesMovedThisTurn == 2)
		{
			::Tokenized.Tokens.removeToken(actor, "tk.immobilize", 99);
			::Tokenized.Tokens.addToken(actor, "tk.dodge", 1, { IgnoreResistance = true });
		}
	};
});

::Tokenized.HooksMod.hook("scripts/skills/perks/perk_hd_parry", function(q) {
	q.onTurnEnd = @(__original) function()
	{
		if (__original != null) __original();
		local actor = this.getContainer().getActor();
		local main = actor.getMainhandItem();
		local off = actor.getOffhandItem();
		if (!::MSU.isNull(main) && main.isItemType(::Const.Items.ItemType.OneHanded) && ::MSU.isNull(off))
		{
			::Tokenized.Tokens.addToken(actor, "tk.riposte", 1, { IgnoreResistance = true });
		}
	};
});

// === FIGHTING STYLE: RANGED ===
::Tokenized.HooksMod.hook("scripts/skills/perks/perk_hd_scout", function(q) {
	q.onCombatStarted = @(__original) function()
	{
		if (__original != null) __original();
		local actor = this.getContainer().getActor();
		::Tokenized.Tokens.addToken(actor, "tk.stealth", 1, { IgnoreResistance = true });
		::Tokenized.Tokens.addToken(actor, "tk.speed", 1, { IgnoreResistance = true });
	};
});

::Tokenized.HooksMod.hook("scripts/skills/perks/perk_rf_entrenched", function(q) {
	q.onTurnStart = @(__original) function()
	{
		if (__original != null) __original();
		local actor = this.getContainer().getActor();
		local mgr = ::Tokenized.Tokens.getManager(actor);
		if (mgr != null && !mgr.m.HasMovedThisTurn && ::Tactical.TurnSequenceBar.getCurrentRound() > 1)
		{
			::Tokenized.Tokens.addToken(actor, "tk.block", 1, { IgnoreResistance = true });
			::Tokenized.Tokens.addToken(actor, "tk.strength", 1, { IgnoreResistance = true });
		}
	};
});

::Tokenized.HooksMod.hook("scripts/skills/perks/perk_rf_nailed_it", function(q) {
	q.onTargetHit = @(__original) function( _skill, _targetEntity, _bodyPart, _damageInflictedHitpoints, _damageInflictedArmor )
	{
		if (__original != null) __original(_skill, _targetEntity, _bodyPart, _damageInflictedHitpoints, _damageInflictedArmor);
		if (_skill.isRanged() && !::MSU.isNull(_targetEntity) && _targetEntity.isAlive() && ::Tokenized.Tokens.hasToken(_targetEntity, "tk.combo"))
		{
			::Tokenized.Tokens.addToken(_targetEntity, "tk.immobilize", 1, { Attacker = this.getContainer().getActor(), IsRanged = true, ComboGuaranteed = true });
			::Tokenized.Tokens.addToken(_targetEntity, "tk.vulnerable", 1, { Attacker = this.getContainer().getActor(), IsRanged = true, ComboGuaranteed = true });
		}
	};
});

// === SHARED & EXCLUSIVE VERTICAL SLICE PERKS ===
::Tokenized.HooksMod.hook("scripts/skills/perks/perk_anticipation", function(q) {
	q.onCombatStarted = @(__original) function()
	{
		if (__original != null) __original();
		::Tokenized.Tokens.addToken(this.getContainer().getActor(), "tk.dodge_plus", 2, { IgnoreResistance = true });
	};
});

::Tokenized.HooksMod.hook("scripts/skills/perks/perk_underdog", function(q) {
	q.onTurnStart = @(__original) function()
	{
		if (__original != null) __original();
		local actor = this.getContainer().getActor();
		if (actor.isPlacedOnMap() && actor.getSurroundedCount() >= 2)
		{
			::Tokenized.Tokens.addToken(actor, "tk.block", 1, { IgnoreResistance = true });
		}
	};
});

::Tokenized.HooksMod.hook("scripts/skills/perks/perk_lone_wolf", function(q) {
	q.onTurnStart = @(__original) function()
	{
		if (__original != null) __original();
		local actor = this.getContainer().getActor();
		if (!actor.isPlacedOnMap()) return;
		local hasNearbyAlly = false;
		foreach (ally in ::Tactical.Entities.getInstancesOfFaction(actor.getFaction()))
		{
			if (ally.getID() != actor.getID() && ally.isAlive() && ally.isPlacedOnMap() && ally.getTile().getDistanceTo(actor.getTile()) <= 3)
			{
				hasNearbyAlly = true;
				break;
			}
		}
		if (!hasNearbyAlly)
		{
			::Tokenized.Tokens.addToken(actor, "tk.block", 1, { IgnoreResistance = true });
			::Tokenized.Tokens.addToken(actor, "tk.strength", 1, { IgnoreResistance = true });
		}
	};
});

::Tokenized.HooksMod.hook("scripts/skills/perks/perk_hd_warden", function(q) {
	q.onTurnEnd = @(__original) function()
	{
		if (__original != null) __original();
		local actor = this.getContainer().getActor();
		if (!actor.isPlacedOnMap() || actor.getCurrentProperties().IsStunned) return;
		foreach (tile in ::MSU.Tile.getNeighbors(actor.getTile()))
		{
			if (tile.IsOccupiedByActor && actor.isAlliedWith(tile.getEntity()))
			{
				local ally = tile.getEntity();
				if (ally.getHitpointsPct() < 1.0)
				{
					::Tokenized.Tokens.addToken(ally, "tk.guarded", 1, { IgnoreResistance = true, GuardianID = actor.getID() });
				}
			}
		}
	};
});

::Tokenized.HooksMod.hook("scripts/skills/perks/perk_rf_en_garde", function(q) {
	q.onTurnEnd = @(__original) function()
	{
		if (__original != null) __original();
		local actor = this.getContainer().getActor();
		if (actor.getFatigueMax() - actor.getFatigue() >= 15)
		{
			::Tokenized.Tokens.addToken(actor, "tk.riposte", 1, { IgnoreResistance = true });
		}
	};
});

::Tokenized.HooksMod.hook("scripts/skills/perks/perk_rf_tempo", function(q) {
	q.onTargetHit = @(__original) function( _skill, _targetEntity, _bodyPart, _damageInflictedHitpoints, _damageInflictedArmor )
	{
		if (__original != null) __original(_skill, _targetEntity, _bodyPart, _damageInflictedHitpoints, _damageInflictedArmor);
		if (!_skill.isRanged())
		{
			::Tokenized.Tokens.addToken(this.getContainer().getActor(), "tk.speed", 1, { IgnoreResistance = true });
		}
	};
});

::Tokenized.HooksMod.hook("scripts/skills/perks/perk_hd_zweikampf", function(q) {
	q.onTurnStart = @(__original) function()
	{
		if (__original != null) __original();
		local actor = this.getContainer().getActor();
		if (!actor.isPlacedOnMap()) return;
		local adj = 0;
		foreach (tile in ::MSU.Tile.getNeighbors(actor.getTile()))
		{
			if (tile.IsOccupiedByActor) adj++;
		}
		if (adj == 1)
		{
			::Tokenized.Tokens.addToken(actor, "tk.riposte", 1, { IgnoreResistance = true });
			::Tokenized.Tokens.addToken(actor, "tk.dodge", 1, { IgnoreResistance = true });
		}
	};
});

::Tokenized.HooksMod.hook("scripts/skills/perks/perk_rf_feral_rage", function(q) {
	q.onDamageReceived = @(__original) function( _attacker, _damageHitpoints, _damageArmor )
	{
		if (__original != null) __original(_attacker, _damageHitpoints, _damageArmor);
		if (_damageHitpoints > 0)
		{
			local actor = this.getContainer().getActor();
			::Tokenized.Tokens.addToken(actor, "tk.strength", 1, { IgnoreResistance = true });
			::Tokenized.Tokens.addToken(actor, "tk.vulnerable", 1, { IgnoreResistance = true });
		}
	};
});
