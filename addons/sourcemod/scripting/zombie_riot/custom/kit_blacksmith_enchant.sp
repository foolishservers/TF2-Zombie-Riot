#pragma semicolon 1
#pragma newdecls required

#define TINKER_LIMIT	4

enum struct TinkerEnum
{
	int AccountId;
	int StoreIndex;
	int Attrib[TINKER_LIMIT];
	float Value[TINKER_LIMIT];
	float Luck[TINKER_LIMIT];
	char Name[128];
	int Rarity;
	bool Addition[TINKER_LIMIT];
	int CustomMode[TINKER_LIMIT];
}

enum {
	IS_SNIPERRIFLE = 1,
	IS_DMR,
};

enum {
	TinkerEnchant_HastyMage = 0,
	TinkerEnchant_HeavyMage,
	TinkerEnchant_ConcentratedMagic,
	TinkerEnchant_TankMage,
	TinkerEnchant_FrugalityMage,
	TinkerEnchant_MageFragility,
	TinkerEnchant_HoardingDisorder,
	
	TinkerEnchant_MeleeRapidSwing,
	TinkerEnchant_MeleeHeavySwing,
	TinkerEnchant_MeleeLongSwing,
	TinkerEnchant_MeleeGlassy,
	TinkerEnchant_MeleePlateArmor,
	
	TinkerEnchant_FastHeal,
	TinkerEnchant_Overhealer,
	TinkerEnchant_Uberer,
	TinkerEnchant_BurstHeal,
	TinkerEnchant_GlassyMedic,
	
	TinkerEnchant_BuildingExtension,
	TinkerEnchant_RepairMaster,
	
	TinkerEnchant_SlowHeavyProjectile,
	TinkerEnchant_FastProjectile,
	
	TinkerEnchant_IntensiveClip,
	TinkerEnchant_ConcentratedClip,
	TinkerEnchant_HeavyTrigger,
	TinkerEnchant_SmallerSmarterBullet,
	
	TinkerEnchant_SprayAndPray,
	
	TinkerEnchant_ConcentratedClip_Infinite,
	TinkerEnchant_HasteNonMage,
	
	TinkerEnchant_MS_Sharpness,
	TinkerEnchant_MS_Smite,
	TinkerEnchant_MS_SweepingEdge,
	TinkerEnchant_MS_QuickCharge,
	TinkerEnchant_MS_BaneOfArthropods,
	TinkerEnchant_MS_FireAspect,
	TinkerEnchant_MS_CurseOfGlassy,
	
	TinkerEnchant_SR_ExplosiveHeadshot,
	TinkerEnchant_SR_KillerFocus,
	TinkerEnchant_SR_SuperCoolingChamber,
	TinkerEnchant_SR_DepletedUranium,
	TinkerEnchant_SR_HighSpeedFeedMechanism,
	TinkerEnchant_SR_HollowPointBullets,
	
	TinkerEnchant_FT_HighPressureInjectionUnit,
	TinkerEnchant_FT_LooseValve,
	TinkerEnchant_FT_FaceMelter,
	TinkerEnchant_FT_StickyCompound,
	
	TinkerEnchant_AcidRain_HeavyStorm,
	TinkerEnchant_AcidRain_Pollution,
	TinkerEnchant_AcidRain_Shower,
	
	TinkerEnchant_CC_QuickFix,
	TinkerEnchant_CC_SpeedTrigger,
	TinkerEnchant_CC_LightWeight,
	TinkerEnchant_CC_MedicBag,

	TinkerEnchant_HH_RescueRanger,
	TinkerEnchant_HH_FastProjectile,
	TinkerEnchant_HH_SlowHeavyProjectile,
	TinkerEnchant_HH_SuperCharger,
	TinkerEnchant_HH_HighCapacitor,
	TinkerEnchant_HH_UberBalancer,

	TinkerEnchant_UberSaw_Stunner,
	TinkerEnchant_UberSaw_FEInverter,
	TinkerEnchant_UberSaw_LongMelee,
	TinkerEnchant_UberSaw_HeavySmash,
	TinkerEnchant_UberSaw_GlassySaw,
	
	TinkerEnchant_MediKit_ReserveMedicalSupplies,
	TinkerEnchant_MediKit_BurstHeal,
	TinkerEnchant_MediKit_GlassyKit,
	
	TinkerEnchant_RustyRifle_ExplosiveHeadshot,
	TinkerEnchant_RustyRifle_DepletedUranium,
	TinkerEnchant_RustyRifle_HighSpeedFeedMechanism,
	TinkerEnchant_RustyRifle_HollowPointBullets,
	TinkerEnchant_RustyRifle_BigShot,
};

#define ENCHANT_ROLL_COUNT	4

// 모루에서 굴린, 아직 적용되지 않은 인챈트 후보. (계정, StoreIndex) 단위로 보관한다.
enum struct EnchantRollEnum
{
	int AccountId;
	int StoreIndex;
	int SmithLevel;
	int Enchant[ENCHANT_ROLL_COUNT];
	int Rarity[ENCHANT_ROLL_COUNT];
}

static ArrayList EnchantRolls;

static ArrayList Tinkers;
static int AnvilClickedOn[MAXPLAYERS];
static int ClickedWithWeapon[MAXPLAYERS];

void Tinker_RoundStart()
{
	delete Tinkers;
	delete EnchantRolls;
}

void Tinker_OnWeaponEnable(int client, int weapon)
{
	if(Tinkers)
	{
		if(!Blacksmith_Any_IsASmith())
			return;
		
		DetectWeaponNoTinker(weapon, client);
		
		int account = GetSteamAccountID(client, false);
		if(account)
		{
			static TinkerEnum tinker;
			int length = Tinkers.Length;
			for(int a; a < length; a++)
			{
				Tinkers.GetArray(a, tinker);
				if(tinker.AccountId == account && tinker.StoreIndex == StoreWeapon[weapon])
				{
					ApplyStatusEffect(weapon, weapon, "Tinkering Curiosity", 99999999.9);
					for(int b; b < sizeof(tinker.Attrib); b++)
					{
						if(!tinker.Attrib[b])
							break;
						
						Attributes_SetMulti(weapon, tinker.Attrib[b], tinker.Value[b]);
					}
					
					break;
				}
			}
		}
	}
}

void Anvil_BuildingUsed(int entity, int client) {
	AnvilClickedOn[client] = EntIndexToEntRef(entity);
	int weapon = GetEntPropEnt(client, Prop_Send, "m_hActiveWeapon");
	if (weapon == -1)
		return;
	
	ClickedWithWeapon[client] = EntIndexToEntRef(weapon);
	
	Anvil_Menu(client);
}

bool Blacksmith_HasTinker(int client, int index) {
	if (Tinkers) {
		int account = GetSteamAccountID(client, false);
		if (account) {
			static TinkerEnum tinker;
			int length = Tinkers.Length;
			for (int a; a < length; a++) {
				Tinkers.GetArray(a, tinker);
				if(tinker.AccountId == account && tinker.StoreIndex == index)
					return true;
			}
		}
	}
	
	return false;
}

static void DetectWeaponNoTinker(int weapon, int client)
{
	if(Attributes_Get(weapon, Attrib_DisallowTinker, 0.0) == 0.0)
		return;

	SetGlobalTransTarget(client);
	
	int account = GetSteamAccountID(client, false);
	if(!account)
	{
		return;
	}

	TinkerEnum tinker;
	int found = -1;
	if(Tinkers)
	{
		int length = Tinkers.Length;
		for(int a; a < length; a++)
		{
			Tinkers.GetArray(a, tinker);
			if(tinker.AccountId == account && tinker.StoreIndex == StoreWeapon[weapon])
			{
				found = a;
				break;
			}
		}
	}
	if(found == -1)
	{
		return;
	}

	tinker.Rarity = -1;
	Tinkers.Erase(found);
	PrintToChat(client, "%T", "Removed Tinker Attributes", client);
}

static const int Enchant_Mage[] = {
	TinkerEnchant_HastyMage,
	TinkerEnchant_HeavyMage,
	TinkerEnchant_ConcentratedMagic,
	TinkerEnchant_TankMage,
	//TinkerEnchant_FrugalityMage,
	//TinkerEnchant_MageFragility,
	//TinkerEnchant_HoardingDisorder
};

static const int Enchant_Melee[] = {
	TinkerEnchant_MeleeRapidSwing,
	TinkerEnchant_MeleeHeavySwing,
	TinkerEnchant_MeleeLongSwing,
	TinkerEnchant_MeleeGlassy,
	//TinkerEnchant_MeleePlateArmor
};

static const int Enchant_Medigun[] = {
	TinkerEnchant_FastHeal,
	TinkerEnchant_Overhealer,
	TinkerEnchant_Uberer,
};

static const int Enchant_Healing[] = {
	TinkerEnchant_BurstHeal,
	TinkerEnchant_GlassyMedic
};

static const int Enchant_Wrench[] = {
	TinkerEnchant_BuildingExtension,
	TinkerEnchant_RepairMaster
};

static const int Enchant_Range[] = {
	TinkerEnchant_IntensiveClip,
	TinkerEnchant_ConcentratedClip,
	TinkerEnchant_HeavyTrigger,
	TinkerEnchant_SmallerSmarterBullet,
	TinkerEnchant_HasteNonMage
};

static const int Enchant_RangeInfinite[] = {
	TinkerEnchant_ConcentratedClip_Infinite,
	TinkerEnchant_HasteNonMage
};

static const int Enchant_ProjInfinite[] = {
	TinkerEnchant_ConcentratedClip_Infinite,
	TinkerEnchant_HasteNonMage,
	TinkerEnchant_SlowHeavyProjectile,
	TinkerEnchant_FastProjectile
};

static const int Enchant_Proj[] = {
	TinkerEnchant_IntensiveClip,
	TinkerEnchant_ConcentratedClip,
	TinkerEnchant_HeavyTrigger,
	TinkerEnchant_SmallerSmarterBullet,
	TinkerEnchant_HasteNonMage,
	TinkerEnchant_SlowHeavyProjectile,
	TinkerEnchant_FastProjectile
};

static const int Enchant_MultiBullet[] = {
	TinkerEnchant_IntensiveClip,
	TinkerEnchant_ConcentratedClip,
	TinkerEnchant_HeavyTrigger,
	TinkerEnchant_SmallerSmarterBullet,
	TinkerEnchant_HasteNonMage,
	TinkerEnchant_SprayAndPray,
};

static const int Enchant_MultiBulletInfinite[] = {
	TinkerEnchant_ConcentratedClip_Infinite,
	TinkerEnchant_HasteNonMage,
	TinkerEnchant_SprayAndPray
};

static const int Enchant_Sigil_Blade[] = {
	TinkerEnchant_HastyMage,
	TinkerEnchant_HeavyMage,
	TinkerEnchant_TankMage
};

static const int Enchant_MSSword[] = {
	TinkerEnchant_MS_Sharpness,
	TinkerEnchant_MS_Smite,
	TinkerEnchant_MS_SweepingEdge,
	TinkerEnchant_MS_QuickCharge,
	TinkerEnchant_MS_BaneOfArthropods,
	TinkerEnchant_MS_FireAspect,
	TinkerEnchant_MS_CurseOfGlassy
};

static const int Enchant_SniperRifle[] = {
	TinkerEnchant_SR_ExplosiveHeadshot,
	TinkerEnchant_SR_KillerFocus,
	TinkerEnchant_SR_SuperCoolingChamber,
	TinkerEnchant_SR_DepletedUranium,
	TinkerEnchant_SR_HighSpeedFeedMechanism,
	TinkerEnchant_SR_HollowPointBullets
};

static const int Enchant_DMR[] = {
	TinkerEnchant_IntensiveClip,
	TinkerEnchant_ConcentratedClip,
	TinkerEnchant_HeavyTrigger,
	TinkerEnchant_SR_ExplosiveHeadshot,
	TinkerEnchant_SR_HighSpeedFeedMechanism,
	TinkerEnchant_SR_HollowPointBullets
};

static const int Enchant_FlameThrower[] = {
	TinkerEnchant_FT_HighPressureInjectionUnit,
	TinkerEnchant_FT_LooseValve,
	TinkerEnchant_FT_FaceMelter,
	TinkerEnchant_FT_StickyCompound
};

static const int Enchant_Flagellant_AcidRain[] = {
	TinkerEnchant_AcidRain_HeavyStorm,
	TinkerEnchant_AcidRain_Pollution,
	// TinkerEnchant_AcidRain_Shower
};

static const int Enchant_Crusader_Crossbow[] = {
	TinkerEnchant_BurstHeal,
	TinkerEnchant_GlassyMedic,
	TinkerEnchant_CC_QuickFix,
	TinkerEnchant_CC_SpeedTrigger,
	TinkerEnchant_CC_LightWeight,
};

static const int Enchant_Crusader_CrossbowPAP[] = {
	TinkerEnchant_BurstHeal,
	TinkerEnchant_GlassyMedic,
	TinkerEnchant_CC_QuickFix,
	TinkerEnchant_CC_SpeedTrigger,
	TinkerEnchant_CC_LightWeight,
	TinkerEnchant_CC_MedicBag,
};

static const int Enchant_Health_Hose[] = {
	TinkerEnchant_BurstHeal,
	TinkerEnchant_GlassyMedic,
	TinkerEnchant_CC_SpeedTrigger,
	TinkerEnchant_CC_LightWeight,
	TinkerEnchant_HH_RescueRanger,
	TinkerEnchant_HH_FastProjectile,
	TinkerEnchant_HH_SlowHeavyProjectile,
};

static const int Enchant_Health_HoseUber[] = {
	TinkerEnchant_BurstHeal,
	TinkerEnchant_GlassyMedic,
	TinkerEnchant_CC_SpeedTrigger,
	TinkerEnchant_CC_LightWeight,
	TinkerEnchant_HH_RescueRanger,
	TinkerEnchant_HH_FastProjectile,
	TinkerEnchant_HH_SlowHeavyProjectile,
	TinkerEnchant_HH_SuperCharger,
	TinkerEnchant_HH_HighCapacitor,
	TinkerEnchant_HH_UberBalancer,
};

static const int Enchant_Super_UberSaw[] = {
	TinkerEnchant_UberSaw_Stunner,
	TinkerEnchant_UberSaw_FEInverter,
	TinkerEnchant_UberSaw_LongMelee,
	TinkerEnchant_UberSaw_HeavySmash,
	TinkerEnchant_UberSaw_GlassySaw,
};

static const int Enchant_MediKit[] = {
	TinkerEnchant_MediKit_BurstHeal,
	TinkerEnchant_Overhealer,
	TinkerEnchant_MediKit_ReserveMedicalSupplies,
	TinkerEnchant_MediKit_GlassyKit,
};

static const int Enchant_Rusty_Rifle[] = {
	TinkerEnchant_RustyRifle_ExplosiveHeadshot,
	TinkerEnchant_RustyRifle_DepletedUranium,
	TinkerEnchant_RustyRifle_HighSpeedFeedMechanism,
	TinkerEnchant_RustyRifle_HollowPointBullets,
	TinkerEnchant_RustyRifle_BigShot,
};

// 유효한 롤이 없거나 대장장이 레벨이 달라졌으면 새로 굴려서 roll에 담아 반환한다.
static void EnchantRoll_GetOrCreate(int account, int storeIndex, int weapon, int smithLevel, EnchantRollEnum roll) {
	int index = EnchantRoll_Find(account, storeIndex);
	if(index != -1)
	{
		EnchantRolls.GetArray(index, roll);
		if(roll.SmithLevel == smithLevel)
			return;
	}
	
	roll.AccountId = account;
	roll.StoreIndex = storeIndex;
	roll.SmithLevel = smithLevel;
	for(int i; i < ENCHANT_ROLL_COUNT; i++)
	{
		roll.Rarity[i] = GetWeaponRarity(weapon, smithLevel);
		roll.Enchant[i] = Query_Enchantment(weapon);
	}
	
	if(!EnchantRolls)
		EnchantRolls = new ArrayList(sizeof(EnchantRollEnum));
	
	if(index == -1)
		EnchantRolls.PushArray(roll);
	else
		EnchantRolls.SetArray(index, roll);
}

static int Query_Enchantment(int weapon) {
	char classname[64];
	GetEntityClassname(weapon, classname, sizeof(classname));
	int slot = TF2_GetClassnameSlot(classname, weapon);
	
	switch (i_CustomWeaponEquipLogic[weapon]) {
		case WEAPON_BOOMERANG: {
			return Enchant_ProjInfinite[GetURandomInt() % sizeof(Enchant_ProjInfinite)];
		}
		case WEAPON_SIGIL_BLADE: {
			return Enchant_Sigil_Blade[GetURandomInt() % sizeof(Enchant_Sigil_Blade)];
		}
		case WEAPON_MINECRAFT_SWORD: {
			return Enchant_MSSword[GetURandomInt() % sizeof(Enchant_MSSword)];
		}
		case WEAPON_FLAGELLANT_DAMAGE: {
			return Enchant_Flagellant_AcidRain[GetURandomInt() % sizeof(Enchant_Flagellant_AcidRain)];
		}
		case WEAPON_SUPERUBERSAW: {
			return Enchant_Super_UberSaw[GetURandomInt() % sizeof(Enchant_Super_UberSaw)];
		}
		case WEAPON_CRUSADER_CROSSBOW: {
			if(RoundToCeil(Attributes_Get(weapon, Attrib_IsSniperRifle, 0.0)) == IS_SNIPERRIFLE)	{
				return Enchant_Crusader_CrossbowPAP[GetURandomInt() % sizeof(Enchant_Crusader_CrossbowPAP)];
			}
			else {
				return Enchant_Crusader_Crossbow[GetURandomInt() % sizeof(Enchant_Crusader_Crossbow)];
			}
		}
		case WEAPON_HEALTH_HOSE: {
			if(RoundToCeil(Attributes_Get(weapon, Attrib_IsSniperRifle, 0.0)) == IS_SNIPERRIFLE)	{
				return Enchant_Health_HoseUber[GetURandomInt() % sizeof(Enchant_Health_HoseUber)];
			}
			else {
				return Enchant_Health_Hose[GetURandomInt() % sizeof(Enchant_Health_Hose)];
			}
		}
		case WEAPON_Medikit: {
			return Enchant_MediKit[GetURandomInt() % sizeof(Enchant_MediKit)];
		}
		case WEAPON_RUSTY_RIFLE: {
			return Enchant_Rusty_Rifle[GetURandomInt() % sizeof(Enchant_Rusty_Rifle)];
		}
	}
	
	if (i_IsWandWeapon[weapon]) {
		return Enchant_Mage[GetURandomInt() % sizeof(Enchant_Mage)];
	}
	
	if (Attributes_Get(weapon, 8, 0.0) != 0.0) {
		if (StrEqual(classname, "tf_weapon_medigun")) {
			return Enchant_Medigun[GetURandomInt() % sizeof(Enchant_Medigun)];
		}
		else {
			if (slot == TFWeaponSlot_Melee) {
				return TinkerEnchant_GlassyMedic;
			}
			else {
				return Enchant_Healing[GetURandomInt() % sizeof(Enchant_Healing)];
			}
		}
	}
	
	int Attrib = RoundToCeil(Attributes_Get(weapon, Attrib_IsSniperRifle, 0.0));
	if (Attrib == IS_SNIPERRIFLE) {
		return Enchant_SniperRifle[GetURandomInt() % sizeof(Enchant_SniperRifle)];
	}
	else if (Attrib == IS_DMR) {
		return Enchant_DMR[GetURandomInt() % sizeof(Enchant_DMR)];
	}
	
	if (i_IsWrench[weapon]) {
		if (slot != TFWeaponSlot_Melee) {
			return TinkerEnchant_RepairMaster;
		}
		else {
			return Enchant_Wrench[GetURandomInt() % sizeof(Enchant_Wrench)];
		}
	}
	
	if (slot == TFWeaponSlot_Melee) {
		return Enchant_Melee[GetURandomInt() % sizeof(Enchant_Melee)];
	}
	else if (slot < TFWeaponSlot_Melee) {
		// Projectile Weapon
		if (Attributes_Has(weapon, 101) || Attributes_Has(weapon, 102) || Attributes_Has(weapon, 103) || Attributes_Has(weapon, 104)) {
			//infinite fire
			if (Attributes_Has(weapon, 303)) {
				return Enchant_ProjInfinite[GetURandomInt() % sizeof(Enchant_ProjInfinite)];
			}
			else {
				return Enchant_Proj[GetURandomInt() % sizeof(Enchant_Proj)];
			}
		}
		else {
			if (Attributes_Has(weapon, 303)) {
				if (Attributes_Get(weapon, 45, 0.0) > 0.0)
					return Enchant_MultiBulletInfinite[GetURandomInt() % sizeof(Enchant_MultiBulletInfinite)];
				else
					return Enchant_RangeInfinite[GetURandomInt() % sizeof(Enchant_RangeInfinite)];
			}
			else if(StrEqual(classname, "tf_weapon_flamethrower")) {
				//flamethrowers get different logic.
				return Enchant_FlameThrower[GetURandomInt() % sizeof(Enchant_FlameThrower)];
			}
			else {
				if (Attributes_Get(weapon, 45, 0.0) > 0.0)
					return Enchant_MultiBullet[GetURandomInt() % sizeof(Enchant_MultiBullet)];
				else
					return Enchant_Range[GetURandomInt() % sizeof(Enchant_Range)];
			}
		}
	}
	
	return -1;
}

void Blacksmith_ExtraDesc(int client, int index) {
	if (Tinkers) {
		if (!Blacksmith_Any_IsASmith()) {
			CPrintToChat(client, "{crimson} %t" , "No Tinker Left");
			return;
		}
		
		int account = GetSteamAccountID(client, false);
		if (account == 0)
			return;
		
		static TinkerEnum tinker;
		int length = Tinkers.Length;
		for (int a; a < length; a++) {
			Tinkers.GetArray(a, tinker);
			if (tinker.AccountId != account || tinker.StoreIndex != index)
				continue;
			
			SetGlobalTransTarget(client);
			
			char buffer[128];
			FormatEx(buffer, sizeof(buffer), "%s", tinker.Name);
			if (TranslationPhraseExists(buffer)) {
				CPrintToChat(client, "{yellow}%t (Tier %d)", buffer, tinker.Rarity + 1);
			}
			else {
				CPrintToChat(client, "{yellow}%s (Tier %d)", buffer, tinker.Rarity + 1);
				CPrintToChat(client, "{crimson}[Dev Warning] Translation not found");
			}
			
			for (int b; b < sizeof(tinker.Attrib); b++) {
				if (!tinker.Attrib[b])
					break;
				
				Blacksmith_PrintAttribValue(client, tinker.Attrib[b], tinker.Value[b], tinker.Luck[b], tinker.Addition[b], tinker.CustomMode[b]);
			}
			
			break;
		}
	}
}

static void Blacksmith_BuildingUsed_Internal_Custom(int weapon, int entity, int client, int owner)
{
	if(owner == -1)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		if(IsValidEntity(entity))
			DestroyBuildingDo(entity);
		SPrintToChat(client, "%t", "The Blacksmith Failed!");
		return;
	}
	
	int smithLevel = Blacksmith_GetSmithLevel(owner);
	if(smithLevel < 0)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		if(IsValidEntity(entity))
			DestroyBuildingDo(entity);
		SPrintToChat(client, "%t", "The Blacksmith Failed!");
		return;
	}
	
	int account = GetSteamAccountID(client, false);
	if(!account)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		if(IsValidEntity(entity))
			ApplyBuildingCollectCooldown(entity, client, 3.0);
		return;
	}
	
	if(Attributes_Get(weapon, Attrib_DisallowTinker, 0.0) != 0.0)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		SetDefaultHudPosition(client);
		SetGlobalTransTarget(client);
		ShowSyncHudText(client, SyncHud_Notifaction, "%t", "Blacksmith Underleveled");
		if(IsValidEntity(entity))
			ApplyBuildingCollectCooldown(entity, client, 2.0);
		return;
	}
	
	if(dieingstate[client] == 0)
	{	
		CancelClientMenu(client);
		SetStoreMenuLogic(client, false);
		
		int storeIndex = StoreWeapon[weapon];
		if(storeIndex < 1)
		{
			ClientCommand(client, "playgamesound items/medshotno1.wav");
			return;
		}
		
		char buffer[128], buffer2[128];
		Menu menu = new Menu(UsedAnvil_MenuH);
		AnyMenuOpen[client] = 1;
		
		SetGlobalTransTarget(client);
		menu.SetTitle("%t", "Custom Anvil Menu Main");
		
		EnchantRollEnum roll;
		EnchantRoll_GetOrCreate(account, storeIndex, weapon, smithLevel, roll);
		
		for (int i; i < ENCHANT_ROLL_COUNT; i++) {
			FormatEx(buffer, sizeof(buffer), "%s", Query_GetTransList(roll.Enchant[i]));
			if (TranslationPhraseExists(buffer)) {
				FormatEx(buffer2, sizeof(buffer2), "%d;%d", roll.Enchant[i], i);
				FormatEx(buffer, sizeof(buffer), "%t: Lv%d", buffer, roll.Rarity[i] + 1);
				menu.AddItem(buffer2, buffer);
			}
			else {
				menu.AddItem("-1", "Dev WTF", ITEMDRAW_DISABLED);
			}
		}
		
		FormatEx(buffer, sizeof(buffer), "%t", "Custom Anvil Enchant Refresh");
		menu.AddItem("-1557;0", buffer);
		
		menu.ExitButton = true;
		menu.Display(client, MENU_TIME_FOREVER);
	}
}

static int EnchantRoll_Find(int account, int storeIndex)
{
	if(!EnchantRolls)
		return -1;
	
	int length = EnchantRolls.Length;
	for(int i; i < length; i++)
	{
		if(EnchantRolls.Get(i, EnchantRollEnum::AccountId) == account
		&& EnchantRolls.Get(i, EnchantRollEnum::StoreIndex) == storeIndex)
			return i;
	}
	
	return -1;
}

static void EnchantRoll_Remove(int account, int storeIndex)
{
	int index = EnchantRoll_Find(account, storeIndex);
	if(index != -1)
		EnchantRolls.Erase(index);
}

static int GetWeaponRarity(int weapon, int level) {
	int rarity = 0;
	
	switch (i_CustomWeaponEquipLogic[weapon]) {
		case WEAPON_MINECRAFT_SWORD:
		{
			switch(level)
			{
				case 0:
				{
				}
				case 1:
				{
					if((GetURandomInt() % 4) == 0)
					{
						rarity = 1;
					}
				}
				case 2:
				{
					int rand = GetURandomInt();
					if((rand % 7) == 0)
					{
						rarity = 2;
					}
					else if((rand % 3) == 0)
					{
						rarity = 1;
					}
				}
				case 3:
				{
					int rand = GetURandomInt();
					if((rand % 12) == 0)
					{
						rarity = 3;
					}
					else if((rand % 7) == 0)
					{
						rarity = 2;
					}
					else if((rand % 3) == 0)
					{
						rarity = 1;
					}
				}
				case 4:
				{
					int rand = GetURandomInt();
					if((rand % 12) == 0)
					{
						rarity = 4;
					}
					if((rand % 7) == 0)
					{
						rarity = 3;
					}
					else if((rand % 5) == 0)
					{
						rarity = 2;
					}
					else if((rand % 2) == 0)
					{
						rarity = 1;
					}
				}
				default:
				{
					int rand = GetURandomInt();
					if((rand % 7) == 0)
					{
						rarity = 4;
					}
					else if((rand % 5) == 0)
					{
						rarity = 3;
					}
					else if((rand % 3) == 0)
					{
						rarity = 2;
					}
					else if((rand % 2) == 0)
					{
						rarity = 1;
					}
				}
			}
		}
		default:
		{
			switch(level)
			{
				case 0, 1:
				{
				}
				case 2:
				{
					if((GetURandomInt() % 4) == 0)
						rarity = 1;
				}
				case 3:
				{
					int rand = GetURandomInt();
					if((rand % 7) == 0)
					{
						rarity = 2;
					}
					else if((rand % 3) == 0)
					{
						rarity = 1;
					}
				}
				case 4:
				{
					int rand = GetURandomInt();
					if((rand % 5) == 0)
					{
						rarity = 2;
					}
					else if((rand % 2) == 0)
					{
						rarity = 1;
					}
				}
				default:
				{
					if((GetURandomInt() % 3) == 0)
					{
						rarity = 2;
					}
					else
					{
						rarity = 1;
					}
				}
			}
		}
	}
	
	return rarity;
}

static char[] Query_GetTransList(int SelectInt) {
	char buffer[256];
	switch (SelectInt) {
		case TinkerEnchant_HastyMage:
			FormatEx(buffer, sizeof(buffer), "Tinker_HasteMage");
		case TinkerEnchant_HeavyMage:
			FormatEx(buffer, sizeof(buffer), "Tinker_HeavyMage");
		case TinkerEnchant_ConcentratedMagic:
			FormatEx(buffer, sizeof(buffer), "Tinker_ConcentratedMagic");
		case TinkerEnchant_TankMage:
			FormatEx(buffer, sizeof(buffer), "Tinker_TankMage");
		case TinkerEnchant_FrugalityMage:
			FormatEx(buffer, sizeof(buffer), "Tinker_FrugalityMage");
		case TinkerEnchant_MageFragility:
			FormatEx(buffer, sizeof(buffer), "Tinker_MageFragility");
		case TinkerEnchant_HoardingDisorder:
			FormatEx(buffer, sizeof(buffer), "Tinker_HoardingDisorder");
		
		case TinkerEnchant_MeleeRapidSwing, TinkerEnchant_HasteNonMage:
			FormatEx(buffer, sizeof(buffer), "Tinker_MeleeRapidSwing");
		case TinkerEnchant_MeleeHeavySwing:
			FormatEx(buffer, sizeof(buffer), "Tinker_MeleeHeavySwing");
		case TinkerEnchant_MeleeLongSwing:
			FormatEx(buffer, sizeof(buffer), "Tinker_MeleeLongSwing");
		case TinkerEnchant_MeleeGlassy:
			FormatEx(buffer, sizeof(buffer), "Tinker_SharedGlassy");
		case TinkerEnchant_MeleePlateArmor:
			FormatEx(buffer, sizeof(buffer), "Tinker_MeleePlateArmor");
		
		case TinkerEnchant_FastHeal:
			FormatEx(buffer, sizeof(buffer), "Tinker_FastHeal");
		case TinkerEnchant_Overhealer:
			FormatEx(buffer, sizeof(buffer), "Tinker_Overhealer");
		case TinkerEnchant_Uberer:
			FormatEx(buffer, sizeof(buffer), "Tinker_Uberer");
		case TinkerEnchant_BurstHeal:
			FormatEx(buffer, sizeof(buffer), "Tinker_BurstHeal");
		case TinkerEnchant_GlassyMedic:
			FormatEx(buffer, sizeof(buffer), "Tinker_SharedGlassy");
		
		case TinkerEnchant_BuildingExtension:
			FormatEx(buffer, sizeof(buffer), "Tinker_BuilderLongSwing");
		case TinkerEnchant_RepairMaster:
			FormatEx(buffer, sizeof(buffer), "Tinker_BuilderRepairMaster");
		
		case TinkerEnchant_SlowHeavyProjectile:
			FormatEx(buffer, sizeof(buffer), "Tinker_SlowHeavyProj");
		case TinkerEnchant_FastProjectile:
			FormatEx(buffer, sizeof(buffer), "Tinker_FastProj");
		case TinkerEnchant_IntensiveClip:
			FormatEx(buffer, sizeof(buffer), "Tinker_IntensiveClip");
		case TinkerEnchant_ConcentratedClip, TinkerEnchant_ConcentratedClip_Infinite:
			FormatEx(buffer, sizeof(buffer), "Tinker_ConcentratedClip");
		case TinkerEnchant_HeavyTrigger:
			FormatEx(buffer, sizeof(buffer), "Tinker_HeavyTrigger");
		case TinkerEnchant_SmallerSmarterBullet:
			FormatEx(buffer, sizeof(buffer), "Tinker_SmallerSmarterBullets");
		case TinkerEnchant_SprayAndPray:
			FormatEx(buffer, sizeof(buffer), "Tinker_SprayAndPray");
		
		case TinkerEnchant_MS_Sharpness:
			FormatEx(buffer, sizeof(buffer), "Tinker_MS_Sharpness");
		case TinkerEnchant_MS_Smite:
			FormatEx(buffer, sizeof(buffer), "Tinker_MS_Smite");
		case TinkerEnchant_MS_SweepingEdge:
			FormatEx(buffer, sizeof(buffer), "Tinker_MS_SweepingEdge");
		case TinkerEnchant_MS_QuickCharge:
			FormatEx(buffer, sizeof(buffer), "Tinker_MS_QuickCharge");
		case TinkerEnchant_MS_BaneOfArthropods:
			FormatEx(buffer, sizeof(buffer), "Tinker_MS_BaneofArthropods");
		case TinkerEnchant_MS_FireAspect:
			FormatEx(buffer, sizeof(buffer), "Tinker_MS_FireAspect");
		case TinkerEnchant_MS_CurseOfGlassy:
			FormatEx(buffer, sizeof(buffer), "Tinker_MS_CurseOfGlassy");
		
		case TinkerEnchant_SR_ExplosiveHeadshot:
			FormatEx(buffer, sizeof(buffer), "Tinker_SR_ExplosiveHeadshot");
		case TinkerEnchant_SR_KillerFocus:
			FormatEx(buffer, sizeof(buffer), "Tinker_SR_KillerFocus");
		case TinkerEnchant_SR_SuperCoolingChamber:
			FormatEx(buffer, sizeof(buffer), "Tinker_SR_SuperCoolingChamber");
		case TinkerEnchant_SR_DepletedUranium:
			FormatEx(buffer, sizeof(buffer), "Tinker_SR_DepletedUranium");
		case TinkerEnchant_SR_HighSpeedFeedMechanism:
			FormatEx(buffer, sizeof(buffer), "Tinker_SR_HighSpeedFeedMechanism");
		case TinkerEnchant_SR_HollowPointBullets:
			FormatEx(buffer, sizeof(buffer), "Tinker_SR_HollowPointBullets");
		
		case TinkerEnchant_FT_HighPressureInjectionUnit:
			FormatEx(buffer, sizeof(buffer), "Tinker_FT_HighPressureInjectionUnit");
		case TinkerEnchant_FT_LooseValve:
			FormatEx(buffer, sizeof(buffer), "Tinker_FT_LooseValve");
		case TinkerEnchant_FT_FaceMelter:
			FormatEx(buffer, sizeof(buffer), "Tinker_FT_FaceMelter");
		case TinkerEnchant_FT_StickyCompound:
			FormatEx(buffer, sizeof(buffer), "Tinker_FT_StickyCompound");
		
		case TinkerEnchant_AcidRain_HeavyStorm:
			FormatEx(buffer, sizeof(buffer), "Tinker_AcidRain_HeavyStorm");
		case TinkerEnchant_AcidRain_Pollution:
			FormatEx(buffer, sizeof(buffer), "Tinker_AcidRain_Pollution");
			
		case TinkerEnchant_CC_QuickFix:
			FormatEx(buffer, sizeof(buffer), "Tinker_CC_QuickFix");
		case TinkerEnchant_CC_SpeedTrigger:
			FormatEx(buffer, sizeof(buffer), "Tinker_CC_SpeedTrigger");
		case TinkerEnchant_CC_LightWeight:
			FormatEx(buffer, sizeof(buffer), "Tinker_CC_LightWeight");
		case TinkerEnchant_CC_MedicBag:
			FormatEx(buffer, sizeof(buffer), "Tinker_CC_MedicBag");

		case TinkerEnchant_HH_RescueRanger:
			FormatEx(buffer, sizeof(buffer), "Tinker_HH_RescueRanger");
		case TinkerEnchant_HH_FastProjectile:
			FormatEx(buffer, sizeof(buffer), "Tinker_HH_FastProjectile");
		case TinkerEnchant_HH_SlowHeavyProjectile:
			FormatEx(buffer, sizeof(buffer), "Tinker_HH_SlowHeavyProjectile");
		case TinkerEnchant_HH_SuperCharger:
			FormatEx(buffer, sizeof(buffer), "Tinker_HH_SuperCharger");
		case TinkerEnchant_HH_HighCapacitor:
			FormatEx(buffer, sizeof(buffer), "Tinker_HH_HighCapacitor");
		case TinkerEnchant_HH_UberBalancer:
			FormatEx(buffer, sizeof(buffer), "Tinker_HH_UberBalancer");

		case TinkerEnchant_UberSaw_Stunner:
			FormatEx(buffer, sizeof(buffer), "Tinker_UberSaw_Stunner");
		case TinkerEnchant_UberSaw_FEInverter:
			FormatEx(buffer, sizeof(buffer), "Tinker_UberSaw_FEInverter");
		case TinkerEnchant_UberSaw_LongMelee:
			FormatEx(buffer, sizeof(buffer), "Tinker_MeleeLongSwing");
		case TinkerEnchant_UberSaw_HeavySmash:
			FormatEx(buffer, sizeof(buffer), "Tinker_UberSaw_HeavySmash");
		case TinkerEnchant_UberSaw_GlassySaw:
			FormatEx(buffer, sizeof(buffer), "Tinker_SharedGlassy");
			
		case TinkerEnchant_MediKit_BurstHeal:
			FormatEx(buffer, sizeof(buffer), "Tinker_BurstHeal");
		case TinkerEnchant_MediKit_ReserveMedicalSupplies:
			FormatEx(buffer, sizeof(buffer), "Tinker_MediKit_ReserveMedicalSupplies");
		case TinkerEnchant_MediKit_GlassyKit:
			FormatEx(buffer, sizeof(buffer), "Tinker_SharedGlassy");
			
		case TinkerEnchant_RustyRifle_ExplosiveHeadshot:
			FormatEx(buffer, sizeof(buffer), "Tinker_SR_ExplosiveHeadshot");
		case TinkerEnchant_RustyRifle_DepletedUranium:
			FormatEx(buffer, sizeof(buffer), "Tinker_SR_DepletedUranium");
		case TinkerEnchant_RustyRifle_HighSpeedFeedMechanism:
			FormatEx(buffer, sizeof(buffer), "Tinker_SR_HighSpeedFeedMechanism");
		case TinkerEnchant_RustyRifle_HollowPointBullets:
			FormatEx(buffer, sizeof(buffer), "Tinker_SR_HollowPointBullets");
		case TinkerEnchant_RustyRifle_BigShot:
			FormatEx(buffer, sizeof(buffer), "Tinker_RustyRifle_BigShot");
	}
	return buffer;
}

public void Anvil_Menu(int client)
{
	if(dieingstate[client] == 0)
	{	
		CancelClientMenu(client);
		SetStoreMenuLogic(client, false);
		static char buffer[128];
		Menu menu = new Menu(Anvil_MenuH);
		AnyMenuOpen[client] = 1;

		SetGlobalTransTarget(client);
		
		menu.SetTitle("%t", "Anvil Menu Main");

		/*FormatEx(buffer, sizeof(buffer), "%t", "Re-Roll Weapon Stats");
		menu.AddItem("-1", buffer);*/
		
		FormatEx(buffer, sizeof(buffer), "%t", "Custom Anvil Menu Main");
		menu.AddItem("-4", buffer);

		FormatEx(buffer, sizeof(buffer), "%t", "Remove Weapon Stats");
		menu.AddItem("-2", buffer);

		FormatEx(buffer, sizeof(buffer), "%t", "Display Current Stats");
		menu.AddItem("-3", buffer);
		
		menu.ExitButton = true;
		menu.Display(client, MENU_TIME_FOREVER);
	}
}

public int Anvil_MenuH(Menu menu, MenuAction action, int client, int choice)
{
	switch(action)
	{
		case MenuAction_End:
		{
			delete menu;
			if(IsValidClient(client))
				AnyMenuOpen[client] = 0;
		}
		case MenuAction_Select:
		{
			AnyMenuOpen[client] = 0;
			ResetStoreMenuLogic(client);
			char buffer[24];
			menu.GetItem(choice, buffer, sizeof(buffer));
			int id = StringToInt(buffer);
			int weapon;
			int anvil;
			int owner;
			
			if(IsValidClient(client))
			{
				weapon = EntRefToEntIndex(ClickedWithWeapon[client]);
				anvil = EntRefToEntIndex(AnvilClickedOn[client]);
			}
			else
				return 0;

			if(!IsValidEntity(weapon) || !IsValidEntity(anvil))
				return 0;
			else
			{
				owner = GetEntPropEnt(anvil, Prop_Send, "m_hOwnerEntity");
			}

			switch(id)
			{
				case -1:
				{
					Blacksmith_BuildingUsed_Internal(weapon, anvil, client, owner, false);
				}
				case -2:
				{
					Blacksmith_BuildingUsed_Internal(weapon, anvil, client, owner, true);
				}
				case -3:
				{
					Blacksmith_ExtraDesc(client, StoreWeapon[weapon]);
				}
				case -4:
				{
					Blacksmith_BuildingUsed_Internal_Custom(weapon, anvil, client, owner);
				}
			}
		}
		case MenuAction_Cancel:
		{
			ResetStoreMenuLogic(client);
		}
	}
	return 0;
}

static int UsedAnvil_MenuH(Menu menu, MenuAction action, int client, int choice)
{
	switch(action)
	{
		case MenuAction_End:
		{
			delete menu;
			if (IsValidClient(client))
				AnyMenuOpen[client] = 0;
		}
		case MenuAction_Select:
		{
			AnyMenuOpen[client] = 0;
			ResetStoreMenuLogic(client);
			
			char buffer[128];
			menu.GetItem(choice, buffer, sizeof(buffer));
			
			char countext[2][24];
			ExplodeString(buffer, ";", countext, sizeof(countext), sizeof(countext[]));
			int id = StringToInt(countext[0]);
			int Count = StringToInt(countext[1]);
			
			int weapon;
			int anvil;
			int owner;
			
			if (IsValidClient(client)) {
				weapon = EntRefToEntIndex(ClickedWithWeapon[client]);
				anvil = EntRefToEntIndex(AnvilClickedOn[client]);
			}
			else
				return 0;
			
			if (!IsValidEntity(weapon) || !IsValidEntity(anvil))
				return 0;
			else {
				owner = GetEntPropEnt(anvil, Prop_Send, "m_hOwnerEntity");
			}
			
			int account = GetSteamAccountID(client, false);
			if (!account) {
				ClientCommand(client, "playgamesound items/medshotno1.wav");
				if(IsValidEntity(anvil))
					ApplyBuildingCollectCooldown(anvil, client, 3.0);
				return 0;
			}
			
			if (id == -1557) {
				ApplyBuildingCollectCooldown(anvil, client, (owner == client ? 2.5 : 10.0));
				EnchantRoll_Remove(account, StoreWeapon[weapon]);
				ClientCommand(client, "playgamesound ui/quest_decode.wav");
				return 0;
			}
			
			// 메뉴가 열려 있는 사이 롤이 바뀌었거나 사라졌으면 무시
			int rollIndex = EnchantRoll_Find(account, StoreWeapon[weapon]);
			if (rollIndex == -1 || Count < 0 || Count >= ENCHANT_ROLL_COUNT)
				return 0;
			
			EnchantRollEnum roll;
			EnchantRolls.GetArray(rollIndex, roll);
			if (roll.Enchant[Count] != id)
				return 0;
			
			TinkerEnum tinker;
			
			int found = -1;
			if (Tinkers) {
				int length = Tinkers.Length;
				for (int a; a < length; a++) {
					Tinkers.GetArray(a, tinker);
					if (tinker.AccountId == account && tinker.StoreIndex == StoreWeapon[weapon]) {
						found = a;
						break;
					}
				}
			}
			
			if (found == -1) {
				tinker.AccountId = account;
				tinker.StoreIndex = StoreWeapon[weapon];
			}
			
			Zero(tinker.Attrib);
			Zero(tinker.CustomMode);
			Zero(tinker.Addition);
			
			for (int i; i < sizeof(tinker.Luck); i++) {
				tinker.Luck[i] = GetURandomFloat();
			}
			
			tinker.Rarity = roll.Rarity[Count];
			EnchantRolls.Erase(rollIndex);	// 사용한 롤은 폐기
			
			OnTinkerAnvilUsed(client, owner, anvil, id, tinker, found);
		}
		case MenuAction_Cancel:
		{
			ResetStoreMenuLogic(client);
		}
	}
	return 0;
}

void Blacksmith_BuildingUsed_Internal(int weapon, int entity, int client, int owner, bool reset)
{
	if(owner == -1)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		if(IsValidEntity(entity))
			DestroyBuildingDo(entity);
		SPrintToChat(client, "%t", "The Blacksmith Failed!");
		return;
	}
	
	int smithLevel = Blacksmith_GetSmithLevel(owner);
	if(smithLevel < 0)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		if(IsValidEntity(entity))
			DestroyBuildingDo(entity);
		SPrintToChat(client, "%t", "The Blacksmith Failed!");
		return;
	}
	
	int account = GetSteamAccountID(client, false);
	if(!account)
	{
		ClientCommand(client, "playgamesound items/medshotno1.wav");
		if(IsValidEntity(entity))
			ApplyBuildingCollectCooldown(entity, client, 3.0);
		return;
	}

	TinkerEnum tinker;
	int found = -1;
	if(Tinkers)
	{
		int length = Tinkers.Length;
		for(int a; a < length; a++)
		{
			Tinkers.GetArray(a, tinker);
			if(tinker.AccountId == account && tinker.StoreIndex == StoreWeapon[weapon])
			{
				found = a;
				break;
			}
		}
	}

	if(found == -1)
	{
		tinker.AccountId = account;
		tinker.StoreIndex = StoreWeapon[weapon];
	}
	
	Zero(tinker.Attrib);
	Zero(tinker.CustomMode);
	Zero(tinker.Addition);
	tinker.Rarity = 0;
	
	if (reset) {
		SetGlobalTransTarget(client);
		
		if (found == -1) {
			ClientCommand(client, "playgamesound items/medshotno1.wav");
			SetDefaultHudPosition(client);
			ShowSyncHudText(client, SyncHud_Notifaction, "%t", "Blacksmith No Attribs");
			if(IsValidEntity(entity))
				ApplyBuildingCollectCooldown(entity, client, 2.0);
			
			return;
		}

		tinker.Rarity = -1;
		Tinkers.Erase(found);
		PrintToChat(client, "%t", "Removed Tinker Attributes");
		
		OnTinkerAnvilUsed(client, owner, entity, -1, tinker, found);
	}
	else {
		if (Attributes_Get(weapon, Attrib_DisallowTinker, 0.0) != 0.0)
		{
			ClientCommand(client, "playgamesound items/medshotno1.wav");
			SetDefaultHudPosition(client);
			SetGlobalTransTarget(client);
			ShowSyncHudText(client, SyncHud_Notifaction, "%t", "Blacksmith Underleveled");
			
			if (IsValidEntity(entity))
				ApplyBuildingCollectCooldown(entity, client, 2.0);
			
			return;
		}
		
		tinker.Rarity = GetWeaponRarity(weapon, smithLevel);
		
		for(int i; i < sizeof(tinker.Luck); i++)
		{
			tinker.Luck[i] = GetURandomFloat();
		}
		
		int id = Query_Enchantment(weapon);
		if (id < 0) {
			ClientCommand(client, "playgamesound items/medshotno1.wav");
			SetDefaultHudPosition(client);
			SetGlobalTransTarget(client);
			ShowSyncHudText(client, SyncHud_Notifaction, "%t", "Blacksmith Underleveled");
			if (IsValidEntity(entity))
				ApplyBuildingCollectCooldown(entity, client, 2.0);
			return;
		}
		
		OnTinkerAnvilUsed(client, owner, entity, id, tinker, found);
	}
}

static void OnTinkerAnvilUsed(int client, int owner, int anvil, int id, TinkerEnum tinker, int found) {
	if (id >= 0) {
		FormatEx(tinker.Name, sizeof(TinkerEnum::Name), "%s", Query_GetTransList(id));
		
		switch (id) {
			case TinkerEnchant_HastyMage:
				TinkerHastyMage(tinker.Rarity, tinker);
			case TinkerEnchant_HeavyMage:
				TinkerHeavyMage(tinker.Rarity, tinker);
			case TinkerEnchant_ConcentratedMagic:
				TinkerConcentrationMage(tinker.Rarity, tinker);
			case TinkerEnchant_TankMage:
				TinkerTankMage(tinker.Rarity, tinker);
			//case TinkerEnchant_FrugalityMage:
			//	TinkerFrugalityMage(tinker.Rarity, tinker);
			//case TinkerEnchant_MageFragility:
			//	TinkerMageFragility(tinker.Rarity, tinker);
			
			case TinkerEnchant_MeleeRapidSwing, TinkerEnchant_HasteNonMage, TinkerEnchant_FT_LooseValve:
				TinkerMeleeRapidSwing(tinker.Rarity, tinker);
			case TinkerEnchant_MeleeHeavySwing:
				TinkerMeleeHeavySwing(tinker.Rarity, tinker);
			case TinkerEnchant_MeleeLongSwing:
				TinkerMeleeLongSwing(tinker.Rarity, tinker);
			case TinkerEnchant_MeleeGlassy:
				TinkerMeleeGlassy(tinker.Rarity, tinker);
			
			case TinkerEnchant_FastHeal:
				TinkerMedigun_FastHeal(tinker.Rarity, tinker);
			case TinkerEnchant_Overhealer:
				TinkerMedigun_Overhealer(tinker.Rarity, tinker);
			case TinkerEnchant_Uberer:
				TinkerMedigun_Uberer(tinker.Rarity, tinker);
			case TinkerEnchant_BurstHeal:
				TinkerMedicWeapon_BurstHealMedic(tinker.Rarity, tinker);
			case TinkerEnchant_GlassyMedic:
				TinkerMedicWeapon_GlassyMedic(tinker.Rarity, tinker);
			
			case TinkerEnchant_BuildingExtension:
				TinkerBuilderLongSwing(tinker.Rarity, tinker);
			case TinkerEnchant_RepairMaster:
				TinkerBuilderRepairMaster(tinker.Rarity, tinker);
			
			case TinkerEnchant_SlowHeavyProjectile:
				TinkerRangedSlowHeavyProj(tinker.Rarity, tinker);
			case TinkerEnchant_FastProjectile:
				TinkerRangedFastProj(tinker.Rarity, tinker);
			case TinkerEnchant_IntensiveClip:
				TinkerIntensiveClip(tinker.Rarity, tinker);
			case TinkerEnchant_ConcentratedClip:
				TinkerConcentratedClip(tinker.Rarity, tinker);
			case TinkerEnchant_HeavyTrigger:
				TinkerHeavyTrigger(tinker.Rarity, tinker);
			case TinkerEnchant_SmallerSmarterBullet:
				TinkerSmallerSmarterBullets(tinker.Rarity, tinker);
			case TinkerEnchant_SprayAndPray:
				TinkerSprayAndPray(tinker.Rarity, tinker);
			case TinkerEnchant_ConcentratedClip_Infinite, TinkerEnchant_FT_HighPressureInjectionUnit:
				TinkerConcentratedClipInfinite(tinker.Rarity, tinker);
			
			case TinkerEnchant_MS_Sharpness:
				Tinker_MS_Sharpness(tinker.Rarity, tinker);
			case TinkerEnchant_MS_Smite:
				Tinker_MS_Smite(tinker.Rarity, tinker);
			case TinkerEnchant_MS_SweepingEdge:
				Tinker_MS_SweepingEdge(tinker.Rarity, tinker);
			case TinkerEnchant_MS_QuickCharge:
				Tinker_MS_QuickCharge(tinker.Rarity, tinker);
			case TinkerEnchant_MS_BaneOfArthropods:
				Tinker_MS_BaneofArthropods(tinker.Rarity, tinker);
			case TinkerEnchant_MS_FireAspect:
				Tinker_MS_FireAspect(tinker.Rarity, tinker);
			case TinkerEnchant_MS_CurseOfGlassy:
				Tinker_MS_CurseofGlassy(tinker.Rarity, tinker);
			
			case TinkerEnchant_SR_ExplosiveHeadshot:
				Tinker_SR_ExplosiveHeadshot(tinker.Rarity, tinker);
			case TinkerEnchant_SR_KillerFocus:
				Tinker_SR_KillerFocus(tinker.Rarity, tinker);
			case TinkerEnchant_SR_SuperCoolingChamber:
				Tinker_SR_SuperCoolingChamber(tinker.Rarity, tinker);
			case TinkerEnchant_SR_DepletedUranium:
				Tinker_SR_DepletedUranium(tinker.Rarity, tinker);
			case TinkerEnchant_SR_HighSpeedFeedMechanism:
				Tinker_SR_HighSpeedFeedMechanism(tinker.Rarity, tinker);
			case TinkerEnchant_SR_HollowPointBullets:
				Tinker_SR_HollowPointBullets(tinker.Rarity, tinker);
			
			case TinkerEnchant_FT_FaceMelter:
				Tinker_FT_FaceMelter(tinker.Rarity, tinker);
			case TinkerEnchant_FT_StickyCompound:
				Tinker_FT_StickyCompound(tinker.Rarity, tinker);
			
			case TinkerEnchant_AcidRain_HeavyStorm:
				Tinker_AcidRain_HeavyStorm(tinker.Rarity, tinker);
			case TinkerEnchant_AcidRain_Pollution:
				Tinker_AcidRain_Pollution(tinker.Rarity, tinker);
				
			case TinkerEnchant_CC_QuickFix:
				Tinker_CC_QuickFix(tinker.Rarity, tinker);
			case TinkerEnchant_CC_SpeedTrigger:
				Tinker_CC_SpeedTrigger(tinker.Rarity, tinker);
			case TinkerEnchant_CC_LightWeight:
				Tinker_CC_LightWeight(tinker.Rarity, tinker);
			case TinkerEnchant_CC_MedicBag:
				Tinker_CC_MedicBag(tinker.Rarity, tinker);

			case TinkerEnchant_HH_RescueRanger:
				Tinker_HH_RescueRanger(tinker.Rarity, tinker);
			case TinkerEnchant_HH_FastProjectile:
				Tinker_HH_FastProjectile(tinker.Rarity, tinker);
			case TinkerEnchant_HH_SlowHeavyProjectile:
				Tinker_HH_SlowHeavyProjectile(tinker.Rarity, tinker);
			case TinkerEnchant_HH_SuperCharger:
				Tinker_HH_SuperCharger(tinker.Rarity, tinker);
			case TinkerEnchant_HH_HighCapacitor:
				Tinker_HH_HighCapacitor(tinker.Rarity, tinker);
			case TinkerEnchant_HH_UberBalancer:
				Tinker_HH_UberBalancer(tinker.Rarity, tinker);

			case TinkerEnchant_UberSaw_Stunner:
				Tinker_UberSaw_Stunner(tinker.Rarity, tinker);
			case TinkerEnchant_UberSaw_FEInverter:
				Tinker_UberSaw_FEInverter(tinker.Rarity, tinker);
			case TinkerEnchant_UberSaw_LongMelee:
				Tinker_UberSaw_LongMelee(tinker.Rarity, tinker);
			case TinkerEnchant_UberSaw_HeavySmash:
				Tinker_UberSaw_HeavySmash(tinker.Rarity, tinker);
			case TinkerEnchant_UberSaw_GlassySaw:
				Tinker_UberSaw_GlassySaw(tinker.Rarity, tinker);

			case TinkerEnchant_MediKit_BurstHeal:
				TinkerMediKit_BurstHeal(tinker.Rarity, tinker);
			case TinkerEnchant_MediKit_ReserveMedicalSupplies:
				TinkerMediKit_ReserveMedicalSupplies(tinker.Rarity, tinker);
			case TinkerEnchant_MediKit_GlassyKit:
				TinkerMediKit_GlassyKit(tinker.Rarity, tinker);
				
			case TinkerEnchant_RustyRifle_ExplosiveHeadshot:
				Tinker_RustyRifle_ExplosiveHeadshot(tinker.Rarity, tinker);
			case TinkerEnchant_RustyRifle_DepletedUranium:
				Tinker_RustyRifle_DepletedUranium(tinker.Rarity, tinker);
			case TinkerEnchant_RustyRifle_HighSpeedFeedMechanism:
				Tinker_RustyRifle_HighSpeedFeedMechanism(tinker.Rarity, tinker);
			case TinkerEnchant_RustyRifle_HollowPointBullets:
				Tinker_RustyRifle_HollowPointBullets(tinker.Rarity, tinker);
			case TinkerEnchant_RustyRifle_BigShot:
				Tinker_RustyRifle_BigShot(tinker.Rarity, tinker);
		}
		
		SetGlobalTransTarget(client);
		
		char buffer[PLATFORM_MAX_PATH];
		FormatEx(buffer, sizeof(buffer), "%s", tinker.Name);
		if (TranslationPhraseExists(buffer))
			CPrintToChat(client, "{yellow}%t (Tier %d)", buffer, tinker.Rarity + 1);
		else {
			CPrintToChat(client, "{yellow}%s (Tier %d)", buffer, tinker.Rarity + 1);
			CPrintToChat(client, "{crimson}[Dev Warning] Translation not found");
		}
		
		for (int i; i < sizeof(tinker.Attrib); i++) {
			if (!tinker.Attrib[i])
				break;
			
			Blacksmith_PrintAttribValue(client, tinker.Attrib[i], tinker.Value[i], tinker.Luck[i], tinker.Addition[i], tinker.CustomMode[i]);
		}
		
		if (found == -1) {
			if(!Tinkers)
				Tinkers = new ArrayList(sizeof(TinkerEnum));
			
			Tinkers.PushArray(tinker);
		}
		else {
			Tinkers.SetArray(found, tinker);
		}
	}
	
	Building_GiveRewardsUse(client, owner, 25, true, 0.6, true);
	Store_ApplyAttribs(client);
	Store_GiveAll(client, GetClientHealth(client));
	
	switch(tinker.Rarity)
	{
		case -1:
		{
			ClientCommand(client, "playgamesound ui/quest_decode.wav");
		}
		case 0:
		{
			ClientCommand(client, "playgamesound ui/quest_status_tick_novice.wav");
		}
		case 1:
		{
			ClientCommand(client, "playgamesound ui/quest_status_tick_advanced.wav");
		}
		case 2:
		{
			ClientCommand(client, "playgamesound ui/quest_status_tick_expert.wav");
		}
	}

	float cooldown = Blacksmith_GetAnvilCooldown(Blacksmith_GetSmithLevel(owner));
	if (client != owner && Store_HasWeaponKit(client))
		cooldown *= 0.5;
	
	if (owner == client)
		cooldown /= 4.0;
	
	if (IsValidEntity(anvil))
		ApplyBuildingCollectCooldown(anvil, client, cooldown);
	
	if (!Rogue_Mode() && owner != client) {
		switch(tinker.Rarity)
		{
			case 0:
			{
				ClientCommand(owner, "playgamesound ui/quest_status_tick_novice_friend.wav");
			}
			case 1:
			{
				ClientCommand(owner, "playgamesound ui/quest_status_tick_advanced_friend.wav");
			}
			default:
			{
				ClientCommand(owner, "playgamesound ui/quest_status_tick_expert_friend.wav");
			}
		}
	}
}

static bool AttribIsInverse(int attrib)
{
	switch(attrib)
	{
		case 5, 6, 96, 97, 205, 206, 252, 343, 412, Attrib_TerrianRes:
			return true;
	}

	return false;
}

void Blacksmith_PrintAttribValue(int client, int attrib, float value, float luck, bool addition = false, int CustomMode = 0)
{
	if(attrib == 264)
	{
		return;
	}
	bool inverse = AttribIsInverse(attrib);

	char buffer[128];
	char TranslationBuffer[128];
	if(addition)
	{
		FormatEx(buffer, sizeof(buffer), "%d ", RoundToCeil(value));
	}
	else if(value < 1.0)
	{
		FormatEx(buffer, sizeof(buffer), "%d％ ", RoundToCeil((1.0 - value) * 100.0));
	}
	else
	{
		FormatEx(buffer, sizeof(buffer), "%d％ ", RoundToCeil((value - 1.0) * 100.0));
	}

	//inverse the inverse!
	bool inverse_color = false;
	if(attrib == 733 || attrib == Attrib_MediBag)
		inverse_color = true;
	if(attrib == 41 && (CustomMode==1 || CustomMode==2)||attrib == 178)
		inverse=true;
	
	float base = addition ? 0.0 : 1.0;
	
	if(attrib == Attrib_ExplosionFalloff)
		inverse_color = value > EXPLOSION_AOE_DAMAGE_FALLOFF ? true : false;
	
	if(((value < base) ^ inverse))
	{
		if(!inverse_color)
		{
			Format(buffer, sizeof(buffer), "{crimson}-%s", buffer);
		}
		else
		{
			Format(buffer, sizeof(buffer), "{green}-%s", buffer);
		}
	}
	else
	{
		if(!inverse_color)
		{
			Format(buffer, sizeof(buffer), "{green}+%s", buffer);
		}
		else
		{
			Format(buffer, sizeof(buffer), "{crimson}+%s", buffer);
		}
	}
	
	SetGlobalTransTarget(client);
	FormatEx(TranslationBuffer, sizeof(TranslationBuffer), "%s", Query_GetTinkerAttrib(attrib, CustomMode));
	if(TranslationPhraseExists(TranslationBuffer))
		Format(TranslationBuffer, sizeof(TranslationBuffer), "%t", TranslationBuffer);
	Format(buffer, sizeof(buffer), "%s %s", buffer, TranslationBuffer);
	
	CPrintToChat(client, "%s {yellow}(%d％)", buffer, RoundToCeil(luck * 100.0));
}

static char[] Query_GetTinkerAttrib(int Attrib, int CustomMode)
{
	char buffer[256];
	switch(Attrib)
	{
		case 1:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_PhysicalDamage");
		case 2:
		{
			if (CustomMode == 3)
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_AcidRain_BleedDamage");
			else
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_BaseDamage");
		}
		case 3, 4:
		{
			if (CustomMode == 1)
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_SweepingEdge_MaxHit");
			else
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_ClipSize");
		}
		case 5, 6:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_FireRate");
		case 7:
		{
			if(CustomMode==1)
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_BaseDamage");
			else
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_HealingRate");
		}
		case 8:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_HealingRate");
		case 10, 9:
		{
			if(CustomMode==1)
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_AddUberCharge_Saw");
			else
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_UberChargeRate");
		}
		case 16:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_HealthOnHit");
		case 26:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_MaxHealth");
		case 41:
		{
			if (CustomMode==1)
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_SweepingEdge_ChargeRate");
			else
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_ChargeRate");
		}
		case 45:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_BulletsPerShot");
		case 54, 107:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_MovementSpeed");
		case 57:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_HealthRegen");
		case 73:
		{
			if(CustomMode==1)
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_StunDuration");
		}
		case 95:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_RepairRate");
		case 96, 97:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_ReloadSpeed");
		case 99, 100:
		{
			if (CustomMode==1)
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_SweepingEdgeRange");
			else
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_BlastRadius");
		}
		case 101, 102:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_ProjectileSpeed");
		case 103, 104:
		{
			if(CustomMode==1)
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_KnockbackBonus");
			else
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_ProjectileRange");
		}
		case 106:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_BulletSpread");
		case 122:
		{
			if (CustomMode == 3)
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_AcidRain_Damage");
		}
		case 149:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_BleedDuration");
		case 178:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_WeaponSwitch");
		case 205:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_RangedResistance");
		case 206:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_MeleeResistance");
		case 252:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_KnockbackResistance");
		case 287:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_SentryDamage");
		case 314:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_UberDuration");
		case 319:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_BuffDuration");
		case 326:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_JumpHeight");
		case 343:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_SentryFiringSpeed");
		case 391:
		{
			if (CustomMode == 1)
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_DeployHealRate");
		}
		case 397:
		{
			if (CustomMode == 1)
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_FireAspect");
		}
		case 401:
		{
			if(CustomMode == 1)
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_EnchantCooldownReduced");
		}
		case 410:
		{
			if(CustomMode == 1)
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_JumpCrit");
			else
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_BaseDamage");
		}
		case 411:
		{
			if (CustomMode == 1)
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_BaneofArthropods");
		}
		case 412:FormatEx(buffer, sizeof(buffer), "TinkerAttrib_Resistance");
		case 425:
		{
			if (CustomMode == 1)
				FormatEx(buffer, sizeof(buffer), "TinkerAttrib_SweepingEdgeDamage");
		}
		
		case 733:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_MagicCost");
		
		case 4001:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_ExtraMeleeRange");
		
		case 4002:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_Overheal");
		
		case Attrib_MaxEnemiesHitExplode:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_MaxEnemiesHitExplode");
		case Attrib_ExplosionFalloff:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_ExplosionFalloff");
		
		case Attrib_TerrianRes:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_TerrianResistance");
		case Attrib_ElementalDef:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_ElementalResistance");
		case Attrib_SlowImmune:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_SlowResistance");
		case Attrib_ObjTerrianAbsorb:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_BuildingTerrianAbsorb");
		
		case Attrib_ReviveSpeedBonus:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_ReviveSpeedBonus");
		case Attrib_SetArchetype:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_WeaponArchetype");
		
		case 4019:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_MaxMana");
		
		case Attrib_ExplosiveHeadshot:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_ExplosiveHeadshot");
		case Attrib_DamageBonusFullCharge:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_FullChargeDamage");
		case 390, Attrib_HeadshotBonus:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_HeadshotDamage");
		
		case 71:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_BurnDamage");
		case 173:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_FlamethrowerAmmoConsumed");
		case Attrib_ArmorOnHit:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_ArmorOnHit");
		case Attrib_FlamethrowerDamageBonus:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_FlamethrowerDamage");
		case Attrib_MediBag:
			FormatEx(buffer, sizeof(buffer), "TinkerAttrib_HPKitCD");
	}
	return buffer;
}

//---------------
// Detailed TinkerEnum
//---------------

static void TinkerMeleeGlassy(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2;
	tinker.Attrib[1] = 205;
	tinker.Attrib[2] = 206;
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float RangedDmgVulLuck = (0.05 * (1.0 + (-1.0*(tinker.Luck[1]))));
	float MeleeDmgVulLuck = (0.05 * (1.0 + (-1.0*(tinker.Luck[2]))));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.1 + DamageLuck;
			tinker.Value[1] = 1.05 + RangedDmgVulLuck;
			tinker.Value[2] = 1.05 + MeleeDmgVulLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.15 + DamageLuck;
			tinker.Value[1] = 1.05 + RangedDmgVulLuck;
			tinker.Value[2] = 1.05 + MeleeDmgVulLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.2 + DamageLuck;
			tinker.Value[1] = 1.05 + RangedDmgVulLuck;
			tinker.Value[2] = 1.05 + MeleeDmgVulLuck;
		}
	}
}

static void TinkerMeleeRapidSwing(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2; //damage
	tinker.Attrib[1] = 6; //attackspeed
	//less damage
	//but faster attackspeed
	//inverts the luck
	float DamageLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[0]))));
	float AttackspeedLuck = (0.1 * (tinker.Luck[1]));
	
	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 0.95 - DamageLuck;
			tinker.Value[1] = 0.9 - AttackspeedLuck;
		}
		case 1:
		{
			tinker.Value[0] = 0.85 - DamageLuck;
			tinker.Value[1] = 0.8 - AttackspeedLuck;
		}
		case 2:
		{
			tinker.Value[0] = 0.8 - DamageLuck;
			tinker.Value[1] = 0.7 - AttackspeedLuck;
		}
	}
}

static void TinkerMeleeHeavySwing(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2; //damage
	tinker.Attrib[1] = 6; //attackspeed
	//less damage
	//but faster attackspeed
	//inverts the luck
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float AttackspeedLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[1]))));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.25 + DamageLuck;
			tinker.Value[1] = 1.15 + AttackspeedLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.3 + DamageLuck;
			tinker.Value[1] = 1.2 + AttackspeedLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.4 + DamageLuck;
			tinker.Value[1] = 1.25 + AttackspeedLuck;
		}
	}
}

static void TinkerMeleeLongSwing(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2; //damage
	tinker.Attrib[1] = 6; //attackspeed
	tinker.Attrib[2] = 4001; //ExtraMeleeRange
	
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float AttackspeedLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[1]))));
	float ExtraRangeLuck = (0.1 * (tinker.Luck[2]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.10 + DamageLuck;
			tinker.Value[1] = 1.15 + AttackspeedLuck;
			tinker.Value[2] = 1.15 + ExtraRangeLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.15 + DamageLuck;
			tinker.Value[1] = 1.2 + AttackspeedLuck;
			tinker.Value[2] = 1.2 + ExtraRangeLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.20 + DamageLuck;
			tinker.Value[1] = 1.25 + AttackspeedLuck;
			tinker.Value[2] = 1.35 + ExtraRangeLuck;
		}
	}
}

static void TinkerHastyMage(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 6;
	tinker.Attrib[1] = 733;
	float AttackspeedLuck = (0.1 * (tinker.Luck[1]));
	float MageShootExtraCost = (0.15 * (1.0 + (-1.0*(tinker.Luck[1]))));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 0.8 + AttackspeedLuck;
			tinker.Value[1] = 1.25 + MageShootExtraCost;
		}
		case 1:
		{
			tinker.Value[0] = 0.75 + AttackspeedLuck;
			tinker.Value[1] = 1.35 + MageShootExtraCost;
		}
		case 2:
		{
			tinker.Value[0] = 0.7 + AttackspeedLuck;
			tinker.Value[1] = 1.45 + MageShootExtraCost;
		}
	}
}
static void TinkerHeavyMage(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 6;
	tinker.Attrib[1] = 733;
	tinker.Attrib[2] = 410;
	float AttackspeedLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[1]))));
	float MageShootExtraCost = (0.15 * (1.0 + (-1.0*(tinker.Luck[1]))));
	float DamageLuck = (0.1 * (tinker.Luck[2]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.1 + AttackspeedLuck;
			tinker.Value[1] = 1.55 + MageShootExtraCost;
			tinker.Value[2] = 1.25 + DamageLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.15 + AttackspeedLuck;
			tinker.Value[1] = 1.65 + MageShootExtraCost;
			tinker.Value[2] = 1.3 + DamageLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.2 + AttackspeedLuck;
			tinker.Value[1] = 1.75 + MageShootExtraCost;
			tinker.Value[2] = 1.35 + DamageLuck;
		}
	}
}

static void TinkerConcentrationMage(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 103;
	tinker.Attrib[1] = 410;
	float ProjectileSpeed = (0.1 * (tinker.Luck[0]));
	float DamageLuck = (0.1 * (tinker.Luck[1]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 0.4 + ProjectileSpeed;
			tinker.Value[1] = 1.15 + DamageLuck;
		}
		case 1:
		{
			tinker.Value[0] = 0.45 + ProjectileSpeed;
			tinker.Value[1] = 1.2 + DamageLuck;
		}
		case 2:
		{
			tinker.Value[0] = 0.5 + ProjectileSpeed;
			tinker.Value[1] = 1.25 + DamageLuck;
		}
	}
}


static void TinkerTankMage(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 733;
	tinker.Attrib[1] = 410;
	tinker.Attrib[2] = 205;
	tinker.Attrib[3] = 206;
	float MageShotCost = (0.1 * (1.0 + (-1.0*(tinker.Luck[0]))));
	float DamageLuck = (0.1 * (tinker.Luck[1]));
	float RangedDmgLuck = (0.05 * (tinker.Luck[2]));
	float MeleeDmgLuck = (0.05 * (tinker.Luck[3]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.15 + MageShotCost;
			tinker.Value[1] = 0.95 + DamageLuck;
			tinker.Value[2] = 0.95 - RangedDmgLuck;
			tinker.Value[3] = 0.95 - MeleeDmgLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.2 + MageShotCost;
			tinker.Value[1] = 0.93 + DamageLuck;
			tinker.Value[2] = 0.93 - RangedDmgLuck;
			tinker.Value[3] = 0.93 - MeleeDmgLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.25 + MageShotCost;
			tinker.Value[1] = 0.92 + DamageLuck;
			tinker.Value[2] = 0.9 - RangedDmgLuck;
			tinker.Value[3] = 0.9 - MeleeDmgLuck;
		}
	}
}

/*
static void TinkerFrugalityMage(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 6;
	tinker.Attrib[1] = 410;
	tinker.Attrib[2] = 733;
	float AttackspeedLuck = (0.05 * (tinker.Luck[0]));
	float DamageLuck = (0.1 * (tinker.Luck[1]));
	float MageShootDiscount = (0.15 * (1.0 + (-1.0*(tinker.Luck[1]))));
	
	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 0.95 + AttackspeedLuck;
			tinker.Value[1] = 0.95 + DamageLuck;
		}
		case 1:
		{
			tinker.Value[0] = 0.9 + AttackspeedLuck;
			tinker.Value[1] = 0.9 + DamageLuck;
		}
		case 2:
		{
			tinker.Value[0] = 0.8 + AttackspeedLuck;
			tinker.Value[1] = 0.85 + DamageLuck;
		}
	}
}
*/

/**
 * Thinking about multiple mage weapon have this upgrades..
 */
/*
static void TinkerMageFragility(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2;
	tinker.Attrib[1] = 405;
	tinker.Attrib[2] = 5005;
	float DamageLuck = (0.05 * tinker.Luck[0]);
	float MaxManaLuck = (0.05 * tinker.Luck[1]);
	float MaxHealthLuck = (0.05 * (1.0 - tinker.Luck[2]));
	
	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.05 + DamageLuck;
			tinker.Value[1] = 1.05 + MaxManaLuck;
			tinker.Value[2] = 0.9 - MaxHealthLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.1 + DamageLuck;
			tinker.Value[1] = 1.1 + MaxManaLuck;
			tinker.Value[2] = 0.8 - MaxHealthLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.15 + DamageLuck;
			tinker.Value[1] = 1.15 + MaxManaLuck;
			tinker.Value[2] = 0.75 - MaxHealthLuck;
		}
	}
}
*/

static void TinkerMedigun_FastHeal(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 8; //more heal rate
	tinker.Attrib[1] = 9; //Less uber rate
	tinker.Attrib[2] = 4002; //Less Overheal
	float MoreHealRateLuck = (0.1 * (tinker.Luck[0]));
	float LessUberRateLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[1]))));
	float LessOverhealRateLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[2]))));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.15 + MoreHealRateLuck;
			tinker.Value[1] = 0.95 - LessUberRateLuck;
			tinker.Value[2] = 0.96 - LessOverhealRateLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.25 + MoreHealRateLuck;
			tinker.Value[1] = 0.92 - LessUberRateLuck;
			tinker.Value[2] = 0.95 - LessOverhealRateLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.35 + MoreHealRateLuck;
			tinker.Value[1] = 0.88 - LessUberRateLuck;
			tinker.Value[2] = 0.9 - LessOverhealRateLuck;
		}
	}
}
static void TinkerMedigun_Overhealer(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 8;
	tinker.Attrib[1] = 4002; 
	float LessHealRateLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[0]))));
	float MoreOverhealLuck = (0.1 * (tinker.Luck[1]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.05 - LessHealRateLuck;
			tinker.Value[1] = 1.1 + MoreOverhealLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.0 - LessHealRateLuck;
			tinker.Value[1] = 1.15 + MoreOverhealLuck;
		}
		case 2:
		{
			tinker.Value[0] = 0.95 - LessHealRateLuck;
			tinker.Value[1] = 1.20 + MoreOverhealLuck;
		}
	}
}


static void TinkerMedigun_Uberer(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 8;
	tinker.Attrib[1] = 9;
	float LessHealRate = (0.1 * (1.0 + (-1.0*(tinker.Luck[0]))));
	float MoreUberRate = (0.1 * (tinker.Luck[1]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 0.9 - LessHealRate;
			tinker.Value[1] = 1.1 + MoreUberRate;
		}
		case 1:
		{
			tinker.Value[0] = 0.85 - LessHealRate;
			tinker.Value[1] = 1.15 + MoreUberRate;
		}
		case 2:
		{
			tinker.Value[0] = 0.8 - LessHealRate;
			tinker.Value[1] = 1.25 + MoreUberRate;
		}
	}
}


static void TinkerMedicWeapon_GlassyMedic(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 8; //more heal rate
	tinker.Attrib[1] = 6; 
	tinker.Attrib[2] = 205;
	tinker.Attrib[3] = 206;
	float HealRateLuck = (0.1 * (tinker.Luck[0]));
	float AttackRateLuck = (0.1 * (tinker.Luck[1]));
	float RangedDmgVulLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[2]))));
	float MeleeDmgVulLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[3]))));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.05 + HealRateLuck;
			tinker.Value[1] = 0.9 - AttackRateLuck;
			tinker.Value[2] = 1.05 + RangedDmgVulLuck;
			tinker.Value[3] = 1.05 + MeleeDmgVulLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.1 + HealRateLuck;
			tinker.Value[1] = 0.86 - AttackRateLuck;
			tinker.Value[2] = 1.075 + RangedDmgVulLuck;
			tinker.Value[3] = 1.075 + MeleeDmgVulLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.15 + HealRateLuck;
			tinker.Value[1] = 0.84 - AttackRateLuck;
			tinker.Value[2] = 1.10 + RangedDmgVulLuck;
			tinker.Value[3] = 1.10 + MeleeDmgVulLuck;
		}
	}
}

static void TinkerMedicWeapon_BurstHealMedic(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 8; //more heal rate
	tinker.Attrib[1] = 6; 
	tinker.Attrib[2] = 97; 
	float HealRateLuck = (0.2 * (tinker.Luck[0]));
	float AttackRateLuck = (0.12 * (tinker.Luck[1]));
	float ReloadRateLuck = (0.12 * (tinker.Luck[2]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.75 + HealRateLuck;
			tinker.Value[1] = 1.6 + AttackRateLuck;
			tinker.Value[2] = 1.6 + ReloadRateLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.9 + HealRateLuck;
			tinker.Value[1] = 1.75 + AttackRateLuck;
			tinker.Value[2] = 1.75 + ReloadRateLuck;
		}
		case 2:
		{
			tinker.Value[0] = 2.1 + HealRateLuck;
			tinker.Value[1] = 1.85 + AttackRateLuck;
			tinker.Value[2] = 1.85 + ReloadRateLuck;
		}
	}
}

static void TinkerBuilderLongSwing(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 6; //attackspeed
	tinker.Attrib[1] = 264; //ExtraMeleeRange
	tinker.Attrib[2] = 4001; //ExtraMeleeRange
	
	float AttackspeedLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[0]))));
	float ExtraRangeLuck = (0.1 * (tinker.Luck[1]));

	tinker.Luck[2] = tinker.Luck[1];

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.25 + AttackspeedLuck;
			tinker.Value[1] = 1.5 + ExtraRangeLuck;
			tinker.Value[2] = 1.5 + ExtraRangeLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.35 + AttackspeedLuck;
			tinker.Value[1] = 1.5 + ExtraRangeLuck;
			tinker.Value[2] = 1.75 + ExtraRangeLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.4 + AttackspeedLuck;
			tinker.Value[1] = 1.5 + ExtraRangeLuck;
			tinker.Value[2] = 2.0 + ExtraRangeLuck;
		}
	}
}

static void TinkerBuilderRepairMaster(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 95; //RepairRate
	tinker.Attrib[1] = 107; //movementspeed
	
	float RepairRate = (0.1 * (tinker.Luck[0]));
	float MovementSpeed = (0.05 * (1.0 + (-1.0*(tinker.Luck[1]))));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.25 + RepairRate;
			tinker.Value[1] = 0.98 - MovementSpeed;
		}
		case 1:
		{
			tinker.Value[0] = 1.3 + RepairRate;
			tinker.Value[1] = 0.98 - MovementSpeed;
		}
		case 2:
		{
			tinker.Value[0] = 1.4 + RepairRate;
			tinker.Value[1] = 0.98 - MovementSpeed;
		}
	}
}

static void TinkerRangedSlowHeavyProj(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2; //damage
	tinker.Attrib[1] = 103; //ProjectileSpeed
	tinker.Attrib[2] = 6; //attackspeed
	
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float ProjectileSpeedLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[1]))));
	float AttackspeedLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[2]))));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.15 + DamageLuck;
			tinker.Value[1] = 0.7 - ProjectileSpeedLuck;
			tinker.Value[2] = 1.05 + AttackspeedLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.20 + DamageLuck;
			tinker.Value[1] = 0.65 - ProjectileSpeedLuck;
			tinker.Value[2] = 1.1 + AttackspeedLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.3 + DamageLuck;
			tinker.Value[1] = 0.6 - ProjectileSpeedLuck;
			tinker.Value[2] = 1.12 + AttackspeedLuck;
		}
	}
}

static void TinkerRangedFastProj(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2; //damage
	tinker.Attrib[1] = 103; //ProjectileSpeed
	tinker.Attrib[2] = 6; //attackspeed
	
	float DamageLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[0]))));
	float ProjectileSpeedLuck = (0.1 * (tinker.Luck[1]));
	float AttackspeedLuck = (0.1 * (tinker.Luck[2]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 0.9 - DamageLuck;
			tinker.Value[1] = 1.35 + ProjectileSpeedLuck;
			tinker.Value[2] = 0.95 - AttackspeedLuck;
		}
		case 1:
		{
			tinker.Value[0] = 0.9 - DamageLuck;
			tinker.Value[1] = 1.5 + ProjectileSpeedLuck;
			tinker.Value[2] = 0.93 - AttackspeedLuck;
		}
		case 2:
		{
			tinker.Value[0] = 0.85 - DamageLuck;
			tinker.Value[1] = 1.65 + ProjectileSpeedLuck;
			tinker.Value[2] = 0.9 - AttackspeedLuck;
		}
	}
}


static void TinkerIntensiveClip(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 6; //attackspeed
	tinker.Attrib[1] = 4; //Clipsize
	tinker.Attrib[2] = 97; //ReloadSpeed
	
	float AttackSpeedLuck = (0.07 * (tinker.Luck[0]));
	float ClipSizeLuck = (0.15 * (tinker.Luck[1]));
	float ReloadSpeedLuck = (0.15 * (1.0 + (-1.0*(tinker.Luck[2]))));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 0.95 - AttackSpeedLuck;
			tinker.Value[1] = 1.5 + ClipSizeLuck;
			tinker.Value[2] = 1.7 + ReloadSpeedLuck;
		}
		case 1:
		{
			tinker.Value[0] = 0.93 - AttackSpeedLuck;
			tinker.Value[1] = 1.65 + ClipSizeLuck;
			tinker.Value[2] = 1.8 + ReloadSpeedLuck;
		}
		case 2:
		{
			tinker.Value[0] = 0.92 - AttackSpeedLuck;
			tinker.Value[1] = 1.75 + ClipSizeLuck;
			tinker.Value[2] = 1.9 + ReloadSpeedLuck;
		}
	}
}

static void TinkerConcentratedClip(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2; //Damage
	tinker.Attrib[1] = 97; //ReloadSpeed
	
	float ExtraDamage = (0.1 * (tinker.Luck[0]));
	float ReloadSpeedLuck = (0.2 * (1.0 + (-1.0*(tinker.Luck[1]))));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.15 + ExtraDamage;
			tinker.Value[1] = 1.35 + ReloadSpeedLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.2 + ExtraDamage;
			tinker.Value[1] = 1.4 + ReloadSpeedLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.25 + ExtraDamage;
			tinker.Value[1] = 1.5 + ReloadSpeedLuck;
		}
	}
}

static void TinkerConcentratedClipInfinite(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2; //Damage
	tinker.Attrib[1] = 6; //attackspeed
	
	float ExtraDamage = (0.1 * (tinker.Luck[0]));
	float AttackspeedLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[1]))));
	
	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.2 + ExtraDamage;
			tinker.Value[1] = 1.1 + AttackspeedLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.25 + ExtraDamage;
			tinker.Value[1] = 1.15 + AttackspeedLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.3 + ExtraDamage;
			tinker.Value[1] = 1.2 + AttackspeedLuck;
		}
	}
}

static void TinkerHeavyTrigger(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2; //Damage
	tinker.Attrib[1] = 6; //attackspeed
	tinker.Attrib[2] = 97; //Reload speed
	
	float ExtraDamage = (0.1 * (tinker.Luck[0]));
	float attackspeedSpeedLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[1]))));
	float reloadSpeedLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[2]))));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.2 + ExtraDamage;
			tinker.Value[1] = 1.1 + attackspeedSpeedLuck;
			tinker.Value[2] = 1.1 + reloadSpeedLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.25 + ExtraDamage;
			tinker.Value[1] = 1.15 + attackspeedSpeedLuck;
			tinker.Value[2] = 1.15 + reloadSpeedLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.3 + ExtraDamage;
			tinker.Value[1] = 1.2 + attackspeedSpeedLuck;
			tinker.Value[2] = 1.2 + reloadSpeedLuck;
		}
	}
}

static void TinkerSprayAndPray(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 45; //BulletsPetShot
	tinker.Attrib[1] = 2; //damage
	
	float BulletPetShotBonus = (0.1 * (tinker.Luck[0]));
	float AccuracySuffering = (0.1 * (1.0 + (-1.0*(tinker.Luck[1]))));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.35 + BulletPetShotBonus;
			tinker.Value[1] = 0.85 - AccuracySuffering;
		}
		case 1:
		{
			tinker.Value[0] = 1.4 + BulletPetShotBonus;
			tinker.Value[1] = 0.83 - AccuracySuffering;
		}
		case 2:
		{
			tinker.Value[0] = 1.45 + BulletPetShotBonus;
			tinker.Value[1] = 0.8 - AccuracySuffering;
		}
	}
}

static void TinkerSmallerSmarterBullets(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2; //Less Damage
	tinker.Attrib[1] = 6; //Faster Shooting
	tinker.Attrib[2] = 97; //faster Reload
	
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float AttackSpeedLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[1]))));
	float FasterReloadLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[2]))));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 0.85 + DamageLuck;
			tinker.Value[1] = 0.8 + AttackSpeedLuck;
			tinker.Value[2] = 0.8 + FasterReloadLuck;
		}
		case 1:
		{
			tinker.Value[0] = 0.8 + DamageLuck;
			tinker.Value[1] = 0.7 + AttackSpeedLuck;
			tinker.Value[2] = 0.7 + FasterReloadLuck;
		}
		case 2:
		{
			tinker.Value[0] = 0.7 + DamageLuck;
			tinker.Value[1] = 0.6 + AttackSpeedLuck;
			tinker.Value[2] = 0.6 + FasterReloadLuck;
		}
	}
}

static void Tinker_MS_Sharpness(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2;
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	
	switch(rarity)
	{
		case 0:tinker.Value[0] = 1.1 + DamageLuck;
		case 1:tinker.Value[0] = 1.15 + DamageLuck;
		case 2:tinker.Value[0] = 1.2 + DamageLuck;
		case 3:tinker.Value[0] = 1.25 + DamageLuck;
		case 4:tinker.Value[0] = 1.32 + DamageLuck;
	}
}

static void Tinker_MS_Smite(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2;
	tinker.Attrib[1] = 410;
	tinker.Attrib[2] = 41;
	tinker.CustomMode[1]=1;
	tinker.CustomMode[2]=1;
	float DamageLuck = (0.01 * (tinker.Luck[0]));
	float CritLuck = (0.025 * (tinker.Luck[1]));
	float ChargeRate = (0.1 * (tinker.Luck[2]));
	
	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 1.1 + DamageLuck;
			tinker.Value[1] = 1.2 + CritLuck;
			tinker.Value[2] = 2.0 + ChargeRate;
		}
		case 1:{
			tinker.Value[0] = 1.12 + DamageLuck;
			tinker.Value[1] = 1.26 + CritLuck;
			tinker.Value[2] = 1.75 + ChargeRate;
		}
		case 2:{
			tinker.Value[0] = 1.15 + DamageLuck;
			tinker.Value[1] = 1.31 + CritLuck;
			tinker.Value[2] = 1.5 + ChargeRate;
		}
		case 3:{
			tinker.Value[0] = 1.2 + DamageLuck;
			tinker.Value[1] = 1.35 + CritLuck;
			tinker.Value[2] = 1.25 + ChargeRate;
		}
		case 4:{
			tinker.Value[0] = 1.35 + DamageLuck;
			tinker.Value[1] = 1.43 + CritLuck;
			tinker.Value[2] = 1.1 + ChargeRate;
		}
	}
}

static void Tinker_MS_SweepingEdge(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 99;
	tinker.Attrib[1] = 4;
	tinker.Attrib[2] = 425;
	tinker.CustomMode[0]=1;
	tinker.CustomMode[1]=1;
	tinker.CustomMode[2]=1;
	tinker.Addition[1]=true;
	float RangeLuck = (0.1 * (tinker.Luck[0]));
	float MaxTargetLuck = (0.5 * (tinker.Luck[1]));
	float DamageLuck = (0.1 * (tinker.Luck[2]));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 1.25 + RangeLuck;
			tinker.Value[1] = 1.0 + MaxTargetLuck;
			tinker.Value[2] = 1.05 + DamageLuck;
		}
		case 1:{
			tinker.Value[0] = 1.5 + RangeLuck;
			tinker.Value[1] = 2.0 + MaxTargetLuck;
			tinker.Value[2] = 1.1 + DamageLuck;
		}
		case 2:{
			tinker.Value[0] = 1.75 + RangeLuck;
			tinker.Value[1] = 3.0 + MaxTargetLuck;
			tinker.Value[2] = 1.2 + DamageLuck;
		}
		case 3:{
			tinker.Value[0] = 2.0 + RangeLuck;
			tinker.Value[1] = 4.0 + MaxTargetLuck;
			tinker.Value[2] = 1.25 + DamageLuck;
		}
		case 4:{
			tinker.Value[0] = 2.5 + RangeLuck;
			tinker.Value[1] = 4.5 + MaxTargetLuck;
			tinker.Value[2] = 1.3 + DamageLuck;
		}
	}
}

static void Tinker_MS_QuickCharge(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 41;
	tinker.Attrib[1] = 6;
	tinker.Attrib[2] = 425;
	tinker.CustomMode[0]=1;
	tinker.CustomMode[2]=1;
	float ChargeRate = (0.01 * (1.0 + (-1.0*(tinker.Luck[0]))));
	float AttackSpeedLuck = (0.1 * (tinker.Luck[1]));
	float DamageLuck = (0.1 * (tinker.Luck[2]));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 0.9 + ChargeRate;
			tinker.Value[1] = 0.9 - AttackSpeedLuck;
			tinker.Value[2] = 0.7 + DamageLuck;
		}
		case 1:{
			tinker.Value[0] = 0.87 + ChargeRate;
			tinker.Value[1] = 0.87 - AttackSpeedLuck;
			tinker.Value[2] = 0.72 + DamageLuck;
		}
		case 2:{
			tinker.Value[0] = 0.8 + ChargeRate;
			tinker.Value[1] = 0.85 - AttackSpeedLuck;
			tinker.Value[2] = 0.75 + DamageLuck;
		}
		case 3:{
			tinker.Value[0] = 0.65 + ChargeRate;
			tinker.Value[1] = 0.8 - AttackSpeedLuck;
			tinker.Value[2] = 0.77 + DamageLuck;
		}
		case 4:{
			tinker.Value[0] = 0.5 + ChargeRate;
			tinker.Value[1] = 0.75 - AttackSpeedLuck;
			tinker.Value[2] = 0.8 + DamageLuck;
		}
	}
}

static void Tinker_MS_BaneofArthropods(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2;
	tinker.Attrib[1] = 411;
	tinker.Addition[1]=true;
	tinker.CustomMode[1]=1;
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float SilencedLuck = (0.5 * (tinker.Luck[1]));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 0.65 + DamageLuck;
			tinker.Value[1] = 1.0 + SilencedLuck;
		}
		case 1:{
			tinker.Value[0] = 0.7 + DamageLuck;
			tinker.Value[1] = 1.5 + SilencedLuck;
		}
		case 2:{
			tinker.Value[0] = 0.72 + DamageLuck;
			tinker.Value[1] = 2.0 + SilencedLuck;
		}
		case 3:{
			tinker.Value[0] = 0.75 + DamageLuck;
			tinker.Value[1] = 3.0 + SilencedLuck;
		}
		case 4:{
			tinker.Value[0] = 0.79 + DamageLuck;
			tinker.Value[1] = 4.0 + SilencedLuck;
		}
	}
}

static void Tinker_MS_FireAspect(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2;
	tinker.Attrib[1] = 397;
	tinker.Addition[1]=true;
	tinker.CustomMode[1]=1;
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float FireLuck = (0.5 * (tinker.Luck[1]));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 0.62 + DamageLuck;
			tinker.Value[1] = 1.0 + FireLuck;
		}
		case 1:{
			tinker.Value[0] = 0.66 + DamageLuck;
			tinker.Value[1] = 2.0 + FireLuck;
		}
		case 2:{
			tinker.Value[0] = 0.71 + DamageLuck;
			tinker.Value[1] = 3.0 + FireLuck;
		}
		case 3:{
			tinker.Value[0] = 0.73 + DamageLuck;
			tinker.Value[1] = 5.0 + FireLuck;
		}
		case 4:{
			tinker.Value[0] = 0.76 + DamageLuck;
			tinker.Value[1] = 8.0 + FireLuck;
		}
	}
}

static void Tinker_MS_CurseofGlassy(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2;
	tinker.Attrib[1] = 425;
	tinker.Attrib[2] = 205;
	tinker.Attrib[3] = 206;
	tinker.CustomMode[1]=1;
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float SweepingLuck = (0.1 * (tinker.Luck[1]));
	float RangedDmgVulLuck = (0.05 * (1.0 + (-1.0*(tinker.Luck[2]))));
	float MeleeDmgVulLuck = (0.05 * (1.0 + (-1.0*(tinker.Luck[3]))));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 1.1 + DamageLuck;
			tinker.Value[1] = 1.25 + SweepingLuck;
			tinker.Value[2] = 1.05 + RangedDmgVulLuck;
			tinker.Value[3] = 1.05 + MeleeDmgVulLuck;
		}
		case 1:{
			tinker.Value[0] = 1.3 + DamageLuck;
			tinker.Value[1] = 1.3 + SweepingLuck;
			tinker.Value[2] = 1.075 + RangedDmgVulLuck;
			tinker.Value[3] = 1.075 + MeleeDmgVulLuck;
		}
		case 2:{
			tinker.Value[0] = 1.4 + DamageLuck;
			tinker.Value[1] = 1.35 + SweepingLuck;
			tinker.Value[2] = 1.1 + RangedDmgVulLuck;
			tinker.Value[3] = 1.1 + MeleeDmgVulLuck;
		}
		case 3:{
			tinker.Value[0] = 1.5 + DamageLuck;
			tinker.Value[1] = 1.4 + SweepingLuck;
			tinker.Value[2] = 1.25 + RangedDmgVulLuck;
			tinker.Value[3] = 1.25 + MeleeDmgVulLuck;
		}
		case 4:{
			tinker.Value[0] = 1.6 + DamageLuck;
			tinker.Value[1] = 1.45 + SweepingLuck;
			tinker.Value[2] = 1.35 + RangedDmgVulLuck;
			tinker.Value[3] = 1.35 + MeleeDmgVulLuck;
		}
	}
}

static void Tinker_SR_ExplosiveHeadshot(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = Attrib_ExplosiveHeadshot;
	tinker.Attrib[1] = 2;
	tinker.Attrib[2] = 6;
	float EHSLuck = (0.1 * (tinker.Luck[0]));
	float DamageLuck = (0.1 * (tinker.Luck[1]));
	float AttackSpeedLuck = (0.1 * (tinker.Luck[2]));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 1.01 + EHSLuck;
			tinker.Value[1] = 0.6 + DamageLuck;
			tinker.Value[2] = 2.0 - AttackSpeedLuck;
		}
		case 1:{
			tinker.Value[0] = 1.15 + EHSLuck;
			tinker.Value[1] = 0.65 + DamageLuck;
			tinker.Value[2] = 1.75 - AttackSpeedLuck;
		}
		case 2:{
			tinker.Value[0] = 1.2 + EHSLuck;
			tinker.Value[1] = 0.7 + DamageLuck;
			tinker.Value[2] = 1.5 - AttackSpeedLuck;
		}
	}
}
static void Tinker_SR_KillerFocus(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 41;
	tinker.Attrib[1] = 2;
	float ChargeRate = (0.1 * (tinker.Luck[0]));
	float DamageLuck = (0.2 * (tinker.Luck[1]));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 1.2 + ChargeRate;
			tinker.Value[1] = 0.7 + DamageLuck;
		}
		case 1:{
			tinker.Value[0] = 1.3 + ChargeRate;
			tinker.Value[1] = 0.75 + DamageLuck;
		}
		case 2:{
			tinker.Value[0] = 1.4 + ChargeRate;
			tinker.Value[1] = 0.85 + DamageLuck;
		}
	}
}

static void Tinker_SR_SuperCoolingChamber(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = Attrib_DamageBonusFullCharge;
	tinker.Attrib[1] = 6;
	tinker.Attrib[2] = 41;
	float FullChargeDMGLuck = (0.15 * (tinker.Luck[0]));
	float AttackSpeedLuck = (0.1 *(tinker.Luck[1]));
	float ChargeRate = (0.15 *(tinker.Luck[2]));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 1.75 + FullChargeDMGLuck;
			tinker.Value[1] = 1.5 - AttackSpeedLuck;
			tinker.Value[2] = 0.7 - ChargeRate;
		}
		case 1:{
			tinker.Value[0] = 1.85 + FullChargeDMGLuck;
			tinker.Value[1] = 1.6 - AttackSpeedLuck;
			tinker.Value[2] = 0.7 - ChargeRate;
		}
		case 2:{
			tinker.Value[0] = 2.0 + FullChargeDMGLuck;
			tinker.Value[1] = 1.7 - AttackSpeedLuck;
			tinker.Value[2] = 0.7 - ChargeRate;
		}
	}
}

static void Tinker_SR_DepletedUranium(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2;
	tinker.Attrib[1] = 6;
	tinker.Attrib[2] = 41;
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float AttackSpeedLuck = (0.1 * (tinker.Luck[1]));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 1.3 + DamageLuck;
			tinker.Value[1] = 1.35 - AttackSpeedLuck;
			tinker.Value[2] = 0.0;
		}
		case 1:{
			tinker.Value[0] = 1.4 + DamageLuck;
			tinker.Value[1] = 1.45 - AttackSpeedLuck;
			tinker.Value[2] = 0.0;
		}
		case 2:{
			tinker.Value[0] = 1.5 + DamageLuck;
			tinker.Value[1] = 1.55 - AttackSpeedLuck;
			tinker.Value[2] = 0.0;
		}
	}
}

static void Tinker_SR_HighSpeedFeedMechanism(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2;
	tinker.Attrib[1] = 6;
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float AttackSpeedLuck = (0.15 * (tinker.Luck[1]));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 0.85 + DamageLuck;
			tinker.Value[1] = 0.9 - AttackSpeedLuck;
		}
		case 1:{
			tinker.Value[0] = 0.8 + DamageLuck;
			tinker.Value[1] = 0.8 - AttackSpeedLuck;
		}
		case 2:{
			tinker.Value[0] = 0.75 + DamageLuck;
			tinker.Value[1] = 0.7 - AttackSpeedLuck;
		}
	}
}

static void Tinker_SR_HollowPointBullets(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2;
	tinker.Attrib[1] = Attrib_HeadshotBonus;
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float HeadDMGLuck = (0.15 * (tinker.Luck[1]));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 0.75 + DamageLuck;
			tinker.Value[1] = 1.4 + HeadDMGLuck;
		}
		case 1:{
			tinker.Value[0] = 0.7 + DamageLuck;
			tinker.Value[1] = 1.5 + HeadDMGLuck;
		}
		case 2:{
			tinker.Value[0] = 0.675 + DamageLuck;
			tinker.Value[1] = 1.672 + HeadDMGLuck;
		}
	}
}

/**
 * Note: Don't use attribute #2 on flamethrower.
 * It will be increase overall damage include afterburn damage!!!
 */
static void Tinker_FT_FaceMelter(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = Attrib_FlamethrowerDamageBonus;
	tinker.Attrib[1] = 173;
	tinker.Attrib[2] = 71;
	float DamageLuck = (0.25 * (tinker.Luck[0]));
	float AmmoPerSecLuck = (0.15 * (1.0 + (-1.0 * (tinker.Luck[1]))));
	float BurnDamageLuck = (0.15 * (tinker.Luck[2]));
	
	switch (rarity) {
		case 0: {
			tinker.Value[0] = 1.2 + DamageLuck;
			tinker.Value[1] = 1.75 + AmmoPerSecLuck;
			tinker.Value[2] = 0.65 + BurnDamageLuck;
		}
		case 1: {
			tinker.Value[0] = 1.35 + DamageLuck;
			tinker.Value[1] = 2.0 + AmmoPerSecLuck;
			tinker.Value[2] = 0.5 + BurnDamageLuck;
		}
		case 2: {
			tinker.Value[0] = 1.5 + DamageLuck;
			tinker.Value[1] = 2.25 + AmmoPerSecLuck;
			tinker.Value[2] = 0.35 + BurnDamageLuck;
		}
	}
}

static void Tinker_FT_StickyCompound(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 71;
	tinker.Attrib[1] = 4040;
	tinker.Attrib[2] = Attrib_FlamethrowerDamageBonus;
	float BurnDamageLuck = (0.2 * (tinker.Luck[0]));
	float ArmorOnHitLuck = (0.05 * (tinker.Luck[1]));
	float DamageLuck = (0.1 * (tinker.Luck[2]));
	
	switch (rarity) {
		case 0: {
			tinker.Value[0] = 1.6 + BurnDamageLuck;
			tinker.Value[1] = 1.125 + ArmorOnHitLuck;
			tinker.Value[2] = 0.75 + DamageLuck;
		}
		case 1: {
			tinker.Value[0] = 2.2 + BurnDamageLuck;
			tinker.Value[1] = 1.25 + ArmorOnHitLuck;
			tinker.Value[2] = 0.6 + DamageLuck;
		}
		case 2: {
			tinker.Value[0] = 2.8 + BurnDamageLuck;
			tinker.Value[1] = 1.45 + ArmorOnHitLuck;
			tinker.Value[2] = 0.45 + DamageLuck;
		}
	}
}

static void Tinker_AcidRain_HeavyStorm(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 122;
	tinker.Attrib[1] = 4013;
	tinker.Attrib[2] = 2;
	
	tinker.CustomMode[0] = 3;
	tinker.CustomMode[2] = 3;
	
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float FalloffLuck = (0.05 * (tinker.Luck[1]));
	float BleedLuck = (0.1 * (tinker.Luck[2]));
	
	switch (rarity) {
		case 0: {
			tinker.Value[0] = 1.15 + DamageLuck;
			tinker.Value[1] = 0.7 + FalloffLuck;
			tinker.Value[2] = 0.6 + BleedLuck;
		}
		case 1: {
			tinker.Value[0] = 1.25 + DamageLuck;
			tinker.Value[1] = 0.73 + FalloffLuck;
			tinker.Value[2] = 0.45 + BleedLuck;
		}
		case 2: {
			tinker.Value[0] = 1.4 + DamageLuck;
			tinker.Value[1] = 0.75 + FalloffLuck;
			tinker.Value[2] = 0.35 + BleedLuck;
		}
	}
}

static void Tinker_AcidRain_Pollution(int rarity, TinkerEnum tinker)
{	
	tinker.Attrib[0] = 2;
	tinker.Attrib[1] = 4011;
	tinker.Attrib[2] = 122;
	
	tinker.CustomMode[0] = 3;
	tinker.CustomMode[2] = 3;
	
	tinker.Addition[1] = true;
	
	float BleedLuck = (0.5 * (tinker.Luck[0]));
	float TargetLuck = (1.0 * (tinker.Luck[1]));
	float DamageLuck = (0.1 * (tinker.Luck[2]));
	
	switch (rarity) {
		case 0: {
			tinker.Value[0] = 3.0 + BleedLuck;
			tinker.Value[1] = 4.0 + TargetLuck;
			tinker.Value[2] = 0.785 + DamageLuck;
		}
		case 1: {
			tinker.Value[0] = 4.0 + BleedLuck;
			tinker.Value[1] = 5.0 + TargetLuck;
			tinker.Value[2] = 0.725 + DamageLuck;
		}
		case 2: {
			tinker.Value[0] = 5.0 + BleedLuck;
			tinker.Value[1] = 6.0 + TargetLuck;
			tinker.Value[2] = 0.675 + DamageLuck;
		}
	}
}

static void Tinker_CC_QuickFix(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 391; //more heal rate
	tinker.Attrib[1] = 401; //more cooldown reduced
	
	tinker.CustomMode[0] = 1;
	tinker.CustomMode[1] = 1;
	tinker.Addition[1]=true;
	
	float HealRateLuck = (0.2 * (tinker.Luck[0]));
	float CooldownReducedLuck = (1.75 * (tinker.Luck[1]));
	
	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.5 + HealRateLuck;
			tinker.Value[1] = 15.0 - CooldownReducedLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.8 + HealRateLuck;
			tinker.Value[1] = 12.5 - CooldownReducedLuck;
		}
		case 2:
		{
			tinker.Value[0] = 2.0 + HealRateLuck;
			tinker.Value[1] = 10.0 - CooldownReducedLuck;
		}
	}
}

static void Tinker_CC_SpeedTrigger(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 8; //less heal rate
	tinker.Attrib[1] = 6; 
	tinker.Attrib[2] = 97; 
	float HealRateLuck = (0.1 * (tinker.Luck[0]));
	float AttackRateLuck = (0.15 * (tinker.Luck[1]));
	float ReloadRateLuck = (0.15 * (tinker.Luck[2]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 0.5 + HealRateLuck;
			tinker.Value[1] = 0.85 - AttackRateLuck;
			tinker.Value[2] = 0.85 - ReloadRateLuck;
		}
		case 1:
		{
			tinker.Value[0] = 0.6 + HealRateLuck;
			tinker.Value[1] = 0.8 - AttackRateLuck;
			tinker.Value[2] = 0.8 - ReloadRateLuck;
		}
		case 2:
		{
			tinker.Value[0] = 0.7 + HealRateLuck;
			tinker.Value[1] = 0.75 - AttackRateLuck;
			tinker.Value[2] = 0.75 - ReloadRateLuck;
		}
	}
}

static void Tinker_CC_LightWeight(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 178;
	float SwapRateLuck = (0.2 * (tinker.Luck[0]));

	switch(rarity)
	{
		case 0:tinker.Value[0] = 0.9 - SwapRateLuck;
		case 1:tinker.Value[0] = 0.85 - SwapRateLuck;
		case 2:tinker.Value[0] = 0.8 - SwapRateLuck;
	}
}

static void Tinker_CC_MedicBag(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = Attrib_MediBag;
	tinker.CustomMode[0] = 1;
	float CooldownReducedLuck = (0.08 * (tinker.Luck[0]));

	switch(rarity)
	{
		case 0:tinker.Value[0] = 0.9 - CooldownReducedLuck;
		case 1:tinker.Value[0] = 0.85 - CooldownReducedLuck;
		case 2:tinker.Value[0] = 0.8 - CooldownReducedLuck;
	}
}

static void Tinker_HH_RescueRanger(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = Attrib_ReviveSpeedBonus;
	float ReviveSpeedLuck = (0.25 * (tinker.Luck[0]));

	switch(rarity)
	{
		case 0:tinker.Value[0] = 1.0 + ReviveSpeedLuck;
		case 1:tinker.Value[0] = 1.15 + ReviveSpeedLuck;
		case 2:tinker.Value[0] = 1.22 + ReviveSpeedLuck;
	}
}

static void Tinker_HH_FastProjectile(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 8;
	tinker.Attrib[1] = 103;
	tinker.Attrib[2] = 6;
	
	float HealRateLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[0]))));
	float ProjectileSpeedLuck = (0.1 * (tinker.Luck[1]));
	float AttackspeedLuck = (0.125 * (tinker.Luck[2]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 0.9 - HealRateLuck;
			tinker.Value[1] = 1.35 + ProjectileSpeedLuck;
			tinker.Value[2] = 0.95 - AttackspeedLuck;
		}
		case 1:
		{
			tinker.Value[0] = 0.9 - HealRateLuck;
			tinker.Value[1] = 1.5 + ProjectileSpeedLuck;
			tinker.Value[2] = 0.93 - AttackspeedLuck;
		}
		case 2:
		{
			tinker.Value[0] = 0.85 - HealRateLuck;
			tinker.Value[1] = 1.65 + ProjectileSpeedLuck;
			tinker.Value[2] = 0.9 - AttackspeedLuck;
		}
	}
}

static void Tinker_HH_SlowHeavyProjectile(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 8;
	tinker.Attrib[1] = 103;
	
	float HealRateLuck = (0.1 * (tinker.Luck[0]));
	float ProjectileSpeedLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[1]))));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.15 + HealRateLuck;
			tinker.Value[1] = 0.7 - ProjectileSpeedLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.20 + HealRateLuck;
			tinker.Value[1] = 0.65 - ProjectileSpeedLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.35 + HealRateLuck;
			tinker.Value[1] = 0.6 - ProjectileSpeedLuck;
		}
	}
}

static void Tinker_HH_SuperCharger(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 8;
	tinker.Attrib[1] = 9;	
	tinker.Attrib[2] = 314;

	tinker.Addition[2]=true;
	
	float HealRateLuck = (0.1 * (tinker.Luck[0]));
	float UberRateLuck = (0.15 * (tinker.Luck[1]));
	float DurationRateLuck = (1.5 *(tinker.Luck[2]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 0.8 + HealRateLuck;
			tinker.Value[1] = 1.25 + UberRateLuck;
			tinker.Value[2] = -2.0 + DurationRateLuck;
		}
		case 1:
		{
			tinker.Value[0] = 0.85 + HealRateLuck;
			tinker.Value[1] = 1.3 + UberRateLuck;
			tinker.Value[2] = -2.5 + DurationRateLuck;
		}
		case 2:
		{
			tinker.Value[0] = 0.9 + HealRateLuck;
			tinker.Value[1] = 1.35 + UberRateLuck;
			tinker.Value[2] = -3.0 + DurationRateLuck;
		}
	}
}

static void Tinker_HH_HighCapacitor(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 8;
	tinker.Attrib[1] = 9;	
	tinker.Attrib[2] = 314;

	tinker.Addition[2]=true;
	
	float HealRateLuck = (0.1 * (tinker.Luck[0]));
	float UberRateLuck = (0.15 * (tinker.Luck[1]));
	float DurationRateLuck = (1.5 *(tinker.Luck[2]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 0.76 + HealRateLuck;
			tinker.Value[1] = 0.8 + UberRateLuck;
			tinker.Value[2] = 1.0 + DurationRateLuck;
		}
		case 1:
		{
			tinker.Value[0] = 0.8 + HealRateLuck;
			tinker.Value[1] = 0.8 + UberRateLuck;
			tinker.Value[2] = 2.0 + DurationRateLuck;
		}
		case 2:
		{
			tinker.Value[0] = 0.85 + HealRateLuck;
			tinker.Value[1] = 0.66 + UberRateLuck;
			tinker.Value[2] = 3.0 + DurationRateLuck;
		}
	}
}

static void Tinker_HH_UberBalancer(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 8;
	tinker.Attrib[1] = 9;	
	tinker.Attrib[2] = 314;

	tinker.Addition[2]=true;
	
	float HealRateLuck = (0.1 * (tinker.Luck[0]));
	float UberRateLuck = (0.15 * (tinker.Luck[1]));
	float DurationRateLuck = (1.5 *(tinker.Luck[2]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 0.7 + HealRateLuck;
			tinker.Value[1] = 1.0 + UberRateLuck;
			tinker.Value[2] = 0.5 + DurationRateLuck;
		}
		case 1:
		{
			tinker.Value[0] = 0.75 + HealRateLuck;
			tinker.Value[1] = 1.1 + UberRateLuck;
			tinker.Value[2] = 1.0 + DurationRateLuck;
		}
		case 2:
		{
			tinker.Value[0] = 0.8 + HealRateLuck;
			tinker.Value[1] = 1.15 + UberRateLuck;
			tinker.Value[2] = 1.5 + DurationRateLuck;
		}
	}
}

static void Tinker_UberSaw_Stunner(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 73;
	tinker.Attrib[1] = 7;	
	tinker.Attrib[2] = 103;

	tinker.CustomMode[0] = 1;
	tinker.CustomMode[1] = 1;
	tinker.CustomMode[2] = 1;
	
	float StunLuck = (0.1 * (tinker.Luck[0]));
	float DamageLuck = (0.15 * (tinker.Luck[1]));
	float KnockbackLuck = (0.1 *(tinker.Luck[2]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.05 + StunLuck;
			tinker.Value[1] = 0.75 + DamageLuck;
			tinker.Value[2] = 0.5 + KnockbackLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.1 + StunLuck;
			tinker.Value[1] = 0.8 + DamageLuck;
			tinker.Value[2] = 0.65 + KnockbackLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.15 + StunLuck;
			tinker.Value[1] = 0.8 + DamageLuck;
			tinker.Value[2] = 0.7 + KnockbackLuck;
		}
	}
}

static void Tinker_UberSaw_FEInverter(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 41;
	tinker.Attrib[1] = 7;
	tinker.Attrib[2] = 103;

	tinker.CustomMode[1] = 1;
	tinker.CustomMode[2] = 1;
	
	float MeleeChargeLuck = (0.1 * (tinker.Luck[0]));
	float DamageLuck = (0.15 * (tinker.Luck[1]));
	float KnockbackLuck = (0.1 *(tinker.Luck[2]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.1 + MeleeChargeLuck;
			tinker.Value[1] = 0.85 + DamageLuck;
			tinker.Value[2] = 0.7 + KnockbackLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.15 + MeleeChargeLuck;
			tinker.Value[1] = 0.8 + DamageLuck;
			tinker.Value[2] = 0.65 + KnockbackLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.22 + MeleeChargeLuck;
			tinker.Value[1] = 0.75 + DamageLuck;
			tinker.Value[2] = 0.6 + KnockbackLuck;
		}
	}
}

static void Tinker_UberSaw_LongMelee(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 7;
	tinker.Attrib[1] = 41;
	tinker.Attrib[2] = 4001;
	
	tinker.CustomMode[0] = 1;
	tinker.CustomMode[1] = 2;
	
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float MeleeChargeLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[1]))));
	float ExtraRangeLuck = (0.1 * (tinker.Luck[2]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.10 + DamageLuck;
			tinker.Value[1] = 1.15 + MeleeChargeLuck;
			tinker.Value[2] = 1.15 + ExtraRangeLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.15 + DamageLuck;
			tinker.Value[1] = 1.2 + MeleeChargeLuck;
			tinker.Value[2] = 1.2 + ExtraRangeLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.20 + DamageLuck;
			tinker.Value[1] = 1.25 + MeleeChargeLuck;
			tinker.Value[2] = 1.35 + ExtraRangeLuck;
		}
	}
}

static void Tinker_UberSaw_HeavySmash(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 7;
	tinker.Attrib[1] = 41;
	tinker.Attrib[2] = 103;
	
	tinker.CustomMode[0] = 1;
	tinker.CustomMode[1] = 2;
	tinker.CustomMode[2] = 1;
	
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float MeleeChargeLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[1]))));
	float KnockbackLuck = (0.1 *(tinker.Luck[2]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.25 + DamageLuck;
			tinker.Value[1] = 1.15 + MeleeChargeLuck;
			tinker.Value[2] = 1.15 + KnockbackLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.3 + DamageLuck;
			tinker.Value[1] = 1.2 + MeleeChargeLuck;
			tinker.Value[2] = 1.2 + KnockbackLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.4 + DamageLuck;
			tinker.Value[1] = 1.25 + MeleeChargeLuck;
			tinker.Value[2] = 1.25 + KnockbackLuck;
		}
	}
}

static void Tinker_UberSaw_GlassySaw(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 7;
	tinker.Attrib[1] = 6; 
	tinker.Attrib[2] = 205;
	tinker.Attrib[3] = 206;
	
	tinker.CustomMode[0] = 1;
	
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float AttackRateLuck = (0.1 * (tinker.Luck[1]));
	float RangedDmgVulLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[2]))));
	float MeleeDmgVulLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[3]))));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.05 + DamageLuck;
			tinker.Value[1] = 0.9 - AttackRateLuck;
			tinker.Value[2] = 1.05 + RangedDmgVulLuck;
			tinker.Value[3] = 1.05 + MeleeDmgVulLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.1 + DamageLuck;
			tinker.Value[1] = 0.86 - AttackRateLuck;
			tinker.Value[2] = 1.075 + RangedDmgVulLuck;
			tinker.Value[3] = 1.075 + MeleeDmgVulLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.15 + DamageLuck;
			tinker.Value[1] = 0.84 - AttackRateLuck;
			tinker.Value[2] = 1.10 + RangedDmgVulLuck;
			tinker.Value[3] = 1.10 + MeleeDmgVulLuck;
		}
	}
}

static void TinkerMediKit_BurstHeal(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 8;
	tinker.Attrib[1] = 41;
	
	tinker.CustomMode[1] = 2;
	
	tinker.Attrib[2] = 4002;
	float HealRateLuck = (0.2 * (tinker.Luck[0]));
	float CooldownRateLuck = (0.12 * (tinker.Luck[1]));
	float OverhealLuck = (0.1 * (tinker.Luck[2]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.75 + HealRateLuck;
			tinker.Value[1] = 1.75 - CooldownRateLuck;
			tinker.Value[2] = 0.8 + OverhealLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.9 + HealRateLuck;
			tinker.Value[1] = 1.85 - CooldownRateLuck;
			tinker.Value[2] = 0.85 + OverhealLuck;
		}
		case 2:
		{
			tinker.Value[0] = 2.1 + HealRateLuck;
			tinker.Value[1] = 1.95 - CooldownRateLuck;
			tinker.Value[2] = 0.95 + OverhealLuck;
		}
	}
}

static void TinkerMediKit_ReserveMedicalSupplies(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 8;
	tinker.Attrib[1] = 41;
	
	tinker.CustomMode[1]=2;
	
	float HealRateLuck = (0.1 * (tinker.Luck[0]));
	float CooldownRateLuck = (0.1 * (tinker.Luck[1]));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 0.9 + HealRateLuck;
			tinker.Value[1] = 0.9 - CooldownRateLuck;
		}
		case 1:
		{
			tinker.Value[0] = 0.85 + HealRateLuck;
			tinker.Value[1] = 0.85 - CooldownRateLuck;
		}
		case 2:
		{
			tinker.Value[0] = 0.8 + HealRateLuck;
			tinker.Value[1] = 0.8 - CooldownRateLuck;
		}
	}
}

static void TinkerMediKit_GlassyKit(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 8;
	tinker.Attrib[1] = 41;
	tinker.Attrib[2] = 205;
	tinker.Attrib[3] = 206;
	
	tinker.CustomMode[1]=2;

	float HealRateLuck = (0.2 * (tinker.Luck[0]));
	float CooldownRateLuck = (0.15 * (tinker.Luck[1]));
	float RangedDmgVulLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[2]))));
	float MeleeDmgVulLuck = (0.1 * (1.0 + (-1.0*(tinker.Luck[3]))));

	switch(rarity)
	{
		case 0:
		{
			tinker.Value[0] = 1.05 + HealRateLuck;
			tinker.Value[1] = 0.9 - CooldownRateLuck;
			tinker.Value[2] = 1.05 + RangedDmgVulLuck;
			tinker.Value[3] = 1.05 + MeleeDmgVulLuck;
		}
		case 1:
		{
			tinker.Value[0] = 1.1 + HealRateLuck;
			tinker.Value[1] = 0.86 - CooldownRateLuck;
			tinker.Value[2] = 1.075 + RangedDmgVulLuck;
			tinker.Value[3] = 1.075 + MeleeDmgVulLuck;
		}
		case 2:
		{
			tinker.Value[0] = 1.15 + HealRateLuck;
			tinker.Value[1] = 0.84 - CooldownRateLuck;
			tinker.Value[2] = 1.10 + RangedDmgVulLuck;
			tinker.Value[3] = 1.10 + MeleeDmgVulLuck;
		}
	}
}

static void Tinker_RustyRifle_ExplosiveHeadshot(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = Attrib_ExplosiveHeadshot;
	tinker.Attrib[1] = 2;
	tinker.Attrib[2] = 6;
	tinker.Attrib[3] = 97;
	float EHSLuck = (0.1 * (tinker.Luck[0]));
	float DamageLuck = (0.1 * (tinker.Luck[1]));
	float AttackSpeedLuck = (0.1 * (tinker.Luck[2]));
	float ReloadSpeedLuck = (0.1 * (tinker.Luck[3]));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 1.01 + EHSLuck;
			tinker.Value[1] = 0.6 + DamageLuck;
			tinker.Value[2] = 2.0 - AttackSpeedLuck;
			tinker.Value[3] = 2.0 - ReloadSpeedLuck;
		}
		case 1:{
			tinker.Value[0] = 1.15 + EHSLuck;
			tinker.Value[1] = 0.65 + DamageLuck;
			tinker.Value[2] = 1.75 - AttackSpeedLuck;
			tinker.Value[3] = 1.75 - ReloadSpeedLuck;
		}
		case 2:{
			tinker.Value[0] = 1.2 + EHSLuck;
			tinker.Value[1] = 0.7 + DamageLuck;
			tinker.Value[2] = 1.5 - AttackSpeedLuck;
			tinker.Value[3] = 1.5 - ReloadSpeedLuck;
		}
	}
}

static void Tinker_RustyRifle_DepletedUranium(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2;
	tinker.Attrib[1] = 6;
	tinker.Attrib[2] = 97;
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float AttackSpeedLuck = (0.1 * (tinker.Luck[1]));
	float ReloadSpeedLuck = (0.1 * (tinker.Luck[2]));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 1.3 + DamageLuck;
			tinker.Value[1] = 1.35 - AttackSpeedLuck;
			tinker.Value[2] = 1.35 - ReloadSpeedLuck;
		}
		case 1:{
			tinker.Value[0] = 1.4 + DamageLuck;
			tinker.Value[1] = 1.45 - AttackSpeedLuck;
			tinker.Value[2] = 1.45 - ReloadSpeedLuck;
		}
		case 2:{
			tinker.Value[0] = 1.5 + DamageLuck;
			tinker.Value[1] = 1.55 - AttackSpeedLuck;
			tinker.Value[2] = 1.55 - ReloadSpeedLuck;
		}
	}
}

static void Tinker_RustyRifle_HighSpeedFeedMechanism(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2;
	tinker.Attrib[1] = 6;
	tinker.Attrib[2] = 97;
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float AttackSpeedLuck = (0.1 * (tinker.Luck[1]));
	float ReloadSpeedLuck = (0.1 * (tinker.Luck[2]));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 0.85 + DamageLuck;
			tinker.Value[1] = 0.9 - AttackSpeedLuck;
			tinker.Value[2] = 0.9 - ReloadSpeedLuck;
		}
		case 1:{
			tinker.Value[0] = 0.8 + DamageLuck;
			tinker.Value[1] = 0.85 - AttackSpeedLuck;
			tinker.Value[2] = 0.85 - ReloadSpeedLuck;
		}
		case 2:{
			tinker.Value[0] = 0.75 + DamageLuck;
			tinker.Value[1] = 0.8 - AttackSpeedLuck;
			tinker.Value[2] = 0.8 - ReloadSpeedLuck;
		}
	}
}

static void Tinker_RustyRifle_HollowPointBullets(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2;
	tinker.Attrib[1] = Attrib_HeadshotBonus;
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float HeadDMGLuck = (0.15 * (tinker.Luck[1]));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 0.75 + DamageLuck;
			tinker.Value[1] = 1.4 + HeadDMGLuck;
		}
		case 1:{
			tinker.Value[0] = 0.7 + DamageLuck;
			tinker.Value[1] = 1.5 + HeadDMGLuck;
		}
		case 2:{
			tinker.Value[0] = 0.675 + DamageLuck;
			tinker.Value[1] = 1.672 + HeadDMGLuck;
		}
	}
}

static void Tinker_RustyRifle_BigShot(int rarity, TinkerEnum tinker)
{
	tinker.Attrib[0] = 2;
	tinker.Attrib[1] = 41;
	
	tinker.CustomMode[1]=2;
	
	float DamageLuck = (0.1 * (tinker.Luck[0]));
	float CooldownRateLuck = (0.1 * (tinker.Luck[1]));

	switch(rarity)
	{
		case 0:{
			tinker.Value[0] = 0.9 + DamageLuck;
			tinker.Value[1] = 0.9 + CooldownRateLuck;
		}
		case 1:{
			tinker.Value[0] = 0.85 + DamageLuck;
			tinker.Value[1] = 0.85 + CooldownRateLuck;
		}
		case 2:{
			tinker.Value[0] = 0.8 + DamageLuck;
			tinker.Value[1] = 0.8 + CooldownRateLuck;
		}
	}
}