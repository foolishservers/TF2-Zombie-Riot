#pragma semicolon 1
#pragma newdecls required

/*
Blitz Prototype
Alt path of Blitz wkit
Has the Rocket Launcher and an Melee
Each 60s swap to random Rocket Launcher(Melee reference will swap between festival ubersaw and Market Garden if possible)

Selects:After you upgrade,you could gain a new launcher into random launcher lists by m2 selects,if none upgrade points left,become a skill that costs energy to consume projectiles and immune to ranged dmg,you will get Points from doing that,but energy will also be consumed by amount of thing you eaten,gain energy by attack enemies

Extra Life:get closer to enemy and attack them to grant point,the closer you are the more points you grant,after it reachs limit will grant you an free revive,and double the point requests,point requests will stack like King Broken blade,max gain 5 extra life in one round

Difficulty:attack enemy to increase it,when it stacks,slowly increase the performance of all launcher,when its full,fully release the beasts,if not attack enemy in 60s,it back to starts

R will make you use Guitar Taunt,has uber/dmg immue during it,after ends grant you 50% extra fire rate on all weapon for 10s,70s cd,at the costs of 1 life
Given lesser hp compare to main path

When you should be down,instance revive(back to full health),and grant yourself 5s Uber,double DMG and Fire rate,extra mov speed,each revive stack all weapon dmg,up to 100%,after revive once,will start consume down chance to revive,if there's none revive chance,dies like usual 

All rocket launcher has ammo when granted,will gone empty,after its empty,you will have to use melee/wait for next launcher,upgrade grants you more ammo when launcher recived

All rocket launcher has 50% lesser explosion range,max hit 2 enemy at once,extra 25% fire rate as base states
All rocket launcher's difference is here↓
Stock/Original:150% explosion range,max hit 4 enemies at once,hit 8 enemy after full release
Liberty:each hit grant some ammo back,inf ammo after full release
Direct Hit:extra 50% DMG,-90% explosion range however,become extra 80% dmg after full release
Beggar:Bounce off map,after once it homing to enemies,bounce more time after full release
Airstrike:extra 66% fire rate,become extra 100% fire rate after full release
Jumper:knock enemies back on hit with cds,knock em harder after full release
Black Box/Festival Box:each hit grant 0.5% hp back,grant 1% hp back after full release
*/

#define ALT_BLITZ_SWAP_INTERVAL          60.0

#define ALT_BLITZ_FULL_RELEASE_MAX       100.0
#define ALT_BLITZ_FULL_RELEASE_GAIN      0.5
#define ALT_BLITZ_FULL_RELEASE_DECAY_SEC 45.0

#define ALT_BLITZ_EXTRA_LIFE_INITIAL_MAX 50
#define ALT_BLITZ_EXTRA_LIFE_ROUND_LIMIT 5
#define ALT_BLITZ_EXTRA_LIFE_RANGE_SQ    250000.0 // 500.0 * 500.0

#define ALT_BLITZ_MAX_ENERGY             100.0
#define ALT_BLITZ_MIN_ACTIVATE_ENERGY    10.0
#define ALT_BLITZ_ENERGY_DRAIN_PER_SEC   10.0
#define ALT_BLITZ_ENERGY_PER_PROJ        5.0
#define ALT_BLITZ_ENERGY_GAIN_PRIMARY    2.0
#define ALT_BLITZ_ENERGY_GAIN_MELEE      5.0
#define ALT_BLITZ_ABSORB_RADIUS          250.0
#define ALT_BLITZ_POINTS_PER_PROJ        10

#define ALT_BLITZ_JUMPER_KNOCKBACK_CD    10.0

#define SOUND_ALT_BLITZ_ABSORB_START     "items/powerup_pickup_reflect.wav"

enum
{
	AltBlitz_Normal = 0,
	AltBlitz_Liberty,
	AltBlitz_DirectHit,
	AltBlitz_Beggar,
	AltBlitz_AirStrike,
	AltBlitz_BlackBox,
	AltBlitz_Jumper,
	
	AltBlitz_MAX
};

static char   alt_blitz_launcher_model[][] = {
	"models/weapons/w_models/w_rocketlauncher.mdl",
	"models/weapons/c_models/c_liberty_launcher/c_liberty_launcher.mdl",
	"models/weapons/c_models/c_directhit/c_directhit.mdl",
	"models/weapons/c_models/c_dumpster_device/c_dumpster_device.mdl",
	"models/workshop/weapons/c_models/c_atom_launcher/c_atom_launcher.mdl",
	"models/workshop/weapons/c_models/c_blackbox/c_blackbox.mdl",
	"models/weapons/c_models/c_rocketjumper/c_rocketjumper.mdl"
};

static int    alt_blitz_launcher_fakeindex[AltBlitz_MAX] = {
	205,  // Rocket Launcher
	414,  // Liberty Launcher
	127,  // Direct Hit
	730,  // Beggar's Bazooka
	1104, // Air Strike
	228,  // Black Box
	237  // Rocket Jumper
};

static char   alt_blitz_launcher_phrase[][] = {
	"Alt Blitz Launcher Normal",
	"Alt Blitz Launcher Liberty",
	"Alt Blitz Launcher DirectHit",
	"Alt Blitz Launcher Beggar",
	"Alt Blitz Launcher AirStrike",
	"Alt Blitz Launcher BlackBox",
	"Alt Blitz Launcher Jumper"
};

static int    alt_blitz_launcher_index[AltBlitz_MAX];

static bool   alt_blitz_initialized[MAXPLAYERS + 1];
static int    alt_blitz_pap[MAXPLAYERS + 1];
static int    alt_blitz_life[MAXPLAYERS + 1];
static int    alt_blitz_lifeloss[MAXPLAYERS + 1];

static float  alt_blitz_refresh_timer[MAXPLAYERS + 1];

static int    alt_blitz_current_rocket[MAXPLAYERS + 1];
static int    alt_blitz_ammo[MAXPLAYERS + 1];
static int    alt_blitz_ammo_counter[MAXPLAYERS + 1];
static int    alt_blitz_ammo_granted_pap[MAXPLAYERS + 1];
static float  alt_blitz_applied_firerate[MAXPLAYERS + 1];
static float  alt_blitz_jumper_cd[MAXPLAYERS + 1];

static float  alt_blitz_full_release[MAXPLAYERS + 1];
static float  alt_blitz_last_attack_time[MAXPLAYERS + 1];

static float  alt_blitz_energy[MAXPLAYERS + 1];
static bool   alt_blitz_absorbing[MAXPLAYERS + 1];
static float  alt_blitz_absorb_last_tick[MAXPLAYERS + 1];
static float  alt_blitz_absorb_scan_at[MAXPLAYERS + 1];
static float  alt_blitz_absorb_ring_at[MAXPLAYERS + 1];
static float  alt_blitz_absorb_warn_at[MAXPLAYERS + 1];

static int    alt_blitz_extra_life[MAXPLAYERS + 1];
static int    alt_blitz_extra_life_max[MAXPLAYERS + 1];
static int    alt_blitz_extra_life_counter[MAXPLAYERS + 1];

static float  alt_blitz_meleedmgbonus_endat[MAXPLAYERS + 1];
static float  alt_blitz_melee_nextattack[MAXPLAYERS + 1];

static int    alt_blitz_weapon_ref[MAXPLAYERS + 1][2];

static float  alt_blitz_hudat[MAXPLAYERS + 1];
static Handle alt_blitz_timer[MAXPLAYERS + 1];

static int    alt_blitz_life_loss_buff_id = -1;

methodmap AltBlitzProjectile < CClotBody
{
	property int m_iMaxHitCount
	{
		public get()			{ return i_GunAmmo[this.index]; }
		public set(int value) 	{ i_GunAmmo[this.index] = value; }
	}
	
	property float m_flRocketRadius
	{
		public get()				{ return fl_AbilityOrAttack[this.index][0]; }
		public set(float value) 	{ fl_AbilityOrAttack[this.index][0] = value; }
	}
	
	property bool m_bFullRelease
	{
		public get()				{ return fl_AbilityOrAttack[this.index][2] > 0.0; }
		public set(bool value) 		{ fl_AbilityOrAttack[this.index][2] = value ? 1.0 : 0.0; }
	}
	
	property float m_flFreezeTime
	{
		public get()				{ return fl_AbilityOrAttack[this.index][3]; }
		public set(float value) 	{ fl_AbilityOrAttack[this.index][3] = value; }
	}
}

methodmap AltBlitzBeggarProjectile < AltBlitzProjectile
{
	property int m_iBounceCount
	{
		public get()			{ return i_GunMode[this.index]; }
		public set(int value) 	{ i_GunMode[this.index] = value; }
	}
	
	property float m_flRocketSpeed
	{
		public get()				{ return fl_AbilityOrAttack[this.index][1]; }
		public set(float value) 	{ fl_AbilityOrAttack[this.index][1] = value; }
	}
}

void StatusEffects_Alt_Blitzkrieg()
{
	alt_blitz_life_loss_buff_id = -1;
	
	StatusEffect data;
	
	data.Blank();
	
	strcopy(data.BuffName, sizeof(data.BuffName), "Blitzkrieg Life Loss Buff");
	strcopy(data.HudDisplay, sizeof(data.HudDisplay), "BLITZ");
	strcopy(data.AboveEnemyDisplay, sizeof(data.AboveEnemyDisplay), "");
	data.DamageDealMulti			= 0.3; // +30% dmg
	data.MovementspeedModifPlayer	= 1.1;
	data.AttackspeedBuff			= 0.5; // +100% fire rate
	data.Positive 					= true;
	data.ShouldScaleWithPlayerCount = false;
	data.Slot						= 0;
	data.SlotPriority				= 0;
	alt_blitz_life_loss_buff_id = StatusEffect_AddGlobal(data);
	
	strcopy(data.BuffName, sizeof(data.BuffName), "Blitzkrieg Absorb Shield");
	strcopy(data.HudDisplay, sizeof(data.HudDisplay), "🛡");
	strcopy(data.AboveEnemyDisplay, sizeof(data.AboveEnemyDisplay), "");
	data.DamageTakenMulti			= 1.0;
	data.Positive 					= true;
	data.ShouldScaleWithPlayerCount = false;
	data.Slot						= 0;
	data.SlotPriority				= 0;
	data.OnTakeDamage_TakenFunc		= Func_OnTakeDamage_Kit_Alt_Blitzkrieg_Absorb;
	StatusEffect_AddGlobal(data);
	
	strcopy(data.BuffName, sizeof(data.BuffName), "Blitzkrieg Life Indicator");
	strcopy(data.HudDisplay, sizeof(data.HudDisplay), "♥");
	strcopy(data.AboveEnemyDisplay, sizeof(data.AboveEnemyDisplay), ""); //dont display above head, so empty
	data.Positive 					= true;
	data.ShouldScaleWithPlayerCount = false;
	data.ElementalLogic				= true;
	data.Slot						= 0;
	data.SlotPriority				= 0;
	data.HudDisplay_Func			= Func_HUD_Kit_Alt_Blitzkrieg_Life_Indicator;
	StatusEffect_AddGlobal(data);
	
	strcopy(data.BuffName, sizeof(data.BuffName), "Blitzkrieg Stack Indicator");
	strcopy(data.HudDisplay, sizeof(data.HudDisplay), "⬆");
	strcopy(data.AboveEnemyDisplay, sizeof(data.AboveEnemyDisplay), ""); //dont display above head, so empty
	data.Positive 					= true;
	data.ShouldScaleWithPlayerCount = false;
	data.ElementalLogic				= true;
	data.Slot						= 0;
	data.SlotPriority				= 0;
	data.HudDisplay_Func			= Func_HUD_Kit_Alt_Blitzkrieg_Stack_Indicator;
	StatusEffect_AddGlobal(data);
}

public void Kit_Alt_Blitzkrieg_OnMapStart()
{
	for (int i; i < AltBlitz_MAX; i++)
	{
		alt_blitz_launcher_index[i] = PrecacheModel(alt_blitz_launcher_model[i]);
	}
	
	PrecacheModel(BLITZKRIEG_KIT_ROCKET_MODEL);
	PrecacheSound(SOUND_ALT_BLITZ_ABSORB_START);
	
	Zero(alt_blitz_initialized);
	Zero(alt_blitz_pap);
	Zero(alt_blitz_life);
	Zero(alt_blitz_lifeloss);
	Zero(alt_blitz_current_rocket);
	Zero(alt_blitz_ammo);
	Zero(alt_blitz_ammo_counter);
	Zero(alt_blitz_ammo_granted_pap);
	Zero(alt_blitz_absorbing);
	Zero(alt_blitz_extra_life);
	Zero(alt_blitz_extra_life_counter);
	
	ZeroFloat(alt_blitz_refresh_timer);
	ZeroFloat(alt_blitz_jumper_cd);
	ZeroFloat(alt_blitz_full_release);
	ZeroFloat(alt_blitz_last_attack_time);
	ZeroFloat(alt_blitz_energy);
	ZeroFloat(alt_blitz_absorb_last_tick);
	ZeroFloat(alt_blitz_absorb_scan_at);
	ZeroFloat(alt_blitz_absorb_ring_at);
	ZeroFloat(alt_blitz_absorb_warn_at);
	ZeroFloat(alt_blitz_meleedmgbonus_endat);
	ZeroFloat(alt_blitz_melee_nextattack);
	ZeroFloat(alt_blitz_hudat);
	
	ResetArrayValue(alt_blitz_extra_life_max, sizeof(alt_blitz_extra_life_max), ALT_BLITZ_EXTRA_LIFE_INITIAL_MAX);
	
	for (int client = 0; client <= MAXPLAYERS; client++)
	{
		alt_blitz_applied_firerate[client] = 1.0;
		alt_blitz_weapon_ref[client][0] = INVALID_ENT_REFERENCE;
		alt_blitz_weapon_ref[client][1] = INVALID_ENT_REFERENCE;
	}
}

public void Kit_Alt_Blitzkrieg_RoundReset()
{
	Zero(alt_blitz_initialized);
	Zero(alt_blitz_pap);
	Zero(alt_blitz_life);
	Zero(alt_blitz_lifeloss);
	Zero(alt_blitz_current_rocket);
	Zero(alt_blitz_ammo);
	Zero(alt_blitz_ammo_counter);
	Zero(alt_blitz_ammo_granted_pap);
	Zero(alt_blitz_extra_life);
	Zero(alt_blitz_extra_life_counter);
	
	ZeroFloat(alt_blitz_refresh_timer);
	ZeroFloat(alt_blitz_jumper_cd);
	ZeroFloat(alt_blitz_full_release);
	ZeroFloat(alt_blitz_last_attack_time);
	ZeroFloat(alt_blitz_energy);
	ZeroFloat(alt_blitz_meleedmgbonus_endat);
	ZeroFloat(alt_blitz_melee_nextattack);
	
	ResetArrayValue(alt_blitz_extra_life_max, sizeof(alt_blitz_extra_life_max), ALT_BLITZ_EXTRA_LIFE_INITIAL_MAX);
	
	for (int client = 1; client <= MaxClients; client++)
	{
		Kit_Alt_Blitzkrieg_StopAbsorb(client);
		alt_blitz_applied_firerate[client] = 1.0;
		alt_blitz_weapon_ref[client][0] = INVALID_ENT_REFERENCE;
		alt_blitz_weapon_ref[client][1] = INVALID_ENT_REFERENCE;
	}
}

public void Kit_Alt_Blitzkrieg_Unequip(int client)
{
	if (client <= 0 || client > MaxClients)
		return;
	
	if (alt_blitz_timer[client])
	{
		delete alt_blitz_timer[client];
		alt_blitz_timer[client] = null;
	}
	
	Kit_Alt_Blitzkrieg_StopAbsorb(client);
	
	// 재장착을 통한 즉시 탄약 재충전 및 목숨 초기화를 막기 위해
	// refresh_timer, ammo, current_rocket, ammo_granted_pap, initialized, life 관련 상태는 유지
	alt_blitz_full_release[client] = 0.0;
	alt_blitz_energy[client] = 0.0;
	alt_blitz_meleedmgbonus_endat[client] = 0.0;
	alt_blitz_melee_nextattack[client] = 0.0;
	alt_blitz_applied_firerate[client] = 1.0;
	alt_blitz_weapon_ref[client][0] = INVALID_ENT_REFERENCE;
	alt_blitz_weapon_ref[client][1] = INVALID_ENT_REFERENCE;
	
	if (IsClientInGame(client))
	{
		RemoveSpecificBuff(client, "Blitzkrieg Life Indicator");
		RemoveSpecificBuff(client, "Blitzkrieg Stack Indicator");
	}
}

public void Kit_Alt_Blitzkrieg_WaveEnd()
{
	for (int client = 1; client <= MaxClients; client++)
	{
		alt_blitz_extra_life[client] = 0;
	}
}

static bool Kit_Alt_Blitzkrieg_IsFullRelease(int client)
{
	return alt_blitz_full_release[client] >= ALT_BLITZ_FULL_RELEASE_MAX;
}

static int Kit_Alt_Blitzkrieg_GetUnlockedRocketCount(int client)
{
	// 강화 단계(pap 1~5)에 따라 enum 순서대로 자동 해금 (pap 0: 기본 2종, pap 5+: 7종 전체)
	int count = alt_blitz_pap[client] + 2;
	if (count < 2)
		count = 2;
	else if (count > AltBlitz_MAX)
		count = AltBlitz_MAX;
	
	return count;
}

public void Kit_Alt_Blitzkrieg_Enable(int client, int weapon)
{
	int newPap = RoundToFloor(Attributes_Get(weapon, Attrib_PapNumber, 0.0));
	if (newPap < 0)
		newPap = 0;
	
	alt_blitz_pap[client] = newPap;
	
	if (!alt_blitz_initialized[client])
	{
		alt_blitz_initialized[client] = true;
		alt_blitz_life[client] = 2;
		alt_blitz_extra_life[client] = 0;
		alt_blitz_extra_life_max[client] = ALT_BLITZ_EXTRA_LIFE_INITIAL_MAX;
		alt_blitz_extra_life_counter[client] = 0;
	}
	else if (alt_blitz_extra_life_max[client] <= 0)
	{
		int life = alt_blitz_life[client] - 2;
		if (life > 5)
			life = 5;
		
		if (life < 0)
			life = 0;
		
		alt_blitz_extra_life_max[client] = ALT_BLITZ_EXTRA_LIFE_INITIAL_MAX + (ALT_BLITZ_EXTRA_LIFE_INITIAL_MAX * life);
	}
	
	if (i_CustomWeaponEquipLogic[weapon] == WEAPON_KIT_ALT_BLITZKRIEG_PRIMARY)
	{
		alt_blitz_weapon_ref[client][0] = EntIndexToEntRef(weapon);
		alt_blitz_applied_firerate[client] = 1.0;
		b_WeaponHasNoClip[weapon] = false;
		OriginalWeapon_AmmoType[weapon] = Ammo_ClassSpecific;
		
		CurrentAmmo[client][Ammo_ClassSpecific] = 0;
		SetAmmo(client, Ammo_ClassSpecific, 0);
		if (HasEntProp(weapon, Prop_Send, "m_iPrimaryAmmoType"))
		{
			SetEntProp(weapon, Prop_Send, "m_iPrimaryAmmoType", Ammo_ClassSpecific);
		}
		
		if (newPap > alt_blitz_ammo_granted_pap[client] && alt_blitz_refresh_timer[client] > GetGameTime())
		{
			alt_blitz_ammo[client] += 10 * (newPap - alt_blitz_ammo_granted_pap[client]);
			alt_blitz_ammo_granted_pap[client] = newPap;
		}
		
		i_WeaponModelIndexOverride[weapon] = alt_blitz_launcher_index[alt_blitz_current_rocket[client]];
		i_WeaponFakeIndex[weapon] = alt_blitz_launcher_fakeindex[alt_blitz_current_rocket[client]];
	}
	else if (i_CustomWeaponEquipLogic[weapon] == WEAPON_KIT_ALT_BLITZKRIEG_MELEE)
	{
		alt_blitz_weapon_ref[client][1] = EntIndexToEntRef(weapon);
		alt_blitz_melee_nextattack[client] = 0.0;
	}
	
	if (alt_blitz_refresh_timer[client] <= GetGameTime())
	{
		alt_blitz_refresh_timer[client] = GetGameTime() + ALT_BLITZ_SWAP_INTERVAL;
		Kit_Alt_Blitzkrieg_RefreshRocket(client);
	}
	else
	{
		Kit_Alt_Blitzkrieg_UpdateLauncherStats(client);
	}
	
	RequestFrame(Kit_Alt_Blitzkrieg_SyncAmmoFrame, GetClientUserId(client));
	
	if (alt_blitz_timer[client])
	{
		delete alt_blitz_timer[client];
		alt_blitz_timer[client] = null;
	}
	
	ApplyStatusEffect(client, client, "Blitzkrieg Life Indicator", 999999.0);
	ApplyStatusEffect(client, client, "Blitzkrieg Stack Indicator", 999999.0);
	
	DataPack pack;
	alt_blitz_timer[client] = CreateDataTimer(0.1, Kit_Alt_Blitzkrieg_Timer, pack, TIMER_REPEAT);
	pack.WriteCell(client);
	pack.WriteCell(GetClientUserId(client));
	pack.WriteCell(EntIndexToEntRef(weapon));
}

static Action Kit_Alt_Blitzkrieg_Timer(Handle timer, DataPack pack)
{
	pack.Reset();
	
	int clientIndex = pack.ReadCell();
	int client = GetClientOfUserId(pack.ReadCell());
	int weapon = EntRefToEntIndex(pack.ReadCell());
	
	if (!client || !IsPlayerAlive(client) || !IsValidEntity(weapon))
	{
		Kit_Alt_Blitzkrieg_StopAbsorb(clientIndex);
		alt_blitz_timer[clientIndex] = null;
		return Plugin_Stop;
	}
	
	float gameTime = GetGameTime();
	
	// 45초 동안 적을 공격하지 않으면 Difficulty(Full Release) 초기화
	if (alt_blitz_full_release[client] > 0.0 && (gameTime - alt_blitz_last_attack_time[client]) >= ALT_BLITZ_FULL_RELEASE_DECAY_SEC)
	{
		alt_blitz_full_release[client] = 0.0;
	}
	
	// 60초마다 해금된 로켓 리스트 중 무작위 로켓 런처로 교체
	if (alt_blitz_refresh_timer[client] < gameTime)
	{
		alt_blitz_refresh_timer[client] = gameTime + ALT_BLITZ_SWAP_INTERVAL;
		Kit_Alt_Blitzkrieg_RefreshRocket(client);
	}
	
	Kit_Alt_Blitzkrieg_UpdateLauncherStats(client);
	Kit_Alt_Blitzkrieg_UpdateHUD(client);
	
	return Plugin_Continue;
}

void Kit_Alt_Blitzkrieg_OnSpawn(int client)
{
	alt_blitz_initialized[client] = true;
	alt_blitz_life[client] = 2;
	alt_blitz_extra_life[client] = 0;
	alt_blitz_extra_life_max[client] = ALT_BLITZ_EXTRA_LIFE_INITIAL_MAX;
	alt_blitz_extra_life_counter[client] = 0;
	alt_blitz_ammo_granted_pap[client] = 0;
	
	alt_blitz_full_release[client] = 0.0;
	alt_blitz_last_attack_time[client] = 0.0;
	alt_blitz_energy[client] = 0.0;
	alt_blitz_refresh_timer[client] = 0.0;
	alt_blitz_jumper_cd[client] = 0.0;
	alt_blitz_melee_nextattack[client] = 0.0;
	
	Kit_Alt_Blitzkrieg_StopAbsorb(client);
}

void Kit_Alt_Blitzkrieg_OnDeath(int client)
{
	alt_blitz_initialized[client] = false;
	alt_blitz_lifeloss[client] = 0;
	alt_blitz_ammo_granted_pap[client] = 0;
	alt_blitz_full_release[client] = 0.0;
	alt_blitz_energy[client] = 0.0;
	alt_blitz_refresh_timer[client] = 0.0;
	alt_blitz_melee_nextattack[client] = 0.0;
	
	Kit_Alt_Blitzkrieg_StopAbsorb(client);
}

static void Kit_Alt_Blitzkrieg_UpdateHUD(int client, bool immediate = false)
{
	float gameTime = GetGameTime();
	if (!immediate && alt_blitz_hudat[client] > gameTime)
		return;
	
	alt_blitz_hudat[client] = gameTime + 0.5;
	
	int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
	if (!IsValidEntity(weapon))
		return;
	
	// If you are wielding wrench, hide your hud for helping to see vote progress.
	switch (i_CustomWeaponEquipLogic[weapon])
	{
		case WEAPON_KIT_ALT_BLITZKRIEG_PRIMARY, WEAPON_KIT_ALT_BLITZKRIEG_MELEE: {}
		default: return;
	}
	
	int rocketType = alt_blitz_current_rocket[client];
	if (rocketType < 0 || rocketType >= AltBlitz_MAX)
		rocketType = AltBlitz_Normal;
	
	float remainSwap = alt_blitz_refresh_timer[client] - gameTime;
	if (remainSwap < 0.0)
		remainSwap = 0.0;
	
	bool fullRelease = Kit_Alt_Blitzkrieg_IsFullRelease(client);
	bool infAmmo = ((alt_blitz_current_rocket[client] == AltBlitz_Liberty && fullRelease) || HasSpecificBuff(client, "Blitzkrieg Life Loss Buff", alt_blitz_life_loss_buff_id));
	
	char rocketName[64];
	FormatEx(rocketName, sizeof(rocketName), "%T", alt_blitz_launcher_phrase[rocketType], client);
	
	char lineRocket[128];
	if (infAmmo)
	{
		FormatEx(lineRocket, sizeof(lineRocket), "%T", "Alt Blitz HUD Rocket Inf", client, rocketName, RoundToCeil(remainSwap));
	}
	else
	{
		FormatEx(lineRocket, sizeof(lineRocket), "%T", "Alt Blitz HUD Rocket", client, rocketName, alt_blitz_ammo[client], RoundToCeil(remainSwap));
	}
	
	char lineEnergy[96];
	if (alt_blitz_absorbing[client])
	{
		FormatEx(lineEnergy, sizeof(lineEnergy), "%T", "Alt Blitz HUD Energy Absorbing", client, RoundToFloor(alt_blitz_energy[client]), RoundToFloor(ALT_BLITZ_MAX_ENERGY));
	}
	else
	{
		FormatEx(lineEnergy, sizeof(lineEnergy), "%T", "Alt Blitz HUD Energy", client, RoundToFloor(alt_blitz_energy[client]), RoundToFloor(ALT_BLITZ_MAX_ENERGY));
	}
	
	char lineRelease[96];
	if (fullRelease)
	{
		FormatEx(lineRelease, sizeof(lineRelease), "%T", "Alt Blitz HUD Full Release Ready", client);
	}
	else
	{
		FormatEx(lineRelease, sizeof(lineRelease), "%T", "Alt Blitz HUD Full Release", client, RoundToFloor(alt_blitz_full_release[client]));
	}
	
	char lineExtraLife[96];
	if (alt_blitz_extra_life[client] >= ALT_BLITZ_EXTRA_LIFE_ROUND_LIMIT)
	{
		FormatEx(lineExtraLife, sizeof(lineExtraLife), "%T", "Alt Blitz HUD Extra Life Max", client, ALT_BLITZ_EXTRA_LIFE_ROUND_LIMIT, ALT_BLITZ_EXTRA_LIFE_ROUND_LIMIT);
	}
	else
	{
		int maxReq = alt_blitz_extra_life_max[client] > 0 ? alt_blitz_extra_life_max[client] : ALT_BLITZ_EXTRA_LIFE_INITIAL_MAX;
		FormatEx(lineExtraLife, sizeof(lineExtraLife), "%T", "Alt Blitz HUD Extra Life", client, alt_blitz_extra_life_counter[client], maxReq, alt_blitz_extra_life[client], ALT_BLITZ_EXTRA_LIFE_ROUND_LIMIT);
	}
	
	char buffer[256];
	FormatEx(buffer, sizeof(buffer), "%s\n%s\n%s\n%s", lineRocket, lineEnergy, lineRelease, lineExtraLife);
	PrintHintText(client, "%s", buffer);
}

public bool Kit_Alt_Blitzkrieg_ProcessLifeState(int client)
{
	if (alt_blitz_timer[client] && alt_blitz_life[client] > 0)
	{
		alt_blitz_lifeloss[client]++;
		if (alt_blitz_lifeloss[client] > 20)
			alt_blitz_lifeloss[client] = 20;
		
		alt_blitz_life[client]--;
		
		PrintCenterText(client, "%T", "Kit Alt Blitzkrieg Life Loss Alert", client, client, alt_blitz_life[client]);
		
		SetEntityHealth(client, ReturnEntityMaxHealth(client));
		GiveCompleteInvul(client, 5.0);
		
		ApplyStatusEffect(client, client, "Blitzkrieg Life Loss Buff", 5.0);
		
		f_AntiStuckPhaseThrough[client] = GetGameTime() + 5.0;
		f_AntiStuckPhaseThroughFirstCheck[client] = GetGameTime() + 5.0;
		ApplyStatusEffect(client, client, "Intangible", 5.0);
		ApplyStatusEffect(client, client, "Touch Ingored", 5.0);
		
		return true;
	}
	
	i_AmountDowned[client] = TotalDowns();
	return false;
}

static void Kit_Alt_Blitzkrieg_UpdateLauncherStats(int client)
{
	// 근접 무기도 투사체 흡수(우클릭 유지) 중에는 기본 공격이 불가능하도록 동기화 (기존 공격 쿨타임 보존)
	int melee = EntRefToEntIndex(alt_blitz_weapon_ref[client][1]);
	if (IsValidEntity(melee))
	{
		bool canMeleeAttack = !alt_blitz_absorbing[client];
		Attributes_Set(melee, 821, canMeleeAttack ? 0.0 : 1.0);
		
		if (HasEntProp(melee, Prop_Send, "m_flNextPrimaryAttack"))
		{
			float curMeleeNext = GetEntPropFloat(melee, Prop_Send, "m_flNextPrimaryAttack");
			if (canMeleeAttack)
			{
				if (curMeleeNext >= FAR_FUTURE)
				{
					float restoreTime = GetGameTime();
					if (alt_blitz_melee_nextattack[client] > restoreTime)
						restoreTime = alt_blitz_melee_nextattack[client];
					
					SetEntPropFloat(melee, Prop_Send, "m_flNextPrimaryAttack", restoreTime);
				}
			}
			else if (curMeleeNext < FAR_FUTURE)
			{
				if (curMeleeNext > alt_blitz_melee_nextattack[client])
					alt_blitz_melee_nextattack[client] = curMeleeNext;
				
				SetEntPropFloat(melee, Prop_Send, "m_flNextPrimaryAttack", FAR_FUTURE);
			}
		}
	}
	
	int launcher = EntRefToEntIndex(alt_blitz_weapon_ref[client][0]);
	if (!IsValidEntity(launcher))
		return;
	
	b_WeaponHasNoClip[launcher] = false;
	OriginalWeapon_AmmoType[launcher] = Ammo_ClassSpecific;
	
	bool fullRelease = Kit_Alt_Blitzkrieg_IsFullRelease(client);
	
	// Difficulty 스택 비례 연사속도 증가 (최대 +25%) + AirStrike 고유 연사속도 보너스 (+66% / Full Release +100%)
	float ratio = alt_blitz_full_release[client] / ALT_BLITZ_FULL_RELEASE_MAX;
	if (ratio < 0.0)
		ratio = 0.0;
	else if (ratio > 1.0)
		ratio = 1.0;
	
	float fireIntervalMult = 1.0 / (1.0 + (0.25 * ratio));
	if (alt_blitz_current_rocket[client] == AltBlitz_AirStrike)
	{
		fireIntervalMult *= fullRelease ? (1.0 / 2.0) : (1.0 / 1.66);
	}
	
	if (alt_blitz_applied_firerate[client] <= 0.0)
		alt_blitz_applied_firerate[client] = 1.0;
	
	if (FloatAbs(fireIntervalMult - alt_blitz_applied_firerate[client]) > 0.005)
	{
		Attributes_SetMulti(launcher, 6, fireIntervalMult / alt_blitz_applied_firerate[client]);
		alt_blitz_applied_firerate[client] = fireIntervalMult;
	}
	
	// 탄약 및 투사체 흡수 상태에 따른 사격 가능 여부 동기화
	bool infAmmo = ((alt_blitz_current_rocket[client] == AltBlitz_Liberty && fullRelease) || HasSpecificBuff(client, "Blitzkrieg Life Loss Buff", alt_blitz_life_loss_buff_id));
	bool hasAmmo = (infAmmo || alt_blitz_ammo[client] > 0);
	bool canFire = hasAmmo && !alt_blitz_absorbing[client];
	bool isActive = (GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon") == launcher);
	
	// 탄약이 0인 상태로 집어넣었을 때는 m_iPrimaryAmmoType = 1(예비탄 9999)로 두어 클라이언트/서버 양쪽에서 언제든 다시 들 수 있게 하고,
	// 손에 들고 있거나 탄약이 있을 때는 전용 슬롯(Ammo_ClassSpecific = 27, 예비탄 0)으로 두어 자동 재장전 및 0/9999 표시를 방지
	CurrentAmmo[client][Ammo_ClassSpecific] = 0;
	if (GetAmmo(client, Ammo_ClassSpecific) != 0)
	{
		SetAmmo(client, Ammo_ClassSpecific, 0);
	}
	
	int desiredAmmoType = (!hasAmmo && !isActive) ? 1 : Ammo_ClassSpecific;
	if (HasEntProp(launcher, Prop_Send, "m_iPrimaryAmmoType") && GetEntProp(launcher, Prop_Send, "m_iPrimaryAmmoType") != desiredAmmoType)
	{
		SetEntProp(launcher, Prop_Send, "m_iPrimaryAmmoType", desiredAmmoType);
	}
	
	Attributes_Set(launcher, 821, canFire ? 0.0 : 1.0);
	
	if (hasAmmo)
	{
		WeaponWeaponAdditionOnRemoved(launcher);
		if (HasEntProp(launcher, Prop_Send, "m_flNextPrimaryAttack") && GetEntPropFloat(launcher, Prop_Send, "m_flNextPrimaryAttack") >= FAR_FUTURE)
		{
			SetEntPropFloat(launcher, Prop_Send, "m_flNextPrimaryAttack", GetGameTime());
		}
		if (HasEntProp(launcher, Prop_Send, "m_iReloadMode") && GetEntProp(launcher, Prop_Send, "m_iReloadMode") != 0)
		{
			SetEntProp(launcher, Prop_Send, "m_iReloadMode", 0);
		}
	}
	else
	{
		WeaponWasGivenInfiniteDelay[launcher] = true;
		if (HasEntProp(launcher, Prop_Send, "m_flNextPrimaryAttack") && GetEntPropFloat(launcher, Prop_Send, "m_flNextPrimaryAttack") < FAR_FUTURE)
		{
			SetEntPropFloat(launcher, Prop_Send, "m_flNextPrimaryAttack", FAR_FUTURE);
		}
	}
	
	if (HasEntProp(launcher, Prop_Send, "m_iClip1"))
	{
		int clipDisplay = alt_blitz_ammo[client];
		if (infAmmo && clipDisplay < 1)
			clipDisplay = 1;
		else if (clipDisplay < 0)
			clipDisplay = 0;
		
		int iAmmoTable = FindSendPropInfo("CBaseCombatWeapon", "m_iClip1");
		if (iAmmoTable > 0 && GetEntData(launcher, iAmmoTable, 4) != clipDisplay)
		{
			SetEntData(launcher, iAmmoTable, clipDisplay, 4, true);
		}
		if (GetEntProp(launcher, Prop_Send, "m_iClip1") != clipDisplay)
		{
			SetEntProp(launcher, Prop_Send, "m_iClip1", clipDisplay);
		}
	}
}

static void Kit_Alt_Blitzkrieg_SyncAmmoFrame(int userid)
{
	int client = GetClientOfUserId(userid);
	if (!client || !IsClientInGame(client) || !IsPlayerAlive(client))
		return;
	
	Kit_Alt_Blitzkrieg_UpdateLauncherStats(client);
}

static void Kit_Alt_Blitzkrieg_RefreshRocket(int client)
{
	int unlockedCount = Kit_Alt_Blitzkrieg_GetUnlockedRocketCount(client);
	if (unlockedCount <= 1)
	{
		alt_blitz_current_rocket[client] = AltBlitz_Normal;
	}
	else
	{
		// 직전과 다른 무작위 로켓 런처 선택
		int current = alt_blitz_current_rocket[client];
		if (current >= 0 && current < unlockedCount)
		{
			int pick = GetRandomInt(0, unlockedCount - 2);
			if (pick >= current)
				pick++;
			alt_blitz_current_rocket[client] = pick;
		}
		else
		{
			alt_blitz_current_rocket[client] = GetRandomInt(0, unlockedCount - 1);
		}
	}
	
	alt_blitz_ammo[client] = 30 + (10 * alt_blitz_pap[client]);
	alt_blitz_ammo_granted_pap[client] = alt_blitz_pap[client];
	alt_blitz_ammo_counter[client] = 0;
	
	int launcher = EntRefToEntIndex(alt_blitz_weapon_ref[client][0]);
	if (IsValidEntity(launcher))
	{
		i_WeaponModelIndexOverride[launcher] = alt_blitz_launcher_index[alt_blitz_current_rocket[client]];
		i_WeaponFakeIndex[launcher] = alt_blitz_launcher_fakeindex[alt_blitz_current_rocket[client]];
		Kit_Alt_Blitzkrieg_UpdateLauncherStats(client);
		
		int active = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
		if (launcher == active)
		{
			ViewChange_Switch(client, active, "tf_weapon_rocketlauncher");
		}
	}
	
	Kit_Alt_Blitzkrieg_UpdateHUD(client, true);
}

public void Kit_Alt_Blitzkrieg_Primary_Enable(int client, int weapon)
{
	alt_blitz_weapon_ref[client][0] = EntIndexToEntRef(weapon);
	Kit_Alt_Blitzkrieg_Enable(client, weapon);
}

public void Kit_Alt_Blitzkrieg_Primary_M1(int client, int weapon, bool crit, int slot)
{
	if (alt_blitz_absorbing[client])
		return;
	
	bool infAmmo = ((alt_blitz_current_rocket[client] == AltBlitz_Liberty && Kit_Alt_Blitzkrieg_IsFullRelease(client)) || HasSpecificBuff(client, "Blitzkrieg Life Loss Buff", alt_blitz_life_loss_buff_id));
	if (!infAmmo)
	{
		if (alt_blitz_ammo[client] <= 0)
		{
			Kit_Alt_Blitzkrieg_UpdateLauncherStats(client);
			ClientCommand(client, "playgamesound items/medshotno1.wav");
			return;
		}
		
		alt_blitz_ammo[client]--;
	}
	
	Kit_Alt_Blitzkrieg_FireRocket(client, weapon);
	RequestFrame(Kit_Alt_Blitzkrieg_SyncAmmoFrame, GetClientUserId(client));
	Kit_Alt_Blitzkrieg_UpdateHUD(client, true);
}

public void Kit_Alt_Blitzkrieg_Shared_M2(int client, int weapon, bool crit, int slot)
{
	if (!IsValidClient(client) || !IsPlayerAlive(client))
		return;
	
	if (alt_blitz_absorbing[client])
		return;
	
	float gameTime = GetGameTime();
	if (alt_blitz_energy[client] < ALT_BLITZ_MIN_ACTIVATE_ENERGY)
	{
		if (alt_blitz_absorb_warn_at[client] < gameTime)
		{
			alt_blitz_absorb_warn_at[client] = gameTime + 0.5;
			ClientCommand(client, "playgamesound items/medshotno1.wav");
			SetDefaultHudPosition(client);
			SetGlobalTransTarget(client);
			ShowSyncHudText(client, SyncHud_Notifaction, "%t", "Not enough Energy");
		}
		return;
	}
	
	alt_blitz_absorbing[client] = true;
	alt_blitz_absorb_last_tick[client] = gameTime;
	alt_blitz_absorb_scan_at[client] = 0.0;
	alt_blitz_absorb_ring_at[client] = 0.0;
	
	int melee = EntRefToEntIndex(alt_blitz_weapon_ref[client][1]);
	if (IsValidEntity(melee))
	{
		MeleeRandomSeed[melee]++;
	}
	
	EmitSoundToAll(SOUND_ALT_BLITZ_ABSORB_START, client, SNDCHAN_AUTO, 75, _, 0.8);
	ApplyStatusEffect(client, client, "Blitzkrieg Absorb Shield", 0.25);
	
	Kit_Alt_Blitzkrieg_UpdateLauncherStats(client);
	Kit_Alt_Blitzkrieg_UpdateHUD(client, true);
	
	SDKUnhook(client, SDKHook_PreThink, Kit_Alt_Blitzkrieg_Absorb_PreThink);
	SDKHook(client, SDKHook_PreThink, Kit_Alt_Blitzkrieg_Absorb_PreThink);
}

static void Kit_Alt_Blitzkrieg_StopAbsorb(int client)
{
	if (client <= 0 || client > MaxClients)
		return;
	
	bool wasAbsorbing = alt_blitz_absorbing[client];
	alt_blitz_absorbing[client] = false;
	
	if (IsClientInGame(client))
	{
		SDKUnhook(client, SDKHook_PreThink, Kit_Alt_Blitzkrieg_Absorb_PreThink);
		
		if (wasAbsorbing)
		{
			RemoveSpecificBuff(client, "Blitzkrieg Absorb Shield");
			
			int launcher = EntRefToEntIndex(alt_blitz_weapon_ref[client][0]);
			if (IsValidEntity(launcher))
				Ability_Apply_Cooldown(client, 2, 0.3, launcher);
			
			int melee = EntRefToEntIndex(alt_blitz_weapon_ref[client][1]);
			if (IsValidEntity(melee))
				Ability_Apply_Cooldown(client, 2, 0.3, melee);
			
			Kit_Alt_Blitzkrieg_UpdateLauncherStats(client);
			Kit_Alt_Blitzkrieg_UpdateHUD(client, true);
		}
	}
}

static void Kit_Alt_Blitzkrieg_Absorb_PreThink(int client)
{
	if (!IsValidClient(client) || !IsPlayerAlive(client) || alt_blitz_timer[client] == null || !alt_blitz_absorbing[client])
	{
		Kit_Alt_Blitzkrieg_StopAbsorb(client);
		return;
	}
	
	int active = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
	if (!IsValidEntity(active) || EntityFuncAttack2[active] != Kit_Alt_Blitzkrieg_Shared_M2 || !(GetClientButtons(client) & IN_ATTACK2))
	{
		Kit_Alt_Blitzkrieg_StopAbsorb(client);
		return;
	}
	
	float gameTime = GetGameTime();
	float dt = gameTime - alt_blitz_absorb_last_tick[client];
	if (dt < 0.0)
		dt = 0.0;
	
	alt_blitz_absorb_last_tick[client] = gameTime;
	alt_blitz_energy[client] -= ALT_BLITZ_ENERGY_DRAIN_PER_SEC * dt;
	if (alt_blitz_energy[client] <= 0.0)
	{
		alt_blitz_energy[client] = 0.0;
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		Kit_Alt_Blitzkrieg_StopAbsorb(client);
		return;
	}
	
	ApplyStatusEffect(client, client, "Blitzkrieg Absorb Shield", 0.25);
	
	if (alt_blitz_absorb_ring_at[client] <= gameTime)
	{
		alt_blitz_absorb_ring_at[client] = gameTime + 0.15;
		
		float ringOrigin[3];
		GetClientAbsOrigin(client, ringOrigin);
		spawnRing_Vectors(ringOrigin, ALT_BLITZ_ABSORB_RADIUS * 2.0, 0.0, 0.0, 10.0, "materials/sprites/laserbeam.vmt", 100, 200, 255, 140, 1, 0.16, 4.0, 0.5, 5, _, client);
	}
	
	if (alt_blitz_absorb_scan_at[client] <= gameTime)
	{
		alt_blitz_absorb_scan_at[client] = gameTime + 0.05;
		
		float clientCenter[3], projPos[3];
		WorldSpaceCenter(client, clientCenter);
		
		float radiusSq = ALT_BLITZ_ABSORB_RADIUS * ALT_BLITZ_ABSORB_RADIUS;
		bool ateAny = false;
		
		for (int ent = MaxClients + 1; ent < MAXENTITIES; ent++)
		{
			if (!b_IsAProjectile[ent] || b_EntityIgnoredByShield[ent])
				continue;
			
			if (!IsValidEntity(ent) || GetTeam(ent) == GetTeam(client))
				continue;
			
			GetEntPropVector(ent, Prop_Data, "m_vecAbsOrigin", projPos);
			if (GetVectorDistance(clientCenter, projPos, true) > radiusSq)
				continue;
			
			int particle = EntRefToEntIndex(i_WandParticle[ent]);
			if (IsValidEntity(particle))
				RemoveEntity(particle);
			
			ParticleEffectAt(projPos, "raygun_projectile_blue_crit", 0.3);
			RemoveEntity(ent);
			
			ateAny = true;
			i_ExtraPlayerPoints[client] += ALT_BLITZ_POINTS_PER_PROJ;
			alt_blitz_energy[client] -= ALT_BLITZ_ENERGY_PER_PROJ;
			
			if (alt_blitz_energy[client] <= 0.0)
			{
				alt_blitz_energy[client] = 0.0;
				break;
			}
		}
		
		if (ateAny)
		{
			EmitSoundToAll("weapons/drg_wrench_teleport.wav", client, SNDCHAN_AUTO, 70, _, 0.7, 120);
			Kit_Alt_Blitzkrieg_UpdateHUD(client, true);
			
			if (alt_blitz_energy[client] <= 0.0)
			{
				ClientCommand(client, "playgamesound items/medshotno1.wav");
				Kit_Alt_Blitzkrieg_StopAbsorb(client);
				return;
			}
		}
	}
}

public float Func_OnTakeDamage_Kit_Alt_Blitzkrieg_Absorb(int attacker, int victim, StatusEffect Apply_MasterStatusEffect, E_StatusEffect Apply_StatusEffect, int damagetype, float &damage)
{
	if (CheckInHud())
		return 1.0;
	
	if (victim <= 0 || victim > MaxClients || !alt_blitz_absorbing[victim] || victim == attacker)
		return 1.0;
	
	// 근접(DMG_CLUB), 낙하(DMG_FALL), 고정 피해(DMG_TRUEDAMAGE)를 제외한 원거리 피해 면역
	if (!(damagetype & (DMG_CLUB | DMG_FALL | DMG_TRUEDAMAGE)))
	{
		if (f_AniSoundSpam[victim] < GetGameTime())
		{
			f_AniSoundSpam[victim] = GetGameTime() + 0.2;
			EmitSoundToAll("player/resistance_light1.wav", victim, _, 70);
		}
		
		float drain_energy = 2.5;
		if (attacker > 0 && attacker < MAXENTITIES)
		{
			if (b_thisNpcIsARaid[attacker])
			{
				drain_energy = 12.5;
			}
			else if (b_thisNpcIsABoss[attacker])
			{
				drain_energy = 5.0;
			}
		}
		
		alt_blitz_energy[victim] -= drain_energy;
		i_ExtraPlayerPoints[victim] += ALT_BLITZ_POINTS_PER_PROJ;
		
		if (alt_blitz_energy[victim] <= 0.0)
		{
			alt_blitz_energy[victim] = 0.0;
		}
		
		Kit_Alt_Blitzkrieg_UpdateHUD(victim, true);
		return 0.0;
	}
	
	return 1.0;
}

public void Kit_Alt_Blitzkrieg_OnTakeDamage(int victim, int &attacker, int &inflictor, float &damage, int &damagetype, int &weapon, int equipped_weapon, float damagePosition[3], int zr_custom_damage)
{
	if (CheckInHud())
		return;
	
	if (victim <= 0 || victim > MaxClients || !alt_blitz_absorbing[victim] || victim == attacker)
		return;
	
	if (!(damagetype & (DMG_CLUB | DMG_FALL | DMG_TRUEDAMAGE)))
	{
		damage = 0.0;
		if (f_AniSoundSpam[victim] < GetGameTime())
		{
			f_AniSoundSpam[victim] = GetGameTime() + 0.2;
			EmitSoundToAll("player/resistance_light1.wav", victim, _, 70);
		}
		
		if (!HasSpecificBuff(victim, "Blitzkrieg Absorb Shield"))
		{
			float drain_energy = 2.5;
			if (attacker > 0 && attacker < MAXENTITIES)
			{
				if (b_thisNpcIsARaid[attacker])
					drain_energy = 12.5;
				else if (b_thisNpcIsABoss[attacker])
					drain_energy = 5.0;
			}
			
			alt_blitz_energy[victim] -= drain_energy;
			i_ExtraPlayerPoints[victim] += ALT_BLITZ_POINTS_PER_PROJ;
			if (alt_blitz_energy[victim] <= 0.0)
				alt_blitz_energy[victim] = 0.0;
			
			Kit_Alt_Blitzkrieg_UpdateHUD(victim, true);
		}
	}
}

public void Kit_Alt_Blitzkrieg_Primary_R(int client, int weapon, bool crit, int slot)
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
	
	Rogue_OnAbilityUse(client, weapon);
	Ability_Apply_Cooldown(client, slot, 40.0);
	
	float EntLoc[3];
	GetEntPropVector(client, Prop_Data, "m_vecAbsOrigin", EntLoc);
	
	SpawnSmallExplosionNotRandom(EntLoc);
	
	EmitSoundToAll(SOUND_DASH, client, _, 70, _, 1.0);
	
	float angles[3];
	GetClientEyeAngles(client, angles);
	
	float velocity[3];
	GetAngleVectors(angles, velocity, NULL_VECTOR, NULL_VECTOR);
	
	float knockback = 900.0;
	// knockback is the overall force with which you be pushed, don't touch other stuff
	ScaleVector(velocity, knockback);
	if ((GetEntityFlags(client) & FL_ONGROUND) != 0 || GetEntProp(client, Prop_Send, "m_nWaterLevel") >= 1)
		velocity[2] = fmax(velocity[2], 450.0);
	else
		velocity[2] += 150.0;    // a little boost to alleviate arcing issues
	
	TeleportEntity(client, NULL_VECTOR, NULL_VECTOR, velocity);
	
	CreateTimer(1.0, Kit_Alt_Blitzkrieg_GiveParachuteTimer, GetClientUserId(client), TIMER_FLAG_NO_MAPCHANGE);
}

public void Kit_Alt_Blitzkrieg_OnDealDamage_Primary(int victim, int &attacker, int &inflictor, float &damage, int &damagetype, int &weapon, float damageForce[3], float damagePosition[3], int zr_custom_damage)
{
	if(CheckInHud())
		return;
	
	if(zr_custom_damage & ZR_DAMAGE_DO_NOT_APPLY_BURN_OR_BLEED)
		return;
	
	int stack = alt_blitz_lifeloss[attacker];
	if(stack > 20)
		stack = 20;
	
	damage *= 1.0 + (stack * 0.05);
	
	float attackerPos[3], victimPos[3];
	
	WorldSpaceCenter(attacker, attackerPos);
	WorldSpaceCenter(victim, victimPos);
	
	float flDistanceToTarget = GetVectorDistance(attackerPos, victimPos, true);
	
	if(flDistanceToTarget <= ALT_BLITZ_EXTRA_LIFE_RANGE_SQ)
	{
		Kit_Alt_Blitzkrieg_AddPoint(attacker);
	}
	
	Kit_Alt_Blitzkrieg_AddFullRelease(attacker);
	Kit_Alt_Blitzkrieg_AddEnergy(attacker, ALT_BLITZ_ENERGY_GAIN_PRIMARY);
}

public void Kit_Alt_Blitzkrieg_Melee_Enable(int client, int weapon)
{
	alt_blitz_weapon_ref[client][1] = EntIndexToEntRef(weapon);
	alt_blitz_melee_nextattack[client] = 0.0;
	if (!alt_blitz_timer[client])
	{
		Kit_Alt_Blitzkrieg_Enable(client, weapon);
	}
	else
	{
		Kit_Alt_Blitzkrieg_UpdateLauncherStats(client);
	}
}

public void Kit_Alt_Blitzkrieg_Melee_R(int client, int weapon, bool crit, int slot)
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
	
	Handle swingTrace;
	b_LagCompNPC_No_Layers = true;
	
	float vecSwingForward[3];
	
	StartLagCompensation_Base_Boss(client);
	DoSwingTrace_Custom(swingTrace, client, vecSwingForward, 700.0, false, 45.0, true);
	FinishLagCompensation_Base_boss(.client = client);
	
	int target = TR_GetEntityIndex(swingTrace);	
	delete swingTrace;
	if(!IsValidEnemy(client, target, true))
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		return;
	}
	
	Rogue_OnAbilityUse(client, weapon);
	Ability_Apply_Cooldown(client, slot, 20.0);
	
	float EntLoc[3];
	GetEntPropVector(client, Prop_Data, "m_vecAbsOrigin", EntLoc);
	
	SpawnSmallExplosionNotRandom(EntLoc);
	
	EmitSoundToAll(SOUND_DASH, client, _, 70, _, 1.0);
	
	float angles[3];
	GetClientEyeAngles(client, angles);
	
	float velocity[3];
	GetAngleVectors(angles, velocity, NULL_VECTOR, NULL_VECTOR);
	
	float knockback = 750.0;
	// knockback is the overall force with which you be pushed, don't touch other stuff
	ScaleVector(velocity, knockback);
	if ((GetEntityFlags(client) & FL_ONGROUND) != 0 || GetEntProp(client, Prop_Send, "m_nWaterLevel") >= 1)
		velocity[2] = fmax(velocity[2], 350.0);
	else
		velocity[2] += 225.0;    // a little boost to alleviate arcing issues
	
	TeleportEntity(client, NULL_VECTOR, NULL_VECTOR, velocity);
	
	alt_blitz_meleedmgbonus_endat[client] = GetGameTime() + 2.0;
}

public void Kit_Alt_Blitzkrieg_OnDealDamage_Melee(int victim, int &attacker, int &inflictor, float &damage, int &damagetype, int &weapon, float damageForce[3], float damagePosition[3], int zr_custom_damage)
{
	if(CheckInHud())
		return;
	
	if(zr_custom_damage & ZR_DAMAGE_DO_NOT_APPLY_BURN_OR_BLEED)
		return;
	
	int stack = alt_blitz_lifeloss[attacker];
	if(stack > 10)
		stack = 10;
	
	damage *= 1.0 + (stack * 0.1);
	
	if(alt_blitz_meleedmgbonus_endat[attacker] > GetGameTime())
	{
		damage *= 3.0;
		
		if(!(damagetype & DMG_CRIT))
			DisplayCritAboveNpc(victim, attacker, true);
		
		alt_blitz_meleedmgbonus_endat[attacker] = 0.0;
	}
	
	float attackerPos[3], victimPos[3];
	WorldSpaceCenter(attacker, attackerPos);
	WorldSpaceCenter(victim, victimPos);
	
	if(GetVectorDistance(attackerPos, victimPos, true) <= ALT_BLITZ_EXTRA_LIFE_RANGE_SQ)
	{
		Kit_Alt_Blitzkrieg_AddPoint(attacker);
	}
	
	Kit_Alt_Blitzkrieg_AddFullRelease(attacker);
	Kit_Alt_Blitzkrieg_AddEnergy(attacker, ALT_BLITZ_ENERGY_GAIN_MELEE);
}

static void Kit_Alt_Blitzkrieg_FireRocket(int client, int weapon)
{
	bool fullRelease = Kit_Alt_Blitzkrieg_IsFullRelease(client);
	float releaseRatio = alt_blitz_full_release[client] / ALT_BLITZ_FULL_RELEASE_MAX;
	if (releaseRatio < 0.0)
		releaseRatio = 0.0;
	else if (releaseRatio > 1.0)
		releaseRatio = 1.0;
	
	float damage = 100.0;
	damage *= Attributes_Get(weapon, 1, 1.0);
	damage *= Attributes_Get(weapon, 2, 1.0);
	damage *= 1.0 + (0.25 * releaseRatio);
	
	if (alt_blitz_current_rocket[client] == AltBlitz_DirectHit)
		damage *= fullRelease ? 1.8 : 1.5;
	
	float speed = 1100.0;
	speed *= Attributes_Get(weapon, 103, 1.0);
	speed *= Attributes_Get(weapon, 104, 1.0);
	speed *= Attributes_Get(weapon, 475, 1.0);
	
	if (alt_blitz_current_rocket[client] == AltBlitz_DirectHit)
		speed *= 1.25;
	
	float radius = 100.0;
	radius *= Attributes_Get(weapon, 103, 1.0);
	radius *= Attributes_Get(weapon, 104, 1.0);
	radius *= Attributes_Get(weapon, 475, 1.0);
	
	int projectile = Wand_Projectile_Spawn(client, speed, 5.0, damage, 0, weapon, "raygun_projectile_red_trail", _, false);
	
	if (IsValidEntity(projectile))
	{
		ApplyCustomModelToWandProjectile(projectile, BLITZKRIEG_KIT_ROCKET_MODEL, 1.0, "", _, true);
		
		AltBlitzProjectile baseProj = view_as<AltBlitzProjectile>(projectile);
		baseProj.m_bFullRelease = fullRelease;
		baseProj.m_flFreezeTime = 0.0;
		
		switch (alt_blitz_current_rocket[client])
		{
			case AltBlitz_Normal:
			{
				baseProj.m_flRocketRadius = radius * 1.5;
				baseProj.m_iMaxHitCount = fullRelease ? 8 : 4;
				
				WandProjectile_ApplyFunctionToEntity(projectile, Kit_Alt_Blitzkrieg_NormalRocketTouch);
			}
			case AltBlitz_Liberty:
			{
				baseProj.m_flRocketRadius = radius;
				baseProj.m_iMaxHitCount = 2;
				
				WandProjectile_ApplyFunctionToEntity(projectile, Kit_Alt_Blitzkrieg_LibertyTouch);
			}
			case AltBlitz_DirectHit:
			{
				WandProjectile_ApplyFunctionToEntity(projectile, Kit_Alt_Blitzkrieg_DirectTouch);
			}
			case AltBlitz_Beggar:
			{
				AltBlitzBeggarProjectile proj = view_as<AltBlitzBeggarProjectile>(projectile);
				proj.m_flRocketRadius = radius;
				proj.m_iMaxHitCount = 2;
				proj.m_iBounceCount = fullRelease ? 4 : 2;
				proj.m_flRocketSpeed = speed;
				
				WandProjectile_ApplyFunctionToEntity(projectile, Kit_Alt_Blitzkrieg_BeggarTouch);
			}
			case AltBlitz_BlackBox:
			{
				baseProj.m_flRocketRadius = radius;
				baseProj.m_iMaxHitCount = 2;
				
				WandProjectile_ApplyFunctionToEntity(projectile, Kit_Alt_Blitzkrieg_BlackBoxTouch);
			}
			case AltBlitz_Jumper:
			{
				baseProj.m_flRocketRadius = radius;
				baseProj.m_iMaxHitCount = 2;
				
				WandProjectile_ApplyFunctionToEntity(projectile, Kit_Alt_Blitzkrieg_JumperTouch);
			}
			case AltBlitz_AirStrike:
			{
				baseProj.m_flRocketRadius = radius;
				baseProj.m_iMaxHitCount = 2;
				
				WandProjectile_ApplyFunctionToEntity(projectile, Kit_Alt_Blitzkrieg_NormalRocketTouch);
			}
		}
		
		int particle = EntRefToEntIndex(i_WandParticle[projectile]);
		if (IsValidEntity(particle))
		{
			i_OwnerEntityEnvLaser[particle] = EntIndexToEntRef(client);
			SDKHook(particle, SDKHook_SetTransmit, TransmitToOwnerOnly);
		}
	}
}

static void Kit_Alt_Blitzkrieg_SharedTouch(int entity, int target, int owner, int weapon, Function onHitCallback = INVALID_FUNCTION)
{
	float vec_self[3];
	GetEntPropVector(entity, Prop_Data, "m_vecAbsOrigin", vec_self);
	
	AltBlitzProjectile projectile = view_as<AltBlitzProjectile>(entity);
	
	if (IsValidClient(owner) && IsValidEntity(weapon))
	{
		float damage = f_WandDamage[entity];
		
		Explode_Logic_Custom(damage, owner, entity, weapon, vec_self, projectile.m_flRocketRadius, .maxtargetshit = projectile.m_iMaxHitCount, .FunctionToCallOnHit = onHitCallback);
	}
	
	if (target > 0)
	{
		switch (GetRandomInt(1, 5))
		{
			case 1: EmitSoundToAll(SOUND_IMPACT_1, entity, SNDCHAN_STATIC, 80, _, 0.9);
			case 2: EmitSoundToAll(SOUND_IMPACT_2, entity, SNDCHAN_STATIC, 80, _, 0.9);
			case 3: EmitSoundToAll(SOUND_IMPACT_3, entity, SNDCHAN_STATIC, 80, _, 0.9);
			case 4: EmitSoundToAll(SOUND_IMPACT_4, entity, SNDCHAN_STATIC, 80, _, 0.9);
			case 5: EmitSoundToAll(SOUND_IMPACT_5, entity, SNDCHAN_STATIC, 80, _, 0.9);
		}
	}
	else
	{
		switch (GetRandomInt(1, 4))
		{
			case 1: EmitSoundToAll(SOUND_IMPACT_CONCRETE_1, entity, SNDCHAN_STATIC, 80, _, 0.9);
			case 2: EmitSoundToAll(SOUND_IMPACT_CONCRETE_2, entity, SNDCHAN_STATIC, 80, _, 0.9);
			case 3: EmitSoundToAll(SOUND_IMPACT_CONCRETE_3, entity, SNDCHAN_STATIC, 80, _, 0.9);
			case 4: EmitSoundToAll(SOUND_IMPACT_CONCRETE_4, entity, SNDCHAN_STATIC, 80, _, 0.9);
		}
	}
	
	DataPack pack = new DataPack();
	pack.WriteFloat(vec_self[0]);
	pack.WriteFloat(vec_self[1]);
	pack.WriteFloat(vec_self[2]);
	pack.WriteCell(1);
	RequestFrame(MakeExplosionFrameLater, pack);
	
	int particle = EntRefToEntIndex(i_WandParticle[entity]);
	if (IsValidEntity(particle))
		RemoveEntity(particle);
	
	RemoveEntity(entity);
}

static void Kit_Alt_Blitzkrieg_NormalRocketTouch(int entity, int target)
{
	int owner = EntRefToEntIndex(i_WandOwner[entity]);
	int weapon = EntRefToEntIndex(i_WandWeapon[entity]);
	
	Kit_Alt_Blitzkrieg_SharedTouch(entity, target, owner, weapon);
}

static void Kit_Alt_Blitzkrieg_LibertyOnHit(int entity, int victim, float damage, int weapon)
{
	int owner = EntRefToEntIndex(i_WandOwner[entity]);
	if (!IsValidClient(owner) || Kit_Alt_Blitzkrieg_IsFullRelease(owner))
		return;
	
	alt_blitz_ammo_counter[owner]++;
	if (alt_blitz_ammo_counter[owner] >= 3)
	{
		alt_blitz_ammo_counter[owner] = 0;
		alt_blitz_ammo[owner]++;
		Kit_Alt_Blitzkrieg_UpdateLauncherStats(owner);
	}
}

static void Kit_Alt_Blitzkrieg_LibertyTouch(int entity, int target)
{
	int owner = EntRefToEntIndex(i_WandOwner[entity]);
	int weapon = EntRefToEntIndex(i_WandWeapon[entity]);
	
	Kit_Alt_Blitzkrieg_SharedTouch(entity, target, owner, weapon, Kit_Alt_Blitzkrieg_LibertyOnHit);
}

static void Kit_Alt_Blitzkrieg_DirectTouch(int entity, int target)
{
	float vec_self[3];
	GetEntPropVector(entity, Prop_Data, "m_vecAbsOrigin", vec_self);
	
	int owner = EntRefToEntIndex(i_WandOwner[entity]);
	int weapon = EntRefToEntIndex(i_WandWeapon[entity]);
	
	if (IsValidClient(owner) && IsValidEntity(weapon))
	{
		float damage = f_WandDamage[entity];
		
		float angles[3];
		GetEntPropVector(entity, Prop_Send, "m_angRotation", angles);
		
		float vecForward[3];
		GetAngleVectors(angles, vecForward, NULL_VECTOR, NULL_VECTOR);
		
		float vecTarget[3];
		WorldSpaceCenter(target, vecTarget);
		
		float vecDamageForce[3];
		CalculateDamageForce(vecForward, 10000.0, vecDamageForce);
		
		SDKHooks_TakeDamage(target, owner, owner, damage, DMG_BLAST, weapon, vecDamageForce, vecTarget);
	}
	
	if (target > 0)
	{
		switch (GetRandomInt(1, 5))
		{
			case 1: EmitSoundToAll(SOUND_IMPACT_1, entity, SNDCHAN_STATIC, 80, _, 0.9);
			case 2: EmitSoundToAll(SOUND_IMPACT_2, entity, SNDCHAN_STATIC, 80, _, 0.9);
			case 3: EmitSoundToAll(SOUND_IMPACT_3, entity, SNDCHAN_STATIC, 80, _, 0.9);
			case 4: EmitSoundToAll(SOUND_IMPACT_4, entity, SNDCHAN_STATIC, 80, _, 0.9);
			case 5: EmitSoundToAll(SOUND_IMPACT_5, entity, SNDCHAN_STATIC, 80, _, 0.9);
		}
	}
	else
	{
		switch (GetRandomInt(1, 4))
		{
			case 1: EmitSoundToAll(SOUND_IMPACT_CONCRETE_1, entity, SNDCHAN_STATIC, 80, _, 0.9);
			case 2: EmitSoundToAll(SOUND_IMPACT_CONCRETE_2, entity, SNDCHAN_STATIC, 80, _, 0.9);
			case 3: EmitSoundToAll(SOUND_IMPACT_CONCRETE_3, entity, SNDCHAN_STATIC, 80, _, 0.9);
			case 4: EmitSoundToAll(SOUND_IMPACT_CONCRETE_4, entity, SNDCHAN_STATIC, 80, _, 0.9);
		}
	}
	
	DataPack pack = new DataPack();
	pack.WriteFloat(vec_self[0]);
	pack.WriteFloat(vec_self[1]);
	pack.WriteFloat(vec_self[2]);
	pack.WriteCell(1);
	RequestFrame(MakeExplosionFrameLater, pack);
	
	int particle = EntRefToEntIndex(i_WandParticle[entity]);
	if (IsValidEntity(particle))
		RemoveEntity(particle);
	
	RemoveEntity(entity);
}

static void Kit_Alt_Blitzkrieg_BeggarTouch(int entity, int target)
{
	int owner = EntRefToEntIndex(i_WandOwner[entity]);
	int weapon = EntRefToEntIndex(i_WandWeapon[entity]);
	
	AltBlitzBeggarProjectile projectile = view_as<AltBlitzBeggarProjectile>(entity);
	
	// taken from the shadowing darkness code!
	if (IsValidEnemy(entity, target, true, true))
	{
		Kit_Alt_Blitzkrieg_SharedTouch(entity, target, owner, weapon);
		return;
	}
	else
	{
		if (target != 0)
			return;
	}
	
	if (projectile.m_flNextDelayTime > GetGameTime(entity))
	{
		return;
	}
	
	projectile.m_flNextDelayTime = GetGameTime(entity) + 0.1;
	
	projectile.m_iBounceCount--;
	if (projectile.m_iBounceCount < 0)
	{
		Kit_Alt_Blitzkrieg_SharedTouch(entity, target, owner, weapon);
		return;
	}
	
	int EnemySearch = GetClosestTarget(entity, false, _, true, _, _, _, true, .UseVectorDistance = true);
	if (EnemySearch == -1)
	{
		//no valid target found...
		//bounce back exactly the oposite of your speed
		float ProjectileVel[3];
		GetEntPropVector(entity, Prop_Data, "m_vecAbsVelocity", ProjectileVel);
		NegateVector(ProjectileVel);
		Custom_SetAbsVelocity(entity, {0.0,0.0,0.0});
		
		float VecAngles[3];
		GetEntPropVector(entity, Prop_Send, "m_angRotation", VecAngles);
		NegateVector(VecAngles);
		TeleportEntity(entity, NULL_VECTOR, VecAngles, NULL_VECTOR);
		
		DataPack pack = new DataPack();
		
		pack.WriteCell(EntIndexToEntRef(entity));
		pack.WriteFloat(ProjectileVel[0]);
		pack.WriteFloat(ProjectileVel[1]);
		pack.WriteFloat(ProjectileVel[2]);
		
		RequestFrames(SetVelocityAtomizerProjectile, 1, pack);
		return;
	}
	
	float VecAngles[3], VecSpeed[3], EndPos[3], vecEnemy[3];
	WorldSpaceCenter(EnemySearch, vecEnemy);
	GetProjectileVelocityToEnemy(entity, projectile.m_flRocketSpeed, vecEnemy, VecAngles, VecSpeed, EndPos);
	
	DataPack pack = new DataPack();
	pack.WriteCell(EntIndexToEntRef(entity));
	pack.WriteFloat(VecSpeed[0]);
	pack.WriteFloat(VecSpeed[1]);
	pack.WriteFloat(VecSpeed[2]);
	RequestFrames(SetVelocityAtomizerProjectile, 1, pack);
	TeleportEntity(entity, NULL_VECTOR, VecAngles, NULL_VECTOR);
}

static void Kit_Alt_Blitzkrieg_BlackBoxOnHit(int entity, int victim, float damage, int weapon)
{
	int owner = EntRefToEntIndex(i_WandOwner[entity]);
	if (!IsValidClient(owner) || !IsPlayerAlive(owner))
		return;
	
	AltBlitzProjectile proj = view_as<AltBlitzProjectile>(entity);
	float maxhealth = float(ReturnEntityMaxHealth(owner));
	float healRatio = proj.m_bFullRelease ? 0.05 : 0.025;
	
	HealEntityGlobal(owner, owner, maxhealth * healRatio, 1.0, 0.0, HEAL_SELFHEAL);
}

static void Kit_Alt_Blitzkrieg_BlackBoxTouch(int entity, int target)
{
	int owner = EntRefToEntIndex(i_WandOwner[entity]);
	int weapon = EntRefToEntIndex(i_WandWeapon[entity]);
	
	Kit_Alt_Blitzkrieg_SharedTouch(entity, target, owner, weapon, Kit_Alt_Blitzkrieg_BlackBoxOnHit);
}

static void Kit_Alt_Blitzkrieg_JumperOnHit(int entity, int victim, float damage, int weapon)
{
	AltBlitzProjectile proj = view_as<AltBlitzProjectile>(entity);
	if (proj.m_flFreezeTime <= 0.0 || !IsValidEntity(victim))
		return;
	
	int owner = EntRefToEntIndex(i_WandOwner[entity]);
	if (IsValidClient(owner))
	{
		alt_blitz_jumper_cd[owner] = GetGameTime() + ALT_BLITZ_JUMPER_KNOCKBACK_CD;
	}
	
	if(b_thisNpcIsARaid[victim])
		FreezeNpcInTime(victim, proj.m_flFreezeTime * 0.5);
	else
		FreezeNpcInTime(victim, proj.m_flFreezeTime);
}

static void Kit_Alt_Blitzkrieg_JumperTouch(int entity, int target)
{
	int owner = EntRefToEntIndex(i_WandOwner[entity]);
	int weapon = EntRefToEntIndex(i_WandWeapon[entity]);
	
	AltBlitzProjectile proj = view_as<AltBlitzProjectile>(entity);
	bool canFreeze = (IsValidClient(owner) && alt_blitz_jumper_cd[owner] <= GetGameTime());
	if (canFreeze)
	{
		proj.m_flFreezeTime = proj.m_bFullRelease ? 2.0 : 1.0;
	}
	
	Kit_Alt_Blitzkrieg_SharedTouch(entity, target, owner, weapon, canFreeze ? Kit_Alt_Blitzkrieg_JumperOnHit : INVALID_FUNCTION);
}

static void Kit_Alt_Blitzkrieg_AddPoint(int client)
{
	if (alt_blitz_extra_life[client] >= ALT_BLITZ_EXTRA_LIFE_ROUND_LIMIT)
		return;
	
	if (alt_blitz_extra_life_max[client] <= 0)
		alt_blitz_extra_life_max[client] = ALT_BLITZ_EXTRA_LIFE_INITIAL_MAX;
	
	alt_blitz_extra_life_counter[client]++;
	if (alt_blitz_extra_life_counter[client] >= alt_blitz_extra_life_max[client])
	{
		alt_blitz_extra_life[client]++;
		alt_blitz_life[client]++;
		
		int life = alt_blitz_life[client] - 2;
		if (life > 5)
			life = 5;
		
		if (life < 0)
			life = 0;
		
		alt_blitz_extra_life_max[client] = ALT_BLITZ_EXTRA_LIFE_INITIAL_MAX + (ALT_BLITZ_EXTRA_LIFE_INITIAL_MAX * life);
		
		alt_blitz_extra_life_counter[client] = 0;
		
		ClientCommand(client, "playgamesound items/spawn_item.wav");
		PrintCenterText(client, "%T", "Kit Alt Blitzkrieg Extra Life Gain", client, alt_blitz_life[client]);
		Kit_Alt_Blitzkrieg_UpdateHUD(client, true);
	}
}

static void Kit_Alt_Blitzkrieg_AddFullRelease(int client)
{
	alt_blitz_last_attack_time[client] = GetGameTime();
	
	if (alt_blitz_full_release[client] >= ALT_BLITZ_FULL_RELEASE_MAX)
	{
		alt_blitz_full_release[client] = ALT_BLITZ_FULL_RELEASE_MAX;
		return;
	}
	
	alt_blitz_full_release[client] += ALT_BLITZ_FULL_RELEASE_GAIN;
	if (alt_blitz_full_release[client] > ALT_BLITZ_FULL_RELEASE_MAX)
		alt_blitz_full_release[client] = ALT_BLITZ_FULL_RELEASE_MAX;
}

static void Kit_Alt_Blitzkrieg_AddEnergy(int client, float amount)
{
	if (alt_blitz_energy[client] >= ALT_BLITZ_MAX_ENERGY)
		return;
	
	alt_blitz_energy[client] += amount;
	if (alt_blitz_energy[client] > ALT_BLITZ_MAX_ENERGY)
		alt_blitz_energy[client] = ALT_BLITZ_MAX_ENERGY;
}

static void GetProjectileVelocityToEnemy(int projectile, float speed, float vecEnemy[3], float VecAngles[3], float VecSpeed[3], float EndPos[3])
{
	float vecSelf[3];
	WorldSpaceCenter(projectile, vecSelf);
	
	if(vecEnemy[0] != 0.0)
	{
		MakeVectorFromPoints(vecSelf, vecEnemy, VecAngles);
		GetVectorAngles(VecAngles, VecAngles);
	}
	
	VecSpeed[0] = Cosine(DegToRad(VecAngles[0])) * Cosine(DegToRad(VecAngles[1])) * speed;
	VecSpeed[1] = Cosine(DegToRad(VecAngles[0])) * Sine(DegToRad(VecAngles[1])) * speed;
	VecSpeed[2] = Sine(DegToRad(VecAngles[0])) * -speed;
	
	//incase trace fails
	EndPos = vecEnemy;
	Handle trace = TR_TraceRayFilterEx(vecSelf, VecAngles, MASK_SHOT, RayType_Infinite, TraceRayHitWorldOnly);

	if(TR_DidHit(trace))
   	 	TR_GetEndPosition(EndPos, trace);

	delete trace;
}

static Action Kit_Alt_Blitzkrieg_GiveParachuteTimer(Handle timer, int userid)
{
	int client = GetClientOfUserId(userid);
	if(!client || !IsEntityAlive(client, true))
		return Plugin_Handled;
	
	if(!(GetEntityFlags(client) & FL_ONGROUND) && GetEntProp(client, Prop_Send, "m_nWaterLevel") < 1)
	{
		TF2_AddCondition(client, TFCond_Parachute, TFCondDuration_Infinite, client);
	}
	
	return Plugin_Continue;
}

void Func_HUD_Kit_Alt_Blitzkrieg_Life_Indicator(int attacker, int victim, StatusEffect Apply_MasterStatusEffect, E_StatusEffect Apply_StatusEffect, int SizeOfChar, char[] HudToDisplay)
{
	if(victim > MaxClients)
		return;
	
	Format(HudToDisplay, SizeOfChar, "♥(%d)", alt_blitz_life[victim]);
	
	if(alt_blitz_timer[victim] == null)
	{
		int ArrayPosition = E_AL_StatusEffects[victim].FindValue(Apply_StatusEffect.BuffIndex, E_StatusEffect::BuffIndex);
		Apply_StatusEffect.TimeUntillOver = 0.0;
		E_AL_StatusEffects[victim].SetArray(ArrayPosition, Apply_StatusEffect);
	}
}

void Func_HUD_Kit_Alt_Blitzkrieg_Stack_Indicator(int attacker, int victim, StatusEffect Apply_MasterStatusEffect, E_StatusEffect Apply_StatusEffect, int SizeOfChar, char[] HudToDisplay)
{
	if(victim > MaxClients)
		return;
	
	Format(HudToDisplay, SizeOfChar, "⬆(%d)", alt_blitz_lifeloss[victim]);
	
	if(alt_blitz_timer[victim] == null)
	{
		int ArrayPosition = E_AL_StatusEffects[victim].FindValue(Apply_StatusEffect.BuffIndex, E_StatusEffect::BuffIndex);
		Apply_StatusEffect.TimeUntillOver = 0.0;
		E_AL_StatusEffects[victim].SetArray(ArrayPosition, Apply_StatusEffect);
	}
}
