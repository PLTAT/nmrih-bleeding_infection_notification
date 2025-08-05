#pragma semicolon 1
#include <sdkhooks>
#define PLUGIN_VERSION "0.1"

// 存储玩家状态的数组
new bool:g_bInfection[MAXPLAYERS+1];
new bool:g_bBleeding[MAXPLAYERS+1];
// 全局定时器句柄
new Handle:g_hStatusTimer = INVALID_HANDLE;

public Plugin:myinfo =
{
	name = "[NMRiH] Infection & Bleeding Notification",
	author = "PLTAT",
	description = "Infection & Bleeding Notification for NMRiH",
	version = PLUGIN_VERSION,
	url = "http://pltat.github.io"
};

public OnPluginStart()
{
	// 检查游戏是否为NMRiH
	decl String:game[16];
	GetGameFolderName(game, sizeof(game));
	if(strcmp(game, "nmrih", false) != 0)
	{
		SetFailState("Unsupported game! Only for NMRiH.");
	}
	
	// 创建版本控制台变量
	CreateConVar("sm_nmrih_ibn_version", PLUGIN_VERSION, 
		"[NMRiH] Infection & Bleeding Notification version", 
		FCVAR_PLUGIN|FCVAR_SPONLY|FCVAR_REPLICATED|FCVAR_NOTIFY|FCVAR_DONTRECORD);
	
	// 加载翻译文件
	LoadTranslations("nmrih_ibn.phrases");
	
	// 注册事件钩子
	HookEvent("player_spawn", Event_PlayerSpawn);
	HookEvent("player_death", Event_PlayerDeath);
	
	// 创建单个全局定时器（0.2秒间隔，重复执行）
	g_hStatusTimer = CreateTimer(0.2, Timer_CheckPlayerStatus, _, TIMER_REPEAT|TIMER_FLAG_NO_MAPCHANGE);
}

public OnPluginEnd()
{
	// 清理定时器
	if(g_hStatusTimer != INVALID_HANDLE)
	{
		CloseHandle(g_hStatusTimer);
		g_hStatusTimer = INVALID_HANDLE;
	}
}

// 单个定时器检查所有玩家状态
public Action:Timer_CheckPlayerStatus(Handle:timer)
{
	// 循环所有可能的玩家（使用MAXPLAYERS而不是硬编码8）
	for(new iClient = 1; iClient <= MaxClients; iClient++)
	{
		// 只处理有效玩家
		if(!IsClientConnected(iClient) || !IsClientInGame(iClient) || !IsPlayerAlive(iClient))
			continue;
		
		// 检查感染状态变化
		new bool:bIsInfected = IsClientInfected(iClient);
		if(bIsInfected && !g_bInfection[iClient])
		{
			g_bInfection[iClient] = true;
			PrintToChatAll("\x01%N \x04%t", iClient, "Notifi_Infection");
		}
		else if(!bIsInfected && g_bInfection[iClient])
		{
			g_bInfection[iClient] = false;
		}
		
		// 检查出血状态变化
		new bool:bIsBleeding = IsClientBleeding(iClient);
		if(bIsBleeding && !g_bBleeding[iClient])
		{
			g_bBleeding[iClient] = true;
			PrintToChatAll("\x01%N \x04%t", iClient, "Notifi_Bleeding");
		}
		else if(!bIsBleeding && g_bBleeding[iClient])
		{
			g_bBleeding[iClient] = false;
		}
	}
	return Plugin_Continue;
}

// 玩家重生时重置状态
public Event_PlayerSpawn(Handle:event, const String:name[], bool:dontBroadcast)
{
	new iClient = GetClientOfUserId(GetEventInt(event, "userid"));
	if(IsValidClient(iClient))
	{
		g_bInfection[iClient] = false;
		g_bBleeding[iClient] = false;
	}
}

// 玩家死亡时重置状态
public Action:Event_PlayerDeath(Handle:event, const String:name[], bool:dontBroadcast)
{
	new iClient = GetClientOfUserId(GetEventInt(event, "userid"));
	if(IsValidClient(iClient))
	{
		g_bInfection[iClient] = false;
		g_bBleeding[iClient] = false;
	}
	return Plugin_Continue;
}

// 检查玩家是否有效（辅助函数）
stock bool:IsValidClient(iClient)
{
	return (iClient > 0 && iClient <= MaxClients && IsClientConnected(iClient) && IsClientInGame(iClient));
}

// 检测玩家是否被感染
stock bool:IsClientInfected(iClient)
{
	return (GetEntPropFloat(iClient, Prop_Send, "m_flInfectionTime") > 0 && 
	        GetEntPropFloat(iClient, Prop_Send, "m_flInfectionDeathTime") > 0);
}

// 检测玩家是否在出血
stock bool:IsClientBleeding(iClient)
{
	return (GetEntProp(iClient, Prop_Send, "_bleedingOut") == 1);
}
