#pragma semicolon 1
#pragma newdecls required

static char wand_plasma_shoot_sound[][] = {
	"ui/hitsound_vortex1.wav",
	"ui/hitsound_vortex2.wav",
};

static char wand_plasma_m2_sound[] = "ui/killsound_vortex.wav";

static int  wand_plasma_current_pap[MAXPLAYERS + 1];
static bool wand_plasma_enabled[MAXPLAYERS + 1];

static bool is_there_any_wand_plasma;

/**
 * Plasma Executioner
 */
static bool wand_plasma_alt2_melee_mode[MAXPLAYERS + 1];

methodmap WandPlasmaProjectile < CClotBody
{
	property int m_iPenetrateCount
	{
		public get()			{ return i_GunAmmo[this.index]; }
		public set(int value) 	{ i_GunAmmo[this.index] = value; }
	}
	
	property float m_flPlasmaDamage
	{
		public get()				{ return fl_AbilityOrAttack[this.index][0]; }
		public set(float value) 	{ fl_AbilityOrAttack[this.index][0] = value; }
	}
}

methodmap WandPlasmaAltProjectile < WandPlasmaProjectile
{
	property float m_flHealingAmount
	{
		public get()				{ return fl_AbilityOrAttack[this.index][1]; }
		public set(float value) 	{ fl_AbilityOrAttack[this.index][1] = value; }
	}
	
	property float m_flSelfTouchAllowTime
	{
		public get()				{ return fl_AbilityOrAttack[this.index][2]; }
		public set(float value) 	{ fl_AbilityOrAttack[this.index][2] = value; }
	}
	
	property float m_flProjectileSpeed
	{
		public get()				{ return fl_AbilityOrAttack[this.index][3]; }
		public set(float value) 	{ fl_AbilityOrAttack[this.index][3] = value; }
	}
	
	property float m_flProjectileThinkTime
	{
		public get()				{ return fl_AbilityOrAttack[this.index][4]; }
		public set(float value) 	{ fl_AbilityOrAttack[this.index][4] = value; }
	}
}

methodmap WandPlasmaAlt2Projectile < WandPlasmaProjectile
{
	property int m_iMaxTargetHits
	{
		public get()			{ return i_GunAmmo[this.index]; }
		public set(int value) 	{ i_GunAmmo[this.index] = value; }
	}
	
	property float m_flProjectileRadius
	{
		public get()				{ return fl_AbilityOrAttack[this.index][1]; }
		public set(float value) 	{ fl_AbilityOrAttack[this.index][1] = value; }
	}
}

public void Weapon_Wand_Plasma_MapStart()
{
	Zero(wand_plasma_current_pap);
	Zero(wand_plasma_enabled);
	Zero(wand_plasma_alt2_melee_mode);
	
	PrecacheSoundArray(wand_plasma_shoot_sound);
	PrecacheSound(wand_plasma_m2_sound);
}

public void Weapon_Wand_Plasma_Enable(int client, int weapon)
{
	wand_plasma_enabled[client] = true;
	is_there_any_wand_plasma = true;
	
	wand_plasma_current_pap[client] = RoundFloat(Attributes_Get(weapon, 122, 0.0));
	
	if(wand_plasma_current_pap[client] < 0)
		wand_plasma_current_pap[client] = 0;
}

public void Weapon_Wand_Plasma_Unequip(int client)
{
	wand_plasma_alt2_melee_mode[client] = false;
	wand_plasma_enabled[client] = false;
	
	Weapon_Wand_Plasma_CheckUser();
}

public void Weapon_Wand_Plasma_RoundReset()
{
	Zero(wand_plasma_current_pap);
	Zero(wand_plasma_enabled);
	Zero(wand_plasma_alt2_melee_mode);
	
	is_there_any_wand_plasma = false;
}

bool IsThere_Wand_Plasma()
{
	return is_there_any_wand_plasma;
}

static void Weapon_Wand_Plasma_CheckUser()
{
	for(int client = 1; client <= MaxClients; client++)
	{
		if(wand_plasma_enabled[client])
			return;
	}
	
	is_there_any_wand_plasma = false;
}


/**
 * Normal Version.
 */

public void Weapon_Wand_Plasma_M1(int client, int weapon, bool crit, int slot)
{
	int mana_cost = RoundToCeil(Attributes_Get(weapon, 733, 1.0));
	
	if(mana_cost <= Current_Mana[client])
	{
		float damage = 65.0;
		damage *= Attributes_Get(weapon, 410, 1.0);
		
		SDKhooks_SetManaRegenDelayTime(client, 1.0);
		Mana_Hud_Delay[client] = 0.0;
		
		Current_Mana[client] -= mana_cost;
		
		delay_hud[client] = 0.0;
			
		float speed = 1600.0;
		speed *= Attributes_Get(weapon, 103, 1.0);
		speed *= Attributes_Get(weapon, 104, 1.0);
		speed *= Attributes_Get(weapon, 475, 1.0);
		
		float time = 1600.0 / speed;
		time *= Attributes_Get(weapon, 101, 1.0);
		time *= Attributes_Get(weapon, 102, 1.0);
		
		EmitSoundToAll(wand_plasma_shoot_sound[GetRandomInt(0, sizeof(wand_plasma_shoot_sound) - 1)], client, SNDCHAN_WEAPON, 55, _, 0.75);
		
		int entity = Wand_Projectile_Spawn(client, speed, time, damage, 0, weapon, "unusual_playful_purple_baseglow");
		if (entity > -1)
		{
			WandProjectile_ApplyFunctionToEntity(entity, Weapon_Wand_Plasma_ProjectileTouch);
			
			WandPlasmaProjectile projectile = view_as<WandPlasmaProjectile>(entity);
			projectile.m_iPenetrateCount = 1;
			projectile.m_flPlasmaDamage = damage * (0.25 + ((4 - wand_plasma_current_pap[client]) * 0.05));
		}
	}
	else
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client,  SyncHud_Notifaction, "%t", "Not Enough Mana", mana_cost);
	}
}

public void Weapon_Wand_Plasma_M2(int client, int weapon, bool crit, int slot)
{
	float cooldown = Ability_Check_Cooldown(client, slot);
	if(cooldown > 0.0)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client, SyncHud_Notifaction, "%t", "Ability has cooldown", cooldown);
		return;
	}
	
	int mana_cost = RoundToCeil(20.0 * Attributes_Get(weapon, 733, 1.0));
	
	if(mana_cost <= Current_Mana[client])
	{
		float damage = 100.0;
		damage *= Attributes_Get(weapon, 410, 1.0);
		
		float healing = float(wand_plasma_current_pap[client]);
		healing *= Attributes_Get(weapon, Attrib_DummyValue1, 1.0);
		
		float armor = float(wand_plasma_current_pap[client]) * 0.1;
		
		SDKhooks_SetManaRegenDelayTime(client, 1.0);
		Mana_Hud_Delay[client] = 0.0;
		
		Current_Mana[client] -= mana_cost;
		
		delay_hud[client] = 0.0;
		
		Rogue_OnAbilityUse(client, weapon);
		Ability_Apply_Cooldown(client, slot, 20.0);
		
		float radius = 750.0;
		radius *= Attributes_Get(weapon, 103, 1.0);
		radius *= Attributes_Get(weapon, 104, 1.0);
		radius *= Attributes_Get(weapon, 475, 1.0);
		radius *= Attributes_Get(weapon, 101, 1.0);
		radius *= Attributes_Get(weapon, 102, 1.0);
		
		EmitSoundToAll(wand_plasma_m2_sound, client, SNDCHAN_WEAPON, 65, _, 0.75);
		
		float pos[3];
		GetClientAbsOrigin(client, pos);
		
		Cheese_BeamEffect(pos, 1.0, radius * 2.0, 0.35, 10.0);
		Cheese_BeamEffect(pos, 1.0, radius * 2.0, 1.05, 7.5);
		Cheese_BeamEffect(pos, 1.0, radius * 2.0, 1.4, 5.0);
		
		Explode_Logic_Custom(damage, client, client, weapon, pos, radius, .FunctionToCallBeforeHit = Weapon_Wand_Plasma_ElementalPulse);
		
		int count = 12 + (wand_plasma_current_pap[client]);
		Weapon_Wand_Plasma_HealingPulse(client, pos, radius * radius, healing, armor, count);
	}
	else
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client,  SyncHud_Notifaction, "%t", "Not Enough Mana", mana_cost);
	}
}

public void Weapon_Wand_Plasma_R(int client, int weapon, bool crit, int slot)
{
	float cooldown = Ability_Check_Cooldown(client, slot);
	if(cooldown > 0.0)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client, SyncHud_Notifaction, "%t", "Ability has cooldown", cooldown);
		return;
	}
	
	int mana_cost = RoundToCeil(35.0 * Attributes_Get(weapon, 733, 1.0));
	
	if(mana_cost <= Current_Mana[client])
	{
		SDKhooks_SetManaRegenDelayTime(client, 1.0);
		Mana_Hud_Delay[client] = 0.0;
		
		Current_Mana[client] -= mana_cost;
		
		delay_hud[client] = 0.0;
		
		ApplyStatusEffect(client, client, "Plasmatic Rampage", 10.0);
		
		EmitSoundToAll("items/powerup_pickup_haste.wav", client, SNDCHAN_WEAPON);
		
		float pos[3];
		GetClientAbsOrigin(client, pos);
		
		int particle = ParticleEffectAt(pos, "utaunt_arcane_purple_base", 10.0);
		if(IsValidEntity(particle))
		{
			SetParent(client, particle);
		}
		
		Rogue_OnAbilityUse(client, weapon);
		Ability_Apply_Cooldown(client, slot, 35.0);
	}
	else
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client,  SyncHud_Notifaction, "%t", "Not Enough Mana", mana_cost);
	}
}


/**
 * Alt version 1.
 */

public void Weapon_Wand_Plasma_Alt_M1(int client, int weapon, bool crit, int slot)
{
	int mana_cost = RoundToCeil(Attributes_Get(weapon, 733, 1.0));
	
	if(mana_cost <= Current_Mana[client])
	{
		float damage = 100.0;
		damage *= Attributes_Get(weapon, 410, 1.0);
		
		SDKhooks_SetManaRegenDelayTime(client, 1.0);
		Mana_Hud_Delay[client] = 0.0;
		
		Current_Mana[client] -= mana_cost;
		
		delay_hud[client] = 0.0;
		
		float speed = 1250.0;
		speed *= Attributes_Get(weapon, 103, 1.0);
		speed *= Attributes_Get(weapon, 104, 1.0);
		speed *= Attributes_Get(weapon, 475, 1.0);
		
		float time = 1250.0 / speed;
		time *= Attributes_Get(weapon, 101, 1.0);
		time *= Attributes_Get(weapon, 102, 1.0);
		
		EmitSoundToAll(wand_plasma_shoot_sound[GetRandomInt(0, sizeof(wand_plasma_shoot_sound) - 1)], client, SNDCHAN_WEAPON, 55, _, 0.75);
		
		int entity = Wand_Projectile_Spawn(client, speed, time, damage, 0, weapon, "unusual_breaker_purple_parent");
		if (entity > -1)
		{
			WandProjectile_ApplyFunctionToEntity(entity, Weapon_Wand_Plasma_ProjectileTouch);
			
			WandPlasmaProjectile projectile = view_as<WandPlasmaProjectile>(entity);
			projectile.m_iPenetrateCount = (wand_plasma_current_pap[client] + 1);
			projectile.m_flPlasmaDamage = damage * (0.1 + ((5 - wand_plasma_current_pap[client]) * 0.05));
		}
	}
	else
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client,  SyncHud_Notifaction, "%t", "Not Enough Mana", mana_cost);
	}
}

public void Weapon_Wand_Plasma_Alt_M2(int client, int weapon, bool crit, int slot)
{
	float cooldown = Ability_Check_Cooldown(client, slot);
	if(cooldown > 0.0)
	{
		return;
	}
	
	int mana_cost = RoundToCeil(1.5 * Attributes_Get(weapon, 733, 1.0));
	
	if(mana_cost <= Current_Mana[client])
	{
		float damage = 50.0;
		damage *= Attributes_Get(weapon, 410, 1.0);
		
		float healing = float(wand_plasma_current_pap[client]);
		healing *= Attributes_Get(weapon, Attrib_DummyValue1, 1.0);
		
		SDKhooks_SetManaRegenDelayTime(client, 1.0);
		Mana_Hud_Delay[client] = 0.0;
		
		Current_Mana[client] -= mana_cost;
		
		delay_hud[client] = 0.0;
		
		float speed = 1600.0;
		speed *= Attributes_Get(weapon, 103, 1.0);
		speed *= Attributes_Get(weapon, 104, 1.0);
		speed *= Attributes_Get(weapon, 475, 1.0);
		
		float time = 4800.0 / speed;
		time *= Attributes_Get(weapon, 101, 1.0);
		time *= Attributes_Get(weapon, 102, 1.0);
		
		EmitSoundToAll(wand_plasma_shoot_sound[GetRandomInt(0, sizeof(wand_plasma_shoot_sound) - 1)], client, SNDCHAN_WEAPON, 55, _, 0.75);
		
		int entity = Wand_Projectile_Spawn(client, speed, time, damage, 0, weapon, "eyeboss_projectile");
		if (entity > -1)
		{
			// Turning on this variable will allow projectile touch ally..
			b_NpcIsTeamkiller[entity] = true;
			
			WandProjectile_ApplyFunctionToEntity(entity, Weapon_Wand_Plasma_Alt_ProjectileTouch);
			
			WandPlasmaAltProjectile projectile = view_as<WandPlasmaAltProjectile>(entity);
			projectile.m_iPenetrateCount = 1;
			projectile.m_flHealingAmount = healing;
			projectile.m_flProjectileSpeed = speed;
			projectile.m_flSelfTouchAllowTime = GetGameTime() + 0.8;
			projectile.m_flProjectileThinkTime = GetGameTime() + 0.25;
			
			func_NPCThink[entity] = Weapon_Wand_Plasma_Alt_ProjectileThink;
		}
		
		// Fire rate base.
		cooldown = 1.2;
		cooldown *= Attributes_Get(weapon, 5, 1.0);
		cooldown *= Attributes_Get(weapon, 6, 1.0);
		cooldown *= Attributes_Get(weapon, 348, 1.0);
		cooldown *= Attributes_Get(weapon, 394, 1.0);
		cooldown *= Attributes_Get(weapon, 396, 1.0);
		
		Ability_Apply_Cooldown(client, slot, cooldown, _, true);
	}
	else
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client,  SyncHud_Notifaction, "%t", "Not Enough Mana", mana_cost);
	}
}

public void Weapon_Wand_Plasma_Alt_R(int client, int weapon, bool crit, int slot)
{
	float cooldown = Ability_Check_Cooldown(client, slot);
	if(cooldown > 0.0)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client, SyncHud_Notifaction, "%t", "Ability has cooldown", cooldown);
		return;
	}
	
	int mana_cost = RoundToCeil(25.0 * Attributes_Get(weapon, 733, 1.0));
	
	if(mana_cost <= Current_Mana[client])
	{
		SDKhooks_SetManaRegenDelayTime(client, 1.0);
		Mana_Hud_Delay[client] = 0.0;
		
		Current_Mana[client] -= mana_cost;
		
		delay_hud[client] = 0.0;
		
		EmitSoundToAll("items/powerup_pickup_haste.wav", client, SNDCHAN_WEAPON);
		
		float radius = 750.0;
		radius *= Attributes_Get(weapon, 103, 1.0);
		radius *= Attributes_Get(weapon, 104, 1.0);
		radius *= Attributes_Get(weapon, 475, 1.0);
		radius *= Attributes_Get(weapon, 101, 1.0);
		radius *= Attributes_Get(weapon, 102, 1.0);
		
		float pos[3];
		GetClientAbsOrigin(client, pos);
		
		Cheese_BeamEffect(pos, 1.0, radius * 2.0, 0.35, 15.0);
		
		int particle = ParticleEffectAt(pos, "utaunt_arcane_purple_base", 10.0);
		if(IsValidEntity(particle))
		{
			SetParent(client, particle);
		}
		
		ApplyStatusEffect(client, client, "Cold Plasma", 10.0);
		
		Weapon_Wand_Plasma_BuffPulse(client, pos, radius * radius, 10.0);
		
		Rogue_OnAbilityUse(client, weapon);
		Ability_Apply_Cooldown(client, slot, 40.0);
	}
	else
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client, SyncHud_Notifaction, "%t", "Not Enough Mana", mana_cost);
	}
}


/**
 * Alt version 2.
 */

public void Weapon_Wand_Plasma_Alt2_CustomMeleeTrace(int client, int weapon, float &CustomMeleeRange, float &CustomMeleeWide, bool &ignore_walls, int &enemies_hit_aoe)
{
	int hit_enemies = wand_plasma_current_pap[client];
	if (hit_enemies <= 0)
		hit_enemies = 1;
	
	enemies_hit_aoe = hit_enemies;
}

public void Weapon_Wand_Plasma_Alt2_DamageCalc(int client, int weapon, float &damage, bool checkvalidity)
{
	bool melee = wand_plasma_alt2_melee_mode[client];
	
	float cost_reduction = melee ? LaserWeapons_ReturnManaCost(weapon) : 1.0;
	
	int mana_cost = RoundToCeil(Attributes_Get(weapon, 733, 1.0) * cost_reduction);
	if(mana_cost > Current_Mana[client])
	{
		damage = 0.0;
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client,  SyncHud_Notifaction, "%t", "Not Enough Mana", mana_cost);
		return;
	}
	
	if(melee)
	{
		if(!checkvalidity)
		{
			SDKhooks_SetManaRegenDelayTime(client, 1.5);
			Mana_Hud_Delay[client] = 0.0;
			
			Current_Mana[client] -= mana_cost;
			
			delay_hud[client] = 0.0;
			
			damage *= 1.25;
			damage *= Attributes_Get(weapon, 410, 1.0);
		}
	}
	else
	{
		if(checkvalidity)
		{
			Weapon_Wand_Plasma_Alt2_M1(client, weapon, mana_cost);
		}
		damage = 0.0;
	}
}

public void Weapon_Wand_Plasma_Alt2_M1(int client, int weapon, int mana_cost)
{
	SDKhooks_SetManaRegenDelayTime(client, 1.0);
	Mana_Hud_Delay[client] = 0.0;
	
	Current_Mana[client] -= mana_cost;
	
	delay_hud[client] = 0.0;
	
	float damage = 50.0;
	damage *= Attributes_Get(weapon, 410, 1.0);
	
	float speed = 1250.0;
	speed *= Attributes_Get(weapon, 103, 1.0);
	speed *= Attributes_Get(weapon, 104, 1.0);
	speed *= Attributes_Get(weapon, 475, 1.0);
	
	float time = 1250.0 / speed;
	time *= Attributes_Get(weapon, 101, 1.0);
	time *= Attributes_Get(weapon, 102, 1.0);
	
	float radius = 100.0;
	radius *= Attributes_Get(weapon, 103, 1.0);
	radius *= Attributes_Get(weapon, 104, 1.0);
	radius *= Attributes_Get(weapon, 475, 1.0);
	
	EmitSoundToAll(wand_plasma_shoot_sound[GetRandomInt(0, sizeof(wand_plasma_shoot_sound) - 1)], client, SNDCHAN_WEAPON, 55, _, 0.75);
		
	int entity = Wand_Projectile_Spawn(client, speed, time, damage, 0, weapon, "unusual_breaker_purple_parent");
	if(entity > -1)
	{
		WandPlasmaAlt2Projectile projectile = view_as<WandPlasmaAlt2Projectile>(entity);
		projectile.m_flProjectileRadius = radius;
		projectile.m_iMaxTargetHits = (2 + wand_plasma_current_pap[client]);
		
		WandProjectile_ApplyFunctionToEntity(entity, Weapon_Wand_Plasma_Alt2_ProjectileTouch);
	}
}

public void Weapon_Wand_Plasma_Alt2_M2(int client, int weapon, bool crit, int slot)
{
	wand_plasma_alt2_melee_mode[client] = !wand_plasma_alt2_melee_mode[client];
	
	ClientCommand(client, wand_plasma_alt2_melee_mode[client] ? "playgamesound misc/halloween/spelltick_01.wav" : "playgamesound misc/halloween/spelltick_02.wav");
	
	PrintHintText(client, "%T", wand_plasma_alt2_melee_mode[client] ? "Plasma Staff Melee Mode" : "Plasma Staff Range Mode", client);
}

public void Weapon_Wand_Plasma_Alt2_R(int client, int weapon, bool crit, int slot)
{
	float cooldown = Ability_Check_Cooldown(client, slot);
	if(cooldown > 0.0)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client, SyncHud_Notifaction, "%t", "Ability has cooldown", cooldown);
		return;
	}
	
	int mana_cost = RoundToCeil(Attributes_Get(weapon, Attrib_DummyValue1, 1.0));
	
	if(mana_cost <= Current_Mana[client])
	{
		SDKhooks_SetManaRegenDelayTime(client, 1.0);
		Mana_Hud_Delay[client] = 0.0;
		
		Current_Mana[client] -= mana_cost;
		
		delay_hud[client] = 0.0;
		
		EmitSoundToAll("items/powerup_pickup_haste.wav", client, SNDCHAN_WEAPON);
		
		float damage = 65.0;
		damage += (65.0 * float(wand_plasma_current_pap[client]));
		damage *= Attributes_Get(weapon, 410, 1.0);
		
		float radius = 600.0;
		radius *= Attributes_Get(weapon, 103, 1.0);
		radius *= Attributes_Get(weapon, 104, 1.0);
		radius *= Attributes_Get(weapon, 475, 1.0);
		radius *= Attributes_Get(weapon, 101, 1.0);
		radius *= Attributes_Get(weapon, 102, 1.0);
		
		float pos[3];
		GetClientAbsOrigin(client, pos);
		
		Weapon_Wand_Plasma_Alt2_Thermal_Pulse(client, pos, damage, radius, weapon);
		
		Rogue_OnAbilityUse(client, weapon);
		Ability_Apply_Cooldown(client, slot, 30.0);
	}
	else
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client, SyncHud_Notifaction, "%t", "Not Enough Mana", mana_cost);
	}
}

public void Weapon_Wand_Plasma_Alt2_OnDealDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype, int &weapon, float damageForce[3], float damagePosition[3], int zr_custom_damage)
{
	if(CheckInHud())
		return;
	
	if(zr_custom_damage & ZR_DAMAGE_DO_NOT_APPLY_BURN_OR_BLEED)
		return;
	
	if(!(damagetype & DMG_CLUB))
		return;
	
	Elemental_AddPlasmicDamage(victim, attacker, RoundToNearest(damage * 0.4), weapon);
}

/**
 * Shared Callback.
 */

static void Weapon_Wand_Plasma_ProjectileTouch(int entity, int target)
{
	if(target > 0)
	{
		if(!IsIn_HitDetectionCooldown(entity, target))
		{
			Set_HitDetectionCooldown(entity, target, FAR_FUTURE);
			
			float angles[3];
			GetEntPropVector(entity, Prop_Send, "m_angRotation", angles);
			
			float vecForward[3];
			GetAngleVectors(angles, vecForward, NULL_VECTOR, NULL_VECTOR);
			
			float vecTarget[3];
			WorldSpaceCenter(target, vecTarget);
			
			int owner = EntRefToEntIndex(i_WandOwner[entity]);
			int weapon = EntRefToEntIndex(i_WandWeapon[entity]);
			
			float vecDamageForce[3];
			CalculateDamageForce(vecForward, 10000.0, vecDamageForce);
			
			float damage = f_WandDamage[entity];
			
			SDKHooks_TakeDamage(target, owner, owner, damage, DMG_PLASMA, weapon, vecDamageForce, vecTarget);	// 2048 is DMG_NOGIB?
			
			f_WandDamage[entity] *= LASER_AOE_DAMAGE_FALLOFF;
			
			WandPlasmaProjectile projectile = view_as<WandPlasmaProjectile>(entity);
			
			Elemental_AddPlasmicDamage(target, owner, RoundToNearest(projectile.m_flPlasmaDamage), weapon);
			
			projectile.m_flPlasmaDamage *= LASER_AOE_DAMAGE_FALLOFF;
			
			projectile.m_iPenetrateCount--;
			
			if(projectile.m_iPenetrateCount > 0)
				return;
			
			int particle = EntRefToEntIndex(i_WandParticle[entity]);
			if(IsValidEntity(particle))
				RemoveEntity(particle);
			
			RemoveEntity(entity);
		}
	}
	else
	{
		int particle = EntRefToEntIndex(i_WandParticle[entity]);
		if(IsValidEntity(particle))
			RemoveEntity(particle);
		
		RemoveEntity(entity);
	}
}

static void Weapon_Wand_Plasma_Alt_ProjectileTouch(int entity, int target)
{
	if(target > 0)
	{
		WandPlasmaAltProjectile projectile = view_as<WandPlasmaAltProjectile>(entity);
		
		int owner = EntRefToEntIndex(i_WandOwner[entity]);
		if(projectile.m_flSelfTouchAllowTime > GetGameTime() && owner == target)
			return;
		
		int weapon = EntRefToEntIndex(i_WandWeapon[entity]);
		
		if(GetTeam(owner) == GetTeam(target))
		{
			HealEntityGlobal(owner, target, projectile.m_flHealingAmount, 1.5, 3.0);
		}
		else
		{
			float angles[3];
			GetEntPropVector(entity, Prop_Send, "m_angRotation", angles);
			
			float vecForward[3];
			GetAngleVectors(angles, vecForward, NULL_VECTOR, NULL_VECTOR);
			
			float vecTarget[3];
			WorldSpaceCenter(target, vecTarget);
			
			float vecDamageForce[3];
			CalculateDamageForce(vecForward, 10000.0, vecDamageForce);
			
			float damage = f_WandDamage[entity];
			
			Elemental_AddPlasmicDamage(target, owner, RoundToNearest(damage), weapon);
			
			if(wand_plasma_current_pap[owner] > 1)
				ApplyStatusEffect(owner, target, "Plasma Oscillation", 2.0);
		}
	}
	
	int particle = EntRefToEntIndex(i_WandParticle[entity]);
	if(IsValidEntity(particle))
		RemoveEntity(particle);
	
	RemoveEntity(entity);
}

static void Weapon_Wand_Plasma_Alt2_ProjectileTouch(int entity, int target)
{
	int owner = EntRefToEntIndex(i_WandOwner[entity]);
	int weapon = EntRefToEntIndex(i_WandWeapon[entity]);
	
	float vec_self[3];
	GetEntPropVector(entity, Prop_Data, "m_vecAbsOrigin", vec_self);
	
	WandPlasmaAlt2Projectile projectile = view_as<WandPlasmaAlt2Projectile>(entity);
	
	if (IsValidClient(owner) && IsValidEntity(weapon))
	{
		float damage = f_WandDamage[entity];
	
		i_ExplosiveProjectileHexArray[entity] = EP_DEALS_PLASMA_DAMAGE;
		Explode_Logic_Custom(damage, owner, entity, weapon, vec_self, projectile.m_flProjectileRadius, .maxtargetshit = projectile.m_iMaxTargetHits, .FunctionToCallBeforeHit = Weapon_Wand_Plasma_Alt2_ElementalExplode);
		i_ExplosiveProjectileHexArray[entity] = 0;
	}
	
	if (!IsValidClient(owner))
		owner = -1;
	
	vec_self[2] += 10.0;
	
	for(int i = 0; i < 2; i++)
	{
		Cheese_BeamEffect(vec_self, 10.0, projectile.m_flProjectileRadius * 2.0, 0.2, 3.0, true, owner, 5.0);
		vec_self[2] += 32.5;
	}
	
	Cheese_PlaySplat(entity);
	
	int particle = EntRefToEntIndex(i_WandParticle[entity]);
	if(IsValidEntity(particle))
		RemoveEntity(particle);
	
	RemoveEntity(entity);
}

static float Weapon_Wand_Plasma_Alt2_ElementalExplode(int entity, int enemy, float &damage, int weapon)
{
	int owner = EntRefToEntIndex(i_WandOwner[entity]);
	if(!IsValidEntity(enemy) || !IsValidClient(owner))
	{
		damage = 0.0;
		return 0.0;
	}
	
	Elemental_AddPlasmicDamage(enemy, owner, RoundToNearest(damage * 0.1), weapon);
	
	return 0.0;
}

static void Weapon_Wand_Plasma_Alt_ProjectileThink(int entity)
{
	WandPlasmaAltProjectile projectile = view_as<WandPlasmaAltProjectile>(entity);
	
	float gameTime = GetGameTime();
	
	if (projectile.m_flProjectileThinkTime > gameTime) {
		return;
	}
	
	projectile.m_flProjectileThinkTime = gameTime + 0.25;
	
	float vec_angles[3], vec_forward[3];
	GetEntPropVector(entity, Prop_Send, "m_angRotation", vec_angles);
	
	GetAngleVectors(vec_angles, vec_forward, NULL_VECTOR, NULL_VECTOR);
	
	float velocity = projectile.m_flProjectileSpeed;
	
	float vec_velocity[3];
	ScaleVector(vec_velocity, velocity);
	
	projectile.m_flProjectileSpeed *= 0.9;
	
	TeleportEntity(entity, NULL_VECTOR, NULL_VECTOR, vec_velocity);
}

static void Weapon_Wand_Plasma_HealingPulse(int client, const float pos[3], float radius, float healing, float armor, int count)
{
	int recieved = 0;
	
	for(int target = 1; target <= MaxClients; target++)
	{
		if(recieved > count)
			break;
		
		if(!IsValidClient(target) || !IsPlayerAlive(target) || GetTeam(target) != GetTeam(client))
			continue;
		
		float targetPos[3];
		GetClientAbsOrigin(target, targetPos);
		if(GetVectorDistance(targetPos, pos, true) > radius)
			continue;
		
		HealEntityGlobal(client, target, healing, 1.0, 3.0, target == client ? HEAL_SELFHEAL : 0);
		
		float percent = armor;
		if(f_TimeUntillNormalHeal[target] > GetGameTime())
			percent *= 0.5;
		
		GiveArmorViaPercentage(target, percent, 1.0, _, _, client);
		
		if(wand_plasma_current_pap[client] > 2)
		{
			ApplyStatusEffect(client, target, "Plasmic Layering II", 6.0);
		}
		else if(wand_plasma_current_pap[client] > 1)
		{
			ApplyStatusEffect(client, target, "Plasmic Layering I", 6.0);
		}
		
		recieved++;
	}
	
	for(int i; i < i_MaxcountNpcTotal; i++)
	{
		if(recieved > count)
			break;
		
		int npc = EntRefToEntIndexFast(i_ObjectsNpcsTotal[i]);
		if(npc == INVALID_ENT_REFERENCE || !IsEntityAlive(npc) || GetTeam(npc) != GetTeam(client))
			continue;
		
		float targetPos[3];
		GetEntPropVector(npc, Prop_Data, "m_vecAbsOrigin", targetPos);
		
		if(GetVectorDistance(targetPos, pos, true) > radius)
			continue;
		
		HealEntityGlobal(client, npc, healing, 1.0, 3.0);
		
		for(int e; e < 9; e++)
		{
			Elemental_RemoveDamage(npc, e, RoundToNearest(float(Elemental_TriggerDamage(npc, e)) * armor));
		}
		
		if(wand_plasma_current_pap[client] > 2)
		{
			ApplyStatusEffect(client, npc, "Plasmic Layering II", 6.0);
		}
		else if(wand_plasma_current_pap[client] > 1)
		{
			ApplyStatusEffect(client, npc, "Plasmic Layering I", 6.0);
		}
		
		recieved++;
	}
}

static float Weapon_Wand_Plasma_ElementalPulse(int client, int enemy, float &damage, int weapon)
{
	if(!IsValidEntity(enemy) || !IsValidClient(client))
	{
		damage = 0.0;
		return 0.0;
	}
	
	Elemental_AddPlasmicDamage(enemy, client, RoundToNearest(damage), weapon);
	
	damage = 0.0;
	
	return 0.0;
}

static void Weapon_Wand_Plasma_BuffPulse(int client, const float pos[3], float radius, float duration)
{
	for(int target = 1; target <= MaxClients; target++)
	{
		if(!IsValidClient(target) || !IsPlayerAlive(target) || GetTeam(target) != GetTeam(client))
			continue;
		
		float targetPos[3];
		GetClientAbsOrigin(target, targetPos);
		if(GetVectorDistance(targetPos, pos, true) > radius)
			continue;
		
		int active_weapon = GetEntPropEnt(target, Prop_Send, "m_hActiveWeapon");
		if(IsValidEntity(active_weapon))
		{
			Saga_ChargeReduction(target, active_weapon, 5.0);
		}
		
		ApplyStatusEffect(client, target, "Cold Plasma", duration);
	}
	
	for(int i; i < i_MaxcountNpcTotal; i++)
	{
		int npc = EntRefToEntIndexFast(i_ObjectsNpcsTotal[i]);
		if(npc == INVALID_ENT_REFERENCE || !IsEntityAlive(npc) || GetTeam(npc) != GetTeam(client))
			continue;
		
		float targetPos[3];
		GetEntPropVector(npc, Prop_Data, "m_vecAbsOrigin", targetPos);
		
		if(GetVectorDistance(targetPos, pos, true) > radius)
			continue;
		
		ApplyStatusEffect(client, npc, "Cold Plasma", duration);
	}
}

void Weapon_Wand_Plasma_ElementalTriggered(int victim, int attacker, int weapon)
{
	if(b_thisNpcIsARaid[victim])
	{
		Saga_ChargeReduction(attacker, weapon, 5.0);
	}
	else
	{
		Saga_ChargeReduction(attacker, weapon, 2.0);
	}
}

static void Weapon_Wand_Plasma_Alt2_Thermal_Pulse(int client, float pos[3], float damage, float radius, int weapon)
{
	Cheese_BeamEffect(pos, radius * 2.0, 1.0, 0.5, 12.5, _, _, 10.0);
	
	i_ExplosiveProjectileHexArray[client] = (EP_DEALS_PLASMA_DAMAGE|EP_DEALS_CLUB_DAMAGE);
	Explode_Logic_Custom(damage, client, client, weapon, pos, radius, 0.8, .maxtargetshit = 8, .FunctionToCallBeforeHit = Weapon_Wand_Plasma_Alt2_ThermalExplode);
	i_ExplosiveProjectileHexArray[client] = 0;
}

static float Weapon_Wand_Plasma_Alt2_ThermalExplode(int client, int enemy, float &damage, int weapon)
{
	if(!IsValidEntity(enemy) || !IsValidClient(client))
	{
		damage = 0.0;
		return 0.0;
	}
	
	if(f_ArmorCurrosionImmunity[enemy][Element_Plasma] >= GetGameTime())
	{
		damage *= 1.2;
		DisplayCritAboveNpc(enemy, client, true, _, _, false);
	}
	else
	{
		float elemental = float(Elemental_GetDamage(enemy, Element_Plasma));
		float trigger = float(Elemental_TriggerDamage(enemy, Element_Plasma));
		
		float percent = (elemental / trigger);
		
		if(percent > 0.05)
		{
			if(percent > 0.2)
				percent = 0.2;
			
			int removed = RoundToNearest(damage * percent);
			Elemental_RemoveDamage(enemy, Element_Plasma, removed);
			
			damage *= (1.0 + percent);
			
			DisplayCritAboveNpc(enemy, client, true, _, _, false);
		}
	}
	
	return 0.0;
}