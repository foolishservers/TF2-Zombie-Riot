#pragma semicolon 1
#pragma newdecls required

static Handle h_Timer_Medicinal_Cannon_Management[MAXPLAYERS] = {null, ...};

static int Medicinal_Cannon_WeaponID[MAXPLAYERS];

static int Medicinal_Cannon_Charge[MAXPLAYERS];
static int Medicinal_Cannon_MaxCharge[MAXPLAYERS];
static bool Medicinal_Cannon_Mode[MAXPLAYERS];
static bool Medicinal_Cannon_SpecialShot[MAXPLAYERS];

#define SOUND_CANNON					"weapons/loose_cannon_shoot.wav"
#define SOUND_CANNON_UBER_READY		"weapons/vaccinator_charge_tier_04.wav"
#define SOUND_SHOTGUN_COCK_BACK		"playgamesound weapons/shotgun_cock_back.wav"
#define SOUND_SHOTGUN_COCK_FORWARD	"playgamesound weapons/shotgun_cock_forward.wav"
#define MEDICINAL_CANNON_MDL			"models/workshop/weapons/c_models/c_quadball/w_quadball_grenade.mdl"

public void Weapon_Medicinal_Cannon_Precache()
{
	PrecacheSound(SOUND_CANNON);
	PrecacheSound(SOUND_CANNON_UBER_READY);
	PrecacheModel(MEDICINAL_CANNON_MDL);
	Zero(Medicinal_Cannon_Charge);
	Zero(Medicinal_Cannon_MaxCharge);
	Zero(Medicinal_Cannon_WeaponID);
	Zero(Medicinal_Cannon_Mode);
	Zero(Medicinal_Cannon_SpecialShot);
}

public void Weapon_Medicinal_Cannon_Unequip(int client)
{
	Medicinal_Cannon_WeaponID[client] = -1;
	Medicinal_Cannon_MaxCharge[client] = 100;
	Handle later = h_Timer_Medicinal_Cannon_Management[client];
	h_Timer_Medicinal_Cannon_Management[client] = null;
	if(later != null)
		delete later;
}

public void Weapon_Medicinal_Cannon_Enable(int client, int weapon)
{
	Handle later = h_Timer_Medicinal_Cannon_Management[client];
	h_Timer_Medicinal_Cannon_Management[client] = null;
	if(later != null)
		delete later;
	DataPack pack;
	h_Timer_Medicinal_Cannon_Management[client] = CreateDataTimer(0.1, Timer_Management_Medicinal_Cannon, pack, TIMER_REPEAT);
	pack.WriteCell(client);
}

public void Weapon_Medicinal_Cannon_Deploy(int client, int weapon)
{
	if(IsValidEntity(weapon))
	{
		float MaxCharge = 100.0;
		MaxCharge += 100.0 * Attributes_GetOnWeapon(client, weapon, 8, true);
		Medicinal_Cannon_MaxCharge[client] = RoundToCeil(MaxCharge);
		fl_Charge_delay[weapon] = 0.0;
		Medicinal_Cannon_WeaponID[client] = EntIndexToEntRef(weapon);
		Weapon_Medicinal_Cannon_Enable(client, weapon);
	}
}

public void Weapon_Medicinal_Cannon_Holster(int client)
{
	Handle later = h_Timer_Medicinal_Cannon_Management[client];
	h_Timer_Medicinal_Cannon_Management[client] = null;
	if(later != null)
		delete later;
	Medicinal_Cannon_WeaponID[client] = -1;
}

static Action Timer_Management_Medicinal_Cannon(Handle timer, DataPack pack)
{
	pack.Reset();
	int client = pack.ReadCell();
	int weapon = EntRefToEntIndex(Medicinal_Cannon_WeaponID[client]);
	if(!IsValidClient(client) || !IsClientInGame(client) || !IsPlayerAlive(client) || !IsValidEntity(weapon))
	{
		h_Timer_Medicinal_Cannon_Management[client] = null;
		return Plugin_Stop;
	}
	float GameTime = GetGameTime();
	
	if(fl_Charge_delay[weapon] < GameTime)
	{
		Medicinal_Cannon_HUD(client);
		fl_Charge_delay[weapon] = GameTime + 0.5;
	}
	return Plugin_Continue;
}

static void Medicinal_Cannon_HUD(int client)
{
	if(Medicinal_Cannon_Charge[client] > Medicinal_Cannon_MaxCharge[client] && Medicinal_Cannon_Charge[client] < 9000)
	{
		EmitSoundToClient(client, SOUND_CANNON_UBER_READY, _, _, 120);
		Medicinal_Cannon_Charge[client] = 9001;
	}
	SetGlobalTransTarget(client);
	char C_point_hints[512]="";
	if(Medicinal_Cannon_Mode[client])
		Format(C_point_hints, sizeof(C_point_hints),
		"+==[%t]==+", "CMC Healing Mode");
	else
		Format(C_point_hints, sizeof(C_point_hints),
		"-==[%t]==-", "CMC Damage Mode");
	if(Medicinal_Cannon_SpecialShot[client])
		Format(C_point_hints, sizeof(C_point_hints),
		"%s\n[%t]", C_point_hints, "CMC SpecialShot Load");
	else if(Medicinal_Cannon_Charge[client] >= Medicinal_Cannon_MaxCharge[client])
		Format(C_point_hints, sizeof(C_point_hints),
		"%s\n[%t]", C_point_hints, "CMC Full Charge");
	else
		Format(C_point_hints, sizeof(C_point_hints),
		"%s\n[%t: %i％]", C_point_hints, "CMC AnyPer Charge", RoundToCeil((float(Medicinal_Cannon_Charge[client])/float(Medicinal_Cannon_MaxCharge[client]))*100.0));
		
	PrintHintText(client,"%s", C_point_hints);
}

public void Weapon_Medicinal_Cannon_R(int client, int weapon, bool crit, int slot)
{
	if(Medicinal_Cannon_SpecialShot[client])
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		return;
	}
	Medicinal_Cannon_Mode[client] =! Medicinal_Cannon_Mode[client];
	ClientCommand(client, "playgamesound weapons/vaccinator_toggle.wav");
	fl_Charge_delay[weapon] = 0.0;
}

public void Weapon_Medicinal_Cannon_M2(int client, int weapon, bool crit, int slot)
{
	if(Medicinal_Cannon_Charge[client] < Medicinal_Cannon_MaxCharge[client])
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client,  SyncHud_Notifaction, "%t", "Not enough Energy");
		return;
	}

	Medicinal_Cannon_SpecialShot[client] =! Medicinal_Cannon_SpecialShot[client];
	if(Medicinal_Cannon_SpecialShot[client])
		ClientCommand(client, SOUND_SHOTGUN_COCK_FORWARD);
	else
		ClientCommand(client, SOUND_SHOTGUN_COCK_BACK);
	fl_Charge_delay[weapon] = 0.0;
}

public void Weapon_Medicinal_Cannon_M1(int client, int weapon, bool crit, int slot)
{
	float RocketDMG=62.5;
	float RocketSpeed=800.0;
	float RocketRadius=EXPLOSION_RADIUS;
	
	bool IsBlue = (ZR_Get_Modifier() == 2 || (Arena_Mode() && GetTeam(client) == TFTeam_Blue));
	
	RocketSpeed*=Attributes_GetOnWeapon(client, weapon, 103);
	RocketDMG*=Attributes_GetOnWeapon(client, weapon, 8, true);
	RocketRadius*=Attributes_GetOnWeapon(client, weapon, 99);
	
	if(Medicinal_Cannon_SpecialShot[client])
		Medicinal_Cannon_Charge[client] = 0;
	
	float vecAngles[3], fVel[3];
	GetClientEyeAngles(client, vecAngles);
	
	vecAngles[0] -= 15.0;
	if(vecAngles[0] < -89.0)
		vecAngles[0] = -89.0;
	int Projectile=Wand_Projectile_Spawn(client, RocketSpeed, 5000.0/RocketSpeed, RocketDMG, 0, weapon, IsBlue ? "healshot_trail_blue" : "healshot_trail_red");
	GetAngleVectors(vecAngles, fVel, NULL_VECTOR, NULL_VECTOR);
	ScaleVector(fVel, RocketSpeed);
	TeleportEntity(Projectile, NULL_VECTOR, NULL_VECTOR, fVel);
	SetEntityCollisionGroup(Projectile, 0);
	
	Better_Gravity_Rocket(Projectile, 55.0);
	WandProjectile_ApplyFunctionToEntity(Projectile, Medicinal_Cannon_SpecialShot[client] ? (Medicinal_Cannon_Mode[client] ? Special_Healing_BombTouch : Special_Damage_BombTouch) : MedicinalBombTouch);
	fl_Charge_Duration[Projectile]=RocketRadius;
	fl_Dead_Ringer_Invis[Projectile]=Attributes_GetOnWeapon(client, weapon, Attrib_AddUberChargeOnHeal, true);
	RocketDMG = 90.0 * Attributes_GetOnWeapon(client, weapon, 8, true);
	
	if(Store_HasNamedItem(client, "Doctor Certificate"))
		RocketDMG *= 1.35;
	if(Store_HasNamedItem(client, "Professor Certificate"))
		RocketDMG *= 1.35;
	if(Store_HasNamedItem(client, "Death Certificate"))
		RocketDMG *= 1.5;
	if(Store_HasNamedItem(client, "Reaper's Certificate"))
		RocketDMG *= 1.5;
	if(Store_HasNamedItem(client, "Hell's Certificate"))
		RocketDMG *= 1.65;
	if(Store_HasNamedItem(client, "Medic's Lost Medical Lisence"))
		RocketDMG *= 1.5;
	if(Store_HasNamedItem(client, "Helena's Elite Medicine"))
		RocketDMG *= 1.65;
	
	fl_Charge_delay[Projectile] = RocketDMG;
	
	Projectile=ApplyCustomModelToWandProjectile(Projectile, MEDICINAL_CANNON_MDL, 1.33, "");
	if(IsBlue)
		SetEntityRenderColor(Projectile, 0, 0, 255, 255);
	else
		SetEntityRenderColor(Projectile, 255, 0, 0, 255);
	
	EmitSoundToAll(SOUND_CANNON, client, SNDCHAN_STATIC, 80, _, 1.0);
	
	if(Medicinal_Cannon_SpecialShot[client])
	{
		Ability_Apply_Cooldown(client, 2, 35.0, weapon);
		Medicinal_Cannon_SpecialShot[client] = false;
	}
}

static void Special_Healing_BombTouch(int entity, int target)
{
	int particle = EntRefToEntIndex(i_WandParticle[entity]);
	int owner = EntRefToEntIndex(i_WandOwner[entity]);
	int weapon = EntRefToEntIndex(i_WandWeapon[entity]);
	if(target > 0 && target < MAXENTITIES)
		Set_HitDetectionCooldown(entity, target, FAR_FUTURE);
	else
	{
		float POS[3]; GetAbsOrigin(entity, POS);
		makeexplosion(entity, POS, 0, 0);
		DataPack pack;
		CreateDataTimer(0.1, Timer_CMC_SpecialAoE, pack, TIMER_FLAG_NO_MAPCHANGE|TIMER_REPEAT);
		pack.WriteCell(GetClientUserId(owner));
		pack.WriteFloatArray(POS, 3);
		pack.WriteFloat(fl_Charge_Duration[entity]);
		pack.WriteFloat(f_WandDamage[entity]);
		pack.WriteFloat(GetGameTime() + (4.0 * Attributes_Get(weapon, 314, 1.0)));
		pack.WriteCell(EntIndexToEntRef(weapon));
		pack.WriteCell(1);
		
		if(IsValidEntity(particle))
			RemoveEntity(particle);
		RemoveEntity(entity);
	}
}

static void Special_Damage_BombTouch(int entity, int target)
{
	int particle = EntRefToEntIndex(i_WandParticle[entity]);
	int owner = EntRefToEntIndex(i_WandOwner[entity]);
	int weapon = EntRefToEntIndex(i_WandWeapon[entity]);
	if(target > 0 && target < MAXENTITIES)
		Set_HitDetectionCooldown(entity, target, FAR_FUTURE);
	else
	{
		float POS[3]; GetAbsOrigin(entity, POS);
		makeexplosion(entity, POS, 0, 0);
		DataPack pack;
		CreateDataTimer(0.1, Timer_CMC_SpecialAoE, pack, TIMER_REPEAT);
		pack.WriteCell(GetClientUserId(owner));
		pack.WriteFloatArray(POS, 3);
		pack.WriteFloat(fl_Charge_Duration[entity]);
		pack.WriteFloat(f_WandDamage[entity]);
		pack.WriteFloat(GetGameTime() + (4.0 * Attributes_Get(weapon, 314, 1.0)));
		pack.WriteCell(EntIndexToEntRef(weapon));
		pack.WriteCell(0);
		
		if(IsValidEntity(particle))
			RemoveEntity(particle);
		RemoveEntity(entity);
	}
}

static Action Timer_CMC_SpecialAoE(Handle timer, DataPack pack)
{
	pack.Reset();
	int client = GetClientOfUserId(pack.ReadCell());
	if(IsValidClient(client))
	{
		float POS[3], Radius, CMCDamage, Duration;
		pack.ReadFloatArray(POS, 3);
		Radius = pack.ReadFloat();
		CMCDamage = pack.ReadFloat();
		Duration = pack.ReadFloat();
		int weapon = EntRefToEntIndex(pack.ReadCell());
		bool Healing = (pack.ReadCell() == 1);
	
		POS[2] += 3.5;
		spawnRing_Vectors(POS, Radius * 2.0, 0.0, 0.0, 10.0, "materials/sprites/laserbeam.vmt", 100, 150, 255, 175, 1, 0.1, 5.0, 0.1, 3);	
	
		if(Healing)
		{
			ArrayList HitEntitiesSphereExplosionTrace = new ArrayList();
			DoAllysExlosionTraceCheck(POS, Radius, client, false, HitEntitiesSphereExplosionTrace);
			int length = HitEntitiesSphereExplosionTrace.Length;
			if(length > 0)
			{
				static float distance[MAXENTITIES];
				static float VicPos[MAXENTITIES][3];
				for(int i = length - 1; i >= 0; i--)
				{
					int entity_traced = HitEntitiesSphereExplosionTrace.Get(i);
					
					WorldSpaceCenter(entity_traced, VicPos[entity_traced]);
					distance[entity_traced] = GetVectorDistance(VicPos[entity_traced], POS, true);
					if(distance[entity_traced] > (Radius * Radius))
					{
						HitEntitiesSphereExplosionTrace.Erase(i);
						continue;
					}
				}
			}
			float damage_reduction = 1.0;
			length = HitEntitiesSphereExplosionTrace.Length;
			if(length > 0)
			{
				for(int repeatloop = 0; repeatloop < 12 && length > 0; repeatloop++)
				{
					float ClosestLowHp;
					int LowHpIndex;
					for(int i = 0; i < length; i++)
					{
						int entity_traced = HitEntitiesSphereExplosionTrace.Get(i);
						float HPer = float(GetEntProp(entity_traced, Prop_Data, "m_iHealth"))/float(ReturnEntityMaxHealth(entity_traced));
						if(ClosestLowHp)
						{
							if(HPer < ClosestLowHp) 
							{
								LowHpIndex = i;
								ClosestLowHp = HPer;  
							}
						}
						else
						{
							LowHpIndex = i;
							ClosestLowHp = HPer;
						}
					}
					int LowHPTarget = HitEntitiesSphereExplosionTrace.Get(LowHpIndex);
					HitEntitiesSphereExplosionTrace.Erase(LowHpIndex);
					length--;
					
					if(IsValidEntity(LowHPTarget))
					{
						if(LowHPTarget <= MaxClients && dieingstate[LowHPTarget] > 0)
						{
							if(i_CurrentEquippedPerk[client] & PERK_REGENE)
							{
								SetEntityHealth(LowHPTarget,  GetClientHealth(LowHPTarget) + 20);
								int savelive = dieingstate[LowHPTarget];
								savelive -= 10;
								if(savelive < 1)
									savelive = 1;
								dieingstate[LowHPTarget] = savelive;
							}
							else
							{
								SetEntityHealth(LowHPTarget,  GetClientHealth(LowHPTarget) + 10);
								int savelive = dieingstate[LowHPTarget];
								savelive -= 5;
								if(savelive < 1)
									savelive = 1;
								dieingstate[LowHPTarget] = savelive;
							}
						}
						else if(IsValidAlly(client, LowHPTarget))
						{
							float TotalHeal = CMCDamage;
							float HPer = float(GetEntProp(LowHPTarget, Prop_Data, "m_iHealth"))/float(ReturnEntityMaxHealth(LowHPTarget));
							if(HPer<0.35)
								TotalHeal *= 1.25;
							else
								TotalHeal *= 0.8;
							if(f_TimeUntillNormalHeal[LowHPTarget] - 2.0 > GetGameTime())
								TotalHeal *= 0.5;
							TotalHeal *= damage_reduction;
							HealEntityGlobal(client, LowHPTarget, TotalHeal, 1.0, 0.0);
							
							if(IsValidClient(LowHPTarget))
							{
								TF2_AddCondition(LowHPTarget, TFCond_UberBulletResist, 1.2);
								TF2_AddCondition(LowHPTarget, TFCond_UberBlastResist, 1.2);
								TF2_AddCondition(LowHPTarget, TFCond_UberFireResist, 1.2);
							}
							ApplyStatusEffect(client, LowHPTarget, "Healing Resolve", 3.0);
							ApplyStatusEffect(client, LowHPTarget, "UBERCHARGED", 1.2);
							
							damage_reduction *= EXPLOSION_AOE_DAMAGE_FALLOFF;
						}
					}
				}
			}
			delete HitEntitiesSphereExplosionTrace;
		}
		else if(IsValidEntity(weapon))
			Explode_Logic_Custom(CMCDamage * 0.2, client, client, weapon, POS, Radius, .FunctionToCallOnHit = CMC_AoEDamage);
	
		if(Duration < GetGameTime())
			return Plugin_Stop;
		return Plugin_Continue;
	}
	return Plugin_Stop;
}

static void MedicinalBombTouch(int entity, int target)
{
	int particle = EntRefToEntIndex(i_WandParticle[entity]);
	int owner = EntRefToEntIndex(i_WandOwner[entity]);
	int weapon = EntRefToEntIndex(i_WandWeapon[entity]);
	
	if(!IsValidEntity(weapon) || !IsValidClient(owner))
	{
		if(IsValidEntity(particle))
			RemoveEntity(particle);
		RemoveEntity(entity);
		return;
	}
	
	float ProjectilePos[3];GetAbsOrigin(entity, ProjectilePos);
	makeexplosion(entity, ProjectilePos, 0, 0);
	ArrayList HitEntitiesSphereExplosionTrace = new ArrayList();
	DoAllysExlosionTraceCheck(ProjectilePos, fl_Charge_Duration[entity], owner, false, HitEntitiesSphereExplosionTrace);
	int length = HitEntitiesSphereExplosionTrace.Length;
	if(length > 0)
	{
		static float distance[MAXENTITIES];
		static float VicPos[MAXENTITIES][3];
		for(int i = length - 1; i >= 0; i--)
		{
			int entity_traced = HitEntitiesSphereExplosionTrace.Get(i);
			
			WorldSpaceCenter(entity_traced, VicPos[entity_traced]);
			distance[entity_traced] = GetVectorDistance(VicPos[entity_traced], ProjectilePos, true);
			if(distance[entity_traced] > (fl_Charge_Duration[entity] * fl_Charge_Duration[entity]) || owner==entity_traced)
			{
				HitEntitiesSphereExplosionTrace.Erase(i);
				continue;
			}
		}
	}
	float damage_reduction = 1.0;
	length = HitEntitiesSphereExplosionTrace.Length;
	if(length > 0)
	{
		for(int repeatloop = 0; repeatloop < 12 && length > 0; repeatloop++)
		{
			float ClosestLowHp;
			int LowHpIndex;
			for(int i = 0; i < length; i++)
			{
				int entity_traced = HitEntitiesSphereExplosionTrace.Get(i);
				float HPer = float(GetEntProp(entity_traced, Prop_Data, "m_iHealth"))/float(ReturnEntityMaxHealth(entity_traced));
				if(ClosestLowHp)
				{
					if(HPer < ClosestLowHp) 
					{
						LowHpIndex = i;
						ClosestLowHp = HPer;  
					}
				}
				else
				{
					LowHpIndex = i;
					ClosestLowHp = HPer;
				}
			}
			int LowHPTarget = HitEntitiesSphereExplosionTrace.Get(LowHpIndex);
			HitEntitiesSphereExplosionTrace.Erase(LowHpIndex);
			length--;
			
			if(IsValidEntity(LowHPTarget))
			{
				if(LowHPTarget <= MaxClients && dieingstate[LowHPTarget] > 0)
				{
					if(i_CurrentEquippedPerk[owner] & PERK_REGENE)
					{
						SetEntityHealth(LowHPTarget,  GetClientHealth(LowHPTarget) + 20);
						int savelive = dieingstate[LowHPTarget];
						savelive -= 10;
						if(savelive < 1)
							savelive = 1;
						dieingstate[LowHPTarget] = savelive;
					}
					else
					{
						SetEntityHealth(LowHPTarget,  GetClientHealth(LowHPTarget) + 10);
						int savelive = dieingstate[LowHPTarget];
						savelive -= 5;
						if(savelive < 1)
							savelive = 1;
						dieingstate[LowHPTarget] = savelive;
					}
				}
				else if(IsValidAlly(owner, LowHPTarget))
				{
					float TotalHeal = f_WandDamage[entity];
					float HPer = float(GetEntProp(LowHPTarget, Prop_Data, "m_iHealth"))/float(ReturnEntityMaxHealth(LowHPTarget));
					if(HPer<0.35)
						TotalHeal *= 1.25;
					else
						TotalHeal *= 0.8;
					if(f_TimeUntillNormalHeal[LowHPTarget] - 2.0 > GetGameTime())
						TotalHeal *= 0.5;
					TotalHeal *= damage_reduction;
					TotalHeal = float(HealEntityGlobal(owner, LowHPTarget, TotalHeal, 1.0, 0.0,
					.AddUberCharge = Attributes_GetOnWeapon(owner, weapon, Attrib_AddUberChargeOnHeal, true)));
					if(TotalHeal > 0.0)	
					{
						if(RoundToCeil(Attributes_Get(weapon, Attrib_PapNumber, 0.0))==1)
							Medicinal_Cannon_Charge[owner] += RoundToCeil(TotalHeal * (Ability_Check_Cooldown(entity, 2, weapon) > 0.0 && !CvarInfiniteCash.BoolValue ? 0.025 : 0.05));
					}
					ApplyStatusEffect(owner, LowHPTarget, "Healing Resolve", 3.0);
					damage_reduction *= EXPLOSION_AOE_DAMAGE_FALLOFF;
				}
			}
		}
	}
	delete HitEntitiesSphereExplosionTrace;
	
	Explode_Logic_Custom(fl_Charge_delay[entity], owner, owner, weapon, ProjectilePos, fl_Charge_Duration[entity], Attributes_Get(weapon, 117, 0.44), .FunctionToCallOnHit = RoundToCeil(Attributes_Get(weapon, Attrib_PapNumber, 0.0))==1 ? CMC_ADDCharge : INVALID_FUNCTION);
	if(RoundToCeil(Attributes_Get(weapon, Attrib_PapNumber, 0.0))==1)
		Medicinal_Cannon_HUD(owner);
	if(IsValidEntity(particle))
		RemoveEntity(particle);
	RemoveEntity(entity);
}

static void CMC_ADDCharge(int entity, int victim, float damage, int weapon)
{
	Medicinal_Cannon_Charge[entity] += RoundToCeil(damage * (Ability_Check_Cooldown(entity, 2, weapon) > 0.0 && !CvarInfiniteCash.BoolValue ? 0.0075 : 0.015));
}

static void CMC_AoEDamage(int entity, int victim, float damage, int weapon)
{
	ApplyStatusEffect(entity, victim, "Silenced", 3.0);
	ApplyStatusEffect(entity, victim, "Sticky chemical", 3.0);
}

public void DoAllysExlosionTraceCheck(const float pos1[3], float radius, int entity, bool BuildingDetection, ArrayList HitEntitiesSphereExplosionTrace)
{
	DataPack packFilter = new DataPack();
	packFilter.WriteCell(HitEntitiesSphereExplosionTrace);
	packFilter.WriteCell(entity);
	TR_EnumerateEntitiesSphere(pos1, radius, PARTITION_NON_STATIC_EDICTS, BuildingDetection ? TraceEntityAllyAndBuildingInRange : TraceEntityAllyInRange, packFilter);

	delete packFilter;
}

static bool TraceEntityAllyAndBuildingInRange(int entity, DataPack packFilter)
{
	packFilter.Reset();
	ArrayList HitEntitiesSphereExplosionTrace = packFilter.ReadCell();
	int filterentity = packFilter.ReadCell();
	if(IsValidAlly(filterentity, entity) || (IsValidEntity(entity) && i_IsABuilding[entity] && GetTeam(filterentity) == GetTeam(entity)))
		HitEntitiesSphereExplosionTrace.Push(entity);
	return true;
}

static bool TraceEntityAllyInRange(int entity, DataPack packFilter)
{
	packFilter.Reset();
	ArrayList HitEntitiesSphereExplosionTrace = packFilter.ReadCell();
	int filterentity = packFilter.ReadCell();
	if(IsValidAlly(filterentity, entity))
		HitEntitiesSphereExplosionTrace.Push(entity);
	return true;
}