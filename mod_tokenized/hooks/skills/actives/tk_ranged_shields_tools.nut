// Phase 3 Ranged Weapons, Shields, Consumables & Tactical Token Actives

// --- BOWS ---
::Tokenized.HooksMod.hook("scripts/skills/actives/quick_shot", function(q) {
	q.onScheduledTargetHit = @(__original) function( _info )
	{
		local target = _info.TargetEntity;
		local hadDef = !::MSU.isNull(target) && (::Tokenized.Tokens.hasToken(target, "tk.block") || ::Tokenized.Tokens.hasToken(target, "tk.block_plus") || ::Tokenized.Tokens.hasToken(target, "tk.dodge") || ::Tokenized.Tokens.hasToken(target, "tk.dodge_plus"));
		__original(_info);
		if (!::MSU.isNull(target) && target.isAlive() && !hadDef)
		{
			::Tokenized.Tokens.addToken(target, "tk.combo", 1, { IgnoreResistance = true });
		}
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/aimed_shot", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_IsHeadTargeting = true;
		this.m.TK_IgnoreDodge = 1;
		this.m.TK_ComboDesc = "Gain 1x Crit on hit";
	};
	q.TK_onComboHit = @() function( _user, _target, _hitInfo )
	{
		::Tokenized.Tokens.addToken(_user, "tk.crit", 1, { IgnoreResistance = true });
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/rf_arrow_to_the_knee_skill", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_ApplyTokens = [
			{ ID = "tk.immobilize", Stacks = 2, Target = "target" },
			{ ID = "tk.vulnerable", Stacks = 1, Target = "target" }
		];
	};
});

// --- CROSSBOWS & FIREARMS ---
::Tokenized.HooksMod.hook("scripts/skills/actives/shoot_bolt", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_IgnoreBlockLevel = 1; // Pierces Block, downgrades Block+ -> Block
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/shoot_stake", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_IgnoreBlockLevel = 1;
		this.m.TK_ApplyTokens = [{ ID = "tk.immobilize", Stacks = 1, Target = "target" }];
	};
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local target = _targetTile.IsOccupiedByActor ? _targetTile.getEntity() : null;
		local ret = __original(_user, _targetTile);
		if (ret && !::MSU.isNull(target) && target.isAlive())
		{
			::Tokenized.Tokens.stripPositiveTokens(target, ["tk.guarded"], 2);
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/rf_take_aim_skill", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local ret = __original(_user, _targetTile);
		if (ret)
		{
			::Tokenized.Tokens.addToken(_user, "tk.strength", 1, { IgnoreResistance = true });
			::Tokenized.Tokens.addToken(_user, "tk.crit", 1, { IgnoreResistance = true });
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/fire_handgonne_skill", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_ApplyTokens = [
			{ ID = "tk.blind", Stacks = 1, Target = "target" },
			{ ID = "tk.vulnerable", Stacks = 1, Target = "target" }
		];
	};
});

foreach (reloadScript in ["scripts/skills/actives/reload_bolt", "scripts/skills/actives/reload_handgonne_skill"])
{
	::Tokenized.HooksMod.hook(reloadScript, function(q) {
		q.onUse = @(__original) function( _user, _targetTile )
		{
			local ret = __original(_user, _targetTile);
			if (ret)
			{
				::Tokenized.Tokens.addToken(_user, "tk.vulnerable", 1, { IgnoreResistance = true });
			}
			return ret;
		};
	});
}

// --- THROWING & SLINGS ---
::Tokenized.HooksMod.hook("scripts/skills/actives/throw_javelin", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_ComboDesc = "+30% damage & ignores Block";
	};
	q.onAnySkillUsed = @(__original) function( _skill, _targetEntity, _properties )
	{
		__original(_skill, _targetEntity, _properties);
		if (_skill == this && !::MSU.isNull(_targetEntity) && ::Tokenized.Tokens.hasToken(_targetEntity, "tk.combo"))
		{
			_properties.DamageTotalMult *= 1.30;
			_properties.TK_IgnoreBlockLevel = ::Math.max(_properties.TK_IgnoreBlockLevel, 1);
		}
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/throw_axe", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_StripBlockStacks = 1;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/sling_stone_skill", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_ApplyTokens = [
			{ ID = "tk.daze", Stacks = 1, Target = "target" },
			{ ID = "tk.blind", Stacks = 1, Target = "target" }
		];
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/throw_balls", function(q) {
	q.create = @(__original) function()
	{
		__original();
		this.m.TK_ApplyTokens = [
			{ ID = "tk.immobilize", Stacks = 2, Target = "target" },
			{ ID = "tk.weak", Stacks = 1, Target = "target" }
		];
	};
});

// --- SHIELDS: Block+, Guarded, Daze ---
::Tokenized.HooksMod.hook("scripts/skills/actives/shieldwall", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local ret = __original(_user, _targetTile);
		if (ret)
		{
			local stacks = _user.getSkills().hasSkill("perk.rf_phalanx") ? 3 : 2;
			::Tokenized.Tokens.addToken(_user, "tk.block_plus", stacks, { IgnoreResistance = true });
			if (_user.getSkills().hasSkill("perk.rf_phalanx"))
			{
				foreach (tile in ::MSU.Tile.getNeighbors(_user.getTile()))
				{
					if (tile.IsOccupiedByActor && _user.isAlliedWith(tile.getEntity()))
					{
						::Tokenized.Tokens.addToken(tile.getEntity(), "tk.block", 1, { IgnoreResistance = true });
					}
				}
			}
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/rf_cover_ally_skill", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local ally = _targetTile.IsOccupiedByActor ? _targetTile.getEntity() : null;
		local ret = __original(_user, _targetTile);
		if (ret && !::MSU.isNull(ally) && ally.isAlive())
		{
			::Tokenized.Tokens.addToken(ally, "tk.guarded", 2, { IgnoreResistance = true, GuardianID = _user.getID() });
		}
		return ret;
	};
});

foreach (bashScript in ["scripts/skills/actives/knock_back", "scripts/skills/actives/rf_shield_bash_skill"])
{
	::Tokenized.HooksMod.hook(bashScript, function(q) {
		q.onUse = @(__original) function( _user, _targetTile )
		{
			local target = _targetTile.IsOccupiedByActor ? _targetTile.getEntity() : null;
			local ret = __original(_user, _targetTile);
			if (ret && !::MSU.isNull(target) && target.isAlive())
			{
				::Tokenized.Tokens.stripPositiveTokens(target, ["tk.riposte", "tk.guarded"], 2);
				::Tokenized.Tokens.addToken(target, "tk.daze", 1, { Attacker = _user });
			}
			return ret;
		};
	});
}

// --- CONSUMABLES & TACTICAL ACTIVES ---
::Tokenized.HooksMod.hook("scripts/skills/actives/throw_net", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local target = _targetTile.IsOccupiedByActor ? _targetTile.getEntity() : null;
		local ret = __original(_user, _targetTile);
		if (ret && !::MSU.isNull(target) && target.isAlive())
		{
			::Tokenized.Tokens.stripPositiveTokens(target, ["tk.dodge_plus", "tk.dodge"], 99);
			::Tokenized.Tokens.addToken(target, "tk.immobilize", 2, { Attacker = _user, IgnoreResistance = true });
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/throw_smoke_bomb_skill", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local ret = __original(_user, _targetTile);
		if (ret)
		{
			local tiles = [_targetTile];
			tiles.extend(::MSU.Tile.getNeighbors(_targetTile));
			foreach (t in tiles)
			{
				if (t.IsOccupiedByActor && t.getEntity().isAlive())
				{
					::Tokenized.Tokens.addToken(t.getEntity(), "tk.stealth", 1, { IgnoreResistance = true });
					::Tokenized.Tokens.addToken(t.getEntity(), "tk.dodge", 1, { IgnoreResistance = true });
				}
			}
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/throw_daze_bomb_skill", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local ret = __original(_user, _targetTile);
		if (ret)
		{
			local tiles = [_targetTile];
			tiles.extend(::MSU.Tile.getNeighbors(_targetTile));
			foreach (t in tiles)
			{
				if (t.IsOccupiedByActor && t.getEntity().isAlive())
				{
					::Tokenized.Tokens.addToken(t.getEntity(), "tk.blind", 1, { Attacker = _user, IsRanged = true });
					::Tokenized.Tokens.addToken(t.getEntity(), "tk.daze", 1, { Attacker = _user, IsRanged = true });
				}
			}
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/recover_skill", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local ret = __original(_user, _targetTile);
		if (ret)
		{
			::Tokenized.Tokens.removeToken(_user, "tk.weak", 99);
			::Tokenized.Tokens.removeToken(_user, "tk.blind", 99);
			::Tokenized.Tokens.removeToken(_user, "tk.winded", 99);
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/taunt", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local ret = __original(_user, _targetTile);
		if (ret)
		{
			::Tokenized.Tokens.addToken(_user, "tk.taunt", 2, { IgnoreResistance = true });
			::Tokenized.Tokens.addToken(_user, "tk.block", 1, { IgnoreResistance = true });
			// Reveal/strip Stealth on nearby enemies
			foreach (faction in ::Tactical.Entities.getAllInstances())
			{
				foreach (a in faction)
				{
					if (!::MSU.isNull(a) && a.isAlive() && a.isPlacedOnMap() && !_user.isAlliedWith(a) && _user.getTile().getDistanceTo(a.getTile()) <= 2)
					{
						::Tokenized.Tokens.removeToken(a, "tk.stealth", 99);
					}
				}
			}
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/indomitable", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local ret = __original(_user, _targetTile);
		if (ret)
		{
			::Tokenized.Tokens.addToken(_user, "tk.block_plus", 2, { IgnoreResistance = true });
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/adrenaline_skill", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local ret = __original(_user, _targetTile);
		if (ret)
		{
			::Tokenized.Tokens.addToken(_user, "tk.speed", 2, { IgnoreResistance = true });
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/rally_the_troops", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local ret = __original(_user, _targetTile);
		if (ret)
		{
			foreach (ally in ::Tactical.Entities.getInstancesOfFaction(_user.getFaction()))
			{
				if (!::MSU.isNull(ally) && ally.isAlive() && ally.isPlacedOnMap() && ally.getTile().getDistanceTo(_user.getTile()) <= 4)
				{
					::Tokenized.Tokens.removeToken(ally, "tk.weak", 1);
					::Tokenized.Tokens.removeToken(ally, "tk.blind", 1);
					::Tokenized.Tokens.removeToken(ally, "tk.daze", 1);
				}
			}
		}
		return ret;
	};
});

// Tactician / Leadership AoE Team Token Buffs (Hardened actives)
::Tokenized.HooksMod.hook("scripts/skills/actives/hd_hold_steady_skill", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local ret = __original(_user, _targetTile);
		if (ret)
		{
			local tiles = [_targetTile];
			tiles.extend(::MSU.Tile.getNeighbors(_targetTile));
			foreach (t in tiles)
			{
				if (t.IsOccupiedByActor && _user.isAlliedWith(t.getEntity()))
					::Tokenized.Tokens.addToken(t.getEntity(), "tk.block_plus", 1, { IgnoreResistance = true });
			}
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/hd_onslaught_skill", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local ret = __original(_user, _targetTile);
		if (ret)
		{
			local tiles = [_targetTile];
			tiles.extend(::MSU.Tile.getNeighbors(_targetTile));
			foreach (t in tiles)
			{
				if (t.IsOccupiedByActor && _user.isAlliedWith(t.getEntity()))
					::Tokenized.Tokens.addToken(t.getEntity(), "tk.strength", 1, { IgnoreResistance = true });
			}
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/hd_blitzkrieg_skill", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local ret = __original(_user, _targetTile);
		if (ret)
		{
			local tiles = [_targetTile];
			tiles.extend(::MSU.Tile.getNeighbors(_targetTile));
			foreach (t in tiles)
			{
				if (t.IsOccupiedByActor && _user.isAlliedWith(t.getEntity()))
					::Tokenized.Tokens.addToken(t.getEntity(), "tk.speed", 1, { IgnoreResistance = true });
			}
		}
		return ret;
	};
});

::Tokenized.HooksMod.hook("scripts/skills/actives/rf_pocket_sand_skill", function(q) {
	q.onUse = @(__original) function( _user, _targetTile )
	{
		local target = _targetTile.IsOccupiedByActor ? _targetTile.getEntity() : null;
		local ret = __original(_user, _targetTile);
		if (ret && !::MSU.isNull(target) && target.isAlive())
		{
			::Tokenized.Tokens.addToken(target, "tk.blind", 2, { Attacker = _user });
		}
		return ret;
	};
});
