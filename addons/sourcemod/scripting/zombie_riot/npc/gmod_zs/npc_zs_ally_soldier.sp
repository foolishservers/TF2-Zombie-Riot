#pragma semicolon 1
#pragma newdecls required

static const char g_DeathSounds[][] = {
	"vo/soldier_paincrticialdeath01.mp3",
	"vo/soldier_paincrticialdeath02.mp3",
	"vo/soldier_paincrticialdeath03.mp3",
};

static const char g_HurtSounds[][] = {
	"vo/soldier_painsharp01.mp3",
	"vo/soldier_painsharp02.mp3",
	"vo/soldier_painsharp03.mp3",
	"vo/soldier_painsharp04.mp3",
	"vo/soldier_painsharp05.mp3",
	"vo/soldier_painsharp06.mp3",
	"vo/soldier_painsharp07.mp3",
	"vo/soldier_painsharp08.mp3",
};

static const char g_IdleSounds[][] = {
	"vo/taunts/soldier_taunts01.mp3",
	"vo/taunts/soldier_taunts09.mp3",
	"vo/taunts/soldier_taunts14.mp3",
};

static const char g_IdleAlertedSounds[][] = {
	"vo/taunts/soldier_taunts19.mp3",
	"vo/taunts/soldier_taunts20.mp3",
	"vo/taunts/soldier_taunts21.mp3",
	"vo/taunts/soldier_taunts18.mp3",
};

static const char g_RangeAttackSounds[] = "weapons/family_business_shoot.wav";
static const char g_SelfRevive[] = "mvm/mvm_bought_in.wav";
static const char g_HealSound[] = "items/smallmedkit1.wav";
static const char g_SpecialRangeAttackSounds[] = "mvm/giant_demoman/giant_demoman_grenade_shoot.wav";

void Allysoldier_OnMapStart_NPC()
{
	NPCData data;
	strcopy(data.Name, sizeof(data.Name), "ZS Kranz");
	strcopy(data.Plugin, sizeof(data.Plugin), "npc_zs_ally_soldier");
	strcopy(data.Icon, sizeof(data.Icon), "soldier");
	data.IconCustom = false;
	data.Flags = 0;
	data.Category = Type_GmodZS;
	data.Func = ClotSummon;
	data.Precache = ClotPrecache;
	NPC_Add(data);
}

static void ClotPrecache()
{
	PrecacheSoundArray(g_DeathSounds);
	PrecacheSoundArray(g_HurtSounds);
	PrecacheSoundArray(g_IdleSounds);
	PrecacheSoundArray(g_IdleAlertedSounds);
	PrecacheSound(g_RangeAttackSounds);
	PrecacheSound(g_SpecialRangeAttackSounds);
	PrecacheSound(g_SelfRevive);
	PrecacheSound(g_HealSound);
	PrecacheModel("models/player/soldier.mdl");
	PrecacheModel(LASERBEAM);
}

static any ClotSummon(int client, float vecPos[3], float vecAng[3], int team)
{
	return Allysoldier(vecPos, vecAng, team);
}

methodmap Allysoldier < CClotBody
{
	public void PlayIdleSound() {
		if(this.m_flNextIdleSound > GetGameTime(this.index))
			return;
		EmitSoundToAll(g_IdleSounds[GetRandomInt(0, sizeof(g_IdleSounds) - 1)], this.index, SNDCHAN_VOICE, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME, GetRandomInt(NORMAL_ZOMBIE_SOUNDLEVEL, 100));
		this.m_flNextIdleSound = GetGameTime(this.index) + GetRandomFloat(24.0, 48.0);
	}
	public void PlayIdleAlertSound() {
		if(this.m_flNextIdleSound > GetGameTime(this.index))
			return;
		EmitSoundToAll(g_IdleAlertedSounds[GetRandomInt(0, sizeof(g_IdleAlertedSounds) - 1)], this.index, SNDCHAN_VOICE, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME, GetRandomInt(NORMAL_ZOMBIE_SOUNDLEVEL, 100));
		this.m_flNextIdleSound = GetGameTime(this.index) + GetRandomFloat(12.0, 24.0);
	}
	public void PlayHurtSound() {
		if(this.m_flNextHurtSound > GetGameTime(this.index))
			return;
		this.m_flNextHurtSound = GetGameTime(this.index) + 0.4;
		EmitSoundToAll(g_HurtSounds[GetRandomInt(0, sizeof(g_HurtSounds) - 1)], this.index, SNDCHAN_VOICE, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME, GetRandomInt(NORMAL_ZOMBIE_SOUNDLEVEL, 100));
	}
	public void PlayDeathSound() {
		EmitSoundToAll(g_DeathSounds[GetRandomInt(0, sizeof(g_DeathSounds) - 1)], this.index, SNDCHAN_VOICE, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME, GetRandomInt(NORMAL_ZOMBIE_SOUNDLEVEL, 100));
	}
	public void PlayRangeSound() {
		EmitSoundToAll(g_RangeAttackSounds, this.index, SNDCHAN_STATIC, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME, 80);
	}
	public void PlayGrenadeSound() {
		EmitSoundToAll(g_SpecialRangeAttackSounds, this.index, SNDCHAN_AUTO, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME - 0.2);
	}
	public void PlaySelfRevive() {
		EmitSoundToAll(g_SelfRevive, this.index, SNDCHAN_STATIC, NORMAL_ZOMBIE_SOUNDLEVEL, _, 0.9, 60);
	}
	public void PlayHealSound() {
		EmitSoundToAll(g_HealSound, this.index, SNDCHAN_STATIC, NORMAL_ZOMBIE_SOUNDLEVEL, _, 0.9, 100);
	}
	
	property float m_flSelfRevival
	{
		public get()							{ return fl_AbilityOrAttack[this.index][0]; }
		public set(float TempValueForProperty) 	{ fl_AbilityOrAttack[this.index][0] = TempValueForProperty; }
	}
	property float m_flWasIdleState
	{
		public get()							{ return fl_AbilityOrAttack[this.index][1]; }
		public set(float TempValueForProperty) 	{ fl_AbilityOrAttack[this.index][1] = TempValueForProperty; }
	}
	property float m_flNextGroupHeal
	{
		public get()							{ return fl_AbilityOrAttack[this.index][2]; }
		public set(float TempValueForProperty) 	{ fl_AbilityOrAttack[this.index][2] = TempValueForProperty; }
	}
	property float m_flGetClosestTargetAllyTime
	{
		public get()							{ return fl_AbilityOrAttack[this.index][3]; }
		public set(float TempValueForProperty) 	{ fl_AbilityOrAttack[this.index][3] = TempValueForProperty; }
	}
	
	public Allysoldier(float vecPos[3], float vecAng[3], int ally)
	{
		Allysoldier npc = view_as<Allysoldier>(CClotBody(vecPos, vecAng, "models/player/soldier.mdl", "1.0", "2000", ally, false));
		
		i_NpcWeight[npc.index] = 1;
		
		FormatEx(c_HeadPlaceAttachmentGibName[npc.index], sizeof(c_HeadPlaceAttachmentGibName[]), "head");
		
		int iActivity = npc.LookupActivity("ACT_MP_RUN_SECONDARY");
		if(iActivity > 0) npc.StartActivity(iActivity);
		
		SetVariantInt(2);
		AcceptEntityInput(npc.index, "SetBodyGroup");
		
		npc.m_flNextMeleeAttack = 0.0;
		npc.m_flNextRangedAttack = 0.0;
		
		npc.m_iBleedType = BLEEDTYPE_NORMAL;
		npc.m_iStepNoiseType = STEPSOUND_NORMAL;	
		npc.m_iNpcStepVariation = STEPTYPE_NORMAL;

		func_NPCDeath[npc.index] = Allysoldier_NPCDeath;
		func_NPCOnTakeDamage[npc.index] = Allysoldier_OnTakeDamage;
		func_NPCThink[npc.index] = Allysoldier_ClotThink;		
		
		// IDLE
		npc.m_flSpeed = 330.0;
		npc.m_bScalesWithWaves = true;
		npc.m_flGetClosestTargetTime = 0.0;
		npc.StartPathing();
		
		npc.m_iMaxAmmo = 10;
		npc.m_iAmmo = 0;
		ApplyStatusEffect(npc.index, npc.index, "Ammo_TM Visualization", 9999.0);
		
		npc.m_iTeamGlow = TF2_CreateGlow(npc.index);
		npc.m_bTeamGlowDefault = false;
		SetVariantColor(view_as<int>({255, 0, 0, 0}));
		AcceptEntityInput(npc.m_iTeamGlow, "SetGlowColor");
		
		int skin = (ZR_Get_Modifier()==2 ? 1 : 0);
		SetEntProp(npc.index, Prop_Send, "m_nSkin", skin);
		
		npc.m_iWearable1 = npc.EquipItem("head", "models/workshop/weapons/c_models/c_russian_riot/c_russian_riot.mdl");
		SetVariantString("1.0");
		AcceptEntityInput(npc.m_iWearable1, "SetModelScale");
		
		npc.m_iWearable2 = npc.EquipItem("head", "models/workshop/player/items/all_class/xms2013_soviet_stache/xms2013_soviet_stache_soldier.mdl");
		npc.m_iWearable3 = npc.EquipItem("head", "models/weapons/c_models/c_buffpack/c_buffpack.mdl");
		npc.m_iWearable4 = npc.EquipItem("head", "models/weapons/c_models/c_buffbanner/c_buffbanner.mdl");
		npc.m_iWearable5 = npc.EquipItem("head", "models/workshop/player/items/soldier/spr17_flakcatcher/spr17_flakcatcher.mdl");
		npc.m_iWearable6 = npc.EquipItem("head", "models/workshop/player/items/all_class/fall17_jungle_ops/fall17_jungle_ops_soldier.mdl");
		SetEntProp(npc.m_iWearable2, Prop_Send, "m_nSkin", skin);
		SetEntProp(npc.m_iWearable3, Prop_Send, "m_nSkin", skin);
		SetEntProp(npc.m_iWearable4, Prop_Send, "m_nSkin", skin);
		
		SetEntPropFloat(npc.m_iWearable1, Prop_Send, "m_fadeMinDist", 0.0);
		SetEntPropFloat(npc.m_iWearable1, Prop_Send, "m_fadeMaxDist", 0.0);
		SetEntPropFloat(npc.m_iWearable2, Prop_Send, "m_fadeMinDist", 0.0);
		SetEntPropFloat(npc.m_iWearable2, Prop_Send, "m_fadeMaxDist", 0.0);
		SetEntPropFloat(npc.m_iWearable3, Prop_Send, "m_fadeMinDist", 0.0);
		SetEntPropFloat(npc.m_iWearable3, Prop_Send, "m_fadeMaxDist", 0.0);
		SetEntPropFloat(npc.m_iWearable4, Prop_Send, "m_fadeMinDist", 0.0);
		SetEntPropFloat(npc.m_iWearable4, Prop_Send, "m_fadeMaxDist", 0.0);
		SetEntPropFloat(npc.m_iWearable5, Prop_Send, "m_fadeMinDist", 0.0);
		SetEntPropFloat(npc.m_iWearable5, Prop_Send, "m_fadeMaxDist", 0.0);
		SetEntPropFloat(npc.m_iWearable6, Prop_Send, "m_fadeMinDist", 0.0);
		SetEntPropFloat(npc.m_iWearable6, Prop_Send, "m_fadeMaxDist", 0.0);
		
		b_ShowNpcHealthbar[npc.index] = true;
		
		return npc;
	}
}

static void Allysoldier_ClotThink(int iNPC)
{
	Allysoldier npc = view_as<Allysoldier>(iNPC);
	SetEntProp(npc.index, Prop_Send, "m_nBody", GetEntProp(npc.index, Prop_Send, "m_nBody"));
	
	float GameTime = GetGameTime(npc.index);

	// 다운(Stun/SelfRevive) 상태 처리
	if(npc.m_flWasIdleState > 0.0)
	{
		npc.StopPathing();
		if(npc.m_flSelfRevival > 0.0 && GameTime >= npc.m_flSelfRevival || (!CvarInfiniteCash.BoolValue && !Waves_Started() && Waves_InSetup()))
		{
			npc.PlaySelfRevive();
			ApplyStatusEffect(iNPC, iNPC, "UBERCHARGED", 1.0);
			SetDownedState_Allysoldier(iNPC, false);
		}
		return;
	}
	
	if(npc.m_flNextDelayTime > GameTime)
		return;
	npc.m_flNextDelayTime = GameTime + DEFAULT_UPDATE_DELAY_FLOAT;
	npc.Update();
	if(npc.m_blPlayHurtAnimation)
	{
		npc.m_blPlayHurtAnimation = false;
		npc.PlayHurtSound();
	}
	
	if(npc.m_flNextThinkTime > GameTime)
		return;
	npc.m_flNextThinkTime = GameTime + 0.1;

	// 1. 적 타겟 유효성 검사 및 탐색
	if(!IsValidEnemy(npc.index, npc.m_iTarget) || npc.m_flGetClosestTargetTime < GameTime)
	{
		npc.m_iTarget = GetClosestTarget(npc.index);
		npc.m_flGetClosestTargetTime = GameTime + 1.0;
	}

	// 2. 아군 타겟 유효성 검사 및 가장 가까운 아군 거리 계산
	if(!IsValidAlly(npc.index, npc.m_iTargetAlly) || npc.m_flGetClosestTargetAllyTime < GameTime)
	{
		npc.m_iTargetAlly = GetClosestAlly(npc.index);
		npc.m_flGetClosestTargetAllyTime = GameTime + GetRandomRetargetTime();
	}
	float flDistanceToTarget, VecSelfNpc[3];
	WorldSpaceCenter(npc.index, VecSelfNpc);
	
	if(IsValidAlly(npc.index, npc.m_iTargetAlly))
	{
		if(npc.m_flNextGroupHeal < GameTime)
		{
			npc.m_flNextGroupHeal = GameTime + 1.0;
			Allysoldier_ApplyBuffInLocation_Optimized(npc, VecSelfNpc);
		}
	
		float vecTarget[3]; WorldSpaceCenter(npc.m_iTargetAlly, vecTarget);
		flDistanceToTarget = GetVectorDistance(vecTarget, VecSelfNpc, true);
		bool ReAnim;
		switch((!Can_I_See_Ally(npc.index, npc.m_iTargetAlly) || flDistanceToTarget > (!npc.m_bisWalking ? 360000.0 : 14400.0)) ? 0 : 1)
		{
			case 0:
			{
				if(npc.m_iChanged_WalkCycle != 0)
				{
					npc.StartPathing();
					npc.m_bisWalking = true;
					npc.m_flSpeed = 340.0;
					npc.m_iChanged_WalkCycle = 0;
					ReAnim=true;
				}
				KranzIntoAir(npc, ReAnim);
				if(flDistanceToTarget < npc.GetLeadRadius())
				{
					float vPredictedPos[3]; PredictSubjectPosition(npc, npc.m_iTargetAlly,_,_, vPredictedPos);
					npc.SetGoalVector(vPredictedPos);
				}
				else
					npc.SetGoalEntity(npc.m_iTargetAlly);
			}
			case 1:
			{
				if(npc.m_iChanged_WalkCycle != 1)
				{
					npc.StopPathing();
					npc.m_bisWalking = false;
					npc.m_flSpeed = 0.0;
					npc.m_iChanged_WalkCycle = 1;
					ReAnim=true;
					npc.SetActivity("ACT_MP_STAND_SECONDARY");
				}
			}
		}
		
		if(npc.m_iChanged_WalkCycle == 1 && IsValidEnemy(npc.index, npc.m_iTarget))
		{
			WorldSpaceCenter(npc.m_iTarget, vecTarget);
			flDistanceToTarget = GetVectorDistance(vecTarget, VecSelfNpc, true);
			if(flDistanceToTarget <= 360000.0)
			{
				npc.FaceTowards(vecTarget, 20000.0);
				AllysoldierSelfDefense(npc, GameTime, npc.m_iTarget, VecSelfNpc);
			}
			else
				npc.m_flGetClosestTargetTime = 0.0;
			npc.PlayIdleAlertSound();
		}
		else
		{
			npc.PlayIdleSound();
			npc.m_flGetClosestTargetTime = 0.0;
		}
	}
	else
		npc.m_flGetClosestTargetAllyTime = 0.0;
}

static void AllysoldierSelfDefense(Allysoldier npc, float gameTime, int target, float VecSelfNpc[3])
{
	if(npc.m_flNextRangedAttack > gameTime)
		return;

	int Enemy_I_See = Can_I_See_Enemy(npc.index, target);
	if(IsValidEnemy(npc.index, Enemy_I_See))
	{
		npc.AddGesture("ACT_MP_ATTACK_STAND_SECONDARY");
		
		if(npc.m_iAmmo >= npc.m_iMaxAmmo)
		{
			npc.m_iTarget = Enemy_I_See;
			float RocketSpeed = 1500.0;
			float vecTarget[3]; WorldSpaceCenter(npc.m_iTarget, vecTarget);
			float SpeedReturn[3];
			npc.AddGesture("ACT_MP_ATTACK_STAND_SECONDARY");
			int RocketGet = npc.FireRocket(vecTarget, 150.0, RocketSpeed, "models/weapons/w_models/w_grenade_grenadelauncher.mdl", 0.92);
			fl_Extra_Damage[RocketGet] = fl_Extra_Damage[npc.index];
			SetEntProp(RocketGet, Prop_Send, "m_nSkin", (ZR_Get_Modifier()==2 ? 1 : 0));
			ArcToLocationViaSpeedProjectile(RocketGet, vecTarget, SpeedReturn, 1.75, 1.0);
			//SetEntityMoveType(RocketGet, MOVETYPE_FLYGRAVITY);
			TeleportEntity(RocketGet, NULL_VECTOR, NULL_VECTOR, SpeedReturn);
			Better_Gravity_Rocket(RocketGet, 55.0);
			npc.m_iAmmo = 0;
			npc.PlayGrenadeSound();
			npc.m_flNextRangedAttack = gameTime + 1.0;
			return;
		}
		
		Handle swingTrace;
		if(npc.DoSwingTrace(swingTrace, Enemy_I_See, { 9999.0, 9999.0, 9999.0 }))
		{
			Enemy_I_See = TR_GetEntityIndex(swingTrace);
			float vecHit[3];
			TR_GetEndPosition(vecHit, swingTrace);
			
			float origin[3], angles[3];
			if(IsValidEntity(npc.m_iWearable1))
				view_as<CClotBody>(npc.m_iWearable1).GetAttachment("muzzle", origin, angles);
			else
				WorldSpaceCenter(npc.index, origin);
			
			ShootLaser(npc.m_iWearable1, "bullet_tracer02_red", origin, vecHit, false);
			npc.m_flNextRangedAttack = gameTime + 1.0;

			if(IsValidEnemy(npc.index, Enemy_I_See))
			{
				npc.m_iTarget = Enemy_I_See;
				float vecTarget[3]; WorldSpaceCenter(Enemy_I_See, vecTarget);
				float damageDealt = 100.0;
				
				float distance = GetVectorDistance(VecSelfNpc, vecTarget, true);
				
				distance -= 1600.0;
				
				if(distance < 0.1)
					distance = 0.1;
				
				if(ShouldNpcDealBonusDamage(Enemy_I_See))
					damageDealt *= 1.33;
				damageDealt *= Pow(0.7, (distance / 1000000.0));
				if(damageDealt < 12.0)
					damageDealt = 12.0;
				KillFeed_SetKillIcon(npc.index, "family_business");
				SDKHooks_TakeDamage(Enemy_I_See, npc.index, npc.index, damageDealt, DMG_BULLET, -1, _, vecHit);
				
				npc.m_iAmmo++;
			}
			npc.PlayRangeSound();
		}
		delete swingTrace;
	}
}

static void Allysoldier_ApplyBuffInLocation_Optimized(Allysoldier npc, float BannerPos[3], float Heal = 10.0, float Radius = 200.0)
{
	ArrayList HitEntitiesSphereExplosionTrace = new ArrayList();
	DoAllysExlosionTraceCheck(BannerPos, Radius, npc.index, false, HitEntitiesSphereExplosionTrace);
	int length = HitEntitiesSphereExplosionTrace.Length;
	if(length > 0)
	{
		static float distance[MAXENTITIES];
		static float VicPos[MAXENTITIES][3];
		for(int i = length - 1; i >= 0; i--)
		{
			int entity_traced = HitEntitiesSphereExplosionTrace.Get(i);
			
			WorldSpaceCenter(entity_traced, VicPos[entity_traced]);
			distance[entity_traced] = GetVectorDistance(VicPos[entity_traced], BannerPos, true);
			if(distance[entity_traced] > (Radius * Radius) || entity_traced == npc.index)
			{
				HitEntitiesSphereExplosionTrace.Erase(i);
				continue;
			}
		}
	}
	length = HitEntitiesSphereExplosionTrace.Length;
	bool PlaySound;
	if(length > 0)
	{
		for(int i = 0; i < length; i++)
		{
			int Ally = HitEntitiesSphereExplosionTrace.Get(i);
			if(IsValidEntity(Ally))
			{
				ApplyStatusEffect(npc.index, Ally, "Ally Empowerment", 1.0);
				if(GetEntProp(Ally, Prop_Data, "m_iHealth") < ReturnEntityMaxHealth(Ally))
				{
					HealEntityGlobal(npc.index, Ally, Heal, 1.0, 1.0);
					PlaySound = true;
				}
			}
		}
	}
	delete HitEntitiesSphereExplosionTrace;
	BannerPos[2] -= 50.0;
	if(PlaySound)
	{
		npc.PlayHealSound();
		spawnRing_Vectors(BannerPos, 1.0, 0.0, 0.0, 10.0, LASERBEAM, 0, 125, 0, 200, 1, 0.3, 5.0, 1.25, 3, Radius * 2.0);
		spawnRing_Vectors(BannerPos, Radius, 0.0, 0.0, 10.0, LASERBEAM, 0, 125, 0, 200, 1, 0.3, 5.0, 1.25, 3, Radius * 2.0);
	}
	else
		spawnRing_Vectors(BannerPos, 1.0, 0.0, 0.0, 10.0, LASERBEAM, 0, 125, 0, 200, 1, 0.3, 5.0, 1.25, 3, Radius * 2.0);
}

static Action Allysoldier_OnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype, int &weapon, float damageForce[3], float damagePosition[3], int damagecustom)
{
	Allysoldier npc = view_as<Allysoldier>(victim);
	
	if(damage >= float(GetEntProp(npc.index, Prop_Data, "m_iHealth")))
	{
		SetDownedState_Allysoldier(npc.index, true);
		damage = 0.0;
		return Plugin_Changed;
	}
	
	if(npc.m_flSelfRevival)
	{
		damage = 0.0;
		return Plugin_Changed;
	}
	
	if(attacker <= 0)
		return Plugin_Continue;
	
	if(npc.m_flHeadshotCooldown < GetGameTime(npc.index))
	{
		npc.m_flHeadshotCooldown = GetGameTime(npc.index) + DEFAULT_HURTDELAY;
		npc.m_blPlayHurtAnimation = true;
	}

	return Plugin_Continue;
}

static void SetDownedState_Allysoldier(int iNpc, bool StateDo)
{
	Allysoldier npc = view_as<Allysoldier>(iNpc);
	if(StateDo)
	{
		npc.m_flSelfRevival = GetGameTime() +(CvarInfiniteCash.BoolValue ? 5.0 : 30.0);
		b_ShowNpcHealthbar[iNpc] = false;	
		b_ThisEntityIgnored[iNpc] = true;
		b_NpcIsInvulnerable[iNpc] = true;
		SetEntProp(iNpc, Prop_Data, "m_iHealth", 1);
		if(!npc.m_flWasIdleState)
		{
			if(npc.m_iChanged_WalkCycle != 1)
			{
				npc.StopPathing();
				npc.m_bisWalking = false;
				npc.m_flSpeed = 0.0;
				npc.m_iChanged_WalkCycle = 1;
			}
			npc.m_flWasIdleState = 1.0;
			npc.AddGesture("ACT_MP_STUN_BEGIN");
			npc.SetActivity("ACT_MP_STUN_MIDDLE");
		}
		SetEntityRenderMode(npc.index, RENDER_TRANSALPHA);
		SetEntityRenderColor(npc.index, 255, 255, 255, 125);
		if(IsValidEntity(npc.m_iWearable1))
		{
			SetEntityRenderMode(npc.m_iWearable1, RENDER_TRANSCOLOR);
			SetEntityRenderColor(npc.m_iWearable1, 255, 255, 255, 1);
			SetEntPropFloat(npc.m_iWearable1, Prop_Send, "m_fadeMinDist", 1.0);
			SetEntPropFloat(npc.m_iWearable1, Prop_Send, "m_fadeMaxDist", 1.0);
		}
		if(IsValidEntity(npc.m_iWearable2))
		{
			SetEntityRenderMode(npc.m_iWearable2, RENDER_TRANSALPHA);	
			SetEntityRenderColor(npc.m_iWearable2, 255, 255, 255, 125);
		}
		if(IsValidEntity(npc.m_iWearable3))
		{
			SetEntityRenderMode(npc.m_iWearable3, RENDER_TRANSALPHA);
			SetEntityRenderColor(npc.m_iWearable3, 255, 255, 255, 125);
		}
		if(IsValidEntity(npc.m_iWearable4))
		{
			SetEntityRenderMode(npc.m_iWearable4, RENDER_TRANSALPHA);
			SetEntityRenderColor(npc.m_iWearable4, 255, 255, 255, 125);
		}
		if(IsValidEntity(npc.m_iWearable5))
		{
			SetEntityRenderMode(npc.m_iWearable5, RENDER_TRANSALPHA);
			SetEntityRenderColor(npc.m_iWearable5, 255, 255, 255, 125);
		}
		if(IsValidEntity(npc.m_iWearable6))
		{
			SetEntityRenderMode(npc.m_iWearable6, RENDER_TRANSALPHA);
			SetEntityRenderColor(npc.m_iWearable6, 255, 255, 255, 125);
		}
	}
	else
	{
		if(npc.m_flWasIdleState)
		{
			if(npc.m_iChanged_WalkCycle != 0)
			{
				npc.StartPathing();
				npc.m_bisWalking = true;
				npc.m_flSpeed = 340.0;
				npc.m_iChanged_WalkCycle = 0;
			}
			KranzIntoAir(npc, true);
			npc.m_flWasIdleState = 0.0;
		}
		npc.m_flSelfRevival = 0.0;
		b_ShowNpcHealthbar[iNpc] = true;
		b_ThisEntityIgnored[iNpc] = false;
		b_NpcIsInvulnerable[iNpc] = false;
		SetEntProp(iNpc, Prop_Data, "m_iHealth", ReturnEntityMaxHealth(iNpc));
		SetEntityRenderMode(npc.index, RENDER_NORMAL);
		if(IsValidEntity(npc.m_iWearable1))
		{
			SetEntityRenderMode(npc.m_iWearable1, RENDER_NORMAL);
			SetEntPropFloat(npc.m_iWearable1, Prop_Send, "m_fadeMinDist", 0.0);
			SetEntPropFloat(npc.m_iWearable1, Prop_Send, "m_fadeMaxDist", 0.0);
		}
		if(IsValidEntity(npc.m_iWearable2))
		{
			SetEntityRenderMode(npc.m_iWearable2, RENDER_NORMAL);
			SetEntPropFloat(npc.m_iWearable2, Prop_Send, "m_fadeMinDist", 0.0);
			SetEntPropFloat(npc.m_iWearable2, Prop_Send, "m_fadeMaxDist", 0.0);
		}
		if(IsValidEntity(npc.m_iWearable3))
		{
			SetEntityRenderMode(npc.m_iWearable3, RENDER_NORMAL);
			SetEntPropFloat(npc.m_iWearable3, Prop_Send, "m_fadeMinDist", 0.0);
			SetEntPropFloat(npc.m_iWearable3, Prop_Send, "m_fadeMaxDist", 0.0);
		}
		if(IsValidEntity(npc.m_iWearable4))
		{
			SetEntityRenderMode(npc.m_iWearable4, RENDER_NORMAL);
			SetEntPropFloat(npc.m_iWearable4, Prop_Send, "m_fadeMinDist", 0.0);
			SetEntPropFloat(npc.m_iWearable4, Prop_Send, "m_fadeMaxDist", 0.0);
		}
		if(IsValidEntity(npc.m_iWearable5))
		{
			SetEntityRenderMode(npc.m_iWearable5, RENDER_NORMAL);
			SetEntPropFloat(npc.m_iWearable5, Prop_Send, "m_fadeMinDist", 0.0);
			SetEntPropFloat(npc.m_iWearable5, Prop_Send, "m_fadeMaxDist", 0.0);
		}
		if(IsValidEntity(npc.m_iWearable6))
		{
			SetEntityRenderMode(npc.m_iWearable6, RENDER_NORMAL);
			SetEntPropFloat(npc.m_iWearable6, Prop_Send, "m_fadeMinDist", 0.0);
			SetEntPropFloat(npc.m_iWearable6, Prop_Send, "m_fadeMaxDist", 0.0);
		}
	}
}

static void Allysoldier_NPCDeath(int entity)
{
	Allysoldier npc = view_as<Allysoldier>(entity);
	if(!npc.m_bGib)
		npc.PlayDeathSound();	
	
	if(IsValidEntity(npc.m_iWearable6)) RemoveEntity(npc.m_iWearable6);
	if(IsValidEntity(npc.m_iWearable5)) RemoveEntity(npc.m_iWearable5);
	if(IsValidEntity(npc.m_iWearable4)) RemoveEntity(npc.m_iWearable4);
	if(IsValidEntity(npc.m_iWearable3)) RemoveEntity(npc.m_iWearable3);
	if(IsValidEntity(npc.m_iWearable2)) RemoveEntity(npc.m_iWearable2);
	if(IsValidEntity(npc.m_iWearable1)) RemoveEntity(npc.m_iWearable1);
}

static void KranzIntoAir(Allysoldier npc, bool ReAime)
{
	static bool ImAirBone;
	switch(npc.m_iChanged_WalkCycle)
	{
		case 0, 1:
		{
			if(npc.IsOnGround())
			{
				if(!ImAirBone||ReAime)
				{
					npc.SetActivity("ACT_MP_RUN_SECONDARY");
					ImAirBone=true;
				}
			}
			else
			{
				if(ImAirBone||ReAime)
				{
					npc.SetActivity("ACT_MP_JUMP_FLOAT_SECONDARY");
					ImAirBone=false;
				}
			}
		}
	}
}