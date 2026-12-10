// Add Tokenized properties to CharacterProperties (Early QueueBucket)
::Const.CharacterProperties.TK_DebuffResistance <- 0;
::Const.CharacterProperties.TK_StunResistance <- 0;
::Const.CharacterProperties.TK_TokenPierce <- 0;
::Const.CharacterProperties.TK_DefenseMeterBonus <- 0;
::Const.CharacterProperties.TK_IgnoreDodgeStacks <- 0;
::Const.CharacterProperties.TK_IgnoreBlockLevel <- 0;
::Const.CharacterProperties.TK_PreventRiposte <- false;
::Const.CharacterProperties.TK_ForceHeadHit <- false;
::Const.CharacterProperties.TK_CritDamageMultBonus <- 0.0;

// Move 1.5x critical multiplier off random headshots and onto the Crit token (Decision 3)
::Const.CharacterProperties.DamageAgainstMult = [1.0, 1.0];
