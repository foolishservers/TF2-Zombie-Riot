#pragma semicolon 1
#pragma newdecls required

#define SOUND_DOUBLEBARREL		"weapons/scatter_gun_double_shoot.wav"
#define SOUND_DOUBLEBARREL_CRIT	"weapons/scatter_gun_double_shoot_crit.wav"

enum struct DoubleBarrelEnum
{
	int target;
	float damage;
}

public void Weapon_DoubleBarrel_Precache()
{
	PrecacheSound(SOUND_DOUBLEBARREL);
	PrecacheSound(SOUND_DOUBLEBARREL_CRIT);
}

public void Weapon_DoubleBarrel_M1(int client, int weapon, bool &crit, int slot)
{
	float Origin[3], Angles[3];
	GetClientEyePosition(client, Origin);
	GetClientEyeAngles(client, Angles);
	float damage = 20.0;
	bool b_IsCrit;
	Player_Laser_Logic Laser;
	Laser.client = client;
	Laser.max_targets = 5;
	Laser.MaxDist = 2000.0;	//nouse
	Laser.weapon = weapon;
	Laser.Radius = 1.0;
	Laser.damagetype = DMG_BULLET;
	Laser.target_hitfalloff = LASER_AOE_DAMAGE_FALLOFF*0.9;
	Laser.range_hitfalloff = 1.0;	//nouse
	
	int ExtraPellets = RoundToCeil(6.0 * Attributes_Get(weapon, 45, 1.0));
	
	if(Inv_Slug_Shell_Pouch[client])
	{
		ExtraPellets = 1;
		damage *= 0.6;
		Laser.max_targets = 10;
	}
	
	ArrayList targetList = new ArrayList(sizeof(DoubleBarrelEnum));
	
	for(int i = 1; i <= ExtraPellets; i++)
	{
		Laser.Damage = damage;
		float accurate = Attributes_Get(weapon, 106, 1.0);
		
		float x = GetRandomFloat( -0.03 * accurate, 0.03 * accurate ) + GetRandomFloat( -0.03 * accurate, 0.03 * accurate );
		float y = GetRandomFloat( -0.03 * accurate, 0.03 * accurate ) + GetRandomFloat( -0.03 * accurate, 0.03 * accurate );
		
		if (i==1)
		{
			x=0.0;
			y=0.0;
		}
		
		static float vAngles[3], vOrigin[3], vecRight[3], vecUp[3];
		GetClientEyePosition(client, vOrigin);
		GetClientEyeAngles(client, vAngles);
		GetAngleVectors(vAngles, vAngles, vecRight, vecUp);
		
		static float vecDir[3];
		vecDir[0] = vAngles[0] + x * vecRight[0] + y * vecUp[0]; 
		vecDir[1] = vAngles[1] + x * vecRight[1] + y * vecUp[1]; 
		vecDir[2] = vAngles[2] + x * vecRight[2] + y * vecUp[2]; 
		NormalizeVector(vecDir, vecDir);
		GetVectorAngles(vecDir, vecDir);
		Laser.DoForwardTrace_Custom(vecDir, vOrigin);
		
		float vecNormal[3];
		MakeVectorFromPoints(Laser.Start_Point, Laser.End_Point, vecNormal);
		GetVectorAngles(vecNormal, vecNormal);
		CreateParticle("impact_concrete", Laser.End_Point, vecNormal);
		Laser.Detect_Targets();
		
		for(int loop = 0; loop < sizeof(i_Ruina_Laser_BEAM_HitDetected); loop++)
		{
			int victim = i_Ruina_Laser_BEAM_HitDetected[loop];
			if(!victim)
				break;
			
			accurate = Laser.Damage;
			bool b_HeadShot;
			
			b_LagCompNPC_No_Layers = true;
			StartLagCompensation_Base_Boss(client);
			
			Handle trace = TR_TraceRayFilterEx(Laser.Start_Point, vecNormal, MASK_SHOT, RayType_Infinite, Trace_IsHeadShot, victim);
			
			if((f_HeadshotDamageMultiNpc[victim] <= 0.0 || b_CannotBeHeadshot[victim]) && TR_GetHitGroup(trace) == HITGROUP_HEAD)
			{
				SniperRifle_HeadShot[client]=false;
				GetEntPropVector(victim, Prop_Data, "m_vecAbsOrigin", vAngles);
				if(b_BoundingBoxVariant[victim] == BBV_Giant)
				{
					vAngles[2] += 120.0;
				}
				else
				{
					vAngles[2] += 82.0;
				}
				TE_ParticleInt(g_particleMissText, vAngles);
				TE_SendToClient(client);
				EmitSoundToClient(client, "physics/metal/metal_box_impact_bullet1.wav", victim, SNDCHAN_STATIC, NORMAL_ZOMBIE_SOUNDLEVEL, _, NORMAL_ZOMBIE_VOLUME, GetRandomInt(95, 105));
				accurate=0.0;
			}
			else if(!i_NpcIsABuilding[victim] && f_HeadshotDamageMultiNpc[victim] > 0.0 && !b_CannotBeHeadshot[victim] && TR_GetHitGroup(trace) == HITGROUP_HEAD)
			{
				b_IsCrit = true;
				b_HeadShot = true;
			}
			
			delete trace;
			
			FinishLagCompensation_Base_boss(.client = client);
			
			if(accurate > 0.0)
			{
				//CalcCorrectCWeaponDMG에서 Falloff를 해줌
				/*float playerPos[3]; WorldSpaceCenter(victim, playerPos);
				float Dist = GetVectorDistance(vOrigin, playerPos);

				float Ratio = Dist / Laser.MaxDist;
				accurate = accurate + (Laser.range_hitfalloff-accurate) * Ratio;*/
				accurate = CalcCorrectCWeaponDMG(victim, client, client, accurate,
				Laser.damagetype, weapon, _,
				_, ZR_DAMAGE_NONE, b_HeadShot, b_HeadShot ? 2 : 0, true);
				
				DoubleBarrelEnum targetEnum;
				targetEnum.target = victim;
				targetEnum.damage = accurate;
				
				targetList.PushArray(targetEnum);
				
				Laser.Damage *= Laser.target_hitfalloff;
			}
		}
		
		CalcCorrectWeaponShootPosition({ 60.9, 13.1, -15.1 }, vOrigin, vecNormal);
		TE_Particle(b_IsCrit ? "bullet_tracer01_red_crit" : "bullet_tracer01_red", vOrigin, _, vecNormal, .controlpoint = 1, .controlpointattachment = PATTACH_WORLDORIGIN, .controlpointoffset = Laser.End_Point);
	}
	
	//Fuck
	DoubleBarrelEnum targetEnum;
	
	int length = targetList.Length;
	for(int i; i < length; i++)
	{
		targetList.GetArray(i, targetEnum);
		
		int target = targetEnum.target;
		
		if(IsValidEntity(target) && IsValidEnemy(client, target, true, true))
			SDKHooks_TakeDamage(target, client, client, targetEnum.damage, Laser.damagetype, weapon, NULL_VECTOR, NULL_VECTOR, false, ZR_DAMAGE_NONE);
	}
	
	delete targetList;
	
	if(HasSpecificBuff(client, "Weapon Overclock"))
		b_IsCrit=true;
	
	EmitSoundToAll(b_IsCrit ? SOUND_DOUBLEBARREL_CRIT : SOUND_DOUBLEBARREL, client, SNDCHAN_STATIC, 80, _, 1.0);
}

static bool Trace_IsHeadShot(int entity, int contentsMask, int victim)
{
	if(IsValidEntity(entity))
	{
		if(entity == victim)
			return true;
	}
	return false;
}