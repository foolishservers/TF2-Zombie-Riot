#define SUPERUBERSAW_DAMAGE_1	"ambient/sawblade_impact1.wav"

Handle h_TimerSuperubersawAlterManagement[MAXPLAYERS+1] = {null, ...};
static float f_SuperubersawAlterhuddelay[MAXPLAYERS+1]={0.0, ...};
static float f_PercentageHealTillUbersaw[MAXPLAYERS+1]={0.0, ...};
static int UbersawSaveDo[MAXPLAYERS+1]={0, ...};

#define SUPERUBERSAW_MAXHEALTILLFULL 400.0


void AddHealthToUbersaw(int client, int healthvalue, float autoscale = 0.0)
{
	//they posses no ubersaw.
	if(h_TimerSuperubersawAlterManagement[client] == null)
		return;

	if(autoscale != 0.0)
	{
		if(Arena_Mode())
			autoscale *= 5.0;
		f_PercentageHealTillUbersaw[client] += autoscale;
	}
	else
	{
		if(Arena_Mode())
			healthvalue *= 5;
		int weapon = EntRefToEntIndex(UbersawSaveDo[client]);
		if(IsValidEntity(weapon))
		{
			float Healing_Value = Attributes_GetOnWeapon(client, weapon, 8, true);

			float MaxValue = SUPERUBERSAW_MAXHEALTILLFULL * Healing_Value;
			
			Healing_Value = Attributes_GetOnWeapon(client, weapon, 41, true);
			
			if(Store_HasNamedItem(client, "Inv UberSaw Armor Booster"))
				MaxValue*=1.25;

			f_PercentageHealTillUbersaw[client] += ((float(healthvalue)*Healing_Value) / MaxValue);
		}
	}

	if(f_PercentageHealTillUbersaw[client] >= 1.0)
		f_PercentageHealTillUbersaw[client] = 1.0;
}

public bool SuperUbersaw_Existant(int client)
{
	if(h_TimerSuperubersawAlterManagement[client] != null)
	{
		return true
	}
	return false;
}

float SuperUbersawPercentage(int client)
{
	return f_PercentageHealTillUbersaw[client];
}

void SuperUbersaw_Mapstart()
{
	PrecacheSound(SUPERUBERSAW_DAMAGE_1);
	Zero(h_TimerSuperubersawAlterManagement);
	Zero(f_SuperubersawAlterhuddelay);
	Zero(f_PercentageHealTillUbersaw);
}

bool PlayCustomSoundSuperubersaw(int client, int weapon)
{
	float Ratio = SuperUbersawPercentage(client);
	if(Ratio >= 1.0)
	{
		EmitSoundToAll("items/powerup_pickup_knockout_melee_hit.wav", client, SNDCHAN_AUTO, 85,_,1.0);
		float partnerPos[3];
		GetEntPropVector(client, Prop_Data, "m_vecAbsOrigin", partnerPos);
		CreateEarthquake(partnerPos, 0.5, 350.0, 16.0, 255.0);
		
		if(Store_HasNamedItem(client, "Inv UberSaw Armor Booster"))
			GiveArmorViaPercentage(client, 0.5, 1.0);
		
		int iMedigun = IsValidMedigun(client);
		if(IsValidEntity(iMedigun))
		{
			float AttributeRate = Attributes_Get(weapon, 9, 1.0)-1.0;
			if(AttributeRate>0.0)
			{
				float flChargeLevel = GetEntPropFloat(iMedigun, Prop_Send, "m_flChargeLevel");
				flChargeLevel += AttributeRate;
				if(flChargeLevel > 1.0)
					flChargeLevel = 1.0;
				SetEntPropFloat(iMedigun, Prop_Send, "m_flChargeLevel", flChargeLevel);
			}
		}
		
		return true;
	}
	return false;
}
void SuperUbersaw_Post(int client)
{
	float Ratio = SuperUbersawPercentage(client);
	if(Ratio >= 1.0)
		f_PercentageHealTillUbersaw[client] = 0.0;
}


stock void Superubersaw_OnTakeDamage(int victim, int &attacker, float &damage, int weapon)
{
	float Ratio = SuperUbersawPercentage(attacker);
	float AttributeRate;
	if(Ratio >= 1.0)
	{
		if(Store_HasNamedItem(attacker, "Inv UberSaw Armor Booster"))
			damage*=0.33;
	
		if (b_thisNpcIsARaid[victim])
		{
			damage *= 2.5;
		}
		damage *= 12.0;
		DisplayCritAboveNpc(victim, attacker, true);
		AttributeRate = 1.5;
		AttributeRate *= Attributes_Get(weapon, 103, 1.0);
		SensalCauseKnockback(attacker, victim, AttributeRate, .ExtraStun=Attributes_Get(weapon, 73, 1.0));
	}
	AttributeRate = Attributes_GetOnPlayer(attacker, 8, true, true);
	AttributeRate *= Attributes_Get(weapon, 7, 1.0); //Extra damage
	damage *= AttributeRate; // We have to make it more exponential, damage scales much harder.
}

int SuperubersawHowManyEnemiesHit(int client)
{
	float Ratio = SuperUbersawPercentage(client);
	if(Ratio >= 1.0)
	{
		return 7;
		//max power
	}
	return 1;
}

public Action Timer_Management_SuperubersawAlter(Handle timer, DataPack pack)
{
	pack.Reset();
	int client = pack.ReadCell();
	int weapon = EntRefToEntIndex(pack.ReadCell());
	if(!IsValidClient(client) || !IsClientInGame(client) || !IsPlayerAlive(client) || !IsValidEntity(weapon))
	{
		h_TimerSuperubersawAlterManagement[client] = null;
		return Plugin_Stop;
	}	
	
	SuperubersawAlter_Cooldown_Logic(client, weapon);
	return Plugin_Continue;
}

public void SuperubersawAlter_Cooldown_Logic(int client, int weapon)
{
	if(f_SuperubersawAlterhuddelay[client] < GetGameTime())
	{
		f_SuperubersawAlterhuddelay[client] = GetGameTime() + 0.2;
		if(GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon") == weapon)
		{
			if(SuperUbersawPercentage(client) >= 1.0)
				TF2_AddCondition(client, TFCond_CritOnKill, 0.3);
		}
	}
}
public void Enable_SuperubersawAlter(int client, int weapon) // Enable management, handle weapons change but also delete the timer if the client have the max weapon
{
	if(i_CustomWeaponEquipLogic[weapon] == WEAPON_SUPERUBERSAW)
	{
		delete h_TimerSuperubersawAlterManagement[client];
		h_TimerSuperubersawAlterManagement[client] = null;

		DataPack pack;
		h_TimerSuperubersawAlterManagement[client] = CreateDataTimer(0.1, Timer_Management_SuperubersawAlter, pack, TIMER_REPEAT);
		pack.WriteCell(client);
		pack.WriteCell(EntIndexToEntRef(weapon));
		
		UbersawSaveDo[client] = EntIndexToEntRef(weapon);
	}
}