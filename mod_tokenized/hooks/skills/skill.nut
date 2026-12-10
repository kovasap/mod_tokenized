// Core combat pipeline hooks on scripts/skills/skill (Deterministic Hit, Damage, Tokens & Kill Preview)
::Tokenized.HooksMod.hook("scripts/skills/skill", function(q) {
	// Token metadata fields available on every skill
	q.m.TK_IgnoreBlockLevel <- 0;
	q.m.TK_IgnoreDodge <- 0;
	q.m.TK_StripBlockStacks <- 0;
	q.m.TK_IsHeadTargeting <- false;
	q.m.TK_ComboDesc <- "";
	q.m.TK_ApplyTokens <- null;      // Optional array of { ID, Stacks, Target ("target"|"self"), OnHitOnly (bool) }
	q.m.TK_PreventRiposte <- false;

	// Helper hook for Combo payoff (overridden by weapon/perk hooks)
	q.TK_onComboHit <- function( _user, _target, _hitInfo )
	{
	};

	// Prevent targeting Stealthed enemies with non-adjacent single-target skills
	q.onVerifyTarget = @(__original) function( _originTile, _targetTile )
	{
		if (!__original(_originTile, _targetTile)) return false;

		if (this.isAttack() && !this.isAOE() && _targetTile.IsOccupiedByActor)
		{
			local target = _targetTile.getEntity();
			local actor = this.getContainer().getActor();
			if (!::MSU.isNull(target) && !::MSU.isNull(actor) && !actor.isAlliedWith(target))
			{
				if (::Tokenized.Tokens.hasToken(target, "tk.stealth"))
				{
					local dist = _originTile.getDistanceTo(_targetTile);
					if (this.isRanged() || dist > 1) return false;
				}
			}
		}

		return true;
	};

	// Deterministic Hit Chance (Decision 1: 100% baseline; Blind 50%, Dodge 50%, Dodge+ 75%)
	q.MV_getHitchance = @(__original) { function MV_getHitchance( _targetEntity, _considerDiversion = true, _propertiesForUse = null, _propertiesForDefense = null )
	{
		if (!this.isAttack() || !this.isUsingHitchance()) return 100;
		local actor = this.getContainer().getActor();
		return ::Tokenized.Combat.calculateHitChance(this, actor, _targetEntity);
	}}.MV_getHitchance;

	// Disable vanilla 75% ranged friendly-fire scatter RNG; Cover is deterministic damage DR instead
	q.MV_getDiversionTarget = @(__original) { function MV_getDiversionTarget( _user, _targetEntity, _propertiesForUse = null )
	{
		return null;
	}}.MV_getDiversionTarget;

	// Deterministic Base Damage (Decision 2: midpoint normally, Max on Crit)
	q.MV_getDamageRegular = @(__original) function( _properties, _targetEntity = null )
	{
		local actor = this.getContainer().getActor();
		local hasCrit = !::MSU.isNull(actor) && ::Tokenized.Tokens.hasToken(actor, "tk.crit");
		local fixedRoll = hasCrit ? _properties.DamageRegularMax : ::Math.floor((_properties.DamageRegularMin + _properties.DamageRegularMax) * 0.5 + 0.5);

		local mockRand;
		mockRand = ::Hardened.mockFunction(::Math, "rand", function(...) {
			if (vargv.len() == 2 && vargv[0] == _properties.DamageRegularMin && vargv[1] == _properties.DamageRegularMax)
			{
				return { done = true, value = fixedRoll };
			}
		});

		local ret = __original(_properties, _targetEntity);
		this.m.HD_PreviousRandomResult = fixedRoll;
		mockRand.cleanup();
		return ret;
	};

	// Override attackEntity to handle Guarded redirect, deterministic hit roll, token consumption & Riposte
	q.attackEntity = @(__original) { function attackEntity( _user, _targetEntity, _allowDiversion = true )
	{
		if (::MSU.isNull(_user) || ::MSU.isNull(_targetEntity) || !_targetEntity.isAlive())
			return false;

		// Step A: Guarded redirect (single-target only)
		local target = _targetEntity;
		if (!this.isAOE())
		{
			local guarded = ::Tokenized.Tokens.getTokenSkill(target, "tk.guarded");
			if (guarded != null)
			{
				local guardian = guarded.getGuardian();
				if (guardian != null)
				{
					::Tokenized.Tokens.consumeToken(target, "tk.guarded", 1);
					::Tokenized.Tokens.logTokenEvent(::Const.UI.getColorizedEntityName(guardian) + " intercepts the attack on " + ::Const.UI.getColorizedEntityName(target) + " (" + ::MSU.Text.colorPositive("Guarded") + ")!");
					target = guardian;
				}
			}
		}

		// Step B: Consume Taunt if targeted
		if (::Tokenized.Tokens.hasToken(target, "tk.taunt"))
		{
			::Tokenized.Tokens.consumeToken(target, "tk.taunt", 1);
		}

		// Record attack context for consumption & AoE deduplication
		local rootCounter = ::Hardened.Temp.RootSkillCounter != null ? ::Hardened.Temp.RootSkillCounter : ::Const.SkillCounter;
		local hasCrit = ::Tokenized.Tokens.hasToken(_user, "tk.crit");
		local hasStrength = ::Tokenized.Tokens.hasToken(_user, "tk.strength");
		local hasWeak = ::Tokenized.Tokens.hasToken(_user, "tk.weak");
		local hasBlind = ::Tokenized.Tokens.hasToken(_user, "tk.blind");
		local ignoreDodge = ::Tokenized.Combat.getSkillDodgeIgnoreCount(_user, this, target);
		local hadDodgePlus = ::Tokenized.Tokens.hasToken(target, "tk.dodge_plus");
		local hadDodge = ::Tokenized.Tokens.hasToken(target, "tk.dodge");
		local hadBlockPlus = ::Tokenized.Tokens.hasToken(target, "tk.block_plus");
		local hadBlock = ::Tokenized.Tokens.hasToken(target, "tk.block");
		local hadVuln = ::Tokenized.Tokens.hasToken(target, "tk.vulnerable");
		local hadCombo = ::Tokenized.Tokens.hasToken(target, "tk.combo");

		::Tokenized.Temp.CurrentAttackContext = {
			AttackerID = _user.getID(),
			TargetID = target.getID(),
			SkillID = this.getID(),
			RootCounter = rootCounter,
			IsAOE = this.isAOE(),
			HasCrit = hasCrit,
			HasStrength = hasStrength,
			HasWeak = hasWeak,
			HadBlockPlus = hadBlockPlus,
			HadBlock = hadBlock,
			HadVuln = hadVuln,
			HadCombo = hadCombo
		};

		// Allow deterministic 100% hit without 95% cap
		local oldMax = ::Const.Combat.MV_HitChanceMax;
		local oldMin = ::Const.Combat.MV_HitChanceMin;
		::Const.Combat.MV_HitChanceMax = 100;
		::Const.Combat.MV_HitChanceMin = 0;

		local isHit = __original(_user, target, false);

		::Const.Combat.MV_HitChanceMax = oldMax;
		::Const.Combat.MV_HitChanceMin = oldMin;

		// Consume Defender Dodge tokens when targeted (unless bypassed)
		if (ignoreDodge <= 0)
		{
			if (hadDodgePlus) ::Tokenized.Tokens.consumeToken(target, "tk.dodge_plus", 1);
			else if (hadDodge) ::Tokenized.Tokens.consumeToken(target, "tk.dodge", 1);
		}

		// Consume Attacker offensive tokens (immediately for single-target; deferred to skill end for AoE)
		if (this.isAOE())
		{
			if (!(rootCounter in ::Tokenized.Temp.PendingOffensiveTokensConsumed))
			{
				::Tokenized.Temp.PendingOffensiveTokensConsumed[rootCounter] <- {
					Actor = ::MSU.asWeakTableRef(_user),
					Blind = hasBlind,
					Crit = hasCrit,
					Strength = hasStrength,
					Weak = hasWeak
				};
			}
		}
		else
		{
			if (hasBlind) ::Tokenized.Tokens.consumeToken(_user, "tk.blind", 1);
			if (isHit)
			{
				if (hasCrit) ::Tokenized.Tokens.consumeToken(_user, "tk.crit", 1);
				else if (hasStrength) ::Tokenized.Tokens.consumeToken(_user, "tk.strength", 1);
				else if (hasWeak) ::Tokenized.Tokens.consumeToken(_user, "tk.weak", 1);
			}
		}

		// Fast Adaption: if missed/dodged or blocked, gain Strength
		if (!isHit && _user.getSkills().hasSkill("perk.fast_adaption"))
		{
			::Tokenized.Tokens.addToken(_user, "tk.strength", 1, { IgnoreResistance = true });
		}

		// Track Pattern Recognition (Soldier perk)
		local targetMgr = ::Tokenized.Tokens.getManager(target);
		if (targetMgr != null)
		{
			if (_user.getID() in targetMgr.m.AttackedByActorIDs && target.getSkills().hasSkill("perk.rf_pattern_recognition"))
			{
				::Tokenized.Tokens.addToken(target, "tk.dodge", 1, { IgnoreResistance = true });
			}
			targetMgr.m.AttackedByActorIDs[_user.getID()] <- true;
		}

		// DD2-style Riposte triggers on BOTH hit and miss!
		::Tokenized.Combat.tryTriggerRiposte(target, _user, this);

		::Tokenized.Temp.CurrentAttackContext = null;
		return isHit;
	}}.attackEntity;

	// Flush deferred AoE offensive token consumption after skill finishes
	q.use = @(__original) function( _targetTile, _forFree = false )
	{
		local ret = __original(_targetTile, _forFree);

		// Flush any pending AoE token consumption for this skill cast
		local keysToRemove = [];
		foreach (k, data in ::Tokenized.Temp.PendingOffensiveTokensConsumed)
		{
			if (!::MSU.isNull(data.Actor) && data.Actor.isAlive())
			{
				if (data.Blind) ::Tokenized.Tokens.consumeToken(data.Actor, "tk.blind", 1);
				if (data.Crit) ::Tokenized.Tokens.consumeToken(data.Actor, "tk.crit", 1);
				else if (data.Strength) ::Tokenized.Tokens.consumeToken(data.Actor, "tk.strength", 1);
				else if (data.Weak) ::Tokenized.Tokens.consumeToken(data.Actor, "tk.weak", 1);
			}
			keysToRemove.push(k);
		}
		foreach (k in keysToRemove)
		{
			delete ::Tokenized.Temp.PendingOffensiveTokensConsumed[k];
		}

		return ret;
	};

	// Enforce deterministic Head vs Body selection + post-hit token consumption & application
	q.onScheduledTargetHit = @(__original) function( _info )
	{
		if (::MSU.isNull(_info.TargetEntity) || !_info.TargetEntity.isAlive())
		{
			return __original(_info);
		}

		local user = _info.User;
		local target = _info.TargetEntity;
		local bodyPart = ::Tokenized.Combat.getDeterministicBodyPart(user, this, target);

		// Override Head/Body HitChance deterministically for this hit
		_info.Properties.HitChance[::Const.BodyPart.Head] = (bodyPart == ::Const.BodyPart.Head) ? 100 : 0;
		_info.Properties.HitChance[::Const.BodyPart.Body] = (bodyPart == ::Const.BodyPart.Body) ? 100 : 0;

		local hadBlockPlus = ::Tokenized.Tokens.hasToken(target, "tk.block_plus");
		local hadBlock = ::Tokenized.Tokens.hasToken(target, "tk.block");
		local hadVuln = ::Tokenized.Tokens.hasToken(target, "tk.vulnerable");
		local hadCombo = ::Tokenized.Tokens.hasToken(target, "tk.combo");
		local hasCrit = ::Tokenized.Tokens.hasToken(user, "tk.crit");
		local ignoreBlockLvl = ::Tokenized.Combat.getSkillBlockIgnoreLevel(user, this, target);

		__original(_info);

		// Consume defender Block/Block+/Vulnerable tokens after hit resolves
		if (target.isAlive())
		{
			local blockConsumed = false;
			if (hadBlockPlus && ignoreBlockLvl < 2)
			{
				::Tokenized.Tokens.consumeToken(target, "tk.block_plus", 1);
				blockConsumed = true;
			}
			else if (hadBlock && ignoreBlockLvl < 1)
			{
				::Tokenized.Tokens.consumeToken(target, "tk.block", 1);
				blockConsumed = true;
			}

			// Extra Block stripping (Axes, Sweeping Strikes)
			local extraStrip = this.m.TK_StripBlockStacks;
			if (this.isAOE() && user.getSkills().hasSkill("perk.rf_sweeping_strikes")) extraStrip += 1;
			if (extraStrip > 0)
			{
				local stripped = ::Tokenized.Tokens.stripPositiveTokens(target, ["tk.block_plus", "tk.block"], extraStrip);
				if (stripped > 0 && user.getSkills().hasSkill("perk.rf_dismantle"))
				{
					::Tokenized.Tokens.addToken(target, "tk.vulnerable", stripped, { Attacker = user, IsRanged = this.isRanged(), HasCrit = hasCrit });
				}
			}

			if (hadVuln)
			{
				::Tokenized.Tokens.consumeToken(target, "tk.vulnerable", 1);
			}

			// Shield perk reactions when Block reduces an attack
			if (blockConsumed)
			{
				if (target.getSkills().hasSkill("perk.rf_exploit_opening"))
				{
					::Tokenized.Tokens.addToken(user, "tk.combo", 1, { IgnoreResistance = true });
				}
				if (target.getSkills().hasSkill("perk.rf_rebuke") && !this.isRanged())
				{
					::Tokenized.Tokens.addToken(target, "tk.riposte", 1, { IgnoreResistance = true });
				}
				if (user.getSkills().hasSkill("perk.fast_adaption"))
				{
					::Tokenized.Tokens.addToken(user, "tk.strength", 1, { IgnoreResistance = true });
				}
			}

			// Surround >= 3 automatically applies Combo on melee hit
			if (!this.isRanged() && target.getSurroundedCount() >= ::Tokenized.Const.Combat.SurroundComboThreshold - 1)
			{
				if (!target.getSkills().hasSkill("perk.underdog"))
				{
					::Tokenized.Tokens.addToken(target, "tk.combo", 1, { IgnoreResistance = true });
				}
			}

			// Death Dealer: consuming Strength or Crit applies Vulnerable
			if ((hasCrit || ::Tokenized.Tokens.hasToken(user, "tk.strength")) && user.getSkills().hasSkill("perk.rf_death_dealer"))
			{
				::Tokenized.Tokens.addToken(target, "tk.vulnerable", 1, { Attacker = user, IsRanged = this.isRanged(), HasCrit = hasCrit });
			}

			// Overwhelm: attacking target before they act applies Weak
			if (user.getSkills().hasSkill("perk.overwhelm") && !target.isTurnDone())
			{
				::Tokenized.Tokens.addToken(target, "tk.weak", 1, { Attacker = user, IsRanged = this.isRanged(), HasCrit = hasCrit });
			}

			// Combo payoff hook
			if (hadCombo && this.m.TK_ComboDesc != "")
			{
				::Tokenized.Tokens.consumeToken(target, "tk.combo", 1);
				this.TK_onComboHit(user, target, _info);
			}

			// Skill-defined token applications
			if (this.m.TK_ApplyTokens != null)
			{
				foreach (entry in this.m.TK_ApplyTokens)
				{
					local dest = ("Target" in entry && entry.Target == "self") ? user : target;
					if (::MSU.isNull(dest) || !dest.isAlive()) continue;
					::Tokenized.Tokens.addToken(dest, entry.ID, entry.Stacks, {
						Attacker = user,
						IsRanged = this.isRanged(),
						HasCrit = hasCrit,
						ComboGuaranteed = hadCombo
					});
				}
			}
		}

		// Attacker hit counters (Head Hunter / Marksmanship)
		local userMgr = ::Tokenized.Tokens.getManager(user);
		if (userMgr != null)
		{
			if (this.isRanged())
			{
				userMgr.m.RangedHitsCount++;
				if (user.getSkills().hasSkill("perk.rf_marksmanship") && userMgr.m.RangedHitsCount % 2 == 0)
				{
					::Tokenized.Tokens.addToken(user, "tk.crit", 1, { IgnoreResistance = true });
				}
			}
			else
			{
				userMgr.m.AttacksLandedCount++;
				if (user.getSkills().hasSkill("perk.head_hunter") && userMgr.m.AttacksLandedCount % 2 == 0)
				{
					::Tokenized.Tokens.addToken(user, "tk.crit", 1, { IgnoreResistance = true });
				}
			}
		}
	};

	// Enhanced Tactical Tooltip / Hit Factors with Deterministic Damage & CLEAR KILL INDICATOR (Decision 2)
	q.getHitFactors = @(__original) function( _targetTile )
	{
		if (!this.isAttack() || !_targetTile.IsOccupiedByActor) return __original(_targetTile);

		local actor = this.getContainer().getActor();
		local target = _targetTile.getEntity();
		local outcome = ::Tokenized.Combat.predictAttackOutcome(this, actor, target);
		if (outcome == null) return __original(_targetTile);

		local ret = [];

		// 1. CLEAR LETHAL / KILL BANNER AT VERY TOP OF TOOLTIP
		if (::Tokenized.Mod.ModSettings.getSetting("ShowKillIndicator").getValue())
		{
			if (outcome.GuaranteedKill)
			{
				ret.push({
					icon = "ui/icons/kills.png",
					text = ::MSU.Text.colorNegative("LETHAL — GUARANTEED KILL! (") + ::MSU.Text.colorPositive(outcome.DamageHP + " HP") + " vs " + outcome.EffectiveTarget.getHitpoints() + " HP)"
				});
			}
			else if (outcome.WillKill)
			{
				ret.push({
					icon = "ui/icons/kills.png",
					text = ::MSU.Text.colorNegative("LETHAL IF HIT (" + outcome.HitChance + "%) — ") + ::MSU.Text.colorPositive(outcome.DamageHP + " HP") + " vs " + outcome.EffectiveTarget.getHitpoints() + " HP"
				});
			}
			else if (outcome.HasNineLives)
			{
				ret.push({
					icon = "ui/icons/warning.png",
					text = ::MSU.Text.colorNeutral("Triggers Nine Lives (" + outcome.DamageHP + " HP dmg)")
				});
			}
		}

		// 2. Deterministic Damage & Hit Location summary
		local partName = outcome.BodyPart == ::Const.BodyPart.Head ? "Head" : "Body";
		ret.push({
			icon = "ui/icons/regular_damage.png",
			text = "Deterministic: " + ::MSU.Text.colorPositive(outcome.DamageHP + " HP") + " / " + ::MSU.Text.colorNeutral(outcome.DamageArmor + " Armor") + " (" + partName + ")"
		});

		// 3. Token interactions (consumed / bypassed / Combo payoff)
		foreach (line in outcome.ConsumedSummary)
		{
			ret.push({
				icon = "ui/icons/special.png",
				text = line
			});
		}

		// 4. Cover / Reach / Elevation notes
		if (::Tokenized.Combat.isRangedTargetInCover(actor, this, outcome.EffectiveTarget))
		{
			ret.push({
				icon = "ui/tooltips/negative.png",
				text = "Target in Cover (-50% damage)"
			});
		}
		if (!this.isRanged() && ::Tokenized.Combat.hasReachAdvantage(actor, outcome.EffectiveTarget))
		{
			ret.push({
				icon = "ui/tooltips/positive.png",
				text = "Reach Advantage (+10% damage, ignores 1 Dodge)"
			});
		}

		return ret;
	};
});
