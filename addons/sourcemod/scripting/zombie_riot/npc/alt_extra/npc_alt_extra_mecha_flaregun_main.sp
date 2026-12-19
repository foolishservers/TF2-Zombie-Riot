#pragma semicolon 1
#pragma newdecls required

static const char g_DeathSounds[][] = {
	"vo/mvm/norm/pyro_mvm_paincrticialdeath01.mp3",
	"vo/mvm/norm/pyro_mvm_paincrticialdeath02.mp3",
	"vo/mvm/norm/pyro_mvm_paincrticialdeath03.mp3",
};

static const char g_HurtSounds[][] = {
	"vo/mvm/norm/pyro_mvm_painsharp01.mp3",
	"vo/mvm/norm/pyro_mvm_painsharp02.mp3",
	"vo/mvm/norm/pyro_mvm_painsharp03.mp3",
	"vo/mvm/norm/pyro_mvm_painsharp04.mp3",
	"vo/mvm/norm/pyro_mvm_painsharp05.mp3",
};

static const char g_IdleAlertedSounds[][] = {
	"vo/mvm/norm/taunts/pyro_mvm_taunts01.mp3",
	"vo/mvm/norm/taunts/pyro_mvm_taunts02.mp3",
	"vo/mvm/norm/taunts/pyro_mvm_taunts03.mp3",
};

static const char g_RangedAttackSounds[] = "weapons/flaregun_shoot.wav";

void AltExtra_Mecha_Flaregun_Main_OnMapStart() {
	NPCData data;
	strcopy(data.Name, sizeof(data.Name), "Mecha Flaregun Main");
	strcopy(data.Plugin, sizeof(data.Plugin), "npc_alt_extra_mecha_flaregun_main");
	strcopy(data.Icon, sizeof(data.Icon), "pyro_flare");
	data.IconCustom = false;
	data.Flags = 0;			
	data.Category = Type_Alt;
	data.Precache = ClotPrecache;
	data.Func = ClotSummon;
	NPC_Add(data);
}

static void ClotPrecache() {
	PrecacheSoundArray(g_DeathSounds);
	PrecacheSoundArray(g_HurtSounds);
	PrecacheSoundArray(g_IdleAlertedSounds);
	PrecacheSound(g_RangedAttackSounds);
	PrecacheScriptSound("TFPlayer.FlareImpact");
	PrecacheScriptSound("TFPlayer.CritPain");
	
	PrecacheModel("models/bots/pyro/bot_pyro.mdl");
}

static any ClotSummon(int client, float vecPos[3], float vecAng[3], int ally) {
	return AltExtra_Mecha_Flaregun_Main(vecPos, vecAng, ally);
}

methodmap AltExtra_Mecha_Flaregun_Main < AltExtra_Base {
	public void PlayIdleAlertSound() {
		if(this.m_flNextIdleSound > GetGameTime(this.index))
			return;
		
		this.m_flNextIdleSound = GetGameTime(this.index) + GetRandomFloat(12.0, 24.0);
		
		EmitSoundToAll(g_IdleAlertedSounds[GetRandomInt(0, sizeof(g_IdleAlertedSounds) - 1)], this.index, SNDCHAN_VOICE, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME, 80);
	}
	
	public void PlayHurtSound() {
		EmitSoundToAll(g_HurtSounds[GetRandomInt(0, sizeof(g_HurtSounds) - 1)], this.index, SNDCHAN_VOICE, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME, 80);
	}
	
	public void PlayDeathSound() {
		EmitSoundToAll(g_DeathSounds[GetRandomInt(0, sizeof(g_DeathSounds) - 1)], this.index, SNDCHAN_VOICE, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME, 80);
	}
	
	public void PlayRangedSound() {
		EmitSoundToAll(g_RangedAttackSounds, this.index, SNDCHAN_AUTO, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME, 80);
	}
	
	public bool AdjustWalkCycle(int walkCycle) {
		if (this.m_iChanged_WalkCycle == walkCycle)
			return false;
		
		bool bWasBackWalking = this.m_bAllowBackWalking;
		this.m_iChanged_WalkCycle = walkCycle;
		
		switch (walkCycle) {
			case 0: {
				this.SetActivity("ACT_MP_RUN_ITEM1");
				this.m_bisWalking = true;
				this.SetBackWalking(false);
				this.m_flSpeed = 240.0;
				this.StartPathing();
			}
			case 1: {
				this.SetActivity("ACT_MP_STAND_ITEM1");
				this.m_bisWalking = false;
				this.SetBackWalking(false);
				this.m_flSpeed = 0.0;
				this.StopPathing();
			}
			case 2: {
				this.SetActivity("ACT_MP_RUN_ITEM1");
				this.m_bisWalking = true;
				this.SetBackWalking(true);
				this.m_flSpeed = 240.0;
				this.StartPathing();
			}
		}
		
		if (bWasBackWalking != this.m_bAllowBackWalking) {
			if (this.GetPathFollower().IsValid()) {
				this.GetPathFollower().Invalidate();
			}
			return true;
		}
		
		return false;
	}
	
	public AltExtra_Mecha_Flaregun_Main(float vecPos[3], float vecAng[3], int team) {
		AltExtra_Mecha_Flaregun_Main npc = view_as<AltExtra_Mecha_Flaregun_Main>(CClotBody(vecPos, vecAng, "models/bots/pyro/bot_pyro.mdl", "1.0", "2000", team, false, true));
		
		i_NpcWeight[npc.index] = 1;
		
		FormatEx(c_HeadPlaceAttachmentGibName[npc.index], sizeof(c_HeadPlaceAttachmentGibName[]), "head");
		
		npc.m_flNextRangedAttack = 0.0;
		
		npc.m_iBleedType = BLEEDTYPE_METAL;
		npc.m_iStepNoiseType = STEPSOUND_NORMAL;
		npc.m_iNpcStepVariation = STEPTYPE_ROBOT;
		
		npc.RegisterBody();
		
		func_NPCDeath[npc.index] = AltExtra_Mecha_Flaregun_Main_NPCDeath;
		func_NPCOnTakeDamage[npc.index] = Generic_OnTakeDamage;
		func_NPCThink[npc.index] = AltExtra_Mecha_Flaregun_Main_ClotThink;
		
		KillFeed_SetKillIcon(npc.index, "flaregun");
		
		npc.m_iState = 0;
		npc.m_flGetClosestTargetTime = 0.0;
		npc.m_iChanged_WalkCycle = -1;
		npc.AdjustWalkCycle(0);
		
		int skin = (team == TFTeam_Red) ? 0 : 1;
		SetEntProp(npc.index, Prop_Send, "m_nSkin", skin);
		
		npc.m_iWearable1 = npc.EquipItem("head", "models/weapons/c_models/c_flaregun_pyro/c_flaregun_pyro.mdl");
		
		SetEntProp(npc.m_iWearable1, Prop_Send, "m_nSkin", skin);
		
		return npc;
	}
}

static void AltExtra_Mecha_Flaregun_Main_NPCDeath(int entity) {
	AltExtra_Mecha_Flaregun_Main npc = view_as<AltExtra_Mecha_Flaregun_Main>(entity);
	if (!npc.m_bGib)
		npc.PlayDeathSound();
	
	npc.ResetBody();
	
	if (IsValidEntity(npc.m_iWearable1))
		RemoveEntity(npc.m_iWearable1);
}

static void AltExtra_Mecha_Flaregun_Main_ClotThink(int iNPC) {
	AltExtra_Mecha_Flaregun_Main npc = view_as<AltExtra_Mecha_Flaregun_Main>(iNPC);
	
	float gameTime = GetGameTime(npc.index);
	if (npc.m_flNextDelayTime > gameTime)
		return;
	
	npc.m_flNextDelayTime = gameTime + DEFAULT_UPDATE_DELAY_FLOAT;
	npc.Update();
	
	if (npc.m_flGetClosestTargetTime < gameTime) {
		npc.m_iTarget = GetClosestTarget(npc.index);
		npc.m_flGetClosestTargetTime = gameTime + GetRandomRetargetTime();
	}
	
	npc.HackMaxYawRate(false);
	npc.UpdateBody();
	npc.HackMaxYawRate(true);
	
	if (npc.m_blPlayHurtAnimation) {
		npc.AddGesture("ACT_MP_GESTURE_FLINCH_CHEST", false);
		npc.m_blPlayHurtAnimation = false;
		npc.PlayHurtSound();
	}
	
	if (npc.m_flNextThinkTime > gameTime)
		return;
	
	npc.m_flNextThinkTime = gameTime + 0.1;
	
	if (IsValidEnemy(npc.index, npc.m_iTarget)) {
		float vecTarget[3], vecMe[3];
		WorldSpaceCenter(npc.m_iTarget, vecTarget);
		WorldSpaceCenter(npc.index, vecMe);
		
		float flDistanceToTarget = GetVectorDistance(vecTarget, vecMe, true);
		bool bCanSeeTarget = npc.HasValidTargetInSight(gameTime);
		
		switch (AltExtra_Mecha_Flaregun_Main_SelfDefense(npc, gameTime, flDistanceToTarget, bCanSeeTarget)) {
			case 0: {
				bool bForceRepath = npc.AdjustWalkCycle(bCanSeeTarget ? 2 : 0);
				
				if (flDistanceToTarget < npc.GetLeadRadius()) {
					float vecPredictedPos[3];
					PredictSubjectPosition(npc, npc.m_iTarget, _, _, vecPredictedPos);
					npc.SetGoalVector(vecPredictedPos, bForceRepath);
				}
				else {
					npc.SetGoalEntity(npc.m_iTarget, bForceRepath);
				}
			}
			case 1: {
				npc.AdjustWalkCycle(1);
			}
		}
	}
	else {
		npc.AdjustWalkCycle(1);
		
		npc.m_flGetClosestTargetTime = 0.0;
		npc.m_iTarget = GetClosestTarget(npc.index);
	}
	
	npc.PlayIdleAlertSound();
}

static int AltExtra_Mecha_Flaregun_Main_SelfDefense(AltExtra_Mecha_Flaregun_Main npc, float gameTime, float distance, bool bCanSeeTarget) {
	if (bCanSeeTarget && distance < (NORMAL_ENEMY_MELEE_RANGE_FLOAT_SQUARED * 10.0)) {
		float vecStart[3], vecTarget[3];
		WorldSpaceCenter(npc.m_iTarget, vecTarget);
		GetAbsOrigin(npc.index, vecStart);
		vecStart[2] += 54.0;
		if (!CanFireProjectileAtTarget(npc.index, npc.m_iTarget, vecStart, vecTarget))
			return 0;
		
		if (gameTime > npc.m_flNextRangedAttack && npc.CanSeeTarget(npc.m_iTarget) && npc.IsTargetInFiringCone(npc.m_iTarget)) {
			npc.m_flNextRangedAttack = gameTime + 1.25;
			
			npc.AddGesture("ACT_MP_ATTACK_STAND_ITEM1");
			npc.PlayRangedSound();
			
			//npc.GetLocomotionInterface().FaceTowards(vecTarget);
			//npc.FaceTowards(vecTarget, 20000.0);
			
			int team = GetTeam(npc.index);
			
			int projectile = npc.FireParticleRocket(vecTarget, 20.0, 1100.0, 10.0, team == TFTeam_Red ? "flaregun_trail_red" : "flaregun_trail_blue", .hide_projectile = false);
			if (projectile > -1) {
				int particle = EntRefToEntIndex(i_WandParticle[projectile]);
				
				ApplyCustomModelToWandProjectile(projectile, "models/weapons/w_models/w_flaregun_shell.mdl", 1.0, "idle", 0.0, true);
				
				SetEntProp(projectile, Prop_Send, "m_nSkin", team == TFTeam_Red ? 0 : 1);
				
				CreateTimer(10.0, Timer_RemoveEntity, EntIndexToEntRef(projectile), TIMER_FLAG_NO_MAPCHANGE);
				CreateTimer(10.0, Timer_RemoveEntity, EntIndexToEntRef(particle), TIMER_FLAG_NO_MAPCHANGE);
				
				WandProjectile_ApplyFunctionToEntity(projectile, AltExtra_Mecha_Flaregun_Main_Projectile_StartTouch);
			}
		}
		
		return 1;
	}
	
	return 0;
	// return (distance < NORMAL_ENEMY_MELEE_RANGE_FLOAT_SQUARED * 10.0 && Can_I_See_Enemy_Only(npc.index, npc.m_iTarget)) ? 1 : 0;
}

static void AltExtra_Mecha_Flaregun_Main_Projectile_StartTouch(int entity, int target) {
	if (target > 0 && target < MAXENTITIES) {
		int owner = GetEntPropEnt(entity, Prop_Send, "m_hOwnerEntity");
		if (!IsValidEntity(owner))
			owner = 0;
		
		int inflictor = h_ArrowInflictorRef[entity];
		if (inflictor != -1)
			inflictor = EntRefToEntIndex(h_ArrowInflictorRef[entity]);

		if (inflictor == -1)
			inflictor = owner;
			
		float projectileLoc[3];
		GetEntPropVector(entity, Prop_Data, "m_vecAbsOrigin", projectileLoc);
		
		float DamageDeal = fl_rocket_particle_dmg[entity];
		if (ShouldNpcDealBonusDamage(target))
			DamageDeal *= h_BonusDmgToSpecialArrow[entity];
		
		if (IgniteFor[target] > 0) {
			DamageDeal *= 3.0;
			EmitGameSoundToAll("TFPlayer.CritPain", target, .origin = projectileLoc);
		}
		
		SDKHooks_TakeDamage(target, owner, inflictor, DamageDeal, DMG_BULLET|DMG_PREVENT_PHYSICS_FORCE, -1);
		
		// We don't wanna ignite on invuln target.
		if (!IsInvuln(target))
			NPC_Ignite(target, owner, 3.0, -1, 4.0);
		
		EmitGameSoundToAll("TFPlayer.FlareImpact", target, .origin = projectileLoc);
		
		int particle = EntRefToEntIndex(i_WandParticle[entity]);
		if (IsValidEntity(particle))
			RemoveEntity(particle);
	}
	else {
		int particle = EntRefToEntIndex(i_WandParticle[entity]);
		if (IsValidEntity(particle))
			RemoveEntity(particle);
	}
	
	RemoveEntity(entity);
}