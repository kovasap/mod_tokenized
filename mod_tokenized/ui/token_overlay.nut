// Squirrel per-frame driver for the DD2-style On-Map Token Overlay & Kill Indicator
::Tokenized.UI.TokenOverlay <- {
	__IsDirty = true,
	__LastUpdateTime = -1.0,
	__LastCamKey = "",
	__LastSkillKey = "",
	__UpdateInterval = 0.08,
	__HasVisibleData = false,

	function setDirty()
	{
		this.__IsDirty = true;
	}

	function reset()
	{
		this.__IsDirty = true;
		this.__LastCamKey = "";
		this.__LastSkillKey = "";
		if (this.__HasVisibleData)
		{
			this.__HasVisibleData = false;
			this.callJS("TK_clearTokenOverlay", null);
		}
	}

	function callJS( _fn, _data )
	{
		if (!::Tactical.isActive() || !("State" in ::Tactical) || ::Tactical.State == null) return;
		local screen = ::Tactical.State.m.TacticalScreen;
		if (screen != null && screen.m.JSHandle != null)
		{
			screen.m.JSHandle.asyncCall(_fn, _data);
		}
	}

	function canShow()
	{
		if (!::Tactical.isActive() || !("State" in ::Tactical) || ::Tactical.State == null) return false;
		local state = ::Tactical.State;
		if (state.isBattleEnded() || state.isInCharacterScreen() || state.isInLoadingScreen()) return false;
		return ::Tokenized.Mod.ModSettings.getSetting("ShowTokenOverlay").getValue();
	}

	function getSelectedAttackContext()
	{
		if (!::Tokenized.Mod.ModSettings.getSetting("ShowKillIndicator").getValue()) return null;
		local active = ::Tactical.TurnSequenceBar.getActiveEntity();
		if (::MSU.isNull(active) || !active.isAlive() || !active.isPlacedOnMap() || !active.isPlayerControlled()) return null;

		local state = ::Tactical.State;
		if (state.getCurrentActionState() != ::Const.Tactical.ActionState.SkillSelected) return null;

		local skill = active.getSkills().getSkillByID(state.getSelectedSkillID());
		if (skill == null || skill.isGarbage() || skill.isHidden() || !skill.isAttack()) return null;

		return { Actor = active, Skill = skill };
	}

	function buildOverlayData( _camera )
	{
		local actors = ::Tactical.Entities.getAllInstances();
		local attackCtx = this.getSelectedAttackContext();
		local showMeter = ::Tokenized.Mod.ModSettings.getSetting("ShowDefenseMeter").getValue();
		local userScale = ::Tokenized.Mod.ModSettings.getSetting("TokenOverlayScale").getValue();

		local v = ::Reforged.HitchanceOverlay.Vanilla;
		local f = 1.0 / (_camera.Zoom * _camera.UIScale);
		local zoomScale = ::Reforged.HitchanceOverlay.getZoomScale(_camera) * ::Reforged.HitchanceOverlay.Layout.ReferenceUIScale / _camera.UIScale;
		local finalScale = zoomScale * userScale;

		local ret = [];

		foreach (factionList in actors)
		{
			foreach (actor in factionList)
			{
				if (::MSU.isNull(actor) || !actor.isAlive() || !actor.isPlacedOnMap() || actor.isHiddenToPlayer()) continue;
				if (::Tactical.getNavigator().isTravelling(actor)) continue;

				local tokens = ::Tokenized.Tokens.getActorTokensUIData(actor);

				// Check if selected player attack can target & kill this enemy (Decision 2)
				local killInfo = null;
				if (attackCtx != null && !actor.isAlliedWith(attackCtx.Actor))
				{
					local tile = actor.getTile();
					if (attackCtx.Skill.isUsableOn(tile))
					{
						local outcome = ::Tokenized.Combat.predictAttackOutcome(attackCtx.Skill, attackCtx.Actor, actor);
						if (outcome != null)
						{
							killInfo = {
								damage = outcome.DamageHP,
								armorDamage = outcome.DamageArmor,
								hitChance = outcome.HitChance,
								willKill = outcome.WillKill,
								guaranteedKill = outcome.GuaranteedKill,
								nineLives = outcome.HasNineLives,
								isGuarded = outcome.IsGuarded
							};
						}
					}
				}

				local meterInfo = null;
				if (showMeter)
				{
					local mgr = ::Tokenized.Tokens.getManager(actor);
					if (mgr != null && mgr.getMeleeDefenseMeterGainPerTurn() > 0)
					{
						meterInfo = {
							value = mgr.m.MeleeDefenseMeter,
							max = ::Tokenized.Const.Stats.DefenseMeterThreshold,
							type = mgr.getDefenseTokenType() == "tk.dodge" ? "dodge" : "block"
						};
					}
				}

				if (tokens.len() == 0 && killInfo == null && meterInfo == null) continue;

				local tile = actor.getTile();
				local x, y;
				if (tile.Level > _camera.Level)
				{
					x = (tile.Pos.X - _camera.X) * f;
					y = (_camera.Y - tile.Pos.Y + (tile.Level - _camera.Level) * v.LevelOffset) * f - (v.MarkerRadius + 8.0) / _camera.UIScale;
				}
				else
				{
					local offsetY = v.HeadOffset + (_camera.ShowOverlayStats ? (v.BarsHeight + 4.0) : 0.0);
					x = (tile.Pos.X - _camera.X) * f;
					y = (_camera.Y - tile.Pos.Y - offsetY) * f;
				}

				ret.push({
					id = actor.getID(),
					x = x,
					y = y,
					scale = finalScale,
					tokens = tokens,
					meter = meterInfo,
					kill = killInfo
				});
			}
		}

		return ret;
	}

	function onFrame()
	{
		if (!this.canShow())
		{
			this.reset();
			return;
		}

		local camera = ::Reforged.HitchanceOverlay.getCameraState();
		local camKey = format("%.1f|%.1f|%.3f|%i|%.2f", camera.X, camera.Y, camera.Zoom, camera.Level, camera.UIScale);

		local attackCtx = this.getSelectedAttackContext();
		local skillKey = attackCtx == null ? "" : (attackCtx.Actor.getID() + "|" + attackCtx.Skill.getID());

		local now = ::Time.getRealTimeF();
		local needsUpdate = this.__IsDirty || camKey != this.__LastCamKey || skillKey != this.__LastSkillKey;

		if (!needsUpdate) return;
		if (camKey == this.__LastCamKey && skillKey == this.__LastSkillKey && (now - this.__LastUpdateTime) < this.__UpdateInterval)
			return;

		this.__IsDirty = false;
		this.__LastCamKey = camKey;
		this.__LastSkillKey = skillKey;
		this.__LastUpdateTime = now;

		local data = this.buildOverlayData(camera);
		this.__HasVisibleData = data.len() > 0;
		this.callJS("TK_setTokenOverlay", data);
	}
};
