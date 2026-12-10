// Central Token Engine API for mod_tokenized
::Tokenized.Tokens <- {
	function getDef( _tokenID )
	{
		return _tokenID in ::Tokenized.Const.TokenDefs ? ::Tokenized.Const.TokenDefs[_tokenID] : null;
	}

	function getTokenSkill( _actor, _tokenID )
	{
		if (::MSU.isNull(_actor) || !_actor.isAlive()) return null;
		return _actor.getSkills().getSkillByID(_tokenID);
	}

	function getStacks( _actor, _tokenID )
	{
		local skill = this.getTokenSkill(_actor, _tokenID);
		if (skill == null || skill.isGarbage()) return 0;
		return skill.getStacks();
	}

	function hasToken( _actor, _tokenID )
	{
		return this.getStacks(_actor, _tokenID) > 0;
	}

	function getManager( _actor )
	{
		if (::MSU.isNull(_actor)) return null;
		return _actor.getSkills().getSkillByID("special.tk_token_manager");
	}

	function logTokenEvent( _text )
	{
		if (!::Tactical.isActive()) return;
		if (::Tokenized.Mod.ModSettings.getSetting("VerboseTokenLogs").getValue())
		{
			::Tactical.EventLog.log(_text);
		}
	}

	function spawnFloatingLabel( _actor, _text, _color = "#ffffff" )
	{
		if (!::Tactical.isActive() || ::MSU.isNull(_actor) || !_actor.isPlacedOnMap()) return;
		if (!_actor.getTile().IsVisibleForPlayer) return;
		::Tactical.spawnSpriteEffect("bust_tooltip_dummy", ::createColor(_color), _actor.getTile(), 0, 40, 1.0, 1.0, 0, 350, 350);
	}

	// Calculate target's Debuff or Stun resistance percentage (0..85, or 100 if immune)
	function getResistance( _target, _resistanceType )
	{
		if (::MSU.isNull(_target) || _resistanceType == "none") return 0;

		local p = _target.getCurrentProperties();
		local cfg = ::Tokenized.Const.Stats;

		if (_resistanceType == "stun")
		{
			if (p.IsImmuneToStun) return 100;
			local mgr = this.getManager(_target);
			if (mgr != null && mgr.isStunImmune()) return 100;
		}

		// Resolve baseline resistance
		local resolve = _target.getBravery();
		local res = ::Math.max(0, resolve - cfg.ResolveResBaseline);

		// Add property bonuses from perks/traits/items
		if (_resistanceType == "stun")
		{
			res += p.TK_StunResistance;
			// Helmet armor contributes to Stun/Daze resistance (Decision 3)
			local headArmor = _target.getArmor(::Const.BodyPart.Head);
			local helmBonus = ::Math.min(cfg.HelmetStunResCap, ::Math.floor(headArmor * cfg.HelmetStunResPerArmor));
			res += helmBonus;
		}
		else
		{
			res += p.TK_DebuffResistance;
		}

		return ::Math.min(cfg.ResolveResCap, ::Math.max(0, ::Math.floor(res)));
	}

	// Attacker's token resistance pierce based on MSk / RSk + Crit + perks
	function getPierce( _attacker, _isRanged = false, _hasCrit = false )
	{
		if (::MSU.isNull(_attacker)) return 0;
		local p = _attacker.getCurrentProperties();
		local cfg = ::Tokenized.Const.Stats;

		local stat = _isRanged ? _attacker.getCurrentProperties().getRangedSkill() : _attacker.getCurrentProperties().getMeleeSkill();
		local pierce = ::Math.max(0, ::Math.floor((stat - cfg.SkillBaseline) * cfg.TokenPiercePerSkillPoint));
		pierce += p.TK_TokenPierce;
		if (_hasCrit) pierce += ::Tokenized.Const.Combat.CritResPierce;
		return pierce;
	}

	// Compute application chance (0..100) for tooltips & resolution (Decision 4)
	function getApplyChance( _target, _tokenID, _opts = null )
	{
		local def = this.getDef(_tokenID);
		if (def == null || ::MSU.isNull(_target)) return 0;

		if (_opts != null && ("IgnoreResistance" in _opts) && _opts.IgnoreResistance) return 100;
		if (!def.IsDebuff || !("ResistanceType" in def) || def.ResistanceType == "none") return 100;

		local res = this.getResistance(_target, def.ResistanceType);
		if (res >= 100) return 0;

		// Combo guarantees negative token application (Decision 4)
		if (_opts != null && ("ComboGuaranteed" in _opts) && _opts.ComboGuaranteed) return 100;

		local attacker = (_opts != null && "Attacker" in _opts) ? _opts.Attacker : null;
		local isRanged = (_opts != null && "IsRanged" in _opts) ? _opts.IsRanged : false;
		local hasCrit = (_opts != null && "HasCrit" in _opts) ? _opts.HasCrit : false;
		local extraPierce = (_opts != null && "Pierce" in _opts) ? _opts.Pierce : 0;

		local pierce = this.getPierce(attacker, isRanged, hasCrit) + extraPierce;
		return ::Math.min(100, ::Math.max(0, 100 - (res - pierce)));
	}

	// Primary entry point to apply token stacks with cancellation, escalation & resistance
	// _opts: { Attacker, IsRanged, HasCrit, Pierce, IgnoreResistance, ComboGuaranteed, GuardianID, Source }
	function addToken( _actor, _tokenID, _stacks = 1, _opts = null )
	{
		if (::MSU.isNull(_actor) || !_actor.isAlive() || _stacks <= 0) return false;
		local def = this.getDef(_tokenID);
		if (def == null) return false;

		local mgr = this.getManager(_actor);

		// Special case: Medium Armor 'Flexible/Poise' perk negates first debuff each round -> +1 Block
		if (def.IsDebuff && mgr != null && mgr.tryAbsorbDebuffWithPoise(_tokenID))
		{
			this.logTokenEvent(::Const.UI.getColorizedEntityName(_actor) + "'s Flexible Poise absorbs " + def.Name + " and grants " + ::MSU.Text.colorPositive("Block"));
			this.addToken(_actor, "tk.block", 1, { IgnoreResistance = true });
			return false;
		}

		// Relentless: immune to Daze while holding Dodge
		if (_tokenID == "tk.daze" && _actor.getSkills().hasSkill("perk.relentless") && (this.hasToken(_actor, "tk.dodge") || this.hasToken(_actor, "tk.dodge_plus")))
		{
			this.logTokenEvent(::Const.UI.getColorizedEntityName(_actor) + " resists Daze (Relentless)");
			return false;
		}

		// Resistance check for negative debuffs
		local chance = this.getApplyChance(_actor, _tokenID, _opts);
		if (chance <= 0)
		{
			this.logTokenEvent(::Const.UI.getColorizedEntityName(_actor) + " is immune to " + def.Name);
			return false;
		}
		if (chance < 100)
		{
			local roll = ::Math.rand(1, 100);
			if (roll > chance)
			{
				this.logTokenEvent(::Const.UI.getColorizedEntityName(_actor) + " resists " + def.Name + " (Chance: " + chance + "%, Rolled: " + roll + ")");
				return false;
			}
		}

		local remaining = _stacks;

		// 1. Handle opposite token cancellations (Decision 5: Block/Block+ <-> Vulnerable cancel on apply)
		if (def.Opposites.len() > 0)
		{
			foreach (oppID in def.Opposites)
			{
				if (remaining <= 0) break;
				local oppSkill = this.getTokenSkill(_actor, oppID);
				if (oppSkill == null || oppSkill.isGarbage() || oppSkill.getStacks() <= 0) continue;

				local oppDef = this.getDef(oppID);
				// Special case: Vulnerable downgrades Block+ -> Block rather than full delete
				if (_tokenID == "tk.vulnerable" && oppID == "tk.block_plus")
				{
					local downgradeCount = ::Math.min(remaining, oppSkill.getStacks());
					oppSkill.consumeStacks(downgradeCount);
					remaining -= downgradeCount;
					this._applyStacksRaw(_actor, "tk.block", downgradeCount, _opts);
					this.logTokenEvent(::Const.UI.getColorizedEntityName(_actor) + ": Vulnerable downgraded " + downgradeCount + "x Block+ to Block");
				}
				// Taunt <-> Stealth wipes the opposite completely
				else if ((_tokenID == "tk.taunt" && oppID == "tk.stealth") || (_tokenID == "tk.stealth" && oppID == "tk.taunt"))
				{
					oppSkill.removeSelf();
					this.logTokenEvent(::Const.UI.getColorizedEntityName(_actor) + ": " + def.Name + " removed " + oppDef.Name);
				}
				else
				{
					local cancelCount = ::Math.min(remaining, oppSkill.getStacks());
					oppSkill.consumeStacks(cancelCount);
					remaining -= cancelCount;
					this.logTokenEvent(::Const.UI.getColorizedEntityName(_actor) + ": " + def.Name + " cancelled " + cancelCount + "x " + oppDef.Name);
				}
			}
		}

		if (remaining <= 0)
		{
			_actor.getSkills().update();
			::Tokenized.UI.TokenOverlay.setDirty();
			return true;
		}

		// 2. Handle Daze + Daze -> Stun escalation
		if (_tokenID == "tk.daze" && this.hasToken(_actor, "tk.daze"))
		{
			this.removeToken(_actor, "tk.daze", 99);
			this.logTokenEvent(::Const.UI.getColorizedEntityName(_actor) + "'s Daze escalates into " + ::MSU.Text.colorNegative("Stun") + "!");
			local stunOpts = _opts != null ? clone _opts : {};
			return this.addToken(_actor, "tk.stun", 1, stunOpts);
		}

		// 3. Apply remaining stacks
		local applied = this._applyStacksRaw(_actor, _tokenID, remaining, _opts);

		// Post-application side effects
		if (applied)
		{
			if (_tokenID == "tk.daze" && ::Tactical.isActive())
			{
				if (!_actor.isTurnDone() && ::Tactical.TurnSequenceBar.getActiveEntity() != _actor)
				{
					::Tactical.TurnSequenceBar.pushEntityBack(_actor.getID());
				}
			}
			else if (_tokenID == "tk.stun")
			{
				this.removeToken(_actor, "tk.riposte", 99);
				this.removeToken(_actor, "tk.guarded", 99);
				_actor.getSkills().removeByID("effects.spearwall");
				_actor.getSkills().removeByID("effects.shieldwall");
				if (::Tactical.isActive() && ::Tactical.TurnSequenceBar.getActiveEntity() == _actor)
				{
					_actor.setActionPoints(0);
				}
			}
		}

		_actor.getSkills().update();
		::Tokenized.UI.TokenOverlay.setDirty();
		return applied;
	}

	function _applyStacksRaw( _actor, _tokenID, _stacks, _opts = null )
	{
		local def = this.getDef(_tokenID);
		if (def == null || _stacks <= 0) return false;

		local existing = this.getTokenSkill(_actor, _tokenID);
		if (existing == null || existing.isGarbage())
		{
			existing = ::new(def.Script);
			_actor.getSkills().add(existing);
			existing.setInitialStacks(_stacks);
		}
		else
		{
			existing.addStacks(_stacks);
		}

		if (_tokenID == "tk.guarded" && _opts != null && "GuardianID" in _opts)
		{
			existing.setGuardianID(_opts.GuardianID);
		}

		this.logTokenEvent(::Const.UI.getColorizedEntityName(_actor) + " gains " + _stacks + "x " + def.Name);
		return true;
	}

	function consumeToken( _actor, _tokenID, _count = 1 )
	{
		local skill = this.getTokenSkill(_actor, _tokenID);
		if (skill == null || skill.isGarbage() || skill.getStacks() <= 0) return false;
		local consumed = skill.consumeStacks(_count);
		if (consumed > 0)
		{
			_actor.getSkills().update();
			::Tokenized.UI.TokenOverlay.setDirty();
			return true;
		}
		return false;
	}

	function removeToken( _actor, _tokenID, _count = 99 )
	{
		return this.consumeToken(_actor, _tokenID, _count);
	}

	// Upgrade Block -> Block+ or Dodge -> Dodge+
	function upgradeToken( _actor, _tokenID, _count = 1 )
	{
		local def = this.getDef(_tokenID);
		if (def == null || !("UpgradeTo" in def)) return false;
		local current = this.getStacks(_actor, _tokenID);
		if (current <= 0) return false;
		local toUpgrade = ::Math.min(current, _count);
		this.consumeToken(_actor, _tokenID, toUpgrade);
		return this.addToken(_actor, def.UpgradeTo, toUpgrade, { IgnoreResistance = true });
	}

	// Cleanse generic negative debuffs (NOTE: Combo & Winded are intentionally NOT cleansed!)
	function cleanseNegativeTokens( _actor, _maxStacks = 99 )
	{
		if (::MSU.isNull(_actor) || !_actor.isAlive()) return 0;
		local removed = 0;
		foreach (tokenID in ::Tokenized.Const.TokenOrder)
		{
			if (removed >= _maxStacks) break;
			local def = this.getDef(tokenID);
			if (def == null || !def.IsDebuff) continue;
			local stacks = this.getStacks(_actor, tokenID);
			if (stacks <= 0) continue;
			local toRemove = ::Math.min(stacks, _maxStacks - removed);
			this.consumeToken(_actor, tokenID, toRemove);
			removed += toRemove;
		}
		return removed;
	}

	// Strip positive tokens (used by Disarm, Hook, Split Shield, etc.)
	function stripPositiveTokens( _actor, _tokenIDs = null, _count = 1 )
	{
		if (::MSU.isNull(_actor) || !_actor.isAlive()) return 0;
		local list = _tokenIDs != null ? _tokenIDs : ["tk.block_plus", "tk.block", "tk.dodge_plus", "tk.dodge", "tk.strength", "tk.crit", "tk.riposte", "tk.guarded"];
		local removed = 0;
		foreach (tokenID in list)
		{
			if (removed >= _count) break;
			local stacks = this.getStacks(_actor, tokenID);
			if (stacks <= 0) continue;
			local take = ::Math.min(stacks, _count - removed);
			this.consumeToken(_actor, tokenID, take);
			removed += take;
		}
		return removed;
	}

	// Gather ordered token UI descriptors for JS Token Overlay
	function getActorTokensUIData( _actor )
	{
		local ret = [];
		if (::MSU.isNull(_actor) || !_actor.isAlive()) return ret;

		foreach (tokenID in ::Tokenized.Const.TokenOrder)
		{
			local skill = this.getTokenSkill(_actor, tokenID);
			if (skill == null || skill.isGarbage()) continue;
			local stacks = skill.getStacks();
			if (stacks <= 0) continue;

			local def = this.getDef(tokenID);
			ret.push({
				id = tokenID,
				name = def.Name,
				label = def.ShortLabel,
				category = def.Category,
				stacks = stacks,
				maxStacks = def.MaxStacks,
				icon = def.OverlayIcon,
				turns = skill.getRemainingTurnsSummary()
			});
		}
		return ret;
	}
};
