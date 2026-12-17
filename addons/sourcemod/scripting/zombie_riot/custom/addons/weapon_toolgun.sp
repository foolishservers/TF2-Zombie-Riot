#pragma semicolon 1
#pragma newdecls required

enum {
	ToolGun_Damage = 0,
	ToolGun_Damage_FriendlyFire,
	ToolGun_InstantKill,
	ToolGun_Healing,
	ToolGun_Healing_Enemy,
	ToolGun_Teleport
}

public void Weapon_ToolGun_Reset(int client, int weapon)
{
	i_State[weapon] = 0;
	i_TargetToWalkTo[weapon] = INVALID_ENT_REFERENCE;
}

public void Weapon_ToolGun_M1(int client, int weapon, bool &crit, int slot)
{
	if(!IsValidEntity(weapon)||!IsValidClient(client))
		return;
	int target = -1;
	int Mode = GetEntProp(weapon, Prop_Send, "m_nKillComboCount");
	float EndPos[3];
	switch(i_State[weapon])
	{
		case ToolGun_Damage, ToolGun_Healing_Enemy, ToolGun_InstantKill:
		{
			StartLagCompensation_Base_Boss(client);
			target = GetClientPointVisiblePlayersNPCs(client, 99999.0, EndPos, true);
			FinishLagCompensation_Base_boss(.client = client);
		}
		case ToolGun_Damage_FriendlyFire, ToolGun_Healing:
		{
			StartPlayerOnlyLagComp(client, true);
			target = GetClientPointVisiblePlayersNPCs(client, 99999.0, EndPos, false);
			EndPlayerOnlyLagComp(client);
		}
		default:
		{
			b_LagCompNPC_ExtendBoundingBox = true;
			StartLagCompensation_Base_Boss(client);
			target = GetClientPointVisiblePlayersNPCs(client, 99999.0, EndPos, true);
			FinishLagCompensation_Base_boss(.client = client);
			if(!IsValidEnemy(client, target, true))
			{
				StartPlayerOnlyLagComp(client, true);
				target = GetClientPointVisiblePlayersNPCs(client, 99999.0, EndPos, false);
				EndPlayerOnlyLagComp(client);
			}
		}
	}
	
	switch(i_State[weapon])
	{
		case ToolGun_Damage, ToolGun_Damage_FriendlyFire:
		{
			if(!IsValidEntity(target))
				return;
			float ToolGunDamage = float(ReturnEntityMaxHealth(target));
			switch(Mode)
			{
				case 2: ToolGunDamage *= 0.75;
				case 3: ToolGunDamage *= 0.5;
				case 4: ToolGunDamage *= 0.25;
			}
			
			if(!IsValidEnemy(client, target, true))
				SDKHooks_TakeDamage(target, 0, 0, ToolGunDamage, DMG_TRUEDAMAGE|DMG_PREVENT_PHYSICS_FORCE);
			else
				SDKHooks_TakeDamage(target, client, client, ToolGunDamage, DMG_TRUEDAMAGE|DMG_PREVENT_PHYSICS_FORCE, weapon);
		}
		case ToolGun_Healing, ToolGun_Healing_Enemy:
		{
			if(!IsValidEntity(target))
				return;
			float ToolGunHealing = float(ReturnEntityMaxHealth(target));
			switch(Mode)
			{
				case 2: ToolGunHealing *= 0.25;
				case 3: ToolGunHealing *= 0.5;
				case 4: ToolGunHealing *= 0.75;
			}
			HealEntityGlobal(client, target, ToolGunHealing, 1.0, 0.0);
		}
		case ToolGun_InstantKill:
		{
			if(!IsValidEntity(target))
				return;
			switch(Mode)
			{
				case 2:
				{
					b_DoGibThisNpc[target] = false;
					b_NpcForcepowerupspawn[target] = 0;
					i_RaidGrantExtra[target] = 0;
					b_DissapearOnDeath[target] = true;
					b_NoKillFeed[target] = true;
					func_NPCDeath[target] = INVALID_FUNCTION;
					func_NPCOnTakeDamage[target] = INVALID_FUNCTION;
					func_NPCThink[target] = INVALID_FUNCTION;
					SmiteNpcToDeath(target);
				}
				default: AP_TakeDamage(target, client, client, float(ReturnEntityMaxHealth(target)) * 3.0, DMG_TRUEDAMAGE|DMG_PREVENT_PHYSICS_FORCE, weapon);
			}
		}
		case ToolGun_Teleport:
		{
			switch(Mode)
			{
				case 1:
				{
					if(!IsValidEntity(target))
						return;
					i_TargetToWalkTo[weapon] = EntIndexToEntRef(target);
				}
				case 2:
				{
					target = EntRefToEntIndex(i_TargetToWalkTo[weapon]);
					if(IsValidEntity(target))
						TeleportEntity(target, EndPos, NULL_VECTOR, NULL_VECTOR);
				}
			}
		}
	}
}

public void Weapon_ToolGun_M2(int client, int weapon, bool &crit, int slot)
{
	if(!IsValidEntity(weapon)||!IsValidClient(client))
		return;
	int Mode = GetEntProp(weapon, Prop_Send, "m_nKillComboCount");
	switch(i_State[weapon])
	{
		case ToolGun_Damage, ToolGun_Damage_FriendlyFire:
		{
			Mode++;
			if(Mode > 4) Mode = 1;
			SetEntProp(weapon, Prop_Send, "m_nKillComboCount", Mode);
			switch(Mode)
			{
				case 2: PrintHintText(client, "Damage 75％");
				case 3: PrintHintText(client, "Damage 50％");
				case 4: PrintHintText(client, "Damage 25％");
				default: PrintHintText(client, "Damage 100％");
			}
		}
		case ToolGun_Healing, ToolGun_Healing_Enemy:
		{
			Mode++;
			if(Mode > 4) Mode = 1;
			SetEntProp(weapon, Prop_Send, "m_nKillComboCount", Mode);
			switch(Mode)
			{
				case 2: PrintHintText(client, "Healing 25％");
				case 3: PrintHintText(client, "Healing 50％");
				case 4: PrintHintText(client, "Healing 75％");
				default: PrintHintText(client, "Healing 100％");
			}
		}
		case ToolGun_InstantKill:
		{
			Mode++;
			if(Mode > 2) Mode = 1;
			SetEntProp(weapon, Prop_Send, "m_nKillComboCount", Mode);
			switch(Mode)
			{
				case 2: PrintHintText(client, "Delete");
				default: PrintHintText(client, "InstantKill");
			}
		}
		case ToolGun_Teleport:
		{
			Mode++;
			if(Mode > 2) Mode = 1;
			SetEntProp(weapon, Prop_Send, "m_nKillComboCount", Mode);
			switch(Mode)
			{
				case 2: PrintHintText(client, "Teleport");
				default: PrintHintText(client, "GetTarget");
			}
		}
	}
	ClientCommand(client, "playgamesound weapons/vaccinator_toggle.wav");
}

public void Weapon_ToolGun_R(int client, int weapon, bool &crit, int slot)
{
	if(!IsValidEntity(weapon)||!IsValidClient(client))
		return;
	SetEntProp(weapon, Prop_Send, "m_nKillComboCount", 1);
	i_State[weapon]++;
	if(i_State[weapon] > 5)
		i_State[weapon] = 0;
	switch(i_State[weapon])
	{
		case ToolGun_Damage: PrintHintText(client, "Damage Mode");
		case ToolGun_Damage_FriendlyFire: PrintHintText(client, "Damage (Friendly Fire) Mode");
		case ToolGun_Teleport: PrintHintText(client, "Teleport Mode");
		case ToolGun_Healing: PrintHintText(client, "Healing Mode");
		case ToolGun_Healing_Enemy: PrintHintText(client, "Healing (Enemy) Mode");
		case ToolGun_InstantKill: PrintHintText(client, "InstantKill Mode");
	}
	ClientCommand(client, "playgamesound weapons/vaccinator_toggle.wav");
}