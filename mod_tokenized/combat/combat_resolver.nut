// Deterministic combat resolver, token-ignore rules, and exact Kill Prediction
::Tokenized.Combat <- {
	// Head-targeting skills (Decision 3)
	HeadTargetingSkills = {
		["actives.lash"] = true,
		["actives.rf_lash_pole"] = true,
		["actives.aimed_shot"] = true,
		["actives.hd_behead"] = true,
		["actives.overhead_strike"] = true,
		["actives.rf_overhead_strike_swordstaff"] = true
	},

	// Compute Block ignore level for an attack:
	// 0 = normal (Block 50%, Block+ 75%)
	// 1 = pierces Block (ignores Block, downgrades Block+ -> Block)
	// 2 = pierces Block+ (ignores both Block and Block+)
	function getSkillBlockIgnoreLevel( _attacker, _skill, _defender )
	{
		if (::MSU.isNull(_attacker) || ::MSU.isNull(_skill)) return 0;

		local level = _attacker.getCurrentProperties().TK_IgnoreBlockLevel;
		if ("TK_IgnoreBlockLevel" in _skill.m && _skill.m.TK_IgnoreBlockLevel > level)
		{
			level = _skill.m.TK_IgnoreBlockLevel;
		}

		local id = _skill.getID();
		// Puncture ignores armor AND Block/Block+
		if (id == "actives.puncture") level = ::Math.max(level, 2);
		// Crossbow bolts pierce 1 level of Block
		if (id == "actives.shoot_bolt" || id == "actives.shoot_stake") level = ::Math.max(level, 1);

		// Flails ignore shield-generated Block (unless defender has Shield Expert, which caps at level 1)
		local weapon = _attacker.getMainhandItem();
		if (!::MSU.isNull(weapon) && weapon.isWeaponType(::Const.Items.WeaponType.Flail))
		{
			local offhand = !::MSU.isNull(_defender) ? _defender.getOffhandItem() : null;
			if (!::MSU.isNull(offhand) && offhand.isItemType(::Const.Items.ItemType.Shield))
			{
				local flailBypass = (!::MSU.isNull(_defender) && _defender.getSkills().hasSkill("perk.shield_expert")) ? 1 : 2;
				level = ::Math.max(level, flailBypass);
			}
		}

		// Duelist (1H empty offhand) pierces 1 level of Block
		if (!_skill.isRanged() && _attacker.getSkills().hasSkill("perk.duelist"))
		{
			local off = _attacker.getOffhandItem();
			if (!::MSU.isNull(weapon) && weapon.isItemType(::Const.Items.ItemType.OneHanded) && ::MSU.isNull(off))
			{
				level = ::Math.max(level, 1);
			}
		}

		// Spear 'Through the Gaps' ignores Block with Reach Advantage
		if (!_skill.isRanged() && _attacker.getSkills().hasSkill("perk.rf_through_the_gaps") && this.hasReachAdvantage(_attacker, _defender))
		{
			level = ::Math.max(level, 1);
		}

		return level;
	}

	function doesSkillIgnoreBlock( _attacker, _skill, _defender, _isBlockPlus = false )
	{
		local level = this.getSkillBlockIgnoreLevel(_attacker, _skill, _defender);
		return _isBlockPlus ? (level >= 2) : (level >= 1);
	}

	// How many Dodge stacks this attack ignores (Reach Advantage, Precise, Bullseye, Aimed Shot)
	function getSkillDodgeIgnoreCount( _attacker, _skill, _defender )
	{
		if (::MSU.isNull(_attacker) || ::MSU.isNull(_skill)) return 0;

		// Swordmaster 'Precise' completely bypasses Dodge & Dodge+
		if (_attacker.getSkills().hasSkill("perk.hd_precise")) return 99;

		local count = _attacker.getCurrentProperties().TK_IgnoreDodgeStacks;
		if ("TK_IgnoreDodge" in _skill.m && _skill.m.TK_IgnoreDodge > 0)
		{
			count += _skill.m.TK_IgnoreDodge;
		}

		local id = _skill.getID();
		if (id == "actives.aimed_shot") count += 1;

		// Bullseye ignores 1 Dodge on ranged
		if (_skill.isRanged() && _attacker.getSkills().hasSkill("perk.bullseye")) count += 1;

		// Melee Reach Advantage ignores 1 regular Dodge (not Dodge+)
		if (!_skill.isRanged() && this.hasReachAdvantage(_attacker, _defender) && !::Tokenized.Tokens.hasToken(_defender, "tk.dodge_plus"))
		{
			count += 1;
		}

		// High ground ignores 1 Dodge on ranged
		if (_skill.isRanged() && !::MSU.isNull(_defender) && _attacker.isPlacedOnMap() && _defender.isPlacedOnMap())
		{
			if (_attacker.getTile().Level > _defender.getTile().Level) count += 1;
		}

		return count;
	}

	function getReachDiff( _attacker, _defender )
	{
		if (::MSU.isNull(_attacker) || ::MSU.isNull(_defender)) return 0;
		return _attacker.getCurrentProperties().getReach() - _defender.getCurrentProperties().getReach();
	}

	function hasReachAdvantage( _attacker, _defender )
	{
		return this.getReachDiff(_attacker, _defender) > 0;
	}

	// Deterministic Head vs Body location (Decision 3)
	function getDeterministicBodyPart( _attacker, _skill, _defender )
	{
		if (::MSU.isNull(_attacker) || ::MSU.isNull(_skill)) return ::Const.BodyPart.Body;
		if (!::MSU.isNull(_defender) && _defender.getSkills().hasSkill("effects.hd_headless")) return ::Const.BodyPart.Body;

		// 1. Crit token guarantees head hit
		if (::Tokenized.Tokens.hasToken(_attacker, "tk.crit")) return ::Const.BodyPart.Head;

		// 2. Explicit head-targeting skills
		if (_skill.getID() in this.HeadTargetingSkills || ("TK_IsHeadTargeting" in _skill.m && _skill.m.TK_IsHeadTargeting))
			return ::Const.BodyPart.Head;

		// 3. Flails target the head deterministically
		local weapon = _attacker.getMainhandItem();
		if (!_skill.isRanged() && !::MSU.isNull(weapon) && weapon.isWeaponType(::Const.Items.WeaponType.Flail))
			return ::Const.BodyPart.Head;

		// 4. High ground advantage targets the head
		if (_attacker.isPlacedOnMap() && !::MSU.isNull(_defender) && _defender.isPlacedOnMap())
		{
			if (_attacker.getTile().Level > _defender.getTile().Level)
				return ::Const.BodyPart.Head;
		}

		return ::Const.BodyPart.Body;
	}

	// Check if ranged attack has blocked line of fire (replaces 75% scatter RNG with deterministic Cover)
	function isRangedTargetInCover( _attacker, _skill, _defender )
	{
		if (::MSU.isNull(_attacker) || ::MSU.isNull(_defender) || !_skill.isRanged()) return false;
		if (!_attacker.isPlacedOnMap() || !_defender.isPlacedOnMap()) return false;
		if (_attacker.getTile().getDistanceTo(_defender.getTile()) <= 1) return false;
		if (_attacker.getSkills().hasSkill("perk.bullseye") || _skill.getID() == "actives.aimed_shot") return false;
		if (_attacker.getTile().Level > _defender.getTile().Level) return false;

		local blocked = ::Const.Tactical.Common.getBlockedTiles(_attacker.getTile(), _defender.getTile(), _attacker.getFaction());
		return blocked.len() > 0;
	}

	// Resolve effective target accounting for Guarded token (for single-target attacks)
	function getEffectiveTarget( _skill, _target )
	{
		if (::MSU.isNull(_target) || _skill.isAOE()) return _target;
		local guarded = ::Tokenized.Tokens.getTokenSkill(_target, "tk.guarded");
		if (guarded != null)
		{
			local guardian = guarded.getGuardian();
			if (guardian != null) return guardian;
		}
		return _target;
	}

	// Deterministic hit chance calculation (Decision 1: 100% baseline, Blind 50%, Dodge 50%, Dodge+ 75%)
	function calculateHitChance( _skill, _attacker, _target )
	{
		if (!_skill.isAttack() || !_skill.isUsingHitchance()) return 100;
		if (::MSU.isNull(_attacker) || ::MSU.isNull(_target)) return 100;

		local effTarget = this.getEffectiveTarget(_skill, _target);
		local chance = 100.0;

		if (::Tokenized.Tokens.hasToken(_attacker, "tk.blind"))
		{
			chance *= (100.0 - ::Tokenized.Const.Combat.BlindMissChance) / 100.0;
		}

		local ignoreDodge = this.getSkillDodgeIgnoreCount(_attacker, _skill, effTarget);
		if (ignoreDodge <= 0)
		{
			if (::Tokenized.Tokens.hasToken(effTarget, "tk.dodge_plus"))
			{
				chance *= (100.0 - ::Tokenized.Const.Combat.DodgePlusMissChance) / 100.0;
			}
			else if (::Tokenized.Tokens.hasToken(effTarget, "tk.dodge"))
			{
				chance *= (100.0 - ::Tokenized.Const.Combat.DodgeMissChance) / 100.0;
			}
		}

		return ::Math.floor(chance + 0.5);
	}

	// Deterministic Skill Prowess Damage Multiplier (Phase 2 Stat Overhaul)
	function getSkillProwessDamageMult( _attacker, _isRanged )
	{
		local cfg = ::Tokenized.Const.Stats;
		local p = _attacker.getCurrentProperties();
		local stat = _isRanged ? p.getRangedSkill() : p.getMeleeSkill();
		local mult = 1.0 + (stat - cfg.SkillBaseline) * cfg.DamagePerSkillPoint;
		return ::Math.max(cfg.MinSkillDamageMult, mult);
	}

	// Passive MDef / RDef Damage Mitigation (Phase 2 Stat Overhaul)
	function getPassiveDefenseMult( _defender, _isRanged )
	{
		local cfg = ::Tokenized.Const.Stats;
		local p = _defender.getCurrentProperties();
		if (_isRanged)
		{
			local dr = ::Math.min(cfg.RangedPassiveMitigationCap, ::Math.max(0, p.getRangedDefense()) * cfg.RangedPassiveMitigationPerPoint);
			return 1.0 - dr;
		}
		else
		{
			local dr = ::Math.min(cfg.MeleePassiveMitigationCap, ::Math.max(0, p.getMeleeDefense()) * cfg.MeleePassiveMitigationPerPoint);
			return 1.0 - dr;
		}
	}

	// Exact deterministic damage & KILL prediction for UI tooltips, HitchanceOverlay & AI (Decision 2)
	function predictAttackOutcome( _skill, _attacker, _target )
	{
		if (::MSU.isNull(_skill) || ::MSU.isNull(_attacker) || ::MSU.isNull(_target) || !_target.isAlive())
			return null;

		local effTarget = this.getEffectiveTarget(_skill, _target);
		local isGuarded = (effTarget.getID() != _target.getID());

		::Tokenized.Temp.IsPredicting = true;
		local p = _attacker.getSkills().buildPropertiesForUse(_skill, effTarget);
		local d = effTarget.getSkills().buildPropertiesForDefense(_attacker, _skill);
		::Tokenized.Temp.IsPredicting = false;

		local bodyPart = this.getDeterministicBodyPart(_attacker, _skill, effTarget);
		local hasCrit = ::Tokenized.Tokens.hasToken(_attacker, "tk.crit");

		// Deterministic base weapon damage: Max on Crit, midpoint otherwise (Decision 2)
		local baseRoll = hasCrit ? p.DamageRegularMax : ::Math.floor((p.DamageRegularMin + p.DamageRegularMax) * 0.5 + 0.5);

		local dist = (_attacker.isPlacedOnMap() && effTarget.isPlacedOnMap()) ? _attacker.getTile().getDistanceTo(effTarget.getTile()) : 1;
		local damageMult = (_skill.isRanged() ? p.RangedDamageMult : p.MeleeDamageMult) * p.DamageTotalMult;
		local dmgRegular = (baseRoll * p.DamageRegularMult + dist * p.DamageAdditionalWithEachTile) * damageMult;
		local dmgArmor = (baseRoll * p.DamageArmorMult + dist * p.DamageAdditionalWithEachTile) * damageMult;
		local dmgDirect = ::Math.min(1.0, p.DamageDirectMult * (_skill.m.DirectDamageMult + p.DamageDirectAdd + (_skill.isRanged() ? p.DamageDirectRangedAdd : p.DamageDirectMeleeAdd)));

		// Apply defender properties
		local defMult = d.DamageReceivedTotalMult * (_skill.isRanged() ? d.DamageReceivedRangedMult : d.DamageReceivedMeleeMult);
		dmgRegular = ::Math.max(0.0, (dmgRegular - d.DamageRegularReduction) * d.DamageReceivedRegularMult * defMult);
		dmgArmor = ::Math.max(0.0, (dmgArmor - d.DamageArmorReduction) * d.DamageReceivedArmorMult * defMult);

		local armor = effTarget.getArmor(bodyPart);
		local armorDamage = 0.0;
		local remainingArmor = armor;
		if (dmgDirect < 1.0 && armor > 0)
		{
			armorDamage = ::Math.min(armor, dmgArmor);
			remainingArmor = armor - armorDamage;
		}

		// Vanilla/Hardened direct bleed-through + overflow math
		local hpDamage = ::Math.max(0.0, dmgRegular * dmgDirect * d.DamageReceivedDirectMult - remainingArmor * ::Const.Combat.ArmorDirectDamageMitigationMult);
		if (remainingArmor <= 0 || dmgDirect >= 1.0)
		{
			hpDamage += ::Math.max(0.0, dmgRegular * ::Math.max(0.0, 1.0 - dmgDirect * d.DamageReceivedDirectMult) - armorDamage);
		}

		local bodyMult = p.DamageAgainstMult[bodyPart];
		if (bodyPart == ::Const.BodyPart.Head && effTarget.getSkills().hasSkill("perk.steel_brow"))
		{
			bodyMult = 1.0;
		}

		local finalHP = ::Math.max(0, ::Math.floor(hpDamage * bodyMult + 0.5));
		local finalArmor = ::Math.max(0, ::Math.floor(armorDamage + 0.5));
		local hitChance = this.calculateHitChance(_skill, _attacker, _target);
		local hasNineLives = effTarget.getSkills().hasSkill("perk.nine_lives");
		local willKill = (finalHP >= effTarget.getHitpoints()) && !hasNineLives;

		// Build human-readable token consumption summary
		local consumed = [];
		if (isGuarded) consumed.push("Guarded (Redirects to " + effTarget.getName() + ")");
		if (::Tokenized.Tokens.hasToken(_attacker, "tk.blind")) consumed.push("Blind (-50% hit)");
		if (hasCrit) consumed.push("Crit (1.5x Max, Headshot)");
		else if (::Tokenized.Tokens.hasToken(_attacker, "tk.strength")) consumed.push("Strength (+50% dmg)");
		else if (::Tokenized.Tokens.hasToken(_attacker, "tk.weak")) consumed.push("Weak (-50% dmg)");

		local ignoreDodge = this.getSkillDodgeIgnoreCount(_attacker, _skill, effTarget);
		if (::Tokenized.Tokens.hasToken(effTarget, "tk.dodge_plus"))
			consumed.push(ignoreDodge > 0 ? "Dodge+ (BYPASSED)" : "Target Dodge+ (-75% hit)");
		else if (::Tokenized.Tokens.hasToken(effTarget, "tk.dodge"))
			consumed.push(ignoreDodge > 0 ? "Dodge (BYPASSED)" : "Target Dodge (-50% hit)");

		local ignoreBlockLvl = this.getSkillBlockIgnoreLevel(_attacker, _skill, effTarget);
		if (::Tokenized.Tokens.hasToken(effTarget, "tk.block_plus"))
		{
			if (ignoreBlockLvl >= 2) consumed.push("Target Block+ (IGNORED)");
			else if (ignoreBlockLvl == 1) consumed.push("Target Block+ (Pierced -> -50%)");
			else consumed.push("Target Block+ (-75% dmg)");
		}
		else if (::Tokenized.Tokens.hasToken(effTarget, "tk.block"))
		{
			consumed.push(ignoreBlockLvl >= 1 ? "Target Block (IGNORED)" : "Target Block (-50% dmg)");
		}

		if (::Tokenized.Tokens.hasToken(effTarget, "tk.vulnerable")) consumed.push("Target Vulnerable (+50% dmg)");
		if (::Tokenized.Tokens.hasToken(effTarget, "tk.combo") && ("TK_ComboDesc" in _skill.m) && _skill.m.TK_ComboDesc != "")
			consumed.push("COMBO PAYOFF: " + _skill.m.TK_ComboDesc);

		return {
			EffectiveTarget = effTarget,
			IsGuarded = isGuarded,
			HitChance = hitChance,
			BodyPart = bodyPart,
			DamageHP = finalHP,
			DamageArmor = finalArmor,
			WillKill = willKill,
			GuaranteedKill = willKill && hitChance >= 100,
			HasNineLives = hasNineLives && (finalHP >= effTarget.getHitpoints()),
			ConsumedSummary = consumed
		};
	}

	// Trigger DD2-style Riposte (fires on HIT OR MISS for adjacent melee attacks!)
	function tryTriggerRiposte( _defender, _attacker, _skill )
	{
		if (::MSU.isNull(_defender) || ::MSU.isNull(_attacker) || ::MSU.isNull(_skill)) return;
		if (!_defender.isAlive() || !_attacker.isAlive()) return;
		if (!_defender.isPlacedOnMap() || !_attacker.isPlacedOnMap()) return;
		if (_skill.isRanged() || _skill.isIgnoringRiposte()) return;
		if (_defender.isAlliedWith(_attacker)) return;
		if (_defender.getCurrentProperties().IsStunned || ::Tokenized.Tokens.hasToken(_defender, "tk.stun")) return;
		if (!::Tokenized.Tokens.hasToken(_defender, "tk.riposte")) return;
		if (_defender.getTile().getDistanceTo(_attacker.getTile()) > 1) return;

		// Reach difference >= 2 prevents Riposte (Phase 2 Reach rule)
		if (this.getReachDiff(_attacker, _defender) >= 2 || _attacker.getCurrentProperties().TK_PreventRiposte) return;

		// Only counterattack active turn attacker to prevent infinite Riposte loops
		if (::Tactical.TurnSequenceBar.getActiveEntity() != _attacker) return;

		local aoo = _defender.getSkills().getAttackOfOpportunity();
		if (aoo == null) return;

		::Tokenized.Tokens.consumeToken(_defender, "tk.riposte", 1);
		::Tokenized.Tokens.logTokenEvent(::Const.UI.getColorizedEntityName(_defender) + " triggers " + ::MSU.Text.colorPositive("Riposte") + " against " + ::Const.UI.getColorizedEntityName(_attacker));

		local info = {
			User = _defender,
			TargetTile = _attacker.getTile(),
			Skill = aoo
		};
		::Time.scheduleEvent(::TimeUnit.Virtual, ::Const.Combat.RiposteDelay, function( _d ) {
			if (!::MSU.isNull(_d.User) && _d.User.isAlive() && _d.User.isPlacedOnMap() && _d.TargetTile.IsOccupiedByActor)
			{
				_d.Skill.useForFree(_d.TargetTile);
			}
		}, info);
	}
};
