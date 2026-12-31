#pragma semicolon 1
#pragma newdecls required

public void Weapon_Star_shooter(int client, int weapon, bool crit, int slot)
{
	int chose = GetRandomInt(0, sizeof(g_DefaultLaserLaunchSound)-1);
	EmitSoundToAll(g_DefaultLaserLaunchSound[chose], client, 80, _, _, 1.0);

	Client_Shake(client, 0, 30.0, 15.0, 0.5);
	
	float damage = 50.0;

	damage *= Attributes_Get(weapon, 1, 1.0);
	damage *= Attributes_Get(weapon, 2, 1.0);
	
	Player_Laser_Logic Laser;
	float Radius = 5.0;
	Laser.client = client;
	Laser.Radius = Radius;
	Laser.damagetype = DMG_PLASMA;
	Laser.DoForwardTrace_Basic(9000.0);	//holy shit thats a big range, no wonder the 2x dmg bonus at max range almost never kicks in!
	PlayerLaserDoDamageCombined(Laser, damage, 2.0*damage);	//star shooter does 2x dmg at max range!
	Offset_Vector({0.0, -8.0, -10.0}, Laser.Angles, Laser.Start_Point);
	int color[4] = {128, 0, 128, 60};
	DoPlayerLaserEffectsBigger(Laser, color);
}



public void Quantum_Repeater_New(int client, int weapon, bool crit, int slot)
{
	int chose = GetRandomInt(0, sizeof(g_DefaultLaserLaunchSound)-1);
	EmitSoundToAll(g_DefaultLaserLaunchSound[chose], client, 80, _, _, 0.8, 110);

	Client_Shake(client, 0, 10.0, 5.0, 0.35);

	float damage = 50.0;
	damage *= Attributes_Get(weapon, 1, 1.0);
	damage *= Attributes_Get(weapon, 2, 1.0);

	float damageMulti = float(CashSpentTotal[client]);
	damageMulti = Pow(damageMulti, 1.15);
	damageMulti = damageMulti / 850.0;
	damageMulti *= 1.25;

	damage *= damageMulti;

	Player_Laser_Logic Laser;
	float Radius = 4.0;
	Laser.client = client;
	Laser.Radius = Radius;
	Laser.damagetype = DMG_PLASMA;
	Laser.DoForwardTrace_Basic(9000.0);	//holy shit thats a big range, no wonder the 2x dmg bonus at max range almost never kicks in!
	PlayerLaserDoDamageCombined(Laser, damage * 0.65, damage);	//star shooter does 2x dmg at max range!
	Offset_Vector({0.0, -8.0, -10.0}, Laser.Angles, Laser.Start_Point);
	int color[4] = {128, 35, 35, 60};
	DoPlayerLaserEffectsBigger(Laser, color);
}


public void Weapon_Neutron_Star_M1(int client, int weapon, bool crit, int slot)
{
	int chose = GetRandomInt(0, sizeof(g_DefaultLaserLaunchSound)-1);
	EmitSoundToAll(g_DefaultLaserLaunchSound[chose], client, 80, _, _, 1.0);

	Client_Shake(client, 0, 30.0, 15.0, 0.5);
	
	float damage = 50.0;

	damage *= Attributes_Get(weapon, 1, 1.0);
	damage *= Attributes_Get(weapon, 2, 1.0);
	
	float charge = 0.0;
	if(HasEntProp(weapon, Prop_Send, "m_flChargedDamage"))
	{
		charge = GetEntPropFloat(weapon, Prop_Send, "m_flChargedDamage");
	}
	
	Player_Laser_Logic Laser;
	float Radius = 5.0;
	Laser.client = client;
	Laser.Radius = Radius;
	Laser.damagetype = DMG_PLASMA;
	Laser.DoForwardTrace_Basic(9000.0);	// holy shit thats a big range, no wonder the 2x dmg bonus at max range almost never kicks in!
	DoDamageNeutronStar(Laser, damage, 2.0 * damage, charge);	// neutron shooter does 2x dmg at max range!
	
	Offset_Vector({0.0, -8.0, -10.0}, Laser.Angles, Laser.Start_Point);
	
	int color[4] = {128, 0, 128, 60};
	DoPlayerLaserEffectsBigger(Laser, color);
}

static void DoDamageNeutronStar(Player_Laser_Logic Laser, float close_damage, float long_damage, float charge)
{
	if(Arena_Mode())
	{
		// cus lasers are AOE, and often enough, they dont do shit here
		close_damage *= 1.3;
		long_damage *= 1.3;
	}
	
	Laser.weapon = GetEntPropEnt(Laser.client, Prop_Send, "m_hActiveWeapon");
	float targets_hit_fallOff = 1.0;
	Laser.Enumerate_Simple();
	
	float fraction = (charge / 150.0);
	if(fraction > 1.0)
		fraction = 1.0;
	
	if(fraction < 0.0)
		fraction = 0.0;
	
	float duration = 0.0;
	if(fraction > 0.0)
	{
		duration = 1.0 + (4.0 * fraction);
	}
	
	float falloff = LASER_AOE_DAMAGE_FALLOFF + (0.3 * fraction);
	
	if(Laser.target_hitfalloff)
		falloff = Laser.target_hitfalloff;
	
	for (int loop = 0; loop < sizeof(i_Ruina_Laser_BEAM_HitDetected); loop++)
	{
		//get victims from the "Enumerate_Simple"
		int victim = i_Ruina_Laser_BEAM_HitDetected[loop];
		if(!victim)
			break;	//no more targets are left, break the loop!
		
		float playerPos[3];
		GetEntPropVector(victim, Prop_Send, "m_vecOrigin", playerPos);
		
		float dist = GetVectorDistance(Laser.Start_Point, playerPos);
		
		float ratio = dist / Laser.MaxDist;
		float damage = close_damage + (long_damage - close_damage) * ratio;

		//somehow negative damage. invert.
		if(damage < 0.0)
			damage *= -1.0;
		
		Laser.DoDamage(victim, damage * targets_hit_fallOff, Laser.weapon, {0.0,0.0,0.0});
		
		//if(fraction > 0.0)
		//	StartBleedingTimer(victim, Laser.client, damage * 0.1 * fraction, 2, Laser.weapon, DMG_PLASMA);
		
		if(duration > 0.0)
			ApplyStatusEffect(Laser.client, victim, "Magnetic Confinement", duration);
		
		targets_hit_fallOff *= falloff;
	}
}