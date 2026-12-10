# `mod_tokenized` — Implementation Plan

> **Purpose:** Adapt *Darkest Dungeon II*'s [Token System](https://darkestdungeon.fandom.com/wiki/Tokens) into Battle Brothers on top of **Reforged (0.9.x)** and **Hardened (1.27.x)** to make tactical combat deeply deterministic, readable, and built around token generation, stripping, cancellation, and payoff.
>
> **How to review/edit this plan:** Key architectural choices with genuine design tradeoffs are marked with **`[DECISION]`** blocks (and summarized in [Section 10](#10-open-design-decisions-for-review)). Edit any numbers, mechanics, or decisions directly in this file and send it back for the next pass.

---

## Table of Contents

1. [Vision & Core Design Pillars](#1-vision--core-design-pillars)
2. [Mod Architecture, Dependencies & Load Order](#2-mod-architecture-dependencies--load-order)
3. [Core Token Engine & Combat Resolution](#3-core-token-engine--combat-resolution)
4. [Complete Stat & Reach Overhaul](#4-complete-stat--reach-overhaul)
5. [Weapon, Shield, Consumable & Weapon Skill Overhaul](#5-weapon-shield-consumable--weapon-skill-overhaul)
6. [Perk & Dynamic Perk Tree Overhaul](#6-perk--dynamic-perk-tree-overhaul)
7. [Enemy, Boss & Tactical AI Overhaul](#7-enemy-boss--tactical-ai-overhaul)
8. [Tactical UI, Visual Token Overlay & Tooltips](#8-tactical-ui-visual-token-overlay--tooltips)
9. [Phased Implementation Roadmap & Verification](#9-phased-implementation-roadmap--verification)
10. [Open Design Decisions (For Review)](#10-open-design-decisions-for-review)

---

## 1. Vision & Core Design Pillars

Battle Brothers combat normally layers five independent RNG rolls on every swing: hit/miss (`5–95%`), head/body (`25%` = `1.5x` crit), damage min–max spread, ranged scatter/cover (`75%`), and status/morale checks.

**`mod_tokenized`** replaces opaque probabilistic modifiers with **visible, countable, consumable, cancellable Tokens**:

1. **Reliable Baseline Hits:** Standard attacks hit **100% of the time** by default (`toHit = 100`) unless explicitly gated by `Dodge`, `Dodge+`, `Blind`, `Stealth`, or blocked Line of Fire.
2. **Explicit Token Economy:** Offense (`Strength`, `Crit`), defense (`Block`, `Block+`, `Dodge`, `Dodge+`, `Guarded`, `Riposte`), debuffs (`Weak`, `Vulnerable`, `Blind`, `Daze`, `Stun`, `Immobilize`, `Taunt`), and setup/payoff (`Combo`, `Speed`, `Stealth`) replace passive percentage stacking.
3. **Every Stat, Weapon, and Perk Rebuilt Around Tokens:** Removing the `MAtk - MDef` hit roll means all 8 attributes, Reforged/Hardened's Reach system, all 14 weapon classes, shields, consumables, and ~150+ DynamicPerks perks must be systematically redesigned to interact with the token economy.
4. **First-Class Visual Clarity:** Tokens must be immediately readable on the tactical battlefield via a dedicated zoom-tracking **DD2-style color-coded Token Overlay** (modeled on Reforged's `RF_HitchanceOverlay`) and an updated attack preview showing exact tokens consumed, cancelled, and applied.
5. **Clean Integration on Top of Reforged + Hardened:** Reuse Modern Hooks (`::Hooks.register`), MSU (`::MSU`), Modular Vanilla (`MV_`), Dynamic Perks (`::DynamicPerks`), Nested Tooltips, Unified Perk Descriptions (`mod_upd`), and Hardened's extensions (`HD_Cooldown`, `HD_LastsForTurns`, `HD_addPropertyBreakdown`, `snipeHook`, etc.) rather than fighting them.

---

## 2. Mod Architecture, Dependencies & Load Order

### 2.1 Entrypoint & Mod Registration
The current placeholder `scripts/main.nut` uses legacy `::mods_registerMod` / `::mods_queue`. We will replace it with a Modern Hooks preload entrypoint matching Reforged and Hardened conventions:

- **Entrypoint:** `scripts/!mods_preload/mod_tokenized.nut` (remove legacy `scripts/main.nut`).
- **Mod ID & Namespace:**
  - Mod ID: `"mod_tokenized"`
  - Global namespace: `::Tokenized`
  - Naming conventions: `tk_` prefix for new Squirrel scripts/IDs (`tk_token_block`, `perk_tk_*`, `tk_*_skill`); `TK_` prefix for new methods/fields added onto vanilla/Reforged/Hardened classes.
- **Required Dependencies (`HooksMod.require`):**
  - `mod_reforged >= 0.9.0`
  - `mod_hardened >= 1.27.0`
  - `mod_msu >= 1.9.0`
  - `mod_dynamic_perks >= 0.5.0`
  - `mod_nested_tooltips >= 0.5.5`
  - `mod_modern_hooks >= 0.4.10`
- **Load Order (`HooksMod.queue`):** All buckets queue with `[">mod_reforged", ">mod_hardened"]` across:
  1. `QueueBucket.Early`: base `CharacterProperties` extensions, `skill.nut` / `actor.nut` early API hooks.
  2. `QueueBucket.Normal`: MSU settings, core token manager & token registry, combat resolution hooks, stat overhaul, weapon/skill/perk/NPC/AI hooks, JS/CSS UI hooks.
  3. `QueueBucket.Late` / `QueueBucket.Last`: final overrides after Hardened's `hooks_last` (`skill.nut`, `shield_last.nut`, `turn_sequence_bar.nut`), plus `snipeHook` if any conflicting Reforged/Hardened hooks need clean removal.
  4. `QueueBucket.AfterHooks`: `DynamicPerks` perk group & collection modifications, item table adjustments.
  5. `QueueBucket.FirstWorldInit`: `NestedTooltips` token concept registrations (`+Token.Block`, `+Token.Combo`, etc.) and UPD tooltip updates.

### 2.2 Proposed Directory Structure
```text
mod_tokenized/
├── scripts/
│   ├── !mods_preload/mod_tokenized.nut
│   ├── skills/
│   │   ├── tokens/                  # tk_token_abstract.nut + all 18 token skills
│   │   ├── special/                 # tk_token_manager.nut, tk_stat_token_meter.nut
│   │   ├── actives/                 # new token-centric active skills (tk_*.nut)
│   │   └── perks/                   # new perks if needed (perk_tk_*.nut)
│   └── ai/tactical/behaviors/       # new/extended token-aware AI behaviors
├── mod_tokenized/
│   ├── load.nut                     # ordered module loader
│   ├── config/                      # token constants, cancellation table, stat curves
│   ├── msu/                         # MSU mod settings & nested tooltips
│   ├── hooks_early/                 # Early bucket hooks
│   ├── hooks/                       # Normal bucket hooks (mirroring scripts/ paths)
│   │   ├── config/                  # character.nut, global.nut, perk_defs.nut
│   │   ├── entity/tactical/         # actor.nut, player.nut, npcs/ (faction mixins)
│   │   ├── items/                   # weapons/, shields/, armor/, helmets/
│   │   ├── skills/                  # skill.nut, skill_container.nut, actives/, perks/, effects/, special/
│   │   ├── ai/tactical/             # behavior.nut, agent.nut, behaviors/
│   │   └── ui/                      # data_helper.nut, tooltip_events.nut, turn_sequence_bar.nut
│   ├── hooks_last/                  # Last bucket overrides (after Hardened hooks_last)
│   ├── hooks_afterhooks/            # DynamicPerks perk group updates
│   ├── hooks_first_world_init/      # NestedTooltips registration
│   └── ui/                          # load.nut + token_overlay.nut (Squirrel driver)
├── ui/mods/mod_tokenized/           # JS/CSS for tactical Token Overlay, HUD & tooltips
└── gfx/ui/
    ├── skills/                      # PNG icons for StatusEffects / Turn Sequence Bar
    └── mods/mod_tokenized/tokens/   # Crisp PNG/SVG badges for JS Token Overlay
```
- **Packaging CI:** Update `.github/workflows/zip_mod.yml` to zip `scripts mod_tokenized ui gfx`.

---

## 3. Core Token Engine & Combat Resolution

### 3.1 Token Taxonomy (Adapted from Darkest Dungeon II)

All tokens inherit from `scripts/skills/tokens/tk_token_abstract.nut` (subclass of `skill` with `Const.SkillType.StatusEffect`, `m.IsSerialized = false`, custom `m.TK_TokenCategory`, `m.TK_MaxStacks`, `m.TK_ExpireMode`, and per-stack FIFO duration tracking).

#### Positive Tokens (Gold `#E8B84B`)
| Token ID | Name | Max Stacks | Expiration | Effect in Battle Brothers |
|---|---|---|---|---|
| `tk.block` | **Block** | 3 | 3 turns / on hit | Reduces incoming direct HP & armor damage from the next hit by **50%**. Consumed on hit. |
| `tk.block_plus` | **Block+** | 3 | 3 turns / on hit | Reduces incoming direct HP & armor damage from the next hit by **75%**. Consumed before `Block`. |
| `tk.dodge` | **Dodge** | 3 | 3 turns / on targeted | Evades next incoming attack (**50%** chance, or **100%** — see `[DECISION 1]`). Consumed when targeted. |
| `tk.dodge_plus` | **Dodge+** | 3 | 3 turns / on targeted | Evades next incoming attack (**75%** chance, or upgraded deterministic effect — see `[DECISION 1]`). Consumed before `Dodge`. |
| `tk.strength` | **Strength** | 3 | 3 turns / on attack | Next attack deals **+50% damage** (HP & armor). Consumed on attack. |
| `tk.crit` | **Crit** | 2 | 3 turns / on attack | Next attack deals **guaranteed max damage × 1.5** and pierces **+20% token resistance** (and triggers headshot/crit effects — see `[DECISION 3]`). Consumed on attack. |
| `tk.riposte` | **Riposte** | 3 | 3 turns / on attacked | When targeted by an adjacent melee attack (hit **or** miss, unless attack ignores Riposte), consume 1 stack and immediately counterattack for free using `getAttackOfOpportunity()`. |
| `tk.speed` | **Speed** | 2 | Consumed at next round turn start | Massive turn-order priority (`InitiativeForTurnOrderAdditional += 1000`); ensures acting at front of the round. |
| `tk.guarded` | **Guarded** | 3 | 3 turns / on redirect | Tracks an adjacent guardian actor ID. Next single-target attack aimed at this unit is redirected to the guardian (not consumed if AoE hits both). Broken if guardian moves >1 tile away, dies, or is Stunned. |

#### Stealth / Utility (Purple `#9B5DE5`)
| Token ID | Name | Max Stacks | Expiration | Effect in Battle Brothers |
|---|---|---|---|---|
| `tk.stealth` | **Stealth** | 2 | -1 stack/turn end | Cannot be targeted by single-target ranged attacks or non-adjacent skills; adjacent enemies must reveal or use AoE (broken immediately if holder attacks). Replaces/unifies with Hardened's `hidden_effect` in combat. |

#### Negative Tokens (Blue `#4EA8DE`)
| Token ID | Name | Max Stacks | Expiration | Effect in Battle Brothers |
|---|---|---|---|---|
| `tk.weak` | **Weak** | 3 | 3 turns / on attack | Next attack deals **-50% damage** (HP & armor). Consumed on attack. |
| `tk.vulnerable` | **Vulnerable** | 3 | 3 turns / on hit | Next incoming hit deals **+50% damage** (HP & armor). Consumed on hit. |
| `tk.blind` | **Blind** | 3 | 3 turns / on attack | Next attack misses (**50%** chance, or deterministic miss/50% graze — see `[DECISION 1]`). Consumed on attack. |
| `tk.daze` | **Daze** | 1 *(2nd → Stun)* | End of round / turn | Pushes unit to end of current round (`InitiativeForTurnOrderAdditional -= 1000` + `TurnSequenceBar.pushEntityBack`). Applying `Daze` to an already-Dazed target **consumes `Daze` and applies `Stun`**! |
| `tk.stun` | **Stun** | 1 | End of skipped turn | Skips turn (0 AP, loses ZoC, strips `Riposte`, `Guarded`, `Spearwall`). Upon expiring, grants 1-turn **Stun Immunity** (`tk.stun_immune`) to prevent infinite stun-locks. |
| `tk.taunt` | **Taunt** | 3 | 3 turns / on targeted | Forces enemies within range to target this unit with single-target attacks (via `ForcedOpponent` + AI scoring override). Consumed when targeted. |
| `tk.immobilize` | **Immobilize** | 3 | -1 stack/turn end | Prevents voluntary movement and forced knockback/pull/rotation (`IsRooted = true` + displacement immunity). |

#### Special / Synergy Tokens (Grey `#A0AAB4` / Green `#52B788`)
| Token ID | Name | Max Stacks | Expiration | Effect in Battle Brothers |
|---|---|---|---|---|
| `tk.combo` | **Combo** | 1 | 3 turns / on skill payoff | Neutral synergy mark (not cleansed by generic debuff-clears; not resisted by Debuff Res). Consumed by skills/perks with Combo payoffs (e.g., guaranteed `Stun`, `Crit`, ignore `Block`, extra Bleed/armor shred). |
| `tk.winded` | **Winded** *(optional)* | 2 | -1 stack/turn end or `Recover` | Self-inflicted cost for extreme burst skills/perks: `-20%` damage and `-1 AP` per stack (keeps heavy burst moves balanced without relying on RNG misses). |

### 3.2 Token Cancellation & Upgrade Rules
Managed centrally in `tk_token_manager.nut` (an innate special skill attached to every `actor` in `actor.onInit()`):

1. **1-for-1 Opposite Cancellations on Application:**
   - `Strength` ↔ `Weak`
   - `Speed` ↔ `Daze`
   - `Taunt` ↔ `Stealth` (applying `Taunt` removes `Stealth`; applying `Stealth` removes `Taunt`)
   - `Block` / `Block+` ↔ `Vulnerable` (**`[DECISION 5]`**: Default plan = cancel on application, where `Vulnerable` removes 1 `Block` or downgrades 1 `Block+` → `Block`; alternative = coexist and offset on hit.)
2. **Escalation & Upgrades:**
   - `Daze` applied to an already-Dazed actor → removes `Daze` and attempts to apply `Stun` (checking Stun Resistance / Immunity).
   - `Block` + upgrade effect → converts 1 `Block` into `Block+` (same for `Dodge` → `Dodge+`).
3. **FIFO Per-Stack Expiration:**
   - Each token stores an array of stack lifetimes (e.g., `[3, 2, 1]`). Adding a stack pushes `3`; if at `MaxStacks`, refreshes the oldest stack to `3`. At `onTurnEnd()`, each entry decrements and entries reaching `0` expire. Consuming a stack pops the oldest stack first.

### 3.3 Deterministic Combat Resolution Pipeline
Hooked cleanly across `skill.attackEntity`, `skill.getHitchance`, `skill.onScheduledTargetHit`, and `actor.onDamageReceived`:

1. **Base Hit Chance Override:**
   - Remove vanilla `MAtk - MDef` roll and `5–95%` clamp. Unmodified attacks have **`toHit = 100%`**.
   - Remove vanilla ranged 75% scatter/friendly-fire diversion (`RangedAttackBlockedChance`). Instead, blocked Line of Fire applies a deterministic **Cover Penalty** (target gains an effective virtual `Block` or `-50%` damage against that shot, bypassed by `Bullseye` or elevated positioning).
2. **Step-by-Step Attack Resolution (`attackEntity` → `onScheduledTargetHit` → `onDamageReceived`):**
   - **Step A — Target Redirect (`Guarded`):** If single-target attack and target has `Guarded` with a valid adjacent guardian, redirect `_targetEntity` to guardian and consume 1 `Guarded` stack (fires visual popup `"Guarded!"`).
   - **Step B — Evade / Miss Check (`Blind`, `Dodge+`, `Dodge`):**
     - Check attacker's `Blind` and defender's `Dodge+` (or `Dodge`).
     - Consume 1 stack of each checked token (for AoE, attacker's `Blind` is evaluated per target or once for the skill and consumed once at skill end via Hardened's `RootSkillCounter`).
     - If evaded/missed → jump to **Step F (Riposte)** and miss hooks.
   - **Step C — Damage Roll & Offensive Tokens (`Crit`, `Strength`, `Weak`):**
     - Base damage uses deterministic midpoint `(Min + Max) / 2` (or narrowed spread — see `[DECISION 2]`), reusing Hardened's unified HP/Armor roll.
     - If attacker has `Crit`: set base damage to `Max`, apply `1.5x` total damage, grant `+20%` token resistance pierce, ignore `Weak`, consume 1 `Crit` stack.
     - Else if attacker has `Strength`: `DamageTotalMult *= 1.5`, consume 1 `Strength` stack.
     - Else if attacker has `Weak`: `DamageTotalMult *= 0.5`, consume 1 `Weak` stack.
   - **Step D — Defensive Tokens (`Block+`, `Block`, `Vulnerable`) & Armor/HP:**
     - Unless attacking skill ignores `Block` (e.g., Flails vs Shield-Block, Puncture, Axe Block-shred):
       - `Block+`: `DamageReceivedTotalMult *= 0.25` (-75%), consume 1 stack.
       - `Block`: `DamageReceivedTotalMult *= 0.50` (-50%), consume 1 stack.
     - If defender has `Vulnerable`: `DamageReceivedTotalMult *= 1.50` (+50%), consume 1 stack.
     - **Important AI note:** Offensive & defensive token multipliers are ALSO exposed in `onAnySkillUsed` and `onBeingAttacked` (without consuming!) so `skill.getExpectedDamage()` and `skill.getHitchance()` automatically inform both the UI attack preview and the Tactical AI. Consumption occurs strictly once in `onBeforeTargetHit` / `onDamageReceived` / `onMissed` (tracked via `RootSkillCounter` for AoE).
   - **Step E — `Combo` Payoff & Token Infliction:**
     - If attacking skill defines `TK_onComboHit(_user, _target, _hitInfo)` and target has `Combo`, trigger payoff and consume `Combo`.
     - Apply any tokens inflicted by the skill (using Resistance rules — see `[DECISION 4]`).
   - **Step F — `Riposte` Counterattack:**
     - Unlike vanilla BB (which only triggers Riposte on *misses*), DD2 `Riposte` triggers on **any adjacent direct melee attack (hit or miss)** provided defender survives, is not Stunned, and skill doesn't ignore Riposte. Consumes 1 `Riposte` stack and executes free `getAttackOfOpportunity()`.
3. **Multi-Hit vs AoE Consumption Rules:**
   - **AoE skills (`Swing`, `Split`, `Round Swing`, `Reap`, `Shatter`, `Handgonne`):** Attacker offensive tokens (`Strength`, `Weak`, `Crit`, `Blind`) apply to all targets of the cast and consume **1 stack** at the end of the skill execution (via Hardened's `RootSkillCounter` / `onReallyAfterSkillExecuted`). Each defender individually consumes their own defensive tokens (`Block`, `Dodge`, `Vulnerable`).
   - **Multi-hit single-target skills (`Three-Headed Flail`, `Double Strike`):** Each hit consumes tokens independently — making multi-hit weapons dedicated **token-strippers**!

---

## 4. Complete Stat & Reach Overhaul

Without a `MAtk - MDef` hit roll, all 8 Battle Brothers attributes (plus Reforged/Hardened's Reach) are repurposed so every stat, talent, background, trait, and level-up choice remains compelling:

| Stat (BB Name → Tokenized Role) | Level-Up & Scaling Mechanics | Combat Impact |
|---|---|---|
| **Hitpoints** | Unchanged base curves (+Hardened's `+5 HP` baseline) | Max HP & injury threshold denominator. Tuned so `Strength + Vulnerable` bursts are lethal if unblocked, while `Block`/`Block+` cleanly keeps frontliners alive. |
| **Stamina** *(Max Fatigue)* | Preserves Hardened's Stamina/Weight separation (`HD_StaminaMin = 15`) | Fuels active token-generating & token-spending skills, heavy armor Weight, and multi-action turns. |
| **Initiative** | Preserves Hardened's Weight-after-mult calculation | 1. **Turn Order** (crucial for stripping enemy `Block`/`Dodge` before teammates swing, or applying `Daze`/`Weak` before an enemy acts).<br>2. **Speed/Dodge Synergy:** Threshold bonuses & Light/Medium armor perk scaling (`Dodge`, `Poise`, `Tempo`). |
| **Resolve** *(Bravery)* | Unchanged base curves | 1. **Morale Checks** (preserved).<br>2. **Debuff & Stun Resistance:** Grants baseline resistance against negative tokens (`Weak`, `Vulnerable`, `Blind`, `Daze`, `Stun`, `Immobilize`, `Taunt`). Formula: e.g., `DebuffRes = max(0, Resolve - 30)%` (or deterministic Resistance Charge — see `[DECISION 4]`). |
| **Melee Skill → Melee Prowess** *(MSk)* | Keeps vanilla/Hardened level-up ranges (1–3 + talents) | 1. **Melee Damage Bonus:** `+(MeleeSkill - 50) * 1.0%` melee damage (e.g., 50 MSk = `1.0x`, 85 MSk = `1.35x`, 100 MSk = `1.50x`; floors at `0.75x` for <25).<br>2. **Melee Token Pierce:** `+(MeleeSkill - 50) * 0.5%` resistance pierce when applying negative tokens with melee skills.<br>3. **Precision Meter (optional):** High MSk accelerates periodic `Crit` or `Strength` procs via perks. |
| **Ranged Skill → Ranged Prowess** *(RSk)* | Keeps vanilla/Hardened level-up ranges (2–4 + talents) | 1. **Ranged Damage Bonus:** `+(RangedSkill - 50) * 1.0%` ranged damage.<br>2. **Ranged Token Pierce:** `+(RangedSkill - 50) * 0.5%` resistance pierce on ranged debuffs.<br>3. **Distance Scaling:** Offsets long-range damage falloff (`-5%` dmg/tile beyond weapon sweet spot). |
| **Melee Defense → Melee Guard** *(MDef)* | Keeps vanilla/Hardened level-up ranges (1–3 + talents); removes 50 softcap | 1. **Deterministic Guard/Evade Token Meter (`tk_stat_token_meter`):** At combat start and every turn start, actor accumulates **`+MDef`** points into a visible **Defense Meter**. Every **100 points** automatically grants **+1 `Block`** (if wearing Shield or Heavy/Medium armor) or **+1 `Dodge`** (if Light armor & no Shield)! *(Example: 25 MDef = 1 free token every 4 turns; 50 MDef = 1 every 2 turns; 34 MDef = 1 every 3 turns; combat starts pre-charged with `MDef * 2` points so 50 MDef starts battle with 1 free token!)*<br>2. **Flat Melee Mitigation:** `MDef * 0.4%` passive melee damage reduction (capped at 25%) even when out of tokens. |
| **Ranged Defense → Ranged Evasion** *(RDef)* | Keeps vanilla/Hardened level-up ranges (2–4 + talents) | 1. **Ranged Dodge Meter:** Accumulates **`+RDef`** per turn toward a separate **Ranged Evasion** charge (at 100 = +1 `Dodge` vs ranged, or adds `0.5 * RDef` into the main `Dodge` meter when wearing light/medium gear).<br>2. **Passive Ranged Mitigation:** `RDef * 0.5%` passive ranged damage reduction (capped at 30%) + ranged debuff resistance. |
| **Reach** *(Reforged + Hardened)* | Preserves Hardened's clean actor/weapon Reach numbers | **Reach Advantage** (attacker Reach > defender Reach): Instead of `+15%` hit chance, grants **`+10%` melee damage AND ignores 1 enemy `Dodge` (or prevents `Riposte` at Reach diff ≥ 2)**! Makes Spears, Polearms, and Longswords tactically unique in the token economy. |

### 4.1 Supporting Stat Systems
- **Surrounding (`getSurroundedCount`):** Instead of `-5` MDef per surrounding enemy, attacking a surrounded target (≥2 adjacent allies) grants **`+10%` damage per extra ally** and **automatically applies `Combo`** on hit if surrounded by ≥3!
- **Elevation (High Ground):** Instead of `±10%` hit chance, attacking from higher ground grants **`+15%` damage** (and ignores 1 `Dodge` on ranged); attacking uphill suffers **`-15%` damage**.
- **Double Grip (Hardened's unified 1H rule):** `+20%` damage, `-20%` non-attack Fatigue, and **+1 `Strength` on kill** (or ignores 1 `Block` via Duelist).
- **Crowded (2-tile melee with adjacent enemies):** Instead of `-10%` hit chance, inflicts `-15%` damage and prevents applying `Combo`.
- **Backgrounds, Traits & Level-Up UI:**
  - All backgrounds/traits retain their attribute ranges and talent weights (now immediately meaningful under the new formulas!).
  - Traits that gave flat hit/defense bonuses (e.g., `Dexterous +5 MSk`, `Sure Footing +5 MDef`, `Short Sighted`, `Clumsy`) automatically flow through the new stat formulas, and special traits (`Cocky`, `Paranoid`, `Quick`, `Asthmatic`) are reviewed for clean balance.
  - Update `scripts/ui/global/data_helper.nut`, `tooltip_events.nut`, `character_screen_stats_module.js`, and Hardened's `HD_addPropertyBreakdown` so the Character Screen & Hire Screen tooltips clearly explain the new stat roles and show each brother's exact **Damage Bonus %, Token Pierce %, Defense Meter/turn, and Debuff Res %**.

---

## 5. Weapon, Shield, Consumable & Weapon Skill Overhaul

Every weapon class (Vanilla + Reforged + Hardened additions) gets a distinct **Token Identity** across four tactical roles: **Generators**, **Consumers/Payoffs**, **Strippers**, and **Controllers**.

### 5.1 Melee Weapon Classes

| Weapon Class | Token Identity | Key Skill Overhauls (Vanilla + Reforged + Hardened) |
|---|---|---|
| **Swords** *(1H, 2H, Fencing, Estoc, Longsword, Kriegsmesser, Zweihander)* | **Tempo, `Riposte`, `Dodge`, `Combo` Consumers** | • `Slash` / `Sword Thrust`: reliable baseline; on `Combo`, grants self `1x Dodge` (or `1x Riposte`).<br>• `Riposte`: grants **`2x Riposte`** tokens (triggers on hit or miss).<br>• `Lunge`: consumes self `Speed` or `Dodge` for `+40%` dmg; grants `1x Dodge` on kill.<br>• `Gash` (Shamshir): applies `Vulnerable` + Bleed.<br>• `Overhead Strike`: applies `Combo` (or consumes `Combo` for `+30%` dmg).<br>• `Split` / `Swing`: AoE token-strippers; `Split` applies `Vulnerable` to primary tile. |
| **Axes** *(1H, 2H, Battle Axe, Longaxe, Bardiche, Poleaxe)* | **`Block` Shredders & `Strength` Execution** | • `Chop` / `Hew`: strips **2 `Block`** tokens in one hit (ignores first `Block` mitigation).<br>• `Split Man`: deals primary + secondary hit; **breaks `Block`/`Block+`** on primary hit so secondary hits unmitigated!<br>• `Round Swing`: 6-tile AoE token stripper; grants `1x Strength` if ≥3 targets hit.<br>• `Split Shield`: strips **ALL `Block`/`Block+`** tokens + damages shield + applies `Vulnerable` (and `Daze` with Mastery).<br>• `Bearded Blade`: strips `Riposte` & `Strength` + Disarms/applies `Weak`. |
| **Maces** *(1H, 2H, Polemace, Skull Crusher)* | **`Daze`, `Stun` & `Weak` Control** | • `Bash` / `Cudgel` / `Crumble`: applies **`Daze`** + **`Weak`** (remember: 2nd `Daze` escalates to `Stun`!).<br>• `Knock Out` / `Strike Down` / `Knock Over`: consumes `Combo` or `Daze` for **guaranteed `Stun`** (bypasses normal res); otherwise applies `Daze` + `Weak`. |
| **Hammers** *(1H, 2H, Polehammer, Halberd)* | **Armor Destruction & `Block` → `Vulnerable` Conversion** | • `Hammer` / `Batter`: armor damage ignores `Block`; applies `Vulnerable` if target's armor is below 50%.<br>• `Crush Armor` / `Demolish Armor`: **converts enemy `Block` / `Block+` directly into `Vulnerable`!**<br>• `Smite` / `Shatter`: applies `Daze` + `Vulnerable` (AoE on `Shatter`).<br>• `Pummel`: low-AP setup skill applying `Combo` + `Daze`. |
| **Cleavers** *(1H, 2H, Whip, Great Khopesh, Voulge)* | **Bleed, `Combo` Payoff & `Vulnerable` Executes** | • `Cleave` / `Great Cleave` / `Voulge Cleave`: applies Bleed; if target has `Vulnerable`, inflicts **2x Bleed**.<br>• `Decapitate` / `Gouge`: consumes `Combo` or `Vulnerable` to gain **`Crit`** (or massive missing-HP execute multiplier).<br>• `Whip`: 3-tile low-damage **token-stripper** that applies `Blind` or `Weak` + Bleed.<br>• `Disarm`: strips `Strength`, `Crit`, and `Riposte` + applies `2x Weak` + Disarm. |
| **Flails** *(1H, 2H, 3-Headed Flail, Poleflail)* | **Anti-`Block` & Multi-Hit Token Strippers** | • `Flail` / `Poleflail`: **ignores `Block`/`Block+` generated by shields** (bypasses Shieldwall!).<br>• `Lash` / `Pole Lash`: guaranteed head hit; consumes `Combo` for `Crit` + `Daze`.<br>• `Cascade` / `Hail` (3-Headed Flail): 2–3 rapid hits, each stripping a separate `Dodge`/`Block` token!<br>• `Pound` / `Thresh`: ignores `Block`; `Thresh` strips tokens in 6-tile AoE. |
| **Daggers** *(1H, Qatal, Rondel)* | **`Combo` Assassins, `Stealth`, `Crit`, Cheap Strippers** | • `Stab`: 3 AP — premier low-cost `Dodge`/`Block` stripper; applies `Combo` if target has no defensive tokens.<br>• `Puncture`: ignores armor **and** `Block`/`Block+` (still affected by `Dodge`).<br>• `Deathblow` (Qatal): consumes `Combo` (or triggers vs `Daze`/`Stun`/`Immobilize`) for **guaranteed `Crit`**! |
| **Spears** *(1H, 2H, Spetum, Swordstaff, Pikes)* | **Zone Control, `Immobilize`, Reach `Block`** | • `Thrust` / `Prong`: grants self **`1x Block`** if attacking with Reach Advantage (or applies `Immobilize` on `Combo`).<br>• `Spearwall`: reactive stance — moving adjacent triggers deterministic hit + **`Immobilize`** + knockback (strips enemy `Speed`). |
| **Polearms** *(Billhook, Pike, Warscythe, Swordlance, Halberd)* | **Safe `Combo` Setup & Formation Disruption** | • `Impale` / `Strike` / `Rupture`: applies **`Combo`** safely from 2 tiles.<br>• `Hook` / `Repel`: pulls/pushes + **strips `Guarded` & `Riposte`** + applies `Vulnerable` (Hook) or `Immobilize` (Repel).<br>• `Reap`: 3-tile AoE applying `Combo` and stripping `Dodge`/`Block`. |

### 5.2 Ranged Weapons, Shields & Consumables

| Category | Token Identity | Key Skill Overhauls |
|---|---|---|
| **Bows** | **`Crit`, `Combo`, `Blind` Snipers** | • `Quick Shot`: 4 AP ranged `Dodge` stripper; applies `Combo` if unblocked.<br>• `Aimed Shot`: ignores Cover `Block` and `Dodge`; consumes `Combo` for **`Crit`**.<br>• `Arrow to the Knee`: applies **`2x Immobilize`** + `Vulnerable`. |
| **Crossbows & Firearms** | **`Block`-Piercing & AoE Debuffs** | • `Shoot Bolt`: ignores `Block` (downgrades `Block+` to `Block`); `Take Aim` grants **`Strength`** + **`Crit`** (or ignores `Dodge`).<br>• `Shoot Stake`: knocks back + strips `Guarded` + applies `Immobilize`.<br>• `Fire Handgonne`: cone AoE stripping `Dodge`/`Block` and applying **`Blind`** + **`Vulnerable`** (or `Daze` with Mastery).<br>• Reloading keeps Hardened's `Reload Disorientation` as self-`Vulnerable` (1 stack) instead of `-50%` RDef! |
| **Throwing & Slings** | **Hybrid Strippers & Debuff Support** | • `Javelins`: consume `Combo` for `+30%` damage & ignore `Block`.<br>• `Throwing Axes`: strip `2x Block` + shield damage.<br>• `Sling`: applies **`Daze`** + **`Blind`** at range.<br>• `Bolas`: applies `2x Immobilize` + `Weak`. |
| **Shields** | **`Block+`, `Guarded`, `Taunt` Engines** | • Equipped Shield channels the actor's **MDef Meter** into `Block` tokens and grants **+1 `Block` at combat start** (Heater/Tower/Heavy: `+1 Block+`).<br>• `Shieldwall`: grants **`2x Block+`** (plus `+1 Block` per adjacent shieldwall ally via Phalanx).<br>• `Cover Ally`: grants **`2x Guarded`** to adjacent ally (redirects single-target hits to shieldbearer).<br>• `Knock Back` / `Shield Bash`: strips `Riposte`/`Guarded`, pushes back, applies `Daze`. |
| **Consumables & Utility** | **Tactical Token Swings** | • `Smoke Bomb`: grants `Stealth` + `1x Dodge` to units inside.<br>• `Flash Pot / Daze Bomb`: AoE `Blind` + `Daze`.<br>• `Throw Net`: `2x Immobilize` + strips all `Dodge`/`Dodge+`.<br>• `Recover`: recovers 50% Stamina AND cleanses `Weak`, `Blind`, and `Winded`. |

---

## 6. Perk & Dynamic Perk Tree Overhaul

Reforged + Hardened use `mod_dynamic_perks` with ~150+ perks grouped into **Armor**, **Fighting Style**, **Weapon**, **Shared**, **Exclusive**, and **Special** perk groups. We will systematically overhaul every perk group (keeping the DynamicPerks tree structure intact so backgrounds, traits, and Hardened's Training Hall keep working seamlessly!).

### 6.1 Armor Perk Groups (`pgc.rf_armor`)
- **Light Armor (`pg.rf_light_armor`) — The `Dodge` / `Speed` Tree:**
  - `Bags and Belts`: unchanged utility + free consumable use once/battle (optional).
  - `Relentless`: Wait no longer applies Initiative penalty; start combat with **`1x Speed`**; immune to `Daze` while holding `Dodge`.
  - `Dodge`: Adds **`+25%` of current Initiative** to your **Defense Meter** every turn (generating `Dodge` tokens rapidly while wearing Light armor); empty adjacent tiles boost meter gain.
  - `Nimble`: Converts all passively generated `Dodge` tokens into **`Dodge+`** (and retains reduced HP damage vs unblocked hits based on light Weight).
- **Medium Armor (`pg.rf_medium_armor`) — The Hybrid & Anti-Debuff Tree:**
  - `Skirmisher`: Moving ≥2 tiles grants **`1x Dodge`** (1/turn).
  - `Flexible` (`Poise`): Grants **`+25%` Debuff & Stun Resistance**; first negative token applied each round is negated and converted into **`1x Block`**.
- **Heavy Armor (`pg.rf_heavy_armor`) — The `Block+` & Immovable Wall Tree:**
  - `Brawny`: reduces armor Weight (Stamina cost); grants `+10` Defense Meter/turn.
  - `Bulwark`: ending turn without moving grants **`1x Block+`** and `Immobilize`/knockback immunity.
  - `Battle Forged`: converts passively generated `Block` tokens into **`Block+`** when total armor ≥ 350 (and reduces armor damage taken even when unblocked).
  - `Man of Steel` (Special): prevents enemy `Crit` and `Vulnerable` from increasing armor-penetration damage.

### 6.2 Fighting Style Perk Groups (`pgc.rf_fighting_style`)
- **Shield (`pg.rf_shield`):**
  - `One with the Shield`: combat start grants **`+1 Block+`**; `Block` tokens also reduce Bleed/DoT tick by 50% while active.
  - `Exploit Opening`: whenever an enemy's attack is reduced by your `Block`/`Block+`, apply **`Combo`** to that attacker!
  - `Phalanx`: `Shieldwall` grants `+1 Block` to adjacent allies and `+1` extra stack to self.
  - `Shield Expert`: unlocks `Cover Ally` (`2x Guarded`), prevents shield `Block` from being ignored by Flails/Axes (reduces 2-strip to 1-strip), refunds Fatigue when `Block` triggers.
  - `Line Breaker`: active move-and-shove that strips `Block`/`Guarded` and applies `Daze` in front arc.
  - `Rebuke`: whenever your `Block` or `Block+` is consumed by an adjacent melee attack, gain **`1x Riposte`** (or immediately counterattack 1/round).
- **Power (`pg.rf_power`):**
  - `Colossus`: `+15 HP` (Hardened) + `+10%` Debuff Res.
  - `Vigorous Assault`: moving ≥2 tiles before attacking grants **`1x Strength`**.
  - `Rotation`: swapping positions grants the swapped ally **`1x Block`** (or `1x Guarded`).
  - `Sweeping Strikes`: AoE attacks do not lose damage on secondary targets and strip +1 extra defensive token per target.
  - `Death Dealer`: consuming `Strength` or `Crit` also applies **`Vulnerable`** (if target survives).
  - `Formidable Approach`: first melee attack each round gains **`1x Strength`** and applies **`Daze`** if target has lower Reach.
- **Swift (`pg.rf_swift`):**
  - `Fast Adaption`: whenever your attack is `Dodge`d, `Blind`-missed, or `Block`ed, gain **`1x Strength`** (and next attack ignores `Dodge`).
  - `Elusive`: `-1` movement AP cost; moving ≥2 tiles cleanses `Immobilize` and grants **`1x Dodge`**.
  - `Parry`: with 1H melee + empty offhand, converts 50% of RDef into MDef Meter and grants **`1x Riposte`** at end of turn if you attacked.
  - `Offhand Training`: nets/tools/offhand utilities cost `-1 AP` and apply **`Combo`** in addition to their effect.
  - `Double Strike`: after landing a melee hit, next melee attack this turn gains **`1x Strength`** (or extra free 50%-dmg strike that strips tokens!).
  - `Duelist`: 1H melee (empty offhand) attacks **ignore `Block`** (downgrade `Block+` → `Block`) and gain `+25%` armor penetration.
- **Ranged (`pg.rf_ranged`):**
  - `Scout`: `+1` Vision; start combat with **`1x Stealth`** + **`1x Speed`**.
  - `Entrenched`: staying stationary grants **`1x Block`** and **`1x Strength`** at turn start.
  - `Hybridization`: free swap between melee/ranged (1/turn); swapping grants **`1x Speed`** or **`1x Dodge`**.
  - `Bullseye`: ranged attacks completely **ignore Cover `Block`** and ignore 1 `Dodge` stack.
  - `Nailed It`: ranged hits vs `Combo` targets apply **`Immobilize`** + **`Vulnerable`**.
  - `Marksmanship`: every 2nd ranged hit grants **`1x Crit`**!

### 6.3 Weapon Perk Groups (`pgc.rf_weapon` — 12 Groups × 3 Perks)
Every Weapon Mastery (T4) retains `-20%` weapon skill Fatigue (Hardened) + deepens that weapon's signature token loop, while its T1–T3 and T5–T7 perks build a full combo engine:
- **Axe (`Dismantle`, `Axe Mastery`, `Dismemberment`):** `Dismantle` converts stripped `Block` into `Vulnerable`; `Dismemberment` grants `Crit` vs unarmored/`Vulnerable` targets.
- **Bow (`Target Practice`, `Bow Mastery`, `Trick Shooter`):** `Target Practice` builds `Crit` stacks on consecutive hits; `Trick Shooter` bounces `Combo`/`Blind` to adjacent enemies.
- **Cleaver (`Sanguinary`, `Cleaver Mastery`, `Mauler`):** `Sanguinary` applies `Vulnerable` on bleed kills; `Mauler` boosts damage per Bleed stack and consumes `Combo` for triple Bleed.
- **Crossbow (`Ready to Go`, `Crossbow Mastery`, `Iron Sights`):** `Ready to Go` starts loaded with `1x Strength`; `Iron Sights` grants `Crit` when shooting from stationary tile.
- **Dagger (`Between the Ribs`, `Dagger Mastery`, `Hit and Run`):** `Between the Ribs` applies `Combo` on `Stab` and grants `+30%` vs `Combo`; `Hit and Run` grants `Stealth`/`Dodge` after dashing back.
- **Flail (`Whirling Death`, `Flail Mastery`, `Flail Spinner`):** `Whirling Death` gains `1x Dodge` per unique enemy hit; `Flail Spinner` adds an extra token-stripping hit on `Combo`.
- **Hammer (`Full Force`, `Hammer Mastery`, `Breakthrough`):** `Full Force` spends remaining AP to gain `Strength`/`Crit`; `Breakthrough` spreads `Vulnerable` & `Daze` to adjacent enemies on armor break.
- **Mace (`Shockwave`, `Mace Mastery`, `Bone Breaker`):** `Shockwave` splashes `Daze` to adjacent tiles; `Bone Breaker` consumes `Stun`/`Daze` for `Crit` + severe injury.
- **Polearm (`Leverage`, `Polearm Mastery`, `Long Reach`):** `Leverage` applies `Weak` on Reach Advantage; `Long Reach` extends surround/`Combo` application to 2 tiles.
- **Spear (`Through the Gaps`, `Spear Mastery`, `Spear Flurry`):** `Through the Gaps` ignores `Block` with Reach Advantage; `Spear Flurry` makes 1st spear attack 0 Fat and applies `Immobilize` on `Combo`.
- **Sword (`Tempo`, `Sword Mastery`, `En Garde`):** `Tempo` grants `Speed` on hit; `Sword Mastery` applies `Daze` vs acted enemies; `En Garde` auto-grants `1x Riposte` at turn end if ≥15 Fat remains.
- **Throwing (`Toolbox`, `Throwing Mastery`, `Opportunist`):** `Toolbox` empowers bombs/nets (+1 stack); `Opportunist` triggers free throw when an ally applies `Combo` or `Stun`!

### 6.4 Shared, Exclusive & Special Perk Groups
All remaining Reforged + Hardened perks mapped cleanly to token rules (full perk-by-perk audit sheet maintained during Phase 4):
- **Key Shared Perks:**
  - `Adrenaline` → grants **`2x Speed`** (cancels `Daze`, guaranteed first turn next round).
  - `Indomitable` → grants **`2x Block+`** + Stun/Displacement immunity until next turn.
  - `Taunt` → applies **`2x Taunt`** + **`1x Block`** to self (and cancels enemy `Stealth` in 2 tiles).
  - `Overwhelm` → attacking an enemy who hasn't acted applies **`Weak`** (2nd hit applies **`Blind`**).
  - `Backstabber` → surrounding allies add `+10%` dmg/ally and apply **`Combo`** at ≥2 allies.
  - `Underdog` → immune to surround `Combo`/damage bonus; start turn with **`1x Block`** when adjacent to ≥3 enemies.
  - `Head Hunter` → every 2nd melee hit grants **`1x Crit`**.
  - `Executioner` (`Coup de Grace`) → gain **`1x Strength`** when targeting an injured or `Vulnerable` enemy (1/turn).
  - `Resilient` (`Hold Out`) → auto-cleanse 1 negative token at turn start; Stun immunity lasts 2 turns.
  - `Anticipation` → start combat with **`2x Dodge+`** vs ranged; regenerates `1x Dodge` whenever targeted by ranged from ≥4 tiles.
  - `Fearsome` → `Strength`/`Crit` hits inflict `-20%` Resolve penalty on morale checks + apply `Weak`.
  - `Berserk` / `Killing Frenzy` → kill grants `+4 AP` / **`2x Strength`** respectively.
  - `Lone Wolf` → when isolated (>3 tiles from allies), start each turn with **`1x Block`** and **`1x Strength`**.
  - `Warden` (Hardened) → automatically grants **`1x Guarded`** to adjacent wounded allies at turn end.
  - `Leadership` & `Tactician` (`Rally`, `Command`, `Onslaught`, `Hold Steady`, `Blitzkrieg`, `Inspiring Presence`) → **Team Token Engines**! (`Hold Steady` = AoE `Block+`; `Onslaught` = AoE `Strength`; `Blitzkrieg` = AoE `Speed`; `Rally` = AoE morale + cleanse `Weak`/`Blind`/`Daze`).
- **Key Exclusive Perks:**
  - `Knave` (`Cheap Trick`, `Pocket Sand`, `Ghostlike`) → `Blind` + `Stealth` + `Dodge+` disruption.
  - `Entertainer` (`Set Up`, `Copycat`) → `Set Up` Wait grants **`1x Crit`** + **`1x Strength`**!
  - `Swordmaster` (`Zweikampf`, `Precise`, `Versatile`) → `Zweikampf` grants `1x Riposte` + `1x Dodge` in 1v1; `Precise` **bypasses `Dodge` & `Dodge+`**!
  - `Wildling` (`Feral Rage`, `Savage Strength`) → berserker loop generating `Strength` + self-`Vulnerable` on hit.
  - `Soldier` (`Exude Confidence`, `Pattern Recognition`) → `Pattern Recognition` grants **`1x Dodge`** against any enemy that already attacked you this battle.
  - `Raider` (`Menacing`, `Bully`) → applies `Vulnerable`/`Weak` to wavering or isolated targets.

---

## 7. Enemy, Boss & Tactical AI Overhaul

### 7.1 Enemy Token Profiles (Hooking Hardened's 156 NPCs Cleanly)
Hardened overhauls nearly all 156 NPCs in `mod_hardened/hooks/entity/tactical/npcs/`. Rather than fragile per-file copy-pasting, we will hook `actor.onSpawned()` / `onInit()` using **Faction & Role Token Mixins** (with targeted overrides for elites and bosses):

- **Automatic Inheritance:** Because enemies use the exact same weapon skills, shields, stats, and perks as players, every Brigand, Noble Footman, Nomad, Orc, and Ancient Dead **automatically** gains the new MDef/RDef token meters, weapon token skills, shield `Block` starts, and overhauled perks!
- **Faction-Specific Identity & Racials:**
  - **Brigands & Nomads:** Nomads leverage `Pocket Sand` (`Blind`) & `Dodge`; Brigand Marksmen apply `Combo`; Leaders/Executioners hand out `Strength`/`Speed` and consume `Combo`.
  - **Noble & Southern Armies:** Shieldwall `Block+` + `Guarded` frontlines; Polearms paint `Combo`; Knights/Zweihanders/Assassins cash in `Combo` with `Crit`/`Strength`.
  - **Undead (Zombies, Ancient Dead, Geists, Necrosavants, Draugr):**
    - *Wiedergangers:* 0 `Dodge`, immune to `Weak`/`Daze` (or high Stun res), rely on resurrection + `Immobilize` grabs.
    - *Ancient Dead:* Formation `Block+` & `Guarded` walls; Commander auras (`Decanus`/`Centurion`/`Legatus`) distribute `Block`, `Strength`, and `Speed` tokens!
    - *Geists:* Start every turn with **`2x Dodge+`** (requiring multi-hit/whip/AoE/Precise stripping!) and scream applies `Weak`/`Blind` + morale check.
    - *Necrosavants:* Teleport grants **`1x Dodge+`** + **`1x Crit`**; dark siphon consumes `Combo`/`Vulnerable`.
  - **Greenskins (Goblins & Orcs):**
    - *Goblins:* High `Dodge` meters, `Stealth` ambushers, `Immobilize` nets/bolas, `Blind` poison, `Combo` marks for Wolfriders/Overseers.
    - *Orcs:* Charge applies `Daze` + gains `Strength`; Berserkers gain `Strength` + self-`Vulnerable` when hurt; Warriors start with `Block+` and shove through `Guarded`.
  - **Beasts & Legendary Bosses:**
    - *Direwolves / Hyenas:* `Speed` + pack `Combo` (2nd bite vs `Combo` gains `Crit`).
    - *Unholds / Lindwurms:* Regenerate `1x Block` per turn; require 2x `Daze` or `Combo` to `Stun` (Lindwurm Head & Tail remain decoupled per Hardened, with Tail applying `Vulnerable`/`Daze` for Head's `Strength` bite!).
    - *Schrats:* Start every turn with **`3x Block+`** — forcing Axes/Hammers/Flails to strip/shred their bark `Block+`!
    - *Hexen / Alps / Kraken / Monolith / Ijirok:* Dedicated Phase-5 boss scripts adapting `Hex`, `Sleep`, `Spirit Walk`, and `Tentacle Grab` (`Immobilize` + `Vulnerable`) into clean token mechanics.

### 7.2 Tactical AI Overhaul (`mod_tokenized/hooks/ai/tactical/`)
Vanilla BB's AI (`behavior.queryTargetValue`) calls `skill.getExpectedDamage(_target)` and `skill.getHitchance(_target)`, which run `onAnySkillUsed` and `onBeingAttacked`.

1. **Free Automatic AI Awareness:** By applying token damage & evade multipliers cleanly inside `onAnySkillUsed` / `onBeingAttacked` (non-destructively), the AI **automatically** sees:
   - `Block` / `Block+` making a target low-value for heavy single hits.
   - `Vulnerable` / `Strength` / `Crit` creating high-value kill opportunities.
   - `Dodge` / `Dodge+` / `Blind` lowering expected hit value.
2. **Explicit AI Extensions Required:**
   - **`Taunt`, `Guarded`, and `Stealth` Enforcement:** Hook `behavior.queryBestMeleeTarget` / `queryBestRangedTarget` / `onVerifyTarget` so AI strictly skips `Stealth` targets (for single-target skills), prioritizes `Taunt` holders (`ForcedOpponent`), and evaluates the **guardian's** defensive tokens/value when scoring an attack against a `Guarded` target.
   - **Token-Stripping & Sequencing Heuristic:** Add a scoring bonus in `ai_attack_default` / `ai_attack_splitshield` / `ai_attack_reap` so cheap/multi-hit/AoE/Block-shredding skills score higher against `Block+` / `Dodge+` targets, while `Strength` / `Crit` / `Combo`-consumer skills score much higher when attacking un-blocked or `Combo`-marked targets!
   - **Token Utility & Buff Behaviors:** Hook `ai_defend_shieldwall`, `ai_defend_riposte`, `ai_defend_spearwall`, `hd_ai_defend_stance`, and Officer/Leader AI to score `Block+`, `Guarded`, `Riposte`, `Strength`, and `Daze`/`Stun` intelligently (e.g., prioritizing `Daze`/`Weak` against player bros holding `Strength`/`Crit` who haven't acted yet).

---

## 8. Tactical UI, Visual Token Overlay & Tooltips

Visual readability is half of what makes Darkest Dungeon II's token system feel great.

### 8.1 On-Map DD2 Token Overlay (`mod_tokenized/ui/token_overlay.nut` + `ui/mods/mod_tokenized/tk_token_overlay.js`)
- **Why JS Overlay instead of Vanilla `setOverlayIcons`:** Vanilla C++ `setOverlayIcons` only draws tiny untinted brush icons (capped at 4 per row, no stack counts, requires `.brush` compilation). Reforged's `RF_HitchanceOverlay` already proved that a Squirrel-driven JS/CSS overlay synced via `orientation_overlay.update()` renders crisp, hoverable HTML/CSS elements anchored directly to every visible actor's bars at any camera zoom!
- **Design:**
  - Displays a horizontal strip of compact **color-coded DD2 token pills** anchored just above/below every actor's health/armor bars (Gold border = Positive, Blue = Negative, Grey = Combo, Purple = Stealth).
  - Each pill shows the **token icon** + **stack badge** (`2`, `3` when >1; `+` badge for `Block+`/`Dodge+`).
  - Also shows a sleek tiny **Guard/Dodge Meter pip bar** (or tooltip line) so players know exactly when an actor's next passive MDef/RDef token triggers.
  - Hovering any token pill opens a Nested Tooltip showing the token's effect, stack lifetimes (e.g., `2 turns, 3 turns`), and cancellation pairs.
  - Clicking/holding a keybind toggles hoverability vs click-through (reusing Reforged's interaction pattern).

### 8.2 Attack Preview, Floating Popups & Combat Log
- **Attack Preview (`skill.getHitFactors` + `RF_HitchanceOverlay`):**
  - Instead of raw `73%`, shows deterministic outcome + token delta: e.g., **`100% HIT | 48–48 dmg`** (or **`50% (Dodge)`**) plus explicit lines for:
    - Tokens consumed: `Consumes: Strength (+50%), Target Block (-50%), Target Combo -> STUN!`
    - Tokens applied: `Applies: Vulnerable (100%), Daze (85% vs 15% Res)`
- **Floating Overhead Text/Popups:** Brief colored floating labels on token events (`+Block+`, `-Dodge`, `Strength ↔ Weak CANCELLED!`, `CRIT!`, `GUARDED!`).
- **Turn Sequence Bar & Entity Tooltip:**
  - All tokens are standard `StatusEffect` skills with clean PNG `m.Icon` assets under `gfx/ui/skills/`, so they automatically appear in the active bro's Turn Sequence Bar, Reforged's unified Entity Tooltip, and Nested Tooltips (`+Token.Block`, etc.).
- **MSU Settings Panel:**
  - Toggle Token Overlay size/position/click-through.
  - Configurable gameplay toggles for playtesting (`Dodge/Blind Mode`, `Damage Spread Mode`, `Resistance Mode`, `Debug Token Spawner` keybind).

---

## 9. Phased Implementation Roadmap & Verification

Each phase produces a **working, testable build** in Battle Brothers so we can verify mechanics and feel early.

### Phase 0 — Mod Skeleton, Tooling & Test Harness
- Replace `scripts/main.nut` with `scripts/!mods_preload/mod_tokenized.nut` (Modern Hooks + MSU + `>mod_hardened` load buckets).
- Create `mod_tokenized/load.nut`, MSU settings scaffold, NestedTooltips namespace, and updated `.github/workflows/zip_mod.yml`.
- Add a lightweight **in-game Debug / Combat Simulator helper** (MSU debug hotkeys to grant/clear tokens on hovered actor and dump token/combat logs) for rapid verification.
- **Verify:** Game boots cleanly with Reforged + Hardened + `mod_tokenized` enabled; zero Squirrel log errors; MSU settings page appears.

### Phase 1 — Core Token Engine, Combat Pipeline & Visual Overlay
- Implement `tk_token_abstract.nut`, `tk_token_manager.nut`, and all 18 token classes with FIFO lifetimes, stacking caps, cancellation matrix, and `Daze + Daze → Stun` escalation.
- Hook `skill.nut` (`getHitchance`, `attackEntity`, `onScheduledTargetHit`, `getExpectedDamage`, `getHitFactors`) and `actor.nut` (`onDamageReceived`, `onMissed`, `onInit`) for the deterministic combat resolution pipeline (100% base hit, `Guarded`, `Blind`/`Dodge`, `Crit`/`Strength`/`Weak`, `Block`/`Block+`/`Vulnerable`, `Combo`, `Riposte`).
- Build the JS/CSS **Token Overlay** (`token_overlay.nut` + `tk_token_overlay.js` + `.css`) and placeholder/initial PNG icon set.
- **Verify:** Run tactical test skirmishes granting every token via debug hotkeys; verify cancellations, AoE vs multi-hit consumption, `Guarded` redirects, `Riposte` on hit & miss, `Daze → Stun` escalation, overlay zoom tracking, and save/load stability mid-battle.

### Phase 2 — Stat, Reach & Character Screen Overhaul
- Implement new formulas for `MeleeSkill`, `RangedSkill`, `MeleeDefense` (Defense Meter), `RangedDefense`, `Resolve` (Debuff/Stun Res), `Initiative`, `Reach`, Surround, Elevation, and Crowded.
- Hook `data_helper.nut`, `tooltip_events.nut`, `character_screen_stats_module.js`, and Hardened's `HD_addPropertyBreakdown` to display repurposed stat tooltips and Defense Meter progress cleanly.
- **Verify:** Level up a bro from Level 1→11, inspect Character/Hire/Tactical tooltips, confirm MDef/RDef meters grant `Block`/`Dodge` on exact predicted turns, confirm Reach Advantage & Surround behave deterministically.

### Phase 3 — Weapon, Shield, Consumable & Weapon Skill Overhaul
- Systematically hook all 14 weapon categories (including Reforged/Hardened custom weapons), shields (`Shieldwall`, `Cover Ally`, `Knock Back`), and tactical consumables (`Net`, `Smoke`, `Flash/Daze Bomb`, `Recover`).
- Update every skill's tooltip (including Nested Tooltip links to token definitions) and `Combo` payoff hooks.
- **Verify:** Test one representative weapon of every single class + shields + consumables in combat; verify `Combo` setup→payoff chains, Flail shield-bypass, Axe `Block` shredding, Hammer `Block → Vulnerable` conversion, and 3-Headed Flail token stripping.

### Phase 4 — Perk & Dynamic Perk Tree Overhaul
- Overhaul Armor (3), Fighting Style (4), Weapon (12), Shared (8), Exclusive (11+), and Special perk groups via `mod_tokenized/hooks/skills/perks/` and `hooks_afterhooks/`.
- Update Unified Perk Descriptions (`mod_upd`) and Nested Tooltips for every modified perk so no stale vanilla/Reforged/Hardened hit-chance wording remains.
- **Verify:** Audit all perk groups in Character Screen & Hire Screen; test key build archetypes (Heavy `Block+` Tank, Light `Dodge+` Nimble Duelist, Mace/Dagger `Combo` Assassin, Bannerman/Tactician Token Support, Bow/Crossbow `Crit` Sniper).

### Phase 5 — Enemy, Boss & Tactical AI Overhaul
- Implement Faction & Role Token Mixins for Brigands, Nomads, Noble/Southern Armies, Undead/Draugr, Greenskins, and Beasts, plus bespoke boss token mechanics (Schrats, Lindwurms, Unholds, Geists, Hexen, Ijirok, Monolith).
- Implement AI extensions (`Taunt`/`Guarded`/`Stealth` compliance, token-stripping skill priority, defensive/buff AI scoring).
- **Verify:** Playtest skirmishes against every major enemy faction; inspect AI logs to verify enemies obey `Taunt`, respect `Stealth`, strip `Block+`/`Dodge+` appropriately, and capitalize on `Combo`.

### Phase 6 — Balance Pass, Icon Polish & Edge Cases
- Replace placeholder token icons with final crisp DD2-inspired high-contrast icons.
- Audit edge cases: injuries, morale curves, Arena, caravans/allied factions, undead fatigue/resurrection, savegame compatibility, and performance with 30+ actors on screen (overlay throttling).
- Tune numbers across Early / Mid / Late campaign stages.

---

## 10. Open Design Decisions (For Review)

Please edit your preferred option(s) below (or write your own rules!) before we begin implementation:

This section has been edited with my preferences (deleting options i don't like)!

### `[DECISION 1]` `Dodge` / `Dodge+` / `Blind` — Faithful DD2 % vs 100% Deterministic
- **Option A (Faithful DD2 — Current Default):** Base attacks = **100% hit**. `Dodge` = 50% miss, `Dodge+` = 75% miss, `Blind` = 50% miss. *(Deterministic baseline + you can always strip `Dodge` with cheap/AoE/multi-hit attacks before committing big hits, just like DD2.)*

### `[DECISION 2]` Weapon Damage Spread (Min–Max Rolls)
- **Option A (Fully Deterministic — Current Default):** Attacks deal fixed average damage `round((Min + Max) / 2)`; `Crit` deals `Max * 1.5`.  Make sure it is clear when an attack will kill an enemy in the UI.  

### `[DECISION 3]` Headshots, Helmets & `Crit` Tokens
Battle Brothers has 143 helmets in Hardened; if random 25% headshots are removed, helmets still need clear tactical value:
- **Option A (Deterministic Head-Hit Triggers — Current Default):** Standard attacks hit Body by default. Head hits occur deterministically via: (1) **`Crit` tokens**, (2) **head-targeting skills** (`Lash`, `Behead`, `Aimed Shot`), (3) **High-ground advantage**, or (4) **Flails/Overhead strikes**. Additionally, wearing a Helmet contributes to **Stun/Daze Resistance** and **Head-Crit Mitigation** (and `Battle Forged` uses Head + Body armor).

### `[DECISION 4]` Negative Token Resistance — DD2 Percentage vs Deterministic
- **Option A (DD2-Faithful % — Current Default):** Negative tokens (`Weak`, `Vulnerable`, `Blind`, `Daze`, `Stun`, `Immobilize`, `Taunt`) roll against `100% - (TargetRes - AttackerPierce)`, where `TargetRes` scales from Resolve/Perks/Boss status, `Crit` adds `+20%` pierce, and **`Combo` guarantees 100% application**.

### `[DECISION 5]` `Block` / `Block+` vs `Vulnerable` Interaction
- **Option A (Cancel on Application — Current Default):** Applying `Vulnerable` cancels `Block` 1-for-1 (and downgrades `Block+` → `Block`). Keeps the battlefield UI cleaner and rewards reactive counter-play.

### `[DECISION 6]` Passive MDef / RDef Token Generation Model
- **Option A (Deterministic Charge Meter — Current Default):** Every point of MDef adds to a visible Guard/Dodge Meter each turn (`100` = +1 `Block` or `Dodge` token; starts battle pre-charged at `MDef * 2`). Smooth scaling where every single +1 MDef level-up matters!

### `[DECISION 7]` Initial Implementation Scope (Full vs Vertical Slice First)
- **Option A (Vertical Slice First — Recommended):** Complete Phases 0–2 + a playable vertical slice of Phase 3–5 (all core weapons, Armor/Fighting Style perks, and Brigand/Noble/Undead factions) so we can playtest the core feel and tune `[DECISION 1–6]` before rolling out all 150+ perks and 156 NPCs.
