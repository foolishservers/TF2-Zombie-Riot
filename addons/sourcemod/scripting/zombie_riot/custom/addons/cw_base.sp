/*
잦은 업데이트로 이렇게 기능(상태효과 제외)은 따로 분리함 <<< 적어도 나한텐 관리가 편했음.
만약 *특별한* 기능을 제작할 예정이면

행운을 빕니다.


ps. 이제 컨픽 선에서 거의 완벽하게 펑션을 연결 할 수 있어서 이 파일은 유물이 되었습니다.

여전히 lms 사운드 및 효과를 설정할 수 있습니다.
*/

static int GetLastManPlayer;

stock int CWPlayer_Lastman(int client = -1)
{
	if(client != -1)
		GetLastManPlayer = GetClientUserId(client);
	
	client = GetClientOfUserId(GetLastManPlayer)
	if(IsValidClient(client))
		return client;
	return -1;
}

public void Weapon_AddonsCustom_OnMapStart()
{
	/*초기화*/
	PrecacheSoundCustom("#baka_zr/metal_pipe.mp3");
	MajorSteam_Launcher_OnMapStart();
	MSword_OnMapStart();
	GetLastManPlayer=-1;
}

public void Weapon_AddonsCustom_Enable(int client, int weapon)
{
	/*로드아웃 새로고침, 아이템 착용시 트리거됨*/
	Enable_MajorSteam_Launcher(client, weapon);
	LockDown_Enable(client, weapon);
	MSword_Enable(client, weapon);
}

stock void Weapon_AddonsCustomLastMan(int client)
{
	if(!IsValidClient(client))
		return;
	CWPlayer_Lastman(client);
	/*lms일때 트리거됨*/
	/*if(Wkit_Omega_LastMann(client))
	{
		CPrintToChatAll("{gold}%N are now alone,however,he won't give up that early...", client);
		Yakuza_Lastman(12);
	}
	if(Sigil_LastMann(client))
	{
		CPrintToChatAll("{blue}Diabolus Ex Machina", client);
		Yakuza_Lastman(13);
	}*/
	
	if(IsBarracks(client))
		Barracks_OnLastManStand(client);
}

stock bool Weapon_AddonsStartCustomSoundForLastMan(int client, int WhatSoundPlay)
{
	if(client)
	{
		/*에러 제거용*/
	}
	bool CompleteFailure;
	switch(WhatSoundPlay)
	{
		/*Yakuza_Lastman(번호)는 해당하는 lms브금을 재생 시킴*/
		/*case 12:
		{
			EmitCustomToClient(client, "#zombiesurvival/combinehell/escalationP2.mp3", client, SNDCHAN_STATIC, SNDLEVEL_NONE, _, 2.0);
			SetMusicTimer(client, GetTime() + 195);
		}*/
		case 17:
		{
			switch(WhatCiv(CWPlayer_Lastman()))
			{
				case Almina_Thorns, Almina_Thornless:{
					EmitCustomToClient(client, "#zombiesurvival/iberia/wave_30.mp3",client, SNDCHAN_STATIC, SNDLEVEL_NONE, _, 1.5);
					SetMusicTimer(client, GetTime() + 177);
				}
				case Thorns:{
					EmitCustomToClient(client, "#zombiesurvival/expidonsa_waves/wave_45_music_1.mp3",client, SNDCHAN_STATIC, SNDLEVEL_NONE, _, 1.0);
					SetMusicTimer(client, GetTime() + 279);
				}
				case Combine:{
					EmitCustomToClient(client, "#zombiesurvival/xeno_raid/xeno_shared_bossmusic.mp3",client, SNDCHAN_STATIC, SNDLEVEL_NONE, _, 2.0);
					SetMusicTimer(client, GetTime() + 170);
				}
				case Alternative:{
					EmitCustomToClient(client, "#zombiesurvival/altwaves_and_blitzkrieg/music/wave60_2.mp3",client, SNDCHAN_STATIC, SNDLEVEL_NONE, _, 0.6);
					SetMusicTimer(client, GetTime() + 320);
				}
				default:{
					EmitCustomToClient(client, "#zombiesurvival/medieval_raid/kazimierz_boss.mp3",client, SNDCHAN_STATIC, SNDLEVEL_NONE, _, 1.6);
					SetMusicTimer(client, GetTime() + 189);
				}
			}
		}
		case 101:
		{
			EmitCustomToClient(client, "#zombiesurvival/ruina/ruler_of_ruina_decends.mp3",client, SNDCHAN_STATIC, SNDLEVEL_NONE, _, 1.8);
			SetMusicTimer(client, GetTime() + 172);
		}
		default:CompleteFailure=true;
	}
	/*무엇도 해당 안되면 기본 라스맨 브금 재생*/
	return CompleteFailure;
}

stock void Weapon_AddonsStopCustomSoundForLastMan(int client, int WhatSoundPlay)
{
	if(client)
	{
		/*에러 제거용*/
	}
	/*lms종료되면 트리거됨*/
	switch(WhatSoundPlay)
	{
		//case 12:StopCustomSound(client, SNDCHAN_STATIC, "#zombiesurvival/combinehell/escalationP2.mp3", 2.0);
		case 17:
		{
			StopCustomSound(client, SNDCHAN_STATIC, "#zombiesurvival/medieval_raid/kazimierz_boss.mp3", 1.6);
			StopCustomSound(client, SNDCHAN_STATIC, "#zombiesurvival/altwaves_and_blitzkrieg/music/wave60_2.mp3", 2.0);
			StopCustomSound(client, SNDCHAN_STATIC, "#zombiesurvival/iberia/wave_30.mp3", 2.0);
			StopCustomSound(client, SNDCHAN_STATIC, "#zombiesurvival/xeno_raid/xeno_shared_bossmusic.mp3", 2.0);
		}
		case 101:
		{
			StopCustomSound(client, SNDCHAN_STATIC, "#zombiesurvival/ruina/ruler_of_ruina_decends.mp3", 1.8);
		}
	}
}

stock bool Weapon_AddonsOverlayForLastMan(int client, int Overlay)
{
	if(client)
	{
		/*에러 제거용*/
	}
	/*lms발동때 화면에 흑백 적용 안할껀지 여부*/
	switch(Overlay)
	{
		//case 12:StopCustomSound(client, SNDCHAN_STATIC, "#zombiesurvival/combinehell/escalationP2.mp3", 2.0);
	}
	return false;
}

void Weapon_AddonsCustom_WaveEnd()
{
	/*웨이브 끝나면 트리거됨*/
	MajorSteam_Launcher_WaveEnd();
	KitSurvivalist_WaveEnd();
	Kit_Alt_Blitzkrieg_WaveEnd();
}

void Weapon_AddonsCustom_OnKill(int attacker)
{
	/*처치하면 트리거됨*/
	if(!IsValidEntity(attacker))
		return;
}

void Weapon_AddonsCustom_OnSpawn(int client)
{
	//Kit_Alt_Blitzkrieg_OnSpawn(client);
}

void Weapon_AddonsCustom_OnDeath(int client)
{
	//Kit_Alt_Blitzkrieg_OnDeath(client);
}