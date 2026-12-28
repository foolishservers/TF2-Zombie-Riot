#pragma semicolon 1
#pragma newdecls required

#define TINKER_LIMIT				4
#define TINKER_ENCHANT_ATTRIB_MAX	6
#define TINKER_MAX_TIERS			8
#define ENCHANT_ROLL_COUNT			4

enum {
	FormatMode_None = 0,
	FormatMode_Percentage,
	FormatMode_Additive,
	FormatMode_Additive_Float,
	FormatMode_Additive_Percentage
};

enum {
	IS_SNIPERRIFLE = 1,
	IS_DMR,
};

enum struct TinkerAttribMeta
{
	char Phrase[128];
	int FormatMode;
	bool InvertSign;
	bool InvertColor;
	bool Hidden;
}

enum struct TinkerEnchantAttribDef
{
	int Attrib;
	char Phrase[128];
	int FormatMode;
	bool InvertSign;
	bool InvertColor;
	bool Hidden;
	bool RequireHas;
	int ShareLuckAttrib;
	int MaxTier;
	float TierMin[TINKER_MAX_TIERS];
	float TierMax[TINKER_MAX_TIERS];
}

enum struct TinkerEnchantDef
{
	char Key[64];
	char Phrase[128];
	ArrayList Attribs;	// ArrayList of TinkerEnchantAttribDef
}

enum struct TinkerGroupEntry
{
	int EnchantId;
	float Weight;
}

enum struct TinkerGroupDef
{
	char Name[64];
	ArrayList Entries;	// ArrayList of TinkerGroupEntry
	float TotalWeight;
}

enum struct TinkerEnum
{
	int AccountId;
	int StoreIndex;
	int EnchantId;
	int Attrib[TINKER_ENCHANT_ATTRIB_MAX];
	int DefSlot[TINKER_ENCHANT_ATTRIB_MAX];
	float Value[TINKER_ENCHANT_ATTRIB_MAX];
	float Luck[TINKER_ENCHANT_ATTRIB_MAX];
	bool FixedValue[TINKER_ENCHANT_ATTRIB_MAX];
	char Name[128];
	int Rarity;
}

// 모루에서 굴린, 아직 적용되지 않은 인챈트 후보. (계정, StoreIndex) 단위로 보관한다.
enum struct EnchantRollEnum
{
	int AccountId;
	int StoreIndex;
	int SmithLevel;
	int Enchant[ENCHANT_ROLL_COUNT];
	int Rarity[ENCHANT_ROLL_COUNT];
}

static StringMap g_TinkerAttribDefaults;
static ArrayList g_TinkerEnchants;
static StringMap g_TinkerEnchantByName;
static ArrayList g_TinkerGroups;
static StringMap g_TinkerGroupByName;
static int g_WeaponEnchantGroup[MAXENTITIES] = {-1, ...};

static ArrayList EnchantRolls;
static ArrayList Tinkers;
static int AnvilClickedOn[MAXPLAYERS];
static int ClickedWithWeapon[MAXPLAYERS];

static void Tinker_ToLower(const char[] input, char[] output, int maxlen)
{
	int i = 0;
	for (; input[i] != '\0' && i < maxlen - 1; i++)
	{
		char c = input[i];
		if (c >= 'A' && c <= 'Z')
			c += ('a' - 'A');
		output[i] = c;
	}
	output[i] = '\0';
}

static int Tinker_ParseAttribKey(const char[] key)
{
	if (!key[0])
		return 0;

	if ((key[0] >= '0' && key[0] <= '9') || key[0] == '-')
		return StringToInt(key);

	if (StrEqual(key, "Attrib_PapNumber", false))					return Attrib_PapNumber;
	if (StrEqual(key, "Attrib_MaxEnemiesHitExplode", false))		return Attrib_MaxEnemiesHitExplode;
	if (StrEqual(key, "Attrib_ExplosionFalloff", false))			return Attrib_ExplosionFalloff;
	if (StrEqual(key, "Attrib_MaxManaAdd", false))					return Attrib_MaxManaAdd;
	if (StrEqual(key, "Attrib_TerrianRes", false))					return Attrib_TerrianRes;
	if (StrEqual(key, "Attrib_ElementalDef", false))				return Attrib_ElementalDef;
	if (StrEqual(key, "Attrib_SlowImmune", false))					return Attrib_SlowImmune;
	if (StrEqual(key, "Attrib_ObjTerrianAbsorb", false))			return Attrib_ObjTerrianAbsorb;
	if (StrEqual(key, "Attrib_SetArchetype", false))				return Attrib_SetArchetype;
	if (StrEqual(key, "Attrib_ArmorOnHit", false))					return Attrib_ArmorOnHit;
	if (StrEqual(key, "Attrib_HeadshotBonus", false))				return Attrib_HeadshotBonus;
	if (StrEqual(key, "Attrib_ReviveSpeedBonus", false))			return Attrib_ReviveSpeedBonus;
	if (StrEqual(key, "Attrib_ExplosiveHeadshot", false))			return Attrib_ExplosiveHeadshot;
	if (StrEqual(key, "Attrib_MaxHealthMulti", false))				return Attrib_MaxHealthMulti;
	if (StrEqual(key, "Attrib_DamageBonusFullCharge", false))		return Attrib_DamageBonusFullCharge;
	if (StrEqual(key, "Attrib_FlamethrowerDamageBonus", false))		return Attrib_FlamethrowerDamageBonus;
	if (StrEqual(key, "Attrib_AddUberChargeOnHeal", false))			return Attrib_AddUberChargeOnHeal;
	if (StrEqual(key, "Attrib_MediBag", false))						return Attrib_MediBag;
	if (StrEqual(key, "Attrib_DummyValue1", false))					return Attrib_DummyValue1;
	if (StrEqual(key, "Attrib_DummyValue2", false))					return Attrib_DummyValue2;
	if (StrEqual(key, "Attrib_DummyValue3", false))					return Attrib_DummyValue3;
	if (StrEqual(key, "Attrib_DummyValue4", false))					return Attrib_DummyValue4;

	return StringToInt(key);
}

static int Tinker_ParseFormatMode(const char[] str, int fallback = FormatMode_Percentage)
{
	if (!str[0])
		return fallback;

	if (StrEqual(str, "percentage", false) || StrEqual(str, "1"))
		return FormatMode_Percentage;
	if (StrEqual(str, "additive", false) || StrEqual(str, "2"))
		return FormatMode_Additive;
	if (StrEqual(str, "additive_float", false) || StrEqual(str, "3"))
		return FormatMode_Additive_Float;
	if (StrEqual(str, "additive_percentage", false) || StrEqual(str, "4"))
		return FormatMode_Additive_Percentage;
	if (StrEqual(str, "none", false) || StrEqual(str, "0"))
		return FormatMode_None;

	return fallback;
}

static bool Tinker_ParseInvertColor(KeyValues kv, bool fallback)
{
	char colorBuf[32];
	kv.GetString("color", colorBuf, sizeof(colorBuf));
	if (colorBuf[0])
	{
		if (StrEqual(colorBuf, "invert", false) || StrEqual(colorBuf, "inverse", false) || StrEqual(colorBuf, "negative", false))
			return true;
		if (StrEqual(colorBuf, "default", false) || StrEqual(colorBuf, "positive", false))
			return false;
	}

	return view_as<bool>(kv.GetNum("invert_color", fallback ? 1 : 0));
}

static void Tinker_SetDefaultMeta(int attrib, const char[] phrase, int formatMode = FormatMode_Percentage, bool invertSign = false, bool invertColor = false, bool hidden = false)
{
	TinkerAttribMeta meta;
	strcopy(meta.Phrase, sizeof(meta.Phrase), phrase);
	meta.FormatMode = formatMode;
	meta.InvertSign = invertSign;
	meta.InvertColor = invertColor;
	meta.Hidden = hidden;

	char key[16];
	IntToString(attrib, key, sizeof(key));
	g_TinkerAttribDefaults.SetArray(key, meta, sizeof(meta));
}

static void Tinker_RegisterBuiltinAttribDefaults()
{
	Tinker_SetDefaultMeta(1, "TinkerAttrib_PhysicalDamage");
	Tinker_SetDefaultMeta(2, "TinkerAttrib_BaseDamage");
	Tinker_SetDefaultMeta(3, "TinkerAttrib_ClipSize");
	Tinker_SetDefaultMeta(4, "TinkerAttrib_ClipSize");
	Tinker_SetDefaultMeta(5, "TinkerAttrib_FireRate", FormatMode_Percentage, true);
	Tinker_SetDefaultMeta(6, "TinkerAttrib_FireRate", FormatMode_Percentage, true);
	Tinker_SetDefaultMeta(7, "TinkerAttrib_HealingRate");
	Tinker_SetDefaultMeta(8, "TinkerAttrib_HealingRate");
	Tinker_SetDefaultMeta(9, "TinkerAttrib_UberChargeRate");
	Tinker_SetDefaultMeta(10, "TinkerAttrib_UberChargeRate");
	Tinker_SetDefaultMeta(16, "TinkerAttrib_HealthOnHit");
	Tinker_SetDefaultMeta(26, "TinkerAttrib_MaxHealth", FormatMode_Additive);
	Tinker_SetDefaultMeta(41, "TinkerAttrib_ChargeRate");
	Tinker_SetDefaultMeta(45, "TinkerAttrib_BulletsPerShot");
	Tinker_SetDefaultMeta(54, "TinkerAttrib_MovementSpeed");
	Tinker_SetDefaultMeta(57, "TinkerAttrib_HealthRegen");
	Tinker_SetDefaultMeta(71, "TinkerAttrib_BurnDamage");
	Tinker_SetDefaultMeta(95, "TinkerAttrib_RepairRate");
	Tinker_SetDefaultMeta(96, "TinkerAttrib_ReloadSpeed", FormatMode_Percentage, true);
	Tinker_SetDefaultMeta(97, "TinkerAttrib_ReloadSpeed", FormatMode_Percentage, true);
	Tinker_SetDefaultMeta(99, "TinkerAttrib_BlastRadius");
	Tinker_SetDefaultMeta(100, "TinkerAttrib_BlastRadius");
	Tinker_SetDefaultMeta(101, "TinkerAttrib_ProjectileSpeed");
	Tinker_SetDefaultMeta(102, "TinkerAttrib_ProjectileSpeed");
	Tinker_SetDefaultMeta(103, "TinkerAttrib_ProjectileRange");
	Tinker_SetDefaultMeta(104, "TinkerAttrib_ProjectileRange");
	Tinker_SetDefaultMeta(106, "TinkerAttrib_BulletSpread");
	Tinker_SetDefaultMeta(107, "TinkerAttrib_MovementSpeed");
	Tinker_SetDefaultMeta(149, "TinkerAttrib_BleedDuration");
	Tinker_SetDefaultMeta(173, "TinkerAttrib_FlamethrowerAmmoConsumed", FormatMode_Percentage, false, true);
	Tinker_SetDefaultMeta(178, "TinkerAttrib_WeaponSwitch", FormatMode_Percentage, true);
	Tinker_SetDefaultMeta(205, "TinkerAttrib_RangedResistance", FormatMode_Percentage, true);
	Tinker_SetDefaultMeta(206, "TinkerAttrib_MeleeResistance", FormatMode_Percentage, true);
	Tinker_SetDefaultMeta(252, "TinkerAttrib_KnockbackResistance", FormatMode_Percentage, true);
	Tinker_SetDefaultMeta(264, "", FormatMode_Percentage, false, false, true);
	Tinker_SetDefaultMeta(287, "TinkerAttrib_SentryDamage");
	Tinker_SetDefaultMeta(314, "TinkerAttrib_UberDuration");
	Tinker_SetDefaultMeta(319, "TinkerAttrib_BuffDuration");
	Tinker_SetDefaultMeta(326, "TinkerAttrib_JumpHeight");
	Tinker_SetDefaultMeta(343, "TinkerAttrib_SentryFiringSpeed", FormatMode_Percentage, true);
	Tinker_SetDefaultMeta(390, "TinkerAttrib_HeadshotDamage");
	Tinker_SetDefaultMeta(410, "TinkerAttrib_BaseDamage");
	Tinker_SetDefaultMeta(412, "TinkerAttrib_Resistance", FormatMode_Percentage, true);
	Tinker_SetDefaultMeta(733, "TinkerAttrib_MagicCost", FormatMode_Percentage, false, true);
	Tinker_SetDefaultMeta(4001, "TinkerAttrib_ExtraMeleeRange");
	Tinker_SetDefaultMeta(4002, "TinkerAttrib_Overheal");
	Tinker_SetDefaultMeta(Attrib_MaxEnemiesHitExplode, "TinkerAttrib_MaxEnemiesHitExplode");
	Tinker_SetDefaultMeta(Attrib_ExplosionFalloff, "TinkerAttrib_ExplosionFalloff");
	Tinker_SetDefaultMeta(Attrib_MaxManaAdd, "TinkerAttrib_MaxMana");
	Tinker_SetDefaultMeta(Attrib_TerrianRes, "TinkerAttrib_TerrianResistance", FormatMode_Percentage, true);
	Tinker_SetDefaultMeta(Attrib_ElementalDef, "TinkerAttrib_ElementalResistance");
	Tinker_SetDefaultMeta(Attrib_SlowImmune, "TinkerAttrib_SlowResistance");
	Tinker_SetDefaultMeta(Attrib_ObjTerrianAbsorb, "TinkerAttrib_BuildingTerrianAbsorb");
	Tinker_SetDefaultMeta(Attrib_SetArchetype, "TinkerAttrib_WeaponArchetype", FormatMode_Additive);
	Tinker_SetDefaultMeta(Attrib_ArmorOnHit, "TinkerAttrib_ArmorOnHit");
	Tinker_SetDefaultMeta(Attrib_HeadshotBonus, "TinkerAttrib_HeadshotDamage");
	Tinker_SetDefaultMeta(Attrib_ReviveSpeedBonus, "TinkerAttrib_ReviveSpeedBonus");
	Tinker_SetDefaultMeta(Attrib_ExplosiveHeadshot, "TinkerAttrib_ExplosiveHeadshot");
	Tinker_SetDefaultMeta(Attrib_DamageBonusFullCharge, "TinkerAttrib_FullChargeDamage");
	Tinker_SetDefaultMeta(Attrib_FlamethrowerDamageBonus, "TinkerAttrib_FlamethrowerDamage");
	Tinker_SetDefaultMeta(Attrib_MediBag, "TinkerAttrib_HPKitCD", FormatMode_Percentage, false, true);
}

static bool Tinker_GetDefaultAttribMeta(int attrib, TinkerAttribMeta meta)
{
	if (g_TinkerAttribDefaults)
	{
		char key[16];
		IntToString(attrib, key, sizeof(key));
		if (g_TinkerAttribDefaults.GetArray(key, meta, sizeof(meta)))
			return true;
	}

	meta.Phrase[0] = '\0';
	meta.FormatMode = FormatMode_Percentage;
	meta.InvertSign = false;
	meta.InvertColor = false;
	meta.Hidden = false;
	return false;
}

static void Tinker_ClearConfigData()
{
	delete g_TinkerAttribDefaults;
	delete g_TinkerEnchantByName;
	delete g_TinkerGroupByName;
	delete EnchantRolls;

	if (g_TinkerEnchants)
	{
		TinkerEnchantDef def;
		int len = g_TinkerEnchants.Length;
		for (int i = 0; i < len; i++)
		{
			g_TinkerEnchants.GetArray(i, def);
			delete def.Attribs;
		}
		delete g_TinkerEnchants;
	}

	if (g_TinkerGroups)
	{
		TinkerGroupDef group;
		int len = g_TinkerGroups.Length;
		for (int i = 0; i < len; i++)
		{
			g_TinkerGroups.GetArray(i, group);
			delete group.Entries;
		}
		delete g_TinkerGroups;
	}
}

static void Tinker_ParseRangeString(const char[] str, float &minVal, float &maxVal)
{
	char parts[2][32];
	int count = ExplodeString(str, ";", parts, sizeof(parts), sizeof(parts[]));
	if (count >= 2)
	{
		TrimString(parts[0]);
		TrimString(parts[1]);
		minVal = StringToFloat(parts[0]);
		maxVal = StringToFloat(parts[1]);
	}
	else
	{
		char trimmed[32];
		strcopy(trimmed, sizeof(trimmed), str);
		TrimString(trimmed);
		minVal = StringToFloat(trimmed);
		maxVal = minVal;
	}
}

static void Tinker_SetGroupEntry(TinkerGroupDef group, int enchantId, float weight)
{
	TinkerGroupEntry entry;
	int len = group.Entries.Length;
	for (int i = 0; i < len; i++)
	{
		group.Entries.GetArray(i, entry);
		if (entry.EnchantId == enchantId)
		{
			if (weight <= 0.0)
			{
				group.Entries.Erase(i);
			}
			else
			{
				entry.Weight = weight;
				group.Entries.SetArray(i, entry);
			}
			return;
		}
	}

	if (weight > 0.0)
	{
		entry.EnchantId = enchantId;
		entry.Weight = weight;
		group.Entries.PushArray(entry);
	}
}

static void Tinker_PopulateGroupFromKv(KeyValues kv, const char[] targetGroupName, TinkerGroupDef group, int depth)
{
	if (depth > 8)
	{
		LogError("[Tinkers] Circular or too deep group inheritance on '%s'", targetGroupName);
		return;
	}

	kv.Rewind();
	if (!kv.JumpToKey("Enchant Group") || !kv.JumpToKey(targetGroupName))
	{
		LogError("[Tinkers] Enchant Group '%s' referenced via inherit was not found", targetGroupName);
		return;
	}

	char inheritBuf[256];
	kv.GetString("inherit", inheritBuf, sizeof(inheritBuf));
	if (inheritBuf[0])
	{
		char parents[8][64];
		int parentCount = ExplodeString(inheritBuf, ";", parents, sizeof(parents), sizeof(parents[]));
		for (int i = 0; i < parentCount; i++)
		{
			TrimString(parents[i]);
			if (parents[i][0])
				Tinker_PopulateGroupFromKv(kv, parents[i], group, depth + 1);
		}

		kv.Rewind();
		if (!kv.JumpToKey("Enchant Group") || !kv.JumpToKey(targetGroupName))
			return;
	}

	if (kv.GotoFirstSubKey(false))
	{
		char entryKey[64], lowerKey[64], weightStr[32];
		do
		{
			kv.GetSectionName(entryKey, sizeof(entryKey));
			if (StrEqual(entryKey, "inherit", false))
				continue;

			Tinker_ToLower(entryKey, lowerKey, sizeof(lowerKey));
			int enchantId = -1;
			if (!g_TinkerEnchantByName.GetValue(lowerKey, enchantId))
			{
				LogError("[Tinkers] Unknown enchant '%s' in Enchant Group '%s'", entryKey, group.Name);
				continue;
			}

			kv.GetString(NULL_STRING, weightStr, sizeof(weightStr));
			TrimString(weightStr);
			float weight = (weightStr[0] == '\0') ? 1.0 : StringToFloat(weightStr);
			Tinker_SetGroupEntry(group, enchantId, weight);
		}
		while (kv.GotoNextKey(false));
	}
}

void Blacksmith_ConfigSetup()
{
	Tinker_ClearConfigData();

	g_TinkerAttribDefaults = new StringMap();
	g_TinkerEnchants = new ArrayList(sizeof(TinkerEnchantDef));
	g_TinkerEnchantByName = new StringMap();
	g_TinkerGroups = new ArrayList(sizeof(TinkerGroupDef));
	g_TinkerGroupByName = new StringMap();

	Tinker_RegisterBuiltinAttribDefaults();

	char path[PLATFORM_MAX_PATH];
	BuildPath(Path_SM, path, sizeof(path), CONFIG_CFG, "tinkers");
	if (!FileExists(path))
	{
		LogError("[Tinkers] Config file not found: %s", path);
		return;
	}

	StringMap sectionCaseMap = Configs_BuildSectionCaseMap(path);
	KeyValues kv = new KeyValues("Tinkers");
	kv.SetEscapeSequences(true);
	if (!kv.ImportFromFile(path))
	{
		LogError("[Tinkers] Failed to parse KeyValues from '%s'", path);
		delete kv;
		delete sectionCaseMap;
		return;
	}

	// 1. Parse "Attributes" defaults
	kv.Rewind();
	if (kv.JumpToKey("Attributes") && kv.GotoFirstSubKey(true))
	{
		char keyBuf[64], fmtBuf[32], numKey[16];
		do
		{
			kv.GetSectionName(keyBuf, sizeof(keyBuf));
			Configs_RestoreSectionCase(sectionCaseMap, keyBuf, sizeof(keyBuf));
			int attrib = Tinker_ParseAttribKey(keyBuf);
			if (attrib == 0)
			{
				LogError("[Tinkers] Invalid attribute key '%s' in Attributes section", keyBuf);
				continue;
			}

			TinkerAttribMeta meta;
			Tinker_GetDefaultAttribMeta(attrib, meta);

			kv.GetString("phrase", meta.Phrase, sizeof(meta.Phrase), meta.Phrase);
			kv.GetString("format", fmtBuf, sizeof(fmtBuf));
			if (!fmtBuf[0])
				kv.GetString("formatmode", fmtBuf, sizeof(fmtBuf));
			meta.FormatMode = Tinker_ParseFormatMode(fmtBuf, meta.FormatMode);
			meta.InvertSign = view_as<bool>(kv.GetNum("invert_sign", meta.InvertSign ? 1 : 0));
			meta.InvertColor = Tinker_ParseInvertColor(kv, meta.InvertColor);
			meta.Hidden = view_as<bool>(kv.GetNum("hidden", meta.Hidden ? 1 : 0));

			IntToString(attrib, numKey, sizeof(numKey));
			g_TinkerAttribDefaults.SetArray(numKey, meta, sizeof(meta));
		}
		while (kv.GotoNextKey(true));
	}

	// 2. Parse "Enchant" definitions
	kv.Rewind();
	if (kv.JumpToKey("Enchant") && kv.GotoFirstSubKey(true))
	{
		char enchantKey[64], lowerEnchantKey[64], attrKey[64], fmtBuf[32], shareBuf[64], tierKey[8], rangeStr[64];
		do
		{
			kv.GetSectionName(enchantKey, sizeof(enchantKey));
			Configs_RestoreSectionCase(sectionCaseMap, enchantKey, sizeof(enchantKey));
			Tinker_ToLower(enchantKey, lowerEnchantKey, sizeof(lowerEnchantKey));

			if (g_TinkerEnchantByName.ContainsKey(lowerEnchantKey))
			{
				LogError("[Tinkers] Duplicate Enchant '%s'", enchantKey);
				continue;
			}

			TinkerEnchantDef def;
			strcopy(def.Key, sizeof(def.Key), enchantKey);
			kv.GetString("phrase", def.Phrase, sizeof(def.Phrase), enchantKey);
			def.Attribs = new ArrayList(sizeof(TinkerEnchantAttribDef));

			if (kv.JumpToKey("attributes"))
			{
				if (kv.GotoFirstSubKey(true))
				{
					do
					{
						kv.GetSectionName(attrKey, sizeof(attrKey));
						Configs_RestoreSectionCase(sectionCaseMap, attrKey, sizeof(attrKey));
						int attrib = Tinker_ParseAttribKey(attrKey);
						if (attrib == 0)
						{
							LogError("[Tinkers] Invalid attribute '%s' in Enchant '%s'", attrKey, enchantKey);
							continue;
						}

						TinkerAttribMeta baseMeta;
						Tinker_GetDefaultAttribMeta(attrib, baseMeta);

						TinkerEnchantAttribDef attrDef;
						attrDef.Attrib = attrib;
						kv.GetString("phrase", attrDef.Phrase, sizeof(attrDef.Phrase), baseMeta.Phrase);

						kv.GetString("format", fmtBuf, sizeof(fmtBuf));
						if (!fmtBuf[0])
							kv.GetString("formatmode", fmtBuf, sizeof(fmtBuf));
						attrDef.FormatMode = Tinker_ParseFormatMode(fmtBuf, baseMeta.FormatMode);

						attrDef.InvertSign = view_as<bool>(kv.GetNum("invert_sign", baseMeta.InvertSign ? 1 : 0));
						attrDef.InvertColor = Tinker_ParseInvertColor(kv, baseMeta.InvertColor);
						attrDef.Hidden = view_as<bool>(kv.GetNum("hidden", baseMeta.Hidden ? 1 : 0));
						attrDef.RequireHas = view_as<bool>(kv.GetNum("require_has", 0));

						kv.GetString("share_luck", shareBuf, sizeof(shareBuf));
						attrDef.ShareLuckAttrib = shareBuf[0] ? Tinker_ParseAttribKey(shareBuf) : 0;

						attrDef.MaxTier = 0;
						float lastMin = 1.0, lastMax = 1.0;
						bool hasAnyTier = false;
						bool tierDefined[TINKER_MAX_TIERS];

						for (int t = 0; t < TINKER_MAX_TIERS; t++)
						{
							IntToString(t + 1, tierKey, sizeof(tierKey));
							kv.GetString(tierKey, rangeStr, sizeof(rangeStr));
							if (rangeStr[0])
							{
								Tinker_ParseRangeString(rangeStr, attrDef.TierMin[t], attrDef.TierMax[t]);
								tierDefined[t] = true;
								attrDef.MaxTier = t + 1;
								hasAnyTier = true;
							}
						}

						if (hasAnyTier)
						{
							// 중간 티어가 생략된 경우 이전 티어 값으로 채움
							for (int t = 0; t < attrDef.MaxTier; t++)
							{
								if (tierDefined[t])
								{
									lastMin = attrDef.TierMin[t];
									lastMax = attrDef.TierMax[t];
								}
								else
								{
									attrDef.TierMin[t] = lastMin;
									attrDef.TierMax[t] = lastMax;
								}
							}
						}
						else
						{
							attrDef.MaxTier = 1;
							attrDef.TierMin[0] = 1.0;
							attrDef.TierMax[0] = 1.0;
						}

						def.Attribs.PushArray(attrDef);
					}
					while (kv.GotoNextKey(true));
					kv.GoBack();
				}
				kv.GoBack();
			}

			int idx = g_TinkerEnchants.PushArray(def);
			g_TinkerEnchantByName.SetValue(lowerEnchantKey, idx);
		}
		while (kv.GotoNextKey(true));
	}

	// 3. Parse "Enchant Group" definitions (collect group names first, then resolve with inheritance)
	ArrayList groupNames = new ArrayList(ByteCountToCells(64));
	kv.Rewind();
	if (kv.JumpToKey("Enchant Group") && kv.GotoFirstSubKey(true))
	{
		char groupName[64];
		do
		{
			kv.GetSectionName(groupName, sizeof(groupName));
			Configs_RestoreSectionCase(sectionCaseMap, groupName, sizeof(groupName));
			groupNames.PushString(groupName);
		}
		while (kv.GotoNextKey(true));
	}

	int groupCount = groupNames.Length;
	for (int i = 0; i < groupCount; i++)
	{
		char groupName[64], lowerGroupName[64];
		groupNames.GetString(i, groupName, sizeof(groupName));
		Tinker_ToLower(groupName, lowerGroupName, sizeof(lowerGroupName));

		if (g_TinkerGroupByName.ContainsKey(lowerGroupName))
		{
			LogError("[Tinkers] Duplicate Enchant Group '%s'", groupName);
			continue;
		}

		TinkerGroupDef group;
		strcopy(group.Name, sizeof(group.Name), groupName);
		group.Entries = new ArrayList(sizeof(TinkerGroupEntry));
		group.TotalWeight = 0.0;

		Tinker_PopulateGroupFromKv(kv, groupName, group, 0);

		TinkerGroupEntry entry;
		int entryLen = group.Entries.Length;
		for (int e = 0; e < entryLen; e++)
		{
			group.Entries.GetArray(e, entry);
			group.TotalWeight += entry.Weight;
		}

		int groupIdx = g_TinkerGroups.PushArray(group);
		g_TinkerGroupByName.SetValue(lowerGroupName, groupIdx);
	}

	delete groupNames;
	delete kv;
	delete sectionCaseMap;
}

int Blacksmith_FindEnchantGroup(const char[] name)
{
	if (!g_TinkerGroupByName || !name[0])
		return -1;

	char lower[64];
	Tinker_ToLower(name, lower, sizeof(lower));
	int groupId = -1;
	if (!g_TinkerGroupByName.GetValue(lower, groupId))
	{
		LogError("[Tinkers] Unknown enchant_group '%s'", name);
		return -1;
	}
	return groupId;
}

void Blacksmith_SetWeaponEnchantGroup(int weapon, int groupId)
{
	if (weapon >= 0 && weapon < MAXENTITIES)
		g_WeaponEnchantGroup[weapon] = groupId;
}

static bool Tinker_EnchantCanApplyToWeapon(int enchantId, int weapon)
{
	if (!g_TinkerEnchants || enchantId < 0 || enchantId >= g_TinkerEnchants.Length)
		return false;

	TinkerEnchantDef def;
	g_TinkerEnchants.GetArray(enchantId, def);
	if (!def.Attribs || def.Attribs.Length == 0)
		return false;

	TinkerEnchantAttribDef attrDef;
	int len = def.Attribs.Length;
	for (int i = 0; i < len; i++)
	{
		def.Attribs.GetArray(i, attrDef);
		if (!attrDef.RequireHas || (IsValidEntity(weapon) && Attributes_Has(weapon, attrDef.Attrib)))
			return true;
	}
	return false;
}

static int Tinker_RollFromGroupId(int groupId, int weapon)
{
	if (!g_TinkerGroups || groupId < 0 || groupId >= g_TinkerGroups.Length)
		return -1;

	TinkerGroupDef group;
	g_TinkerGroups.GetArray(groupId, group);
	if (!group.Entries || group.Entries.Length == 0)
		return -1;

	float validWeight = 0.0;
	int len = group.Entries.Length;
	TinkerGroupEntry entry;
	for (int i = 0; i < len; i++)
	{
		group.Entries.GetArray(i, entry);
		if (entry.Weight > 0.0 && Tinker_EnchantCanApplyToWeapon(entry.EnchantId, weapon))
			validWeight += entry.Weight;
	}

	if (validWeight <= 0.0)
		return -1;

	float roll = GetURandomFloat() * validWeight;
	int lastValid = -1;
	for (int i = 0; i < len; i++)
	{
		group.Entries.GetArray(i, entry);
		if (entry.Weight <= 0.0 || !Tinker_EnchantCanApplyToWeapon(entry.EnchantId, weapon))
			continue;

		lastValid = entry.EnchantId;
		roll -= entry.Weight;
		if (roll <= 0.0)
			return entry.EnchantId;
	}

	return lastValid;
}

static int Tinker_RollFromGroupName(const char[] groupName, int weapon)
{
	if (!g_TinkerGroupByName)
		return -1;

	char lower[64];
	Tinker_ToLower(groupName, lower, sizeof(lower));
	int groupId = -1;
	if (!g_TinkerGroupByName.GetValue(lower, groupId))
		return -1;

	return Tinker_RollFromGroupId(groupId, weapon);
}

static bool Tinker_GetEnchantPhrase(int enchantId, char[] buffer, int maxlen)
{
	buffer[0] = '\0';
	if (!g_TinkerEnchants || enchantId < 0 || enchantId >= g_TinkerEnchants.Length)
		return false;

	TinkerEnchantDef def;
	g_TinkerEnchants.GetArray(enchantId, def);
	strcopy(buffer, maxlen, def.Phrase);
	return buffer[0] != '\0';
}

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
	if (weapon >= 0 && weapon < MAXENTITIES && g_WeaponEnchantGroup[weapon] != -1) {
		return Tinker_RollFromGroupId(g_WeaponEnchantGroup[weapon], weapon);
	}

	char classname[64];
	GetEntityClassname(weapon, classname, sizeof(classname));
	int slot = TF2_GetClassnameSlot(classname, weapon);
	
	switch (i_CustomWeaponEquipLogic[weapon]) {
		case WEAPON_BOOMERANG: {
			return Tinker_RollFromGroupName("Enchant_ProjInfinite", weapon);
		}
		case WEAPON_SIGIL_BLADE: {
			return Tinker_RollFromGroupName("Enchant_Sigil_Blade", weapon);
		}
		case WEAPON_MINECRAFT_SWORD: {
			return Tinker_RollFromGroupName("Enchant_MSSword", weapon);
		}
		case WEAPON_FLAGELLANT_DAMAGE: {
			return Tinker_RollFromGroupName("Enchant_Flagellant_AcidRain", weapon);
		}
		case WEAPON_FLAGELLANT_HEAL: {
			return Tinker_RollFromGroupName("Enchant_Deathless", weapon);
		}
		case WEAPON_SUPERUBERSAW: {
			return Tinker_RollFromGroupName("Enchant_Super_UberSaw", weapon);
		}
		case WEAPON_CRUSADER_CROSSBOW: {
			if(RoundToCeil(Attributes_Get(weapon, Attrib_IsSniperRifle, 0.0)) == IS_SNIPERRIFLE) {
				return Tinker_RollFromGroupName("Enchant_Crusader_CrossbowPAP", weapon);
			}
			else {
				return Tinker_RollFromGroupName("Enchant_Crusader_Crossbow", weapon);
			}
		}
		case WEAPON_HEALTH_HOSE: {
			if(RoundToCeil(Attributes_Get(weapon, Attrib_IsSniperRifle, 0.0)) == IS_SNIPERRIFLE) {
				return Tinker_RollFromGroupName("Enchant_Health_HoseUber", weapon);
			}
			else {
				return Tinker_RollFromGroupName("Enchant_Health_Hose", weapon);
			}
		}
		case WEAPON_Medikit: {
			return Tinker_RollFromGroupName("Enchant_MediKit", weapon);
		}
		case WEAPON_RUSTY_RIFLE: {
			return Tinker_RollFromGroupName("Enchant_Rusty_Rifle", weapon);
		}
	}
	
	if (i_IsWandWeapon[weapon]) {
		return Tinker_RollFromGroupName("Enchant_Mage", weapon);
	}
	
	if (Attributes_Get(weapon, 8, 0.0) != 0.0) {
		if (StrEqual(classname, "tf_weapon_medigun")) {
			return Tinker_RollFromGroupName("Enchant_Medigun", weapon);
		}
		else {
			if (slot == TFWeaponSlot_Melee) {
				return Tinker_RollFromGroupName("Enchant_HealingMelee", weapon);
			}
			else {
				return Tinker_RollFromGroupName("Enchant_Healing", weapon);
			}
		}
	}
	
	int Attrib = RoundToCeil(Attributes_Get(weapon, Attrib_IsSniperRifle, 0.0));
	if (Attrib == IS_SNIPERRIFLE) {
		return Tinker_RollFromGroupName("Enchant_SniperRifle", weapon);
	}
	else if (Attrib == IS_DMR) {
		return Tinker_RollFromGroupName("Enchant_DMR", weapon);
	}
	
	if (i_IsWrench[weapon]) {
		if (slot != TFWeaponSlot_Melee) {
			return Tinker_RollFromGroupName("Enchant_WrenchRanged", weapon);
		}
		else {
			return Tinker_RollFromGroupName("Enchant_Wrench", weapon);
		}
	}
	
	if (slot == TFWeaponSlot_Melee) {
		return Tinker_RollFromGroupName("Enchant_Melee", weapon);
	}
	else if (slot < TFWeaponSlot_Melee) {
		// Projectile Weapon
		if (Attributes_Has(weapon, 101) || Attributes_Has(weapon, 102) || Attributes_Has(weapon, 103) || Attributes_Has(weapon, 104)) {
			//infinite fire
			if (Attributes_Has(weapon, 303)) {
				return Tinker_RollFromGroupName("Enchant_ProjInfinite", weapon);
			}
			else {
				return Tinker_RollFromGroupName("Enchant_Proj", weapon);
			}
		}
		else {
			if (Attributes_Has(weapon, 303)) {
				if (Attributes_Get(weapon, 45, 0.0) > 0.0)
					return Tinker_RollFromGroupName("Enchant_MultiBulletInfinite", weapon);
				else
					return Tinker_RollFromGroupName("Enchant_RangeInfinite", weapon);
			}
			else if(StrEqual(classname, "tf_weapon_flamethrower")) {
				return Tinker_RollFromGroupName("Enchant_FlameThrower", weapon);
			}
			else {
				if (Attributes_Get(weapon, 45, 0.0) > 0.0)
					return Tinker_RollFromGroupName("Enchant_MultiBullet", weapon);
				else
					return Tinker_RollFromGroupName("Enchant_Range", weapon);
			}
		}
	}
	
	return -1;
}

static void FormatAttribValue(int formatMode, float value, char[] buffer, int size)
{
	switch(formatMode)
	{
		case FormatMode_Additive:
		{
			FormatEx(buffer, size, "%d ", RoundToCeil(FloatAbs(value)));
		}
		case FormatMode_Additive_Float:
		{
			FormatEx(buffer, size, "%.1f ", FloatAbs(value));
		}
		case FormatMode_Additive_Percentage:
		{
			FormatEx(buffer, size, "%d％ ", RoundToCeil(FloatAbs(value) * 100.0));
		}
		default:
		{
			if(value < 1.0)
				FormatEx(buffer, size, "%d％ ", RoundToCeil((1.0 - value) * 100.0));
			else
				FormatEx(buffer, size, "%d％ ", RoundToCeil((value - 1.0) * 100.0));
		}
	}
}

static void Tinker_PrintFormattedAttrib(int client, const char[] phrase, int formatMode, bool invertSign, bool invertColor, bool hidden, float value, float luck, bool showLuck)
{
	if (hidden)
		return;

	int effectiveFormat = (formatMode > FormatMode_None) ? formatMode : FormatMode_Percentage;

	char buffer[128];
	FormatAttribValue(effectiveFormat, value, buffer, sizeof(buffer));

	float base = (effectiveFormat == FormatMode_Additive || effectiveFormat == FormatMode_Additive_Float || effectiveFormat == FormatMode_Additive_Percentage) ? 0.0 : 1.0;
	bool isNegative = ((value < base) ^ invertSign);

	if (isNegative)
	{
		Format(buffer, sizeof(buffer), "%s-%s", invertColor ? "{green}" : "{crimson}", buffer);
	}
	else
	{
		Format(buffer, sizeof(buffer), "%s+%s", invertColor ? "{crimson}" : "{green}", buffer);
	}

	SetGlobalTransTarget(client);
	char transBuf[128];
	strcopy(transBuf, sizeof(transBuf), phrase);
	if (transBuf[0] && TranslationPhraseExists(transBuf))
		Format(transBuf, sizeof(transBuf), "%t", transBuf);

	Format(buffer, sizeof(buffer), "%s %s", buffer, transBuf);

	if (showLuck)
		CPrintToChat(client, "%s {yellow}(%d％)", buffer, RoundToCeil(luck * 100.0));
	else
		CPrintToChat(client, "%s", buffer);
}

void Blacksmith_PrintAttribValue(int client, int attrib, float value, float luck, bool addition = false, int CustomMode = 0, int formatMode = FormatMode_None)
{
	#pragma unused CustomMode
	TinkerAttribMeta meta;
	Tinker_GetDefaultAttribMeta(attrib, meta);

	int resolvedFormat = meta.FormatMode;
	if (formatMode > FormatMode_None)
		resolvedFormat = formatMode;
	else if (addition)
		resolvedFormat = FormatMode_Additive;

	Tinker_PrintFormattedAttrib(client, meta.Phrase, resolvedFormat, meta.InvertSign, meta.InvertColor, meta.Hidden, value, luck, true);
}

static void Tinker_PrintAppliedAttribs(int client, TinkerEnum tinker)
{
	bool hasEnchantDef = (g_TinkerEnchants && tinker.EnchantId >= 0 && tinker.EnchantId < g_TinkerEnchants.Length);
	TinkerEnchantDef def;
	if (hasEnchantDef)
		g_TinkerEnchants.GetArray(tinker.EnchantId, def);

	for (int b = 0; b < sizeof(tinker.Attrib); b++)
	{
		if (!tinker.Attrib[b])
			break;

		if (hasEnchantDef && def.Attribs && tinker.DefSlot[b] >= 0 && tinker.DefSlot[b] < def.Attribs.Length)
		{
			TinkerEnchantAttribDef attrDef;
			def.Attribs.GetArray(tinker.DefSlot[b], attrDef);
			Tinker_PrintFormattedAttrib(client, attrDef.Phrase, attrDef.FormatMode, attrDef.InvertSign, attrDef.InvertColor, attrDef.Hidden, tinker.Value[b], tinker.Luck[b], !tinker.FixedValue[b]);
		}
		else
		{
			TinkerAttribMeta meta;
			Tinker_GetDefaultAttribMeta(tinker.Attrib[b], meta);
			Tinker_PrintFormattedAttrib(client, meta.Phrase, meta.FormatMode, meta.InvertSign, meta.InvertColor, meta.Hidden, tinker.Value[b], tinker.Luck[b], !tinker.FixedValue[b]);
		}
	}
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
			
			Tinker_PrintAppliedAttribs(client, tinker);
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
			if (Tinker_GetEnchantPhrase(roll.Enchant[i], buffer, sizeof(buffer)) && TranslationPhraseExists(buffer)) {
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
			
			tinker.EnchantId = -1;
			Zero(tinker.Attrib);
			Zero(tinker.DefSlot);
			ZeroFloat(tinker.Value);
			ZeroFloat(tinker.Luck);
			Zero(tinker.FixedValue);
			
			tinker.Rarity = roll.Rarity[Count];
			EnchantRolls.Erase(rollIndex);	// 사용한 롤은 폐기
			
			OnTinkerAnvilUsed(client, owner, anvil, weapon, id, tinker, found);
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
	
	tinker.EnchantId = -1;
	Zero(tinker.Attrib);
	Zero(tinker.DefSlot);
	ZeroFloat(tinker.Value);
	ZeroFloat(tinker.Luck);
	Zero(tinker.FixedValue);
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
		
		OnTinkerAnvilUsed(client, owner, entity, weapon, -1, tinker, found);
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
		
		OnTinkerAnvilUsed(client, owner, entity, weapon, id, tinker, found);
	}
}

static bool Tinker_BuildFromConfig(int enchantId, int weapon, TinkerEnum tinker)
{
	if (!g_TinkerEnchants || enchantId < 0 || enchantId >= g_TinkerEnchants.Length)
		return false;

	TinkerEnchantDef def;
	g_TinkerEnchants.GetArray(enchantId, def);
	if (!def.Attribs)
		return false;

	tinker.EnchantId = enchantId;
	strcopy(tinker.Name, sizeof(tinker.Name), def.Phrase);

	int defCount = def.Attribs.Length;
	float[] rolledLuck = new float[defCount];
	for (int i = 0; i < defCount; i++)
	{
		rolledLuck[i] = GetURandomFloat();
	}

	// share_luck 처리: 지정한 대상 어트리뷰트의 행운 주사위 값을 공유
	TinkerEnchantAttribDef attrDef, otherDef;
	for (int i = 0; i < defCount; i++)
	{
		def.Attribs.GetArray(i, attrDef);
		if (attrDef.ShareLuckAttrib != 0)
		{
			for (int j = 0; j < defCount; j++)
			{
				if (i == j)
					continue;

				def.Attribs.GetArray(j, otherDef);
				if (otherDef.Attrib == attrDef.ShareLuckAttrib)
				{
					rolledLuck[i] = rolledLuck[j];
					break;
				}
			}
		}
	}

	int outSlot = 0;
	for (int i = 0; i < defCount && outSlot < TINKER_ENCHANT_ATTRIB_MAX; i++)
	{
		def.Attribs.GetArray(i, attrDef);
		if (attrDef.RequireHas && (!IsValidEntity(weapon) || !Attributes_Has(weapon, attrDef.Attrib)))
			continue;

		int tierIdx = tinker.Rarity;
		if (tierIdx < 0)
			tierIdx = 0;
		if (attrDef.MaxTier > 0 && tierIdx >= attrDef.MaxTier)
			tierIdx = attrDef.MaxTier - 1;

		float minVal = (attrDef.MaxTier > 0) ? attrDef.TierMin[tierIdx] : 1.0;
		float maxVal = (attrDef.MaxTier > 0) ? attrDef.TierMax[tierIdx] : 1.0;
		bool isFixed = (FloatAbs(maxVal - minVal) < 0.00001);

		tinker.Attrib[outSlot] = attrDef.Attrib;
		tinker.DefSlot[outSlot] = i;
		tinker.Luck[outSlot] = isFixed ? 1.0 : rolledLuck[i];
		tinker.FixedValue[outSlot] = isFixed;
		tinker.Value[outSlot] = minVal + (maxVal - minVal) * rolledLuck[i];
		outSlot++;
	}

	return outSlot > 0;
}

static void OnTinkerAnvilUsed(int client, int owner, int anvil, int weapon, int id, TinkerEnum tinker, int found) {
	if (id >= 0) {
		if (!Tinker_BuildFromConfig(id, weapon, tinker))
			return;
		
		SetGlobalTransTarget(client);
		
		char buffer[PLATFORM_MAX_PATH];
		FormatEx(buffer, sizeof(buffer), "%s", tinker.Name);
		if (TranslationPhraseExists(buffer))
			CPrintToChat(client, "{yellow}%t (Tier %d)", buffer, tinker.Rarity + 1);
		else {
			CPrintToChat(client, "{yellow}%s (Tier %d)", buffer, tinker.Rarity + 1);
			CPrintToChat(client, "{crimson}[Dev Warning] Translation not found");
		}
		
		Tinker_PrintAppliedAttribs(client, tinker);
		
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
