#pragma semicolon 1
#pragma newdecls required

public void Weapon_Medikit_M1(int client, int weapon, bool crit, int slot)
{
	if(Ability_Check_Cooldown(client, slot) > 0.0 && !CvarInfiniteCash.BoolValue)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client,  SyncHud_Notifaction, "%t", "Ability has cooldown", Ability_Check_Cooldown(client, slot));
		return;
	}
	
	float vecOrigin[3], vecAngles[3];
	GetClientEyePosition(client, vecOrigin);
	GetClientEyeAngles(client, vecAngles);
	
	StartPlayerOnlyLagComp(client, true);
	Handle hTrace = TR_TraceRayFilterEx(vecOrigin, vecAngles, ( MASK_SOLID | CONTENTS_SOLID ), RayType_Infinite, MedikitTrace_ClientOrNPCAlly, client);
	
	TR_GetEndPosition(vecAngles, hTrace);
	
	int target = -1;
	int iHit = TR_GetEntityIndex(hTrace);
	
	if(TR_DidHit(hTrace) && iHit != client && GetVectorDistance(vecOrigin, vecAngles, true) < 14400.0)
		target = iHit;
	delete hTrace;
	EndPlayerOnlyLagComp(client);

	if(!IsValidEntity(target))
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		return;
	}
	
	int PapNumber = RoundToCeil(Attributes_Get(weapon, Attrib_PapNumber, 1.0));

	int health = GetEntProp(target, Prop_Send, "m_iHealth");
	int maxHealth = ReturnEntityMaxHealth(target);
	
	float healing = 35.0;
	float overheal = 1.15 * Attributes_Get(weapon, 4002, 1.0);
	if(PapNumber==4||PapNumber==6||PapNumber==5||PapNumber==7)
	{
		//none
	}
	else if(health>=RoundToCeil(float(maxHealth)*overheal))
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		return;
	}
	
	if(health<maxHealth/2)
		healing*=1.15;
	
	healing *= Attributes_GetOnWeapon(client, weapon, 8, true);
	
	healing += float(maxHealth)*0.025;
	
	if(f_TimeUntillNormalHeal[target] - 2.0 > GetGameTime())
		healing *= 0.5;
	
	int Health_To_Max;
	if(target <= MaxClients && dieingstate[target] > 0)
	{
		if(i_CurrentEquippedPerk[client] & PERK_REGENE)
		{
			SetEntityHealth(target,  GetClientHealth(target) + 80);
			int savelive = dieingstate[target];
			savelive -= 30;
			if(savelive < 1)
				savelive = 1;
			dieingstate[target] = savelive;
		}
		else
		{
			SetEntityHealth(target,  GetClientHealth(target) + 40);
			int savelive = dieingstate[target];
			savelive -= 15;
			if(savelive < 1)
				savelive = 1;
			dieingstate[target] = savelive;
		}
		Health_To_Max = 80;
	}
	else
	{
		HealEntityGlobal(client, target, healing, overheal, 0.5, .AddUberCharge = Attributes_GetOnWeapon(client, weapon, Attrib_AddUberChargeOnHeal, true));
		Health_To_Max=RoundToNearest(healing);
	}
	
	if(Health_To_Max > 0)
	{
		healing=float(Health_To_Max/2);
		if(f_TimeUntillNormalHeal[client] - 2.0 > GetGameTime())
			healing *= 0.5;
		HealEntityGlobal(client, client, healing, 1.0, 0.5);
	}
	
	float cooldown;
	if(PapNumber==4||PapNumber==6||PapNumber==5||PapNumber==7)
		cooldown = 15.0;
	else
		cooldown = float(Health_To_Max) / 8.0;
	
	
	if(cooldown < 1.0)
		cooldown = 1.0;
	
	if(cooldown > 15.0)
		cooldown = 15.0;
	
	switch(PapNumber)
	{
		case 2,3://IFAK
		{
			ApplyStatusEffect(client, target, "Healing Resolve", 10.0);
			ApplyStatusEffect(client, client, "Healing Resolve", 10.0);
			
			ApplyStatusEffect(client, target, "Thick Blood", 5.0);
			ApplyStatusEffect(client, client, "Thick Blood", 5.0);
			ApplyStatusEffect(client, target, "Fluid Movement", 5.0);
			ApplyStatusEffect(client, client, "Fluid Movement", 5.0);
			if(!HasSpecificBuff(target, "Black Flames") && IgniteFor[target] > 0)
			{
				int savelive = IgniteFor[target];
				savelive -= 15;
				if(savelive < 1)
					savelive = 1;
				IgniteFor[target]=savelive;
			}
			if(!HasSpecificBuff(client, "Black Flames") && IgniteFor[client] > 0)
			{
				int savelive = IgniteFor[client];
				savelive -= 15;
				if(savelive < 1)
					savelive = 1;
				IgniteFor[client]=savelive;
			}
		}
		case 4,6://Stim Packs
		{
			if(dieingstate[client] <= 0 && target <= MaxClients && dieingstate[target] > 0 && PapNumber==6)
			{
				ApplyStatusEffect(client, target, "Defibrillator", 2.0);
				cooldown = 15.0;
			}
			ApplyStatusEffect(client, target, "Battle StimPacks", 10.0);
			ApplyStatusEffect(client, target, "Healing Resolve", 10.0);
			ApplyStatusEffect(client, client, "Battle StimPacks", 4.0);
			ApplyStatusEffect(client, client, "Healing Resolve", 4.0);
		}
		case 5,7://Mana Injector
		{
			if(target <= MaxClients)
			{
				if(Current_Mana[client] > 0)
				{
					int mana_cost = RoundToCeil(max_mana[client]*(PapNumber==7 ? 1.0 : 0.75));
					if(mana_cost > Current_Mana[client])
						mana_cost = Current_Mana[client];
					if(mana_cost > 2000)
						mana_cost = 2000;
					int Max_mana = RoundToCeil((400.0*Mana_Regen_Level[target]));
					if(mana_cost > Max_mana)
						mana_cost = Max_mana;
					Current_Mana[client] -= mana_cost;
					SDKhooks_SetManaRegenDelayTime(client, 5.0);
					
					mana_cost = RoundToCeil(float(mana_cost)*2.0);
					Current_Mana[target] += mana_cost;
					cooldown = 15.0;
				}
			}
			ApplyStatusEffect(client, target, "Mana Recharge", 5.0);
			ApplyStatusEffect(client, target, "Healing Resolve", 5.0);
			ApplyStatusEffect(client, client, "Mana Recharge", 5.0);
			ApplyStatusEffect(client, client, "Healing Resolve", 5.0);
		}
		case 8,9://Armor Pack
		{
			healing = 86.96;
			if(target <= MaxClients)
			{
				float nerfcuredarmor = Attributes_GetOnWeapon(client, weapon, 8, true)/6.5;
				if(nerfcuredarmor < 1.0)
					nerfcuredarmor = 1.0;
				healing *= nerfcuredarmor;
				int Armor_Max = MaxArmorCalculation(Armor_Level[target], target, 1.0);
				if(Armor_Charge[target]<float(Armor_Max)/2.0)
					healing *= 1.15;
				healing *= (PapNumber == 9 ? 1.25 : 1.0);
				healing += (float(Armor_Max)*0.2);
				
				bool JustCuredArmor = false;
				if(Armor_Charge[target] < 0)
				{
					JustCuredArmor = true;
					healing *= 2.0;
				}
				GiveArmorViaPercentage(target, healing, overheal, true,_,client);

				if(JustCuredArmor && Armor_Charge[target] > 0)
					Armor_Charge[target] = 0;
			}
			else
			{
				float nerfcuredarmor = Attributes_GetOnWeapon(client, weapon, 8, true)/6.5;
				if(nerfcuredarmor < 1.0)
					nerfcuredarmor = 1.0;
				healing *= nerfcuredarmor;
				healing *= (PapNumber == 9 ? 1.25 : 1.0);
				CClotBody npc = view_as<CClotBody>(target);
				if(npc.m_flArmorCount<float(maxHealth)/2.0)
					healing *= 1.22;
				healing *= 1.5;
				healing += float(maxHealth)*0.1;
				GrantEntityArmor(target, false, overheal, 0.25, 0,
					healing, client);
			}
			cooldown = 15.0;
			ApplyStatusEffect(client, target, "Healing Resolve", 5.0);
			ApplyStatusEffect(client, client, "Healing Resolve", 5.0);
		}
		default:
		{
			ApplyStatusEffect(client, target, "Healing Resolve", 10.0);
			ApplyStatusEffect(client, client, "Healing Resolve", 10.0);
		}
	}
	
	cooldown*=Attributes_Get(weapon, 41, 1.0);
	cooldown*=CooldownReductionAmount(client);
	
	SetGlobalTransTarget(client);
	ClientCommand(client, "playgamesound items/smallmedkit1.wav");
	if(target <= MaxClients)
	{
		ClientCommand(target, "playgamesound items/smallmedkit1.wav");
		PrintHintText(client, "%t\n%t", "You healed for", target, Health_To_Max, "Medi-Kit Cooldown", cooldown);
	}
	else
		PrintHintText(client, "%t\n%t", "You healed for NpcName", NpcStats_ReturnNpcName(target), Health_To_Max, "Medi-Kit Cooldown", cooldown);
	
	int BeamIndex;
	if(ZR_Get_Modifier() == 2)
		BeamIndex = ConnectWithBeam(client, target, 0, 0, 255, 2.0, 2.0, 0.0, LASERBEAM);
	else
		BeamIndex = ConnectWithBeam(client, target, 30, 255, 0, 2.0, 2.0, 0.0, LASERBEAM);
	SetEntityRenderFx(BeamIndex, RENDERFX_FADE_FAST);
	CreateTimer(0.6, Timer_RemoveEntity, EntIndexToEntRef(BeamIndex), TIMER_FLAG_NO_MAPCHANGE);
	
	Ability_Apply_Cooldown(client, slot, cooldown, weapon, true);
	
	if(Ability_Check_Cooldown(client, 2) < cooldown)
		Ability_Apply_Cooldown(client, 2, cooldown, weapon, true);
}

public void Weapon_Medikit_M2(int client, int weapon, bool crit, int slot)
{
	if(Ability_Check_Cooldown(client, slot) > 0.0 && !CvarInfiniteCash.BoolValue)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client,  SyncHud_Notifaction, "%t", "Ability has cooldown", Ability_Check_Cooldown(client, slot));
		return;
	}
	
	int health = GetEntProp(client, Prop_Send, "m_iHealth");
	int maxHealth = ReturnEntityMaxHealth(client);
	float overheal = 1.15 * Attributes_Get(weapon, 4002, 1.0);
	if(overheal < 1.0)
		overheal = 1.0;
	
	int PapNumber = RoundToCeil(Attributes_Get(weapon, Attrib_PapNumber, 1.0));
	if(PapNumber==4||PapNumber==6||PapNumber==5||PapNumber==7)
	{
		//none
	}
	else if(health>=RoundToCeil(float(maxHealth)*overheal))
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		return;
	}
	
	float healing = 35.0;
	
	if(health<maxHealth/2)
		healing*=1.15;
	
	healing *= Attributes_GetOnWeapon(client, weapon, 8, true);
	
	healing += float(maxHealth)*0.025;
	
	if(f_TimeUntillNormalHeal[client] - 2.0 > GetGameTime())
		healing *= 0.5;
	
	int Health_To_Max;
	if(dieingstate[client] > 0)
	{
		if(i_CurrentEquippedPerk[client] & PERK_REGENE)
		{
			SetEntityHealth(client,  GetClientHealth(client) + 80);
			int savelive = dieingstate[client];
			savelive -= 30;
			if(savelive < 1)
				savelive = 1;
			dieingstate[client] = savelive;
		}
		else
		{
			SetEntityHealth(client,  GetClientHealth(client) + 40);
			int savelive = dieingstate[client];
			savelive -= 15;
			if(savelive < 1)
				savelive = 1;
			dieingstate[client] = savelive;
		}
		Health_To_Max = 80;
	}
	else
	{
		HealEntityGlobal(client, client, healing, overheal, 0.5);
		Health_To_Max=RoundToNearest(healing);
	}
	
	float cooldown;
	cooldown = float(Health_To_Max) / 5.0;
	
	if(cooldown < 1.0)
		cooldown = 1.0;
		
	if(cooldown > 25.0)
		cooldown = 25.0;
	
	cooldown *= Attributes_Get(weapon, 41, 1.0);

	switch(PapNumber)
	{
		case 2,3://IFAK
		{
			ApplyStatusEffect(client, client, "Healing Resolve", 5.0);
			ApplyStatusEffect(client, client, "Thick Blood", 2.5);
			ApplyStatusEffect(client, client, "Fluid Movement", 2.5);
			if(!HasSpecificBuff(client, "Black Flames") && IgniteFor[client] > 0)
			{
				int savelive = IgniteFor[client];
				savelive -= 15;
				if(savelive < 1)
					savelive = 1;
				IgniteFor[client]=savelive;
			}
		}
		case 4,6://Stim Packs
		{
			if(PapNumber == 6 && dieingstate[client] > 0)
				ApplyStatusEffect(client, client, "Defibrillator", 2.0);
			ApplyStatusEffect(client, client, "Battle StimPacks", 8.0);
		}
		case 8,9://Armor Pack
		{
			healing = 86.96;
			float nerfcuredarmor = Attributes_GetOnWeapon(client, weapon, 8, true)/6.5;
			if(nerfcuredarmor < 1.0)
				nerfcuredarmor = 1.0;
			healing *= nerfcuredarmor;
			int Armor_Max = MaxArmorCalculation(Armor_Level[client], client, 1.0);
			if(Armor_Charge[client]<float(Armor_Max)/2.0)
				healing *= 1.15;
			healing *= (PapNumber == 9 ? 1.5 : 1.22);
			healing += (float(Armor_Max)*0.2);
			
			bool JustCuredArmor = false;
			if(Armor_Charge[client] < 0)
			{
				JustCuredArmor = true;
				healing *= 2.0;
			}
			GiveArmorViaPercentage(client, healing, 1.0, true,_,client);

			if(JustCuredArmor && Armor_Charge[client] > 0)
				Armor_Charge[client] = 0;
			cooldown *= 1.2;
		}
		default: ApplyStatusEffect(client, client, "Healing Resolve", 5.0);
	}
	
	cooldown *= CooldownReductionAmount(client);
	
	ClientCommand(client, "playgamesound items/smallmedkit1.wav");
	SetGlobalTransTarget(client);
	PrintHintText(client,"%t\n%t", "Medikit Healing Self", Health_To_Max, "Medi-Kit Cooldown", cooldown);
	
	if(Ability_Check_Cooldown(client, 1) < cooldown)
		Ability_Apply_Cooldown(client, 1, cooldown, weapon, true);
	if(PapNumber==6 && dieingstate[client] > 0)
		cooldown=300.0;
	Ability_Apply_Cooldown(client, slot, cooldown, weapon, true);
}

public void Weapon_Medikit_ManaInjector_M2(int client, int weapon, bool crit, int slot)
{
	if(Ability_Check_Cooldown(client, slot) > 0.0 && !CvarInfiniteCash.BoolValue)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client,  SyncHud_Notifaction, "%t", "Ability has cooldown", Ability_Check_Cooldown(client, slot));
		return;
	}

	bool MaxPap = (RoundToCeil(Attributes_Get(weapon, Attrib_PapNumber, 1.0))==7);
	int mana_cost = RoundToCeil(Attributes_Get(weapon, 733, 1.0));
	if(Current_Mana[client] > mana_cost)
	{
		StartPlayerOnlyLagComp(client, true);
		float pos[3];
		int target = GetClientPointVisiblePlayersNPCs(client, 120.0, pos, true);
		EndPlayerOnlyLagComp(client);
		if(IsValidEntity(target) && IsValidEnemy(client, target, true))
		{
			Force_ExplainBuffToClient(client, "Mana Overflow");
			
			float duration;
			if(b_thisNpcIsARaid[target] || b_thisNpcIsABoss[target])
				duration = 1.5;
			else
				duration = 2.0;
			if(MaxPap)
				duration *= 2.0;
			ApplyStatusEffect(client,target,"Elemental Amplification",duration * 2.0);
			ApplyStatusEffect(client,target,"Silenced",duration * 2.0);
			ApplyStatusEffect(client,target,"Paralysis",duration);
			
			WorldSpaceCenter(target, pos);
			pos[2]-=25.0;	

			int icolor[4] = {34, 177, 76, 100};
			TE_SetupBeamRingPoint(pos, (EXPLOSION_RADIUS*1.2)*2.0, 0.0, g_Ruina_BEAM_Laser, g_Ruina_HALO_Laser, 0, 1, 2.5, 6.0, 0.75, icolor, 1, 0);
			Send_Te_Client_ZR(client);
			icolor = {34, 177, 76, 255};
			TE_SetupBeamRingPoint(pos, (EXPLOSION_RADIUS*1.2)*2.0, (EXPLOSION_RADIUS*1.2)*2.0+0.5, g_Ruina_BEAM_Laser, g_Ruina_HALO_Laser, 0, 1, 2.5, 6.0, 0.1, icolor, 1, 0);
			Send_Te_Client_ZR(client);

			EmitSoundToClient(client, RUINA_ION_CANNON_SOUND_SPAWN, client, SNDCHAN_STATIC, SNDLEVEL_NORMAL, _, 1.0);
			if(LastMann)
				Ruina_IonSoundInvoke(pos);
			else
			{
				EmitSoundToClient(client, RUINA_ION_CANNON_SOUND_SPAWN, 0, SNDCHAN_AUTO, SNDLEVEL_NORMAL, SND_NOFLAGS, 1.0, SNDPITCH_NORMAL, -1, pos);
				EmitSoundToClient(client, RUINA_ION_CANNON_SOUND_SPAWN, 0, SNDCHAN_AUTO, SNDLEVEL_NORMAL, SND_NOFLAGS, 1.0, SNDPITCH_NORMAL, -1, pos);
			}
			Current_Mana[client] -= mana_cost;
			duration = float(mana_cost);
			if(b_thisNpcIsARaid[target] || b_thisNpcIsABoss[target])
				duration *= 1.5;
			duration *= Attributes_Get(weapon, 410, 1.0);
			
			DataPack pack;
			CreateDataTimer(2.5, Sigil_Blade_Manaflow_Ion, pack, TIMER_FLAG_NO_MAPCHANGE);
			pack.WriteCell(EntIndexToEntRef(client));
			pack.WriteCell(EntIndexToEntRef(weapon));
			pack.WriteFloatArray(pos, sizeof(pos));
			pack.WriteFloat((EXPLOSION_RADIUS*1.2));
			pack.WriteFloat(duration);
			
			SDKHooks_TakeDamage(target, client, client, duration*0.5, DMG_CLUB, weapon, _, pos);
			
			SDKhooks_SetManaRegenDelayTime(client, 6.0);
			
			duration = 15.0 * Attributes_Get(weapon, 41, 1.0);
			
			if(b_thisNpcIsARaid[target] || b_thisNpcIsABoss[target])
				duration *= 0.8;
			Ability_Apply_Cooldown(client, slot, duration, weapon);
			if(Ability_Check_Cooldown(client, 1) < duration)
				Ability_Apply_Cooldown(client, 1, duration, weapon, true);
			if(AtEdictLimit(EDICT_NPC))
				return;

			float Sky_Loc[3]; Sky_Loc = pos; Sky_Loc[2]+=500.0; pos[2]-=100.0;

			int laser;
			laser = ConnectWithBeam(-1, -1, icolor[0], icolor[1], icolor[2], 4.0, 4.0, 5.0, BEAM_COMBINE_BLACK, pos, Sky_Loc);

			CreateTimer(0.5, Timer_RemoveEntity, EntIndexToEntRef(laser), TIMER_FLAG_NO_MAPCHANGE);
			return;
		}
	}
	ClientCommand(client, "playgamesound items/medshotno1.wav");
}

static bool MedikitTrace_ClientOrNPCAlly(int entity, int mask, any data)
{
	if(entity == data)
		return false;
	
	if(entity <= MaxClients)
	{
		if(GetTeam(entity) == GetTeam(data))
			return true;
	}
	
	if(!b_NpcHasDied[entity])
	{
		if(IsValidAlly(data, entity))
			return true;
	}
	
	return false;
}