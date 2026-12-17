#pragma semicolon 1
#pragma newdecls required

static const char g_AngerSounds[][] = {
	"vo/medic_mvm_get_upgrade01.mp3",
	"vo/medic_mvm_get_upgrade02.mp3",
	"vo/medic_mvm_get_upgrade03.mp3",
	"vo/medic_hat_taunts01.mp3",
	"vo/medic_hat_taunts04.mp3",
	"vo/medic_item_secop_round_start05.mp3",
	"vo/medic_item_secop_round_start07.mp3",
	"vo/medic_item_secop_kill_assist01.mp3"
};

void AlliedFractalIsomer_OnMapStart_NPC()
{	
	NPCData data;
	strcopy(data.Name, sizeof(data.Name), "nothing");
	strcopy(data.Plugin, sizeof(data.Plugin), "npc_allied_fractal_isomer_visualiser");
	strcopy(data.Icon, sizeof(data.Icon), "");
	data.IconCustom = false;
	data.Flags = 0;
	data.Category = Type_Hidden;
	data.Precache = ClotPrecache;
	data.Func = ClotSummon;
	NPC_Add(data);
}

static void ClotPrecache()
{
	PrecacheSoundArray(g_AngerSounds);
}

static any ClotSummon(int client, float vecPos[3], float vecAng[3], int team)
{
	return AlliedFractalIsomer(client, vecPos, vecAng, team);
}

methodmap AlliedFractalIsomer < CClotBody
{
	public void PlayAngerSound() 
	{
		int rnd = GetRandomInt(0, sizeof(g_AngerSounds) - 1);
		EmitSoundToAll(g_AngerSounds[rnd], this.index, _, BOSS_ZOMBIE_SOUNDLEVEL, _, RAIDBOSSBOSS_ZOMBIE_VOLUME);
		EmitSoundToAll(g_AngerSounds[rnd], this.index, _, BOSS_ZOMBIE_SOUNDLEVEL, _, RAIDBOSSBOSS_ZOMBIE_VOLUME);
	}
	
	property float m_flTimeUntillDone
	{
		public get()				{ return fl_AbilityOrAttack[this.index][0]; }
		public set(float value) 	{ fl_AbilityOrAttack[this.index][0] = value; }
	}
	
	property int m_iWingSlot
	{
		public get()		 
		{ 
			int returnint = EntRefToEntIndex(i_wingslot[this.index]);
			if(returnint == -1)
			{
				return 0;
			}

			return returnint;
		}
		public set(int iInt) 
		{
			if(iInt == 0 || iInt == -1 || iInt == INVALID_ENT_REFERENCE)
			{
				i_wingslot[this.index] = INVALID_ENT_REFERENCE;
			}
			else
			{
				i_wingslot[this.index] = EntIndexToEntRef(iInt);
			}
		}
	}
	
	property int m_iHaloSlot
	{
		public get()		 
		{ 
			int returnint = EntRefToEntIndex(i_haloslot[this.index]);
			if(returnint == -1)
			{
				return 0;
			}

			return returnint;
		}
		public set(int iInt) 
		{
			if(iInt == 0 || iInt == -1 || iInt == INVALID_ENT_REFERENCE)
			{
				i_haloslot[this.index] = INVALID_ENT_REFERENCE;
			}
			else
			{
				i_haloslot[this.index] = EntIndexToEntRef(iInt);
			}
		}
	}
	
	public AlliedFractalIsomer(int client, float vecPos[3], float vecAng[3], int team)
	{
		AlliedFractalIsomer npc = view_as<AlliedFractalIsomer>(CClotBody(vecPos, vecAng, "models/player/medic.mdl", "1.0", "100", team, true));
		
		i_NpcWeight[npc.index] = 999;
		SetEntPropEnt(npc.index, Prop_Send, "m_hOwnerEntity", client);
		
		f_PreventMovementClient[client] = GetGameTime() + 2.5;
		
		Store_ApplyAttribs(client); //update.
		
		int ModelIndex;
		char ModelPath[255];
		int entity, i;
			
		if((i_CustomModelOverrideIndex[client] < BARNEY || !b_HideCosmeticsPlayer[client]))
		{
			SetEntityRenderMode(npc.index, RENDER_TRANSALPHA);
			SetEntityRenderColor(npc.index, 0, 0, 0, 0);
		}
		else
		{
			SetEntityRenderMode(npc.index, RENDER_TRANSALPHA);
			SetEntityRenderColor(npc.index, 255, 255, 255, 125);
		}
		
		TF2_RemoveCondition(client, TFCond_Taunting);
		
		SetVariantInt(GetEntProp(client, Prop_Send, "m_nBody"));
		AcceptEntityInput(npc.index, "SetBodyGroup");

		while(TF2U_GetWearable(client, entity, i, "tf_wearable"))
		{
			if(i_WeaponVMTExtraSetting[entity] != -1)
				continue;
				
			if(EntRefToEntIndex(i_Viewmodel_PlayerModel[client]) != entity || (i_CustomModelOverrideIndex[client] < BARNEY || !b_HideCosmeticsPlayer[client]))
			{
				ModelIndex = GetEntProp(entity, Prop_Data, "m_nModelIndex");
				if(ModelIndex < 0)
				{
					GetEntPropString(entity, Prop_Data, "m_ModelName", ModelPath, sizeof(ModelPath));
				}
				else
				{
					ModelIndexToString(ModelIndex, ModelPath, sizeof(ModelPath));
				}
			}
			
			if(!ModelPath[0])
				continue;

			if(StrContains(ModelPath, "weapon") != -1)
				continue;
			
			int SetSkin = GetTeam(client) - 2;
			for(int Repeat = 1; Repeat < 7; Repeat++)
			{
				int WearableIndex = i_Wearable[npc.index][Repeat];
				if(!IsValidEntity(WearableIndex))
				{	
					int WearablePostIndex = npc.EquipItem("head", ModelPath);
					if(IsValidEntity(WearablePostIndex))
					{	
						if(entity == EntRefToEntIndex(i_Viewmodel_PlayerModel[client]))
						{
							SetVariantInt(GetEntProp(client, Prop_Send, "m_nBody"));
							AcceptEntityInput(WearablePostIndex, "SetBodyGroup");
						}
						
						SetEntProp(WearablePostIndex, Prop_Send, "m_nSkin", SetSkin);
						SetEntityRenderColor(WearablePostIndex, 255, 255, 255, 255);
						i_Wearable[npc.index][Repeat] = EntIndexToEntRef(WearablePostIndex);
					}
					break;
				}
			}
		}
		
		if(IsValidEntity(Cosmetic_WearableExtra[client]))
		{
			int SettingDo;
			if(MagiaWingsDo(client))	//do we even have the wings item?
				SettingDo = MagiaWingsType(client);	//we do, what type of wings do we want?
			if(SilvesterWingsDo(client))
				SettingDo = WINGS_FUSION;

			if(SettingDo != 0)
			{
				npc.m_iWingSlot = npc.EquipItem("head", WINGS_MODELS_1);
				SetVariantInt(SettingDo);
				AcceptEntityInput(npc.m_iWingSlot, "SetBodyGroup");
			}
		}
		
		if(MagiaWingsDo(client))
		{
			float flPos[3], flAng[3];
			npc.GetAttachment("head", flPos, flAng);	
			npc.m_iHaloSlot = ParticleEffectAt_Parent(flPos, "unusual_invasion_boogaloop_2", npc.index, "head", {0.0,0.0,0.0});
		}
		
		npc.m_bisWalking = false;
		
		npc.AddActivityViaSequence("primary_death_burning");
		npc.SetPlaybackRate(1.0);
		npc.SetCycle(0.01);
		
		npc.m_flTimeUntillDone = GetGameTime() + 2.5;
		
		npc.PlayAngerSound();
		
		npc.m_flNextMeleeAttack = 0.0;
		npc.m_bDissapearOnDeath = true;
		b_NoKnockbackFromSources[npc.index] = true;
		npc.m_bNoKillFeed = true;
		
		npc.m_iBleedType = BLEEDTYPE_NORMAL;
		npc.m_iStepNoiseType = 0;	
		npc.m_iNpcStepVariation = 0;
		
		b_ThisNpcIsImmuneToNuke[npc.index] = true;
		b_NpcIsInvulnerable[npc.index] = true;
		
		ApplyStatusEffect(npc.index, npc.index, "Clear Head", 999999.0);
		
		func_NPCDeath[npc.index] = AlliedFractalIsomer_NPCDeath;
		func_NPCThink[npc.index] = AlliedFractalIsomer_ClotThink;

		npc.m_flSpeed = 0.0;
		
		npc.m_flMeleeArmor = 1.0;
		npc.m_flRangedArmor = 1.0;
		
		npc.StopPathing();
		b_DoNotUnStuck[npc.index] = true;
		b_NoGravity[npc.index] = true;
		
		SetEntityCollisionGroup(npc.index, 1); //Dont Touch Anything.
		
		SetEntProp(npc.index, Prop_Send, "m_usSolidFlags", 12); 
		SetEntProp(npc.index, Prop_Data, "m_nSolidType", 6); 
		
		if(IsValidEntity(npc.m_iTeamGlow))
			RemoveEntity(npc.m_iTeamGlow);
		
		return npc;
	}
}

public void AlliedFractalIsomer_ClotThink(int iNPC)
{
	AlliedFractalIsomer npc = view_as<AlliedFractalIsomer>(iNPC);

	float gameTime = GetGameTime(npc.index);
	if(npc.m_flNextDelayTime > gameTime)
		return;
	
	int owner = GetEntPropEnt(iNPC, Prop_Send, "m_hOwnerEntity");
	
	npc.m_flNextDelayTime = gameTime + DEFAULT_UPDATE_DELAY_FLOAT;
	npc.Update();
	
	if(!IsValidEntity(owner))
	{
		RequestFrame(KillNpc, EntIndexToEntRef(npc.index));
		return;
	}
	
	if(!IsPlayerAlive(owner))
	{
		RequestFrame(KillNpc, EntIndexToEntRef(npc.index));
		return;
	}
	
	if(npc.m_flTimeUntillDone)
	{
		if(npc.m_flTimeUntillDone < GetGameTime())
		{
			RequestFrame(KillNpc, EntIndexToEntRef(npc.index));
			
			Kit_Fractal_Isomer_EnterAngerMode(owner);
			
			f_PreventMovementClient[owner] = 0.0;
			
			Store_ApplyAttribs(owner);
			
			return;
		}
	}
}

static void AlliedFractalIsomer_NPCDeath(int entity)
{
	AlliedFractalIsomer npc = view_as<AlliedFractalIsomer>(entity);
	
	if(IsValidEntity(npc.m_iWearable1))
		RemoveEntity(npc.m_iWearable1);
	
	if(IsValidEntity(npc.m_iWearable2))
		RemoveEntity(npc.m_iWearable2);
	
	if(IsValidEntity(npc.m_iWearable3))
		RemoveEntity(npc.m_iWearable3);
	
	if(IsValidEntity(npc.m_iWearable4))
		RemoveEntity(npc.m_iWearable4);
	
	if(IsValidEntity(npc.m_iWearable5))
		RemoveEntity(npc.m_iWearable5);
	
	if(IsValidEntity(npc.m_iWearable6))
		RemoveEntity(npc.m_iWearable6);

	if(IsValidEntity(npc.m_iWearable7))
		RemoveEntity(npc.m_iWearable7);
	
	if(IsValidEntity(npc.m_iWingSlot))
		RemoveEntity(npc.m_iWingSlot);

	if(IsValidEntity(npc.m_iHaloSlot))
		RemoveEntity(npc.m_iHaloSlot);
}