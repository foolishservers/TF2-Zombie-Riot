#pragma semicolon 1
#pragma newdecls required

enum struct AutoLoadout
{
	char name[128];
	ArrayList itemList;
}

enum struct AutoLoadoutItem
{
	char name[128];
	char desc[255];
	int index;
	int level;
}

static ArrayList AutoLoadoutList;
static AutoLoadout ClientAutoLoadout[MAXPLAYERS + 1];

static int AutoLoadoutParseDepth;
static AutoLoadout CurrentParseLoadout;
static AutoLoadoutItem CurrentParseItem;

static void AutoLoadouts_Translate(int client, const char[] phrase, char[] buffer, int maxlen)
{
	if (TranslationPhraseExists(phrase))
		FormatEx(buffer, maxlen, "%T", phrase, client);
	else
		strcopy(buffer, maxlen, phrase);
}

static void AutoLoadouts_FinalizeParseItem(AutoLoadoutItem item)
{
	if (!item.desc[0])
	{
		// Try to automatically load translations based on name if they exist, if we didn't specify one
		char phrase[255];
		FormatEx(phrase, sizeof(phrase), "%s Mini Desc", item.name);
		if (TranslationPhraseExists(phrase))
			strcopy(item.desc, sizeof(item.desc), phrase);
	}
	
	CurrentParseLoadout.itemList.PushArray(item);
}

public SMCResult AutoLoadouts_OnEnterSection(SMCParser smc, const char[] name, bool opt_quotes)
{
	AutoLoadoutParseDepth++;
	
	if (AutoLoadoutParseDepth == 2)
	{
		strcopy(CurrentParseLoadout.name, sizeof(CurrentParseLoadout.name), name);
		CurrentParseLoadout.itemList = new ArrayList(sizeof(AutoLoadoutItem));
	}
	else if (AutoLoadoutParseDepth == 3)
	{
		strcopy(CurrentParseItem.name, sizeof(CurrentParseItem.name), name);
		CurrentParseItem.desc[0] = '\0';
		CurrentParseItem.index = 0;
		CurrentParseItem.level = 0;
	}
	
	return SMCParse_Continue;
}

public SMCResult AutoLoadouts_OnKeyValue(SMCParser smc, const char[] key, const char[] value, bool key_quotes, bool value_quotes)
{
	if (AutoLoadoutParseDepth == 3)
	{
		if (StrEqual(key, "level", false))
			CurrentParseItem.level = StringToInt(value);
		else if (StrEqual(key, "desc", false))
			strcopy(CurrentParseItem.desc, sizeof(CurrentParseItem.desc), value);
	}
	else if (AutoLoadoutParseDepth == 2 && StrEqual(value, "{}"))
	{
		AutoLoadoutItem inlineItem;
		strcopy(inlineItem.name, sizeof(inlineItem.name), key);
		inlineItem.desc[0] = '\0';
		inlineItem.index = 0;
		inlineItem.level = 0;
		AutoLoadouts_FinalizeParseItem(inlineItem);
	}
	
	return SMCParse_Continue;
}

public SMCResult AutoLoadouts_OnLeaveSection(SMCParser smc)
{
	if (AutoLoadoutParseDepth == 3)
	{
		AutoLoadouts_FinalizeParseItem(CurrentParseItem);
	}
	else if (AutoLoadoutParseDepth == 2)
	{
		AutoLoadoutList.PushArray(CurrentParseLoadout);
		CurrentParseLoadout.itemList = null;
	}
	
	AutoLoadoutParseDepth--;
	return SMCParse_Continue;
}

void AutoLoadouts_ConfigSetup()
{
	LoadTranslations("zombieriot.phrases.autoloadout");
	
	for (int client = 1; client <= MaxClients; client++)
		AutoLoadouts_RemovePlayerLoadout(client);
	
	if (AutoLoadoutList != null)
	{
		int oldLength = AutoLoadoutList.Length;
		for (int i = 0; i < oldLength; i++)
		{
			AutoLoadout oldLoadout;
			AutoLoadoutList.GetArray(i, oldLoadout);
			delete oldLoadout.itemList;
		}
		delete AutoLoadoutList;
	}
	
	AutoLoadoutList = new ArrayList(sizeof(AutoLoadout));
	
	char buffer[PLATFORM_MAX_PATH];
	BuildPath(Path_SM, buffer, sizeof(buffer), CONFIG_CFG, "autoloadouts");
	
	SMCParser smc = new SMCParser();
	smc.OnEnterSection = AutoLoadouts_OnEnterSection;
	smc.OnKeyValue = AutoLoadouts_OnKeyValue;
	smc.OnLeaveSection = AutoLoadouts_OnLeaveSection;
	
	AutoLoadoutParseDepth = 0;
	CurrentParseLoadout.itemList = null;
	
	int line, col;
	SMCError err = smc.ParseFile(buffer, line, col);
	if (err != SMCError_Okay)
	{
		char error[256];
		smc.GetErrorString(err, error, sizeof(error));
		LogError("Failed to parse AutoLoadouts config '%s' at line %d, col %d: %s", buffer, line, col, error);
		delete CurrentParseLoadout.itemList;
	}
	
	delete smc;
	
	AutoLoadouts_MapNamesToData();
}

void AutoLoadouts_MapNamesToData()
{
	int mainLength = AutoLoadoutList.Length;
	for (int i = 0; i < mainLength; i++)
	{
		AutoLoadout loadout;
		AutoLoadoutList.GetArray(i, loadout);
		
		int subLength = loadout.itemList.Length;
		for (int j = 0; j < subLength; j++)
		{
			AutoLoadoutItem loadoutItem;
			loadout.itemList.GetArray(j, loadoutItem);
			loadoutItem.index = Store_GetItemIndexByName(loadoutItem.name);
			if (loadoutItem.index == -1)
			{
				LogError("Failed to find item %s on Auto Loadout entry %s!", loadoutItem.name, loadout.name);
				loadout.itemList.Erase(j);
				j--;
				subLength--;
				continue;
			}
			
			loadout.itemList.SetArray(j, loadoutItem);
		}
		
		if (loadout.itemList.Length == 0)
		{
			delete loadout.itemList;
			AutoLoadoutList.Erase(i);
			i--;
			mainLength--;
			continue;
		}
		
		AutoLoadoutList.SetArray(i, loadout);
	}
}

bool AutoLoadouts_SpecificNameToPlayer(int client, char Name[64])
{
	int length = AutoLoadoutList.Length;
	if (length == 0)
		return false;
	
	AutoLoadout loadout;
	for (int i = 0; i < length; i++)
	{
		AutoLoadoutList.GetArray(i, loadout);
		if(StrEqual(loadout.name, Name, false))
		{
			AutoLoadouts_SetPlayerLoadout(client, i);
			if(ClientTutorialStep(client) == 2)
			{
				f_TutorialUpdateStep[client] = GetGameTime() + 10.0;
				SetClientTutorialStep(client, 3);
			}
			return true;
		}
	}
	
	return false;
}

void AutoLoadouts_SetPlayerLoadout(int client, int id)
{
	AutoLoadouts_RemovePlayerLoadout(client);
	if(!AutoLoadouts_IsEnabled())
		return;

	
	AutoLoadout loadout;
	AutoLoadoutList.GetArray(id, loadout);
	strcopy(ClientAutoLoadout[client].name, sizeof(loadout.name), loadout.name);
	
	ClientAutoLoadout[client].itemList = loadout.itemList.Clone();
	Store_SellAutoBoughtItems(client);
}

void AutoLoadouts_RemovePlayerLoadout(int client)
{
	if (ClientAutoLoadout[client].itemList)
		delete ClientAutoLoadout[client].itemList;
}

bool AutoLoadouts_IsClientUsing(int client)
{
	return ClientAutoLoadout[client].itemList != null;
}

void AutoLoadouts_RemoveEnhancementsFromClientList(int client)
{
	// if we manually enhance a weapon or buy a different weapon, we should break the enhancement links
	if (!AutoLoadouts_IsClientUsing(client))
		return;
	
	int length = ClientAutoLoadout[client].itemList.Length;
	for (int i = length - 1; i >= 0; i--)
	{
		AutoLoadoutItem item;
		ClientAutoLoadout[client].itemList.GetArray(i, item);
		if (item.level > 0)
			ClientAutoLoadout[client].itemList.Erase(i);
	}
}

bool AutoLoadouts_IsItemInClientList(int client, int index)
{
	return ClientAutoLoadout[client].itemList.FindValue(index, AutoLoadoutItem::index) != -1;
}

void AutoLoadouts_GetNextItem(int client, AutoLoadoutItem item)
{
	ClientAutoLoadout[client].itemList.GetArray(0, item);
}

void AutoLoadouts_Handle()
{
	for (int client = 1; client <= MaxClients; client++)
	{
		if (!IsValidClient(client) || !AutoLoadouts_IsClientUsing(client))
			continue;
		
		AutoLoadoutItem item;
		ClientAutoLoadout[client].itemList.GetArray(0, item);
		
		if (item.index == 0)
		{
			// corrupted entry from a typo in the config, skip!
			ClientAutoLoadout[client].itemList.Erase(0);
			
			if (ClientAutoLoadout[client].itemList.Length == 0)
				AutoLoadouts_RemovePlayerLoadout(client);
			
			continue;
		}
		
		int result;
		if (item.level == 0)
		{
			result = Store_TryToBuyItem(client, item.index, true);
			if (result == BUY_RESULT_SUCCESS)
			{
				char name[128], desc[255];
				AutoLoadouts_Translate(client, item.name, name, sizeof(name));
				
				if (item.desc[0])
					AutoLoadouts_Translate(client, item.desc, desc, sizeof(desc));
				
				if (!desc[0])
					SPrintToChat(client, "%t", "Generic Bought Item", name);
				else
					SPrintToChat(client, "%t", "Autoloadout Bought Item With Desc", name, desc);
			}
		}
		else
		{
			Item storeItem;
			Store_GetItemByIndex(item.index, storeItem);
			result = Store_TryToPapWeapon(client, storeItem, item.index, item.level, PAP_DESC_BOUGHT_AUTO, true);
		}
		
		if (result == BUY_RESULT_FAILURE || result == BUY_RESULT_SUCCESS || result == BUY_RESULT_ALREADY_HAS_ITEM)
			ClientAutoLoadout[client].itemList.Erase(0);
		
		// Can't afford the next item, leave the starter store if we're in it
		if (result == BUY_RESULT_CANT_AFFORD && StarterCashMode[client])
			StarterCashMode[client] = false;
		
		// We're done and don't need the auto loadout anymore
		if (ClientAutoLoadout[client].itemList.Length == 0)
			AutoLoadouts_RemovePlayerLoadout(client);
	}
}

bool AutoLoadouts_IsEnabled()
{
	return !CvarDisableAutoLoadouts.BoolValue && !Store_HasBlacklistOrWhitelist();
}

void Autoloadout_DisplayCurrentAuto(int client, char[] buffer, int sizeofbuffer)
{
	Format(buffer, sizeofbuffer, "%s\n%T",buffer,  "Autoloadout Current Have", client);
	if(AutoLoadouts_IsClientUsing(client))
	{
		char loadoutName[128];
		AutoLoadouts_Translate(client, ClientAutoLoadout[client].name, loadoutName, sizeof(loadoutName));
		Format(buffer, sizeofbuffer, "%s %s", buffer, loadoutName);
	}
	else
		Format(buffer, sizeofbuffer, "%s %T",buffer, "None", client);
}

void AutoLoadouts_DisplayNextItem(int client, char[] buffer, int sizeofbuffer)
{
	AutoLoadoutItem item;
	AutoLoadouts_GetNextItem(client, item);
	
	char name[128];
	AutoLoadouts_Translate(client, item.name, name, sizeof(name));
	if (item.level > 0)
		Format(name, sizeof(name), "%T", "Autoloadout Next Item Is Enhancement", client, name);
	
	char nextItem[128];
	
	Item storeItem;
	Store_GetItemByIndex(item.index, storeItem);
	
	ItemInfo info;
	storeItem.GetItemInfo(item.level, info);
	
	int cost = info.Cost;
	if (item.level == 0)
		ItemCost(client, storeItem, cost);
	else
		ItemCostPap(storeItem, cost);
	
	FormatEx(nextItem, sizeof(nextItem), "%T", "Autoloadout Next Item", client, name, cost);
	Format(buffer, sizeofbuffer, "%s\n%s\n ",buffer, nextItem);
}

void AutoLoadouts_DisplayLoadouts(int client)
{
	char buffer[256];
	Menu menu2 = new Menu(AutoLoadouts_DisplayLoadouts_Page);
	
	Format(buffer, sizeof(buffer), "%T", "Autoloadout Select Header", client);
	Autoloadout_DisplayCurrentAuto(client, buffer, sizeof(buffer));
	menu2.SetTitle("%s", buffer, client);
	
	Format(buffer, sizeof(buffer), "%T", "Autoloadout Store Page", client);
	menu2.AddItem("-2", buffer);
	
	Format(buffer, sizeof(buffer), "%T \n ", "Autoloadout CancelLoadout", client);
	if (!AutoLoadouts_IsClientUsing(client))
		menu2.AddItem("-3", buffer, ITEMDRAW_DISABLED);
	else
		menu2.AddItem("-3", buffer, ITEMDRAW_DEFAULT);

	
	int mainLength = AutoLoadoutList.Length;
	for (int i = 0; i < mainLength; i++)
	{
		//Get all auto loadouts
		AutoLoadout loadout;
		AutoLoadoutList.GetArray(i, loadout);
		AutoLoadouts_Translate(client, loadout.name, buffer, sizeof(buffer));
		menu2.AddItem(loadout.name, buffer);
	}

	menu2.Display(client, MENU_TIME_FOREVER);
	AnyMenuOpen[client] = 2;
}


public int AutoLoadouts_DisplayLoadouts_Page(Menu menu, MenuAction action, int client, int choice)
{
	switch(action)
	{
		case MenuAction_End:
		{
			delete menu;
			if(IsValidClient(client))
				AnyMenuOpen[client] = 0;
		}
		case MenuAction_Cancel:
		{
			AnyMenuOpen[client] = 0;
		}
		case MenuAction_Select:
		{
			AnyMenuOpen[client] = 0;
			char buffer[64];
			menu.GetItem(choice, buffer, sizeof(buffer));
			if(!AutoLoadouts_SpecificNameToPlayer(client, buffer))
			{
				int id = StringToInt(buffer);
				switch(id)
				{
					case -2:
					{
						RequestFrame(RequestFrameStoreOpen, EntIndexToEntRef(client));
					}
					case -3:
					{
						AutoLoadouts_RemovePlayerLoadout(client);
						AutoLoadouts_DisplayLoadouts(client);
					}
				}
			}
		}
	}
	return 0;
}
void RequestFrameStoreOpen(int ref)
{
	int client = EntRefToEntIndex(ref);
	if(!IsValidClient(client))
		return;
	Store_Menu(client);
}