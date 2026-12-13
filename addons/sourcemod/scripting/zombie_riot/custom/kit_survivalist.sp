#pragma semicolon 1
#pragma newdecls required

/**
 * Welcome to Hell.
 * 
 * Simple weapon kit but it provides complex additional build..
 */

enum {
	Survivalist_Revive_None,
	Survivalist_Revive_Cooltime,
	Survivalist_Revive_NotEnoughHealth,
	Survivalist_Revive_Disabled
};

enum struct BasicTraceLogic {
	int   Client;
	float StartPoint[3];
	float EndPoint[3];
	float Angles[3];
	float Distance;
	bool  TraceHit;
	
	void DoForwardTraceRay(float distance = -1.0, TraceEntityFilter filter)
	{
		if (filter == INVALID_FUNCTION)
			filter = KitSurvivalist_TraceWallsOnly;
		
		float angles[3], startPoint[3], endPoint[3];
		GetClientEyePosition(this.Client, startPoint);
		GetClientEyeAngles(this.Client, angles);
		
		if(distance != -1.0)
			this.Distance = distance;
		
		b_LagCompNPC_No_Layers = true;
		StartLagCompensation_Base_Boss(this.Client);
		Handle trace = TR_TraceRayFilterEx(startPoint, angles, 11, RayType_Infinite, filter, this.Client);
		
		if (TR_DidHit(trace))
		{
			TR_GetEndPosition(endPoint, trace);
			delete trace;
			
			if (distance != -1.0)
				ConformLineDistance(endPoint, startPoint, endPoint, distance);
			
			this.StartPoint = startPoint;
			this.EndPoint = endPoint;
			this.TraceHit = true;
			this.Angles = angles;
		}
		else
		{
			delete trace;
		}
		FinishLagCompensation_Base_boss(.client = this.Client);
	}
}

#define KIT_SURVIVALIST_ARMOR_PIERCER	(1 << 0)
#define KIT_SURVIVALIST_SMOKE			(1 << 1)
#define KIT_SURVIVALIST_ARMY_BELT		(1 << 2)

#define KIT_SURVIVALIST_HEAVY_VEST		(1 << 3)
#define KIT_SURVIVALIST_IFAK			(1 << 4)
#define KIT_SURVIVALIST_INSTINCT		(1 << 5)

#define KIT_SURVIVALIST_HARD_SUPPORT	(1 << 6)
#define KIT_SURVIVALIST_FRESH_FOOD		(1 << 7)
#define KIT_SURVIVALIST_BASE_CONSTRUCT	(1 << 8)

#define KIT_SURVIVALIST_PASSIVE_BANNER	(1 << 9)
#define KIT_SURVIVALIST_EXTENDED_BARREL (1 << 10)
#define KIT_SURVIVALIST_STEAK_V1		(1 << 11)

#define KIT_SURVIVALIST_PAIN_KILLER		(1 << 12)
#define KIT_SURVIVALIST_CAFFEINE		(1 << 13)
#define KIT_SURVIVALIST_EXPLOSIVE		(1 << 14)

#define KIT_SURVIVALIST_MAX_TIER 5
#define KIT_SURVIVALIST_TIER_CHOICES 3

static const char g_szStorageItemName[KIT_SURVIVALIST_MAX_TIER][3][64] = {
	{ "Survivalist Kit Extended Barrel", "Survivalist Kit Steak V1",   "Survivalist Kit Base Construct" },
	{ "Survivalist Kit Armor Piercer",   "Survivalist Kit Smoke",      "Survivalist Kit Pain Killer"    },
	{ "Survivalist Kit Army Belt",       "Survivalist Kit Caffeine",   "Survivalist Kit Heavy Vest"     },
	{ "Survivalist Kit Explosive Pack",  "Survivalist Kit Fresh Food", "Survivalist Kit Hard Support"   },
	{ "Survivalist Kit IFAK",            "Survivalist Kit Instinct",   "Survivalist Kit Passive Banner" }
};

static const char g_szStorageItemDesc[KIT_SURVIVALIST_MAX_TIER][3][64] = {
	{ "Survivalist Kit Extended Barrel Desc", "Survivalist Kit Steak V1 Desc",   "Survivalist Kit Base Construct Desc" },
	{ "Survivalist Kit Armor Piercer Desc",   "Survivalist Kit Smoke Desc",      "Survivalist Kit Pain Killer Desc"    },
	{ "Survivalist Kit Army Belt Desc",       "Survivalist Kit Caffeine Desc",   "Survivalist Kit Heavy Vest Desc"     },
	{ "Survivalist Kit Explosive Pack Desc",  "Survivalist Kit Fresh Food Desc", "Survivalist Kit Hard Support Desc"   },
	{ "Survivalist Kit IFAK Desc",            "Survivalist Kit Instinct Desc",   "Survivalist Kit Passive Banner Desc" }
};

static const int g_iStorageItemFlag[KIT_SURVIVALIST_MAX_TIER][3] = {
	{ KIT_SURVIVALIST_EXTENDED_BARREL, KIT_SURVIVALIST_STEAK_V1,   KIT_SURVIVALIST_BASE_CONSTRUCT },
	{ KIT_SURVIVALIST_ARMOR_PIERCER,   KIT_SURVIVALIST_SMOKE,      KIT_SURVIVALIST_PAIN_KILLER },
	{ KIT_SURVIVALIST_ARMY_BELT,       KIT_SURVIVALIST_CAFFEINE,   KIT_SURVIVALIST_HEAVY_VEST  },
	{ KIT_SURVIVALIST_EXPLOSIVE,       KIT_SURVIVALIST_FRESH_FOOD, KIT_SURVIVALIST_HARD_SUPPORT },
	{ KIT_SURVIVALIST_IFAK,            KIT_SURVIVALIST_INSTINCT,   KIT_SURVIVALIST_PASSIVE_BANNER }
};

/**
 * 95: Repair Rate
 * 286: Building Health
 * 287: Building Damage
 * 4036: Attrib_ReduceMetalCost
 * 4046: Attrib_BuildingStatus_PreventAbuse
 */

static const int   SupportBuildings[] = { 1, 1, 3, 5, 7, 9, 11, 13 };
static const float BuildingHealthAttrib[] = { 1.0, 1.25, 2.25, 3.5, 5.0, 6.25, 6.25, 10.0};
static const float BuildingCostAttrib[] = { 1.0, 0.95, 0.9, 0.85, 0.8, 0.75, 0.7, 0.65 };

static Handle WeaponTimer[MAXPLAYERS + 1];
static float  UpdateHudAt[MAXPLAYERS + 1];

static float  ReservedHealth[MAXPLAYERS + 1];
static int    WeaponLevel[MAXPLAYERS + 1];

static float  ReviveCooltime[MAXPLAYERS + 1];
static int    ReviveRound[MAXPLAYERS + 1];
static bool   ReviveRaid[MAXPLAYERS + 1];

static int    StoragePoint[MAXPLAYERS + 1];
static int    StoragePointUsed[MAXPLAYERS + 1];
static int    StorageFlags[MAXPLAYERS + 1];
static int    StorageOldFlags[MAXPLAYERS + 1];

static int    CarbineID[MAXPLAYERS + 1] = { -1, ... };
static int    ShovelID[MAXPLAYERS + 1] = { -1, ... };

static int    FreshFoodCounter[MAXPLAYERS + 1];
static int    SteakCounter[MAXPLAYERS + 1];

static int    PendingStorageChoice[MAXPLAYERS + 1] = { -1, ... };

static int    TracerIndex;

public void KitSurvivalist_MapStart()
{
	TracerIndex = PrecacheModel("materials/sprites/spotlight.vmt");
	PrecacheSound("weapons/grenade_launcher_shoot.wav");
	
	ZeroFloat(UpdateHudAt);
	ZeroFloat(ReservedHealth);
	Zero(WeaponLevel);
	ZeroFloat(ReviveCooltime);
	Zero(ReviveRound);
	Zero(ReviveRaid);
	Zero(StoragePoint);
	Zero(StoragePointUsed);
	Zero(StorageFlags);
	Zero(StorageOldFlags);
	Zero(FreshFoodCounter);
	Zero(SteakCounter);
	
	ResetArrayValue(PendingStorageChoice, sizeof(PendingStorageChoice), -1);
	ResetArrayValue(CarbineID, sizeof(CarbineID), -1);
	ResetArrayValue(ShovelID, sizeof(ShovelID), -1);
}

public void KitSurvivalist_Enable(int client, int weapon)
{
	WeaponLevel[client] = RoundFloat(Attributes_Get(weapon, 868, 0.0));
	if(WeaponLevel[client] < 0)
	{
		WeaponLevel[client] = 0;
	}
	
	int point = 0;
	
	switch(WeaponLevel[client])
	{
		case 0:
			point = 0;
		case 1:
			point = 1;
		case 2:
			point = 2;
		case 3:
			point = 3;
		case 4:
			point = 4;
		default:
			point = 5;
	}
	
	StoragePoint[client] = point;
	
	if (WeaponTimer[client])
	{
		delete WeaponTimer[client];
		WeaponTimer[client] = null;
	}
	
	DataPack pack;
	WeaponTimer[client] = CreateDataTimer(0.1, KitSurvivalist_Timer, pack, TIMER_REPEAT);
	pack.WriteCell(GetClientUserId(client));
	pack.WriteCell(EntIndexToEntRef(weapon));
	
	b_IsCannibal[client] = true;
}

bool KitSurvivalist_IsEnabled(int client)
{
	return (WeaponTimer[client] != null);
}

void KitSurvivalist_LastmanBuff(int client)
{
	ClientCommand(client, "playgamesound hl1/fvox/health_critical.wav");
	
	float maxhealth = float(ReturnEntityMaxHealth(client));
	float healing = maxhealth - float(GetClientHealth(client));
	HealEntityGlobal(client, client, healing, _, 2.0, HEAL_SELFHEAL);
	
	if(StorageFlags[client] & KIT_SURVIVALIST_IFAK)
	{
		ReservedHealth[client] = maxhealth;
		ReviveRound[client]    = -1;
		ReviveRaid[client]     = false;
		ReviveCooltime[client] = GetGameTime();
	}
}

int KitSurvivalist_SupportBuildings(int client)
{
	if(WeaponTimer[client] == null)
		return 0;
	
	if(!(StorageFlags[client] & KIT_SURVIVALIST_BASE_CONSTRUCT))
		return 0;
	
	return SupportBuildings[WeaponLevel[client]];
}

public void KitSurvivalist_Unequip(int client)
{
	StorageFlags[client] = 0;
	StorageOldFlags[client] = 0;
	StoragePoint[client] = 0;
	StoragePointUsed[client] = 0;
	FreshFoodCounter[client] = 0;
	delete WeaponTimer[client];
	
	PendingStorageChoice[client] = -1;
}

public void KitSurvivalist_RoundReset()
{
	Zero(StorageFlags);
	Zero(StorageOldFlags);
	Zero(StoragePoint);
	Zero(StoragePointUsed);
	Zero(FreshFoodCounter);
	Zero(SteakCounter);
	
	ResetArrayValue(PendingStorageChoice, sizeof(PendingStorageChoice), -1);
}

static Action KitSurvivalist_Timer(Handle timer, DataPack pack)
{
	pack.Reset();
	int client = GetClientOfUserId(pack.ReadCell());
	int weapon = EntRefToEntIndex(pack.ReadCell());
	if (!client || !IsPlayerAlive(client) || !IsValidEntity(weapon))
	{
		WeaponTimer[client] = null;
		return Plugin_Stop;
	}
	
	if (StorageFlags[client] & KIT_SURVIVALIST_HEAVY_VEST)
	{	
		ApplyStatusEffect(client, client, "Survivalist's Vest", 0.2);
	}
	
	if (StorageFlags[client] & KIT_SURVIVALIST_INSTINCT)
	{	
		ApplyStatusEffect(client, client, "Survivalist's Instinct", 0.2);
	}
	
	if (StorageFlags[client] & KIT_SURVIVALIST_CAFFEINE)
	{
		ApplyStatusEffect(client, client, "Survivalist's Strength", 0.2);
		
		int downed = i_AmountDowned[client];
		if (downed > 2)
			downed = 2;
		
		StatusEffects_General_Strength_Set(client, downed);
	}
	
	// Handle buffs.
	KitSurvivalist_Banner_Handler(client);
	
	// Handle huds.
	KitSurvivalist_UpdateHud(client);
	
	return Plugin_Continue;
}

static void KitSurvivalist_UpdateHud(int client, bool immediate = false)
{
	// Short circult evaluation.
	if (!immediate && UpdateHudAt[client] > GetGameTime())
		return;
	
	char buffer[256];
	if(StorageFlags[client] & KIT_SURVIVALIST_IFAK)
	{
		FormatEx(buffer, sizeof(buffer), "%T", "Survivalist Kit Reserved Health", client, RoundToCeil(ReservedHealth[client]));
		
		switch (KitSurvivalist_RefillHealthState(client))
		{
			case Survivalist_Revive_Disabled:
			{
				Format(buffer, sizeof(buffer), "%s\n%T", buffer, "Survivalist Kit Disabled", client);
			}
			case Survivalist_Revive_Cooltime:
			{
				float cooltime = ReviveCooltime[client] - GetGameTime();
				Format(buffer, sizeof(buffer), "%s\n%T", buffer, "Survivalist Kit Cooltime", client, cooltime);
			}
			case Survivalist_Revive_NotEnoughHealth:
			{
				Format(buffer, sizeof(buffer), "%s\n%T", buffer, "Survivalist Kit Not Enough Health", client);
			}
			case Survivalist_Revive_None:
			{
				Format(buffer, sizeof(buffer), "%s\n%T", buffer, "Survivalist Kit Can Revive", client);
			}
		}
	}
	
	if (buffer[0])
		PrintHintText(client, "%s", buffer);
	
	UpdateHudAt[client] = GetGameTime() + 0.5;
}

void KitSurvivalist_ReviveAlly(int client, int ally)
{
	if (client == ally || client > MaxClients)
		return;
	
	if (WeaponTimer[client] == null)
		return;
	
	if (!(StorageFlags[client] & KIT_SURVIVALIST_PAIN_KILLER))
		return;
	
	TF2_AddCondition(ally, TFCond_SpeedBuffAlly, 3.0);
	
	f_AntiStuckPhaseThrough[ally] = GetGameTime() + 3.0 + 0.5;
	f_AntiStuckPhaseThroughFirstCheck[ally] = GetGameTime() + 3.0 + 0.5;
	
	ApplyStatusEffect(client, ally, "Intangible", 3.0);
	
	ApplyStatusEffect(client, client, "Survivalist's Pain Killer", 3.0);
	ApplyStatusEffect(client, ally, "Survivalist's Pain Killer", 3.0);
}

/**
 * Primary.
 */

public void KitSurvivalist_Enable_Primary(int client, int weapon)
{
	KitSurvivalist_Enable(client, weapon);
	
	CarbineID[client] = EntIndexToEntRef(weapon);
	
	KitSurvivalist_UpdatePrimaryAttrib(client, weapon);
}

public void KitSurvivalist_M2_Primary(int client, int weapon, bool crit, int slot)
{
	if (Ability_Check_Cooldown(client, slot) > 0.0)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client,  SyncHud_Notifaction, "%t", "Ability has cooldown", Ability_Check_Cooldown(client, slot));
		return;
	}
	
	float cooltime = 35.0;
	if (StorageFlags[client] & KIT_SURVIVALIST_ARMY_BELT)
	{
		cooltime -= 5.0;
	}
	
	if (StorageFlags[client] & KIT_SURVIVALIST_EXPLOSIVE)
	{
		cooltime -= 5.0;
		
		ApplyStatusEffect(client, client, "Pleasure of Slaughter", 3.0);
	}
	
	if (LastMann)
	{
		cooltime -= 5.0;
	}
	
	Rogue_OnAbilityUse(client, weapon);
	Ability_Apply_Cooldown(client, slot, cooltime);
	
	//okay, interesting
	float damage = 125.0;
	damage *= Attributes_Get(weapon, 335, 1.0);		
	damage *= Attributes_Get(weapon, 1, 1.0);		
	damage *= Attributes_Get(weapon, 2, 1.0);
	
	BasicTraceLogic Trace;
	Trace.Client = client;
	Trace.DoForwardTraceRay(3000.0, KitSurvivalist_Grenade_TraceFilter);
	
	CalcCorrectWeaponShootPosition({ 60.9, 13.1, -15.1 }, Trace.StartPoint, Trace.Angles);
	
	TE_SetupBeamPoints(Trace.StartPoint, Trace.EndPoint, TracerIndex, 0, 0, 0, 0.2, 5.0, 5.0, 0, 1.0, { 111, 79, 40, 255 }, 3);
	TE_SendToAll(0.0);
	
	TE_Particle("ExplosionCore_MidAir", Trace.EndPoint, NULL_VECTOR, NULL_VECTOR, -1, _, _, _, _, _, _, _, _, _, 0.0);
	
	Explode_Logic_Custom(damage, client, client, weapon, Trace.EndPoint, 200.0, 0.75);
	
	EmitSoundToAll("weapons/grenade_launcher_shoot.wav", weapon, SNDCHAN_WEAPON);
}

public void KitSurvivalist_OnDealDamage_Primary(int victim, int &attacker, int &inflictor, float &damage, int &damagetype, int &weapon, float damageForce[3], float damagePosition[3], int zr_custom_damage)
{
	if(CheckInHud())
		return;
	
	if(zr_custom_damage & ZR_DAMAGE_DO_NOT_APPLY_BURN_OR_BLEED)
		return;
	
	if(!(damagetype & DMG_BULLET))
		return;
	
	if(!(StorageFlags[attacker] & KIT_SURVIVALIST_ARMOR_PIERCER))
		return;
	
	float pierce_damage = damage * 0.2;
	DataPack pack = new DataPack();
	pack.WriteCell(EntIndexToEntRef(victim));
	pack.WriteCell(EntIndexToEntRef(attacker));
	pack.WriteCell(EntIndexToEntRef(inflictor));
	pack.WriteCell(EntIndexToEntRef(weapon));
	pack.WriteFloat(pierce_damage);
	RequestFrame(KitSurvivalist_Deal_ArmorPierce, pack);
	
	damage *= 0.8;
}

static void KitSurvivalist_Deal_ArmorPierce(DataPack pack)
{
	pack.Reset();
	int victim = EntRefToEntIndex(pack.ReadCell());
	int attacker = EntRefToEntIndex(pack.ReadCell());
	int inflictor = EntRefToEntIndex(pack.ReadCell());
	int weapon = EntRefToEntIndex(pack.ReadCell());
	float damage = pack.ReadFloat();
	
	delete pack;
	
	if(!IsEntityAlive(victim))
		return;
	
	if(IsValidEntity(attacker))
		AP_TakeDamage(victim, inflictor, attacker, damage, DMG_TRUEDAMAGE|DMG_PREVENT_PHYSICS_FORCE, weapon);
}

/**
 * Banner.
 */

public void KitSurvivalist_Banner_R(int client, int weapon, bool crit, int slot)
{
	KitSurvivalist_OpenStorageMenu(client);
}

/*
public void KitSurvivalist_Enable_Banner(int client, int weapon)
{
	KitSurvivalist_Enable(client, weapon);
}
*/

void KitSurvivalist_Banner_Activate(int client)
{
	if(StorageFlags[client] & KIT_SURVIVALIST_HARD_SUPPORT)
	{
		int weapon = EntRefToEntIndex(CarbineID[client]);
		if(IsValidEntity(weapon))
		{
			Saga_ChargeReduction(client, weapon, 6.0);
		}
	}
}

static void KitSurvivalist_Banner_Handler(int client)
{
	bool hard_support = view_as<bool>(StorageFlags[client] & KIT_SURVIVALIST_HARD_SUPPORT);
	bool passive = view_as<bool>(StorageFlags[client] & KIT_SURVIVALIST_PASSIVE_BANNER);
	
	if(passive || f_BannerDurationActive[client] > GetGameTime())
	{
		float BannerPos[3];
		float targPos[3];
		
		GetClientAbsOrigin(client, BannerPos);
		spawnRing_Vectors(BannerPos, BannerDefaultRange(true) * 2.0, 0.0, 0.0, 5.0, "materials/sprites/laserbeam.vmt", 200, 50, 50, 125, 1, 0.11, 5.0, 1.1, 5, _, client);	
		
		for(int ally = 1; ally <= MaxClients; ally++)
		{
			if(!IsClientInGame(ally) || !IsPlayerAlive(ally) || GetTeam(ally) != GetTeam(client))
				continue;
			
			GetClientAbsOrigin(ally, targPos);
			if (GetVectorDistance(BannerPos, targPos, true) > BannerDefaultRange()) // 715.0
				continue;
			
			ApplyStatusEffect(client, ally, hard_support ? "Survivalist's Hard Backup" : "Survivalist's Backup", 0.5);
			
			i_ExtraPlayerPoints[client] += 1;
		}
		
		for(int entitycount_again; entitycount_again<i_MaxcountNpcTotal; entitycount_again++)
		{
			int ally = EntRefToEntIndexFast(i_ObjectsNpcsTotal[entitycount_again]);
			
			if(!IsValidEntity(ally) || b_NpcHasDied[ally] || GetTeam(ally) != GetTeam(client))
				continue;
			
			GetEntPropVector(ally, Prop_Data, "m_vecAbsOrigin", targPos);
			if (GetVectorDistance(BannerPos, targPos, true) > BannerDefaultRange()) // 715.0
				continue;
			
			ApplyStatusEffect(client, ally, hard_support ? "Survivalist's Hard Backup" : "Survivalist's Backup", 0.5);
			i_ExtraPlayerPoints[client] += 1;
		}
	}
}

/**
 * Melee.
 */

void KitSurvivalist_WaveEnd()
{
	Zero(SteakCounter);
}

void KitSurvivalist_ResetSteakCount(int client)
{
	SteakCounter[client] = 0;
}

public void KitSurvivalist_Enable_Melee(int client, int weapon)
{
	KitSurvivalist_Enable(client, weapon);
	
	ShovelID[client] = EntIndexToEntRef(weapon);
	
	if(StorageFlags[client] & KIT_SURVIVALIST_STEAK_V1)
	{
		ApplyStatusEffect(client, client, "Steak V1 Indicator", 99999.0);
	}
	
	KitSurvivalist_UpdateMeleeAttrib(client, weapon);
}

public void KitSurvivalist_M2_Melee(int client, int weapon, bool crit, int slot)
{
	if(!(StorageFlags[client] & KIT_SURVIVALIST_STEAK_V1))
		return;
	
	if (Ability_Check_Cooldown(client, slot) > 0.0)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client,  SyncHud_Notifaction, "%t", "Ability has cooldown", Ability_Check_Cooldown(client, slot));
		return;
	}
	
	if (SteakCounter[client] > 1)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client, SyncHud_Notifaction, "%t", "Survivalist Kit No Steak");
		return;
	}
	
	float healing = 0.15;
	float cooltime = 60.0;
	switch (WeaponLevel[client])
	{
		case 2, 3:
		{
			healing = 0.2;
		}
		case 4, 5:
		{
			healing = 0.25;
			cooltime = 55.0;
		}
		case 6, 7:
		{
			healing = 0.3;
			cooltime = 50.0;
		}
	}
	
	if (LastMann) {
		healing = 0.4;
		cooltime = 30.0;
	}
	
	// Use different logic when dieing state.
	if (dieingstate[client] > 0)
	{
		int health = GetClientHealth(client);
		int maxhealth = Rogue_Rift_VialityThing() ? 300 : 200;
		
		float missing = float(maxhealth - health);
		if (missing <= 0)
		{
			ClientCommand(client, "playgamesound items/medshotno1.wav");
			return;
		}
		
		healing *= float(maxhealth);
		
		if (healing > missing)
			healing = missing;
		
		KitSurvivalist_ReviveSelf(client, healing, 3.0);
	}
	else
	{
		int health = GetClientHealth(client);
		int maxhealth = SDKCall_GetMaxHealth(client);
		
		float missing = float(maxhealth - health);
		if (missing <= 0.0)
		{
			ClientCommand(client, "playgamesound items/medshotno1.wav");
			return;
		}
		
		healing *= float(maxhealth);
		
		if (healing > missing)
			healing = missing;
		
		HealEntityGlobal(client, client, healing, 1.0, 3.0);
	}
	
	ClientCommand(client, "playgamesound items/smallmedkit1.wav");
	
	SteakCounter[client]++;
	
	Rogue_OnAbilityUse(client, weapon);
	Ability_Apply_Cooldown(client, slot, cooltime);
}

public void KitSurvivalist_OnDealDamage_Melee(int victim, int &attacker, int &inflictor, float &damage, int &damagetype, int &weapon, float damageForce[3], float damagePosition[3], int zr_custom_damage)
{
	if(CheckInHud())
		return;
	
	if(zr_custom_damage & ZR_DAMAGE_DO_NOT_APPLY_BURN_OR_BLEED)
		return;
	
	if(StorageFlags[attacker] & KIT_SURVIVALIST_FRESH_FOOD)
	{
		FreshFoodCounter[attacker] += 1;
		if (FreshFoodCounter[attacker] >= 3)
		{
			WeaponSpawnGibForce(victim, weapon);
			
			FreshFoodCounter[attacker] = 0;
		}
	}
	
	if(StorageFlags[attacker] & KIT_SURVIVALIST_IFAK)
	{
		KitSurvivalist_GiveReservedHealth(attacker);
		KitSurvivalist_UpdateHud(attacker, true);
	}
	
	if(StorageFlags[attacker] & KIT_SURVIVALIST_CAFFEINE)
	{
		float damage_boost = 1.0 + (0.1 * StatusEffects_General_Strength_Get(attacker));
		damage *= damage_boost;
	}
}

public void KitSurvivalist_OnKill_Melee(int victim, int attacker, int weapon)
{
	// Doesn't do anything if you are not downed.
	if(dieingstate[attacker] <= 0)
		return;
	
	if(StorageFlags[attacker] & KIT_SURVIVALIST_INSTINCT)
	{
		float pos[3], ang[3];
		GetEntPropVector(attacker, Prop_Data, "m_vecOrigin", pos);
		GetEntPropVector(attacker, Prop_Data, "m_angRotation", ang);
		
		FullyReviveClient(attacker, attacker, _, false);
		
		TeleportEntity(attacker, pos, ang);
	}
}

public void KitSurvivalist_OnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype, int &weapon, int equipped_weapon, float damagePosition[3], int zr_custom_damage)
{
	// Hmm.. I need some description about what this do
	if (CheckInHud())
		return;
	
	if(victim == attacker)
		return;
	
	if(!(StorageFlags[victim] & KIT_SURVIVALIST_IFAK))
		return;
	
	int health = GetClientHealth(victim);
	if(health < damage)
	{
		if(KitSurvivalist_RefillHealthState(victim) > Survivalist_Revive_None)
			return;
		
		// Ignore this damage. then set health to 1.
		damage = 0.0;
		SetEntityHealth(victim, 1);
		
		ReviveRound[victim] = Waves_GetRoundScale();
		ReviveRaid[victim] = RaidbossIgnoreBuildingsLogic(1);
		
		// set cooltime first before refill health
		// to prevent reapply.
		ReviveCooltime[victim] = GetGameTime() + 180.0;
		
		KitSurvivalist_RefillHealth(victim);
	}
}

static void KitSurvivalist_GiveReservedHealth(int client)
{
	if (ReservedHealth[client] > 1000.0)
		return;
	
	float health = 0.0;
	switch (WeaponLevel[client])
	{
		case 1, 2:
		{
			health = 10.0;
		}
		case 3:
		{
			health = 20.0;
		}
		case 4:
		{
			health = 30.0;
		}
		case 5:
		{
			health = 40.0;
		}
		case 6:
		{
			health = 50.0;
		}
	}
	
	if (WeaponLevel[client] > 6)
		health = 60.0;
	
	ReservedHealth[client] += health;
	if (ReservedHealth[client] > 1000.0)
		ReservedHealth[client] = 1000.0;
}

static bool KitSurvivalist_TraceWallsOnly(int entity, int contentsMask)
{
	return !entity;
}

static bool KitSurvivalist_Grenade_TraceFilter(int entity, int contentsMask, any data)
{
	if(entity == data)
		return false;
	
	// Ignore client
	if(0 < entity && entity <= MaxClients)
		return false;
	
	if(!b_NpcHasDied[entity])
	{
		if(IsValidEnemy(data, entity, true, true))
			return true;
	}
	
	return !entity;
}

static int KitSurvivalist_RefillHealthState(int client)
{
	int round = Waves_GetRoundScale();
	bool raid = RaidbossIgnoreBuildingsLogic(1);
	// Revive is only one chance on round or raid. 
	if (ReviveRound[client] == round && ReviveRaid[client] == raid)
		return Survivalist_Revive_Disabled;
	
	if (ReviveCooltime[client] > GetGameTime())
		return Survivalist_Revive_Cooltime;
	
	if (ReservedHealth[client] < 800.0)
		return Survivalist_Revive_NotEnoughHealth;
	
	return Survivalist_Revive_None;
}

static void KitSurvivalist_RefillHealth(int client)
{
	GiveCompleteInvul(client, 2.0);
	
	float HealedAlly[3];
	GetEntPropVector(client, Prop_Data, "m_vecAbsOrigin", HealedAlly);
	HealedAlly[2] += 70.0;
	float HealedAllyRand[3];
	
	for (int Repeat; Repeat < 20; Repeat++)
	{
		HealedAllyRand = HealedAlly;
		HealedAllyRand[0] += GetRandomFloat(-10.0, 10.0);
		HealedAllyRand[1] += GetRandomFloat(-10.0, 10.0);
		HealedAllyRand[2] += GetRandomFloat(-10.0, 10.0);
		TE_Particle("healthgained_red", HealedAllyRand, NULL_VECTOR, NULL_VECTOR, _, _, _, _, _, _, _, _, _, _, 0.0);	
	}
	
	ClientCommand(client, "playgamesound items/smallmedkit1.wav");
	
	MakePlayerGiveResponseVoice(client, 3);
	
	HealEntityGlobal(client, client, ReservedHealth[client], _, 4.0, HEAL_SELFHEAL);
	ReservedHealth[client] = 0.0;
}

static void KitSurvivalist_OpenStorageMenu(int client)
{
	if (!IsValidClient(client))
		return;
	
	Menu menu = new Menu(KitSurvivalist_MenuHandler);
	SetGlobalTransTarget(client);
	
	int tier = StoragePointUsed[client];
	int left_point = StoragePoint[client] - tier;
	if (left_point < 0)
		left_point = 0;
	
	menu.SetTitle("%t\n ", "Survivalist Kit Menu", left_point);
	
	char info[16];
	char buffer[256];
	
	if (tier < KIT_SURVIVALIST_MAX_TIER)
	{
		for (int i = 0; i < KIT_SURVIVALIST_TIER_CHOICES; i++)
		{
			FormatEx(info, sizeof(info), "pick_%d", i);
			
			// 마지막 선택지 아래에 빈 줄 추가 (꺼내기/보기 버튼이 있을 때만)
			if (i == KIT_SURVIVALIST_TIER_CHOICES - 1 && tier > 0)
				FormatEx(buffer, sizeof(buffer), "%t\n ", g_szStorageItemName[tier][i]);
			else
				FormatEx(buffer, sizeof(buffer), "%t", g_szStorageItemName[tier][i]);
			
			// 저장 공간이 0이어도 설명을 확인할 수 있게 항상 활성화
			menu.AddItem(info, buffer, ITEMDRAW_DEFAULT);
		}
	}
	
	if (tier > 0)
	{
		if (Waves_InSetup() || Waves_InMidWaiting())
		{
			FormatEx(buffer, sizeof(buffer), "%t", "Survivalist Kit Undo");
			menu.AddItem("undo", buffer, ITEMDRAW_DEFAULT);
		}
		else
		{
			FormatEx(buffer, sizeof(buffer), "%t", "Survivalist Kit Undo Disabled");
			menu.AddItem("undo", buffer, ITEMDRAW_DISABLED);
		}
		
		FormatEx(buffer, sizeof(buffer), "%t", "Survivalist Kit View Selected");
		menu.AddItem("view", buffer);
	}
	
	menu.Display(client, MENU_TIME_FOREVER);
}

static int KitSurvivalist_MenuHandler(Menu menu, MenuAction action, int client, int choice)
{
	switch (action)
	{
		case MenuAction_End:
		{
			delete menu;
		}
		case MenuAction_Select:
		{
			if (!IsValidClient(client))
				return 0;
			
			char info[16];
			menu.GetItem(choice, info, sizeof(info));
			
			int tier = StoragePointUsed[client];
			
			if (strncmp(info, "pick_", 5) == 0)
			{
				int idx = StringToInt(info[5]);
				if (tier < KIT_SURVIVALIST_MAX_TIER && idx >= 0 && idx < KIT_SURVIVALIST_TIER_CHOICES)
				{
					KitSurvivalist_OpenConfirmPanel(client, idx);
				}
			}
			else if (StrEqual(info, "undo"))
			{
				if (StoragePointUsed[client] > 0)
				{
					StoragePointUsed[client]--;
					int prevTier = StoragePointUsed[client];
					
					StorageOldFlags[client] = StorageFlags[client];
					
					int clearMask = 0;
					for (int i = 0; i < KIT_SURVIVALIST_TIER_CHOICES; i++)
					{
						clearMask |= g_iStorageItemFlag[prevTier][i];
					}
					StorageFlags[client] &= ~clearMask;
					
					KitSurvivalist_UpdateWeaponAttrib(client);
					ClientCommand(client, "playgamesound ui/item_bag_drop.wav");
				}
				
				KitSurvivalist_OpenStorageMenu(client);
			}
			else if (StrEqual(info, "view"))
			{
				KitSurvivalist_OpenSelectedPanel(client);
			}
		}
	}
	
	return 0;
}

static void KitSurvivalist_OpenConfirmPanel(int client, int idx)
{
	if (!IsValidClient(client))
		return;
	
	int tier = StoragePointUsed[client];
	if (tier >= KIT_SURVIVALIST_MAX_TIER || idx < 0 || idx >= KIT_SURVIVALIST_TIER_CHOICES)
		return;
	
	PendingStorageChoice[client] = idx;
	
	int left_point = StoragePoint[client] - tier;
	
	Panel panel = new Panel();
	SetGlobalTransTarget(client);
	
	char buffer[512];
	FormatEx(buffer, sizeof(buffer), "%t", g_szStorageItemName[tier][idx]);
	panel.SetTitle(buffer);
	
	panel.DrawText(" ");
	
	// 아이템 설명 출력
	FormatEx(buffer, sizeof(buffer), "%t", g_szStorageItemDesc[tier][idx]);
	panel.DrawText(buffer);
	
	panel.DrawText(" ");
	
	// 1. 배낭에 넣기 (저장 공간이 남아있을 때만 선택 가능)
	panel.CurrentKey = 1;
	FormatEx(buffer, sizeof(buffer), "%t", "Survivalist Kit Confirm");
	panel.DrawItem(buffer, (left_point > 0) ? ITEMDRAW_DEFAULT : ITEMDRAW_DISABLED);
	
	// 2. 뒤로 가기 (1번 비활성화 시에도 2번 키로 고정)
	panel.CurrentKey = 2;
	FormatEx(buffer, sizeof(buffer), "%t", "Back");
	panel.DrawItem(buffer, ITEMDRAW_DEFAULT);
	
	panel.Send(client, KitSurvivalist_ConfirmPanelHandler, MENU_TIME_FOREVER);
	delete panel;
}

static int KitSurvivalist_ConfirmPanelHandler(Menu menu, MenuAction action, int client, int choice)
{
	if (action != MenuAction_Select || !IsValidClient(client))
		return 0;
	
	if (choice == 1)
	{
		int tier = StoragePointUsed[client];
		int left_point = StoragePoint[client] - tier;
		int idx = PendingStorageChoice[client];
		
		if (tier < KIT_SURVIVALIST_MAX_TIER && left_point > 0 && idx >= 0 && idx < KIT_SURVIVALIST_TIER_CHOICES)
		{
			StorageOldFlags[client] = StorageFlags[client];
			StorageFlags[client] |= g_iStorageItemFlag[tier][idx];
			StoragePointUsed[client]++;
			
			KitSurvivalist_UpdateWeaponAttrib(client);
			ClientCommand(client, "playgamesound ui/item_light_gun_pickup.wav");
		}
		
		PendingStorageChoice[client] = -1;
		KitSurvivalist_OpenStorageMenu(client);
	}
	else if (choice == 2)
	{
		PendingStorageChoice[client] = -1;
		KitSurvivalist_OpenStorageMenu(client);
	}
	
	return 0;
}

static void KitSurvivalist_OpenSelectedPanel(int client)
{
	if (!IsValidClient(client))
		return;
	
	Panel panel = new Panel();
	SetGlobalTransTarget(client);
	
	char buffer[256];
	FormatEx(buffer, sizeof(buffer), "%t", "Survivalist Kit View Selected");
	panel.SetTitle(buffer);
	
	bool found = false;
	for (int tier = 0; tier < KIT_SURVIVALIST_MAX_TIER; tier++)
	{
		for (int idx = 0; idx < KIT_SURVIVALIST_TIER_CHOICES; idx++)
		{
			if (StorageFlags[client] & g_iStorageItemFlag[tier][idx])
			{
				FormatEx(buffer, sizeof(buffer), "- %t", g_szStorageItemName[tier][idx]);
				panel.DrawText(buffer);
				found = true;
			}
		}
	}
	
	if (!found)
	{
		FormatEx(buffer, sizeof(buffer), "%t", "Survivalist Kit Selected Empty");
		panel.DrawText(buffer);
	}
	
	panel.DrawText(" ");
	
	FormatEx(buffer, sizeof(buffer), "%t", "Back");
	panel.DrawItem(buffer);
	
	panel.Send(client, KitSurvivalist_SelectedPanelHandler, MENU_TIME_FOREVER);
	delete panel;
}

static int KitSurvivalist_SelectedPanelHandler(Menu menu, MenuAction action, int client, int choice)
{
	if (action == MenuAction_Select && choice == 1)
	{
		KitSurvivalist_OpenStorageMenu(client);
	}
	
	return 0;
}

static void KitSurvivalist_UpdateWeaponAttrib(int client)
{
	int weapon = EntRefToEntIndex(CarbineID[client]);
	if (IsValidEntity(weapon))
		KitSurvivalist_UpdatePrimaryAttrib(client, weapon, false);
	
	weapon = EntRefToEntIndex(ShovelID[client]);
	if (IsValidEntity(weapon))
		KitSurvivalist_UpdateMeleeAttrib(client, weapon, false);
}

static void KitSurvivalist_UpdatePrimaryAttrib(int client, int weapon, bool create = true)
{
	int added   = create ? StorageFlags[client] : (StorageFlags[client] & ~StorageOldFlags[client]);
	int removed = create ? 0 : (StorageOldFlags[client] & ~StorageFlags[client]);
	
	if (added & KIT_SURVIVALIST_EXTENDED_BARREL)
	{
		Attributes_SetMulti(weapon, 106, 0.85);
		Attributes_SetMulti(weapon, Attrib_HeadshotBonus, 1.1);
	}
	else if (removed & KIT_SURVIVALIST_EXTENDED_BARREL)
	{
		Attributes_SetMulti(weapon, 106, (1.0 / 0.85));
		Attributes_SetMulti(weapon, Attrib_HeadshotBonus, (1.0 / 1.1));
	}
	
	if (added & KIT_SURVIVALIST_ARMY_BELT)
	{
		Attributes_SetMulti(weapon, 97, 0.8);
	}
	else if (removed & KIT_SURVIVALIST_ARMY_BELT)
	{
		Attributes_SetMulti(weapon, 97, (1.0 / 0.8));
	}
}

static void KitSurvivalist_UpdateMeleeAttrib(int client, int weapon, bool create = true)
{
	int added   = create ? StorageFlags[client] : (StorageFlags[client] & ~StorageOldFlags[client]);
	int removed = create ? 0 : (StorageOldFlags[client] & ~StorageFlags[client]);
	
	if (added & KIT_SURVIVALIST_SMOKE)
	{
		Attributes_SetMulti(weapon, 6, 0.7);
	}
	else if (removed & KIT_SURVIVALIST_SMOKE)
	{
		Attributes_SetMulti(weapon, 6, (1.0 / 0.7));
	}
	
	if (added & KIT_SURVIVALIST_BASE_CONSTRUCT)
	{
		Attributes_Set(weapon, 286, BuildingHealthAttrib[WeaponLevel[client]]);
		Attributes_Set(weapon, 4046, BuildingCostAttrib[WeaponLevel[client]]);
	}
	else if (removed & KIT_SURVIVALIST_BASE_CONSTRUCT)
	{
		Attributes_Set(weapon, 286, 1.0);
		Attributes_Set(weapon, 4046, 1.0);
	}
	
	if(added & KIT_SURVIVALIST_STEAK_V1)
	{
		ApplyStatusEffect(client, client, "Steak V1 Indicator", 99999.0);
	}
	else if(added & KIT_SURVIVALIST_BASE_CONSTRUCT)
	{
		RemoveSpecificBuff(client, "Steak V1 Indicator");
	}
	
	if (added & KIT_SURVIVALIST_PAIN_KILLER)
	{
		Attributes_SetMulti(weapon, Attrib_ReviveSpeedBonus, 1.5);
	}
	else if (removed & KIT_SURVIVALIST_PAIN_KILLER)
	{
		Attributes_SetMulti(weapon, Attrib_ReviveSpeedBonus, (1.0 / 1.5));
	}
}

static void KitSurvivalist_ReviveSelf(int client, float flHealth, float flDuration)
{
	float healTotalDuration = flDuration / 0.1;
	DataPack pack;
	CreateDataTimer(0.1, KitSurvivalist_ReviveTimer, pack, TIMER_REPEAT|TIMER_FLAG_NO_MAPCHANGE);
	pack.WriteCell(GetClientUserId(client));
	pack.WriteFloat(flHealth / healTotalDuration);
	pack.WriteCell(RoundToNearest(healTotalDuration));
}

static Action KitSurvivalist_ReviveTimer(Handle timer, DataPack pack) {
	pack.Reset();
	int client = GetClientOfUserId(pack.ReadCell());
	if (!client || !IsPlayerAlive(client) || TeutonType[client] != TEUTON_NONE || dieingstate[client] <= 0) {
		return Plugin_Stop;
	}
	
	int HealthToGive = RoundFloat(pack.ReadFloat());
	SetEntityHealth(client, GetClientHealth(client) + HealthToGive);
	dieingstate[client] -= HealthToGive;
	
	if(dieingstate[client] < 1)
	{
		dieingstate[client] = 1;
	}
	
	int current = pack.ReadCell();
	if(current <= 1) {
		return Plugin_Stop;
	}
	
	pack.Position--;
	pack.WriteCell(current - 1, false);
	
	return Plugin_Continue;
}

/**
 * Status Callback.
 */
void KitSurvivalist_SteakAmount_Display(int attacker, int victim, StatusEffect Apply_MasterStatusEffect, E_StatusEffect Apply_StatusEffect, int SizeOfChar, char[] HudToDisplay)
{
	Format(HudToDisplay, SizeOfChar, "STEAK(%d)", 2 - SteakCounter[victim]);
	
	if(WeaponTimer[victim] == null)
	{
		int ArrayPosition = E_AL_StatusEffects[victim].FindValue(Apply_StatusEffect.BuffIndex, E_StatusEffect::BuffIndex);
		Apply_StatusEffect.TimeUntillOver = 0.0;
		E_AL_StatusEffects[victim].SetArray(ArrayPosition, Apply_StatusEffect);
	}
}