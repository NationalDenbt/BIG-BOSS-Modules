class CfgPatches
{
	class DNBT_Spawn
	{
		author="DNBT";
		name="DNBT_Spawn";
		units[]={
			"DNBT_AssetCompiler_Module",
			"DNBT_SpawnForces_Module",
			"DNBT_RespawnForces_Module",
			"DNBT_PlayerSpawnHandler"
		};
		requiredVersion=1.0;
		requiredAddons[]={"A3_Modules_F"};
	};
};

class CfgFactionClasses
{
	class NO_CATEGORY;
	class DNBT_Spawn_MODULES: NO_CATEGORY
	{
		displayName="DNBT Spawn";
	};
};

class CfgVehicles
{
	class Module_F;
	
	// ==========================================
	// 1. ASSET COMPILER MODULE
	// ==========================================
	class DNBT_AssetCompiler_Module: Module_F
	{
		scope=2;
		displayName="DNBT Asset Compiler";
		author="DNBT";
		category="DNBT_Spawn_MODULES";
		function="DNBT_fnc_AssetCompiler";
		functionPriority=2;
		isGlobal=0;
		isTriggerActivated=1;
		isDisposable=1;

		class Attributes
		{
			class RandomPool_Attribute
			{
				property="DNBT_AssetCompiler_Module_randomPool";
				control="Checkbox";
				displayName="Random Pool";
				tooltip="If checked, connected modules will spawn individual random groups from selected pool, otherwise entire pool";
				typeName="NUMBER";
				defaultValue="false";
				expression="_this setVariable ['_randomPool', _value];";
			};
			class RandomGroups_Attribute
			{
				property="DNBT_AssetCompiler_Module_NumGroups";
				control="Edit";
				displayName="Number of spawns";
				tooltip="In random mode: number of single groups to be spawned. Otherwise, number of times whole pool will be spawned.";
				typeName="NUMBER";
				defaultValue="1";
				expression="_this setVariable ['_numGroups', _value];";
			};
		};

		class ModuleDescription
		{
			description="Compiles an assets pool based on synchronized units and groups of units.";
			sync[]={};
		};
	};

	// ==========================================
	// 2. SPAWN FORCES MODULE
	// ==========================================
	class DNBT_SpawnForces_Module: Module_F
	{
		scope=2;
		displayName="DNBT Spawn Forces";
		author="DNBT";
		category="DNBT_Spawn_MODULES";
		icon="\spawn\icon_spawn_ca.paa";
		function="DNBT_fnc_reinf";
		functionPriority=3;
		isGlobal=0;
		isTriggerActivated=1;
		isDisposable=1;

		class Attributes
		{
			class Side_Attribute
			{
				property="DNBT_SpawnForces_Module_side";
				control="Combo";
				displayName="Side";
				typeName="STRING";
				defaultValue="'west'";
				expression="_this setVariable ['_side', _value];";
				class values
				{
					class west { name="BLUFOR"; value="west"; default=1; };
					class east { name="OPFOR"; value="east"; };
					class resistance { name="INDEPENDENT"; value="resistance"; };
					class civilian { name="CIVILIAN"; value="civilian"; };
				};
			};
			class SpawnAllPoolsMode_Attribute
			{
				property="DNBT_SpawnForces_Module_spawnAllPools";
				control="Checkbox";
				displayName="Spawn All Pools";
				tooltip="If checked, include all synchronised pools, otherwise select at random";
				typeName="NUMBER";
				defaultValue="true";
				expression="_this setVariable ['_spawnAllPools', _value];";
			};
			class SpawnsAtOnce_Attribute
			{
				property="DNBT_SpawnForces_Module_rStrgt";
				control="Edit";
				displayName="Spawns At Once / Waves";
				typeName="NUMBER";
				defaultValue="1";
				expression="_this setVariable ['_rStrgt', _value];";
			};
			class SpawnRadius_Attribute
			{
				property="DNBT_SpawnForces_Module_SpawnRadius";
				control="Edit";
				displayName="Spawn Radius";
				typeName="NUMBER";
				defaultValue="300";
				expression="_this setVariable ['_SpawnRadius', _value];";
			};
			class MaxSpot_Attribute
			{
				property="DNBT_SpawnForces_Module_maxSpot";
				control="Checkbox";
				displayName="Maximise Spotting Capabilities";
				tooltip="If checked, sets all spawned units to maximum spotting distance and minimum spotting reaction times.";
				typeName="NUMBER";
				defaultValue="true";
				expression="_this setVariable ['_maxSpot', _value];";
			};
			class PlayerRange_Attribute
			{
				property="DNBT_SpawnForces_Module_playerRange";
				control="Edit";
				displayName="Player Disable Range";
				typeName="NUMBER";
				defaultValue="0";
				expression="_this setVariable ['_playerRange', _value];";
			};
			class ExtraArgs_Attribute
			{
				property="DNBT_SpawnForces_Module_ExtraArgs";
				control="Edit";
				displayName="Arguments";
				typeName="STRING";
				defaultValue="''";
				expression="_this setVariable ['_ExtraArgs', _value];";
			};
		};

		class ModuleDescription
		{
			description="Spawns forces from the compiler pool. Can toggle between dynamic selection waves or whole-pool dumping.";
			sync[]={};
		};
	};

	// ==========================================
	// 2. RESPAWN FORCES MODULE
	// ==========================================
	class DNBT_RespawnForces_Module: Module_F
	{
		scope=2;
		displayName="DNBT Respawn Forces";
		author="DNBT";
		category="DNBT_Spawn_MODULES";
		icon="\spawn\icon_spawn_ca.paa";
		function="DNBT_fnc_reinf";
		functionPriority=3;
		isGlobal=0;
		isTriggerActivated=1;
		isDisposable=1;

		class Attributes
		{
			class Side_Attribute
			{
				property="DNBT_RespawnForces_Module_side";
				control="Combo";
				displayName="Side";
				typeName="STRING";
				defaultValue="'west'";
				expression="_this setVariable ['_side', _value];";
				class values
				{
					class west { name="BLUFOR"; value="west"; default=1; };
					class east { name="OPFOR"; value="east"; };
					class resistance { name="INDEPENDENT"; value="resistance"; };
					class civilian { name="CIVILIAN"; value="civilian"; };
				};
			};
			class SpawnAllPoolsMode_Attribute
			{
				property="DNBT_RespawnForces_Module_spawnAllPools";
				control="Checkbox";
				displayName="Spawn All Pools";
				tooltip="If checked, include all synchronised pools, otherwise select at random";
				typeName="NUMBER";
				defaultValue="true";
				expression="_this setVariable ['_spawnAllPools', _value];";
			};
			class SpawnsAtOnce_Attribute
			{
				property="DNBT_RespawnForces_Module_rStrgt";
				control="Edit";
				displayName="Spawns At Once / Waves";
				tooltip="Controls the number of synchronised pools to spawn in random mode, number of times to spawn all synchronised pools in spawn all mode.";
				typeName="NUMBER";
				defaultValue="1";
				expression="_this setVariable ['_rStrgt', _value];";
			};
			class SpawnRadius_Attribute
			{
				property="DNBT_RespawnForces_Module_SpawnRadius";
				control="Edit";
				displayName="Spawn Radius";
				typeName="NUMBER";
				defaultValue="300";
				expression="_this setVariable ['_SpawnRadius', _value];";
			};
			class MaxSpot_Attribute
			{
				property="DNBT_RespawnForces_Module_maxSpot";
				control="Checkbox";
				displayName="Maximise Spotting Capabilities";
				tooltip="If checked, sets all spawned units to maximum spotting distance and minimum spotting reaction times.";
				typeName="NUMBER";
				defaultValue="true";
				expression="_this setVariable ['_maxSpot', _value];";
			};
			class Threshold_Attribute
			{
				property="DNBT_RespawnForces_Module_threshold";
				control="Edit";
				displayName="Respawn Threshold";
				tooltip="Ratio of remaining power to starting power at which to spawn new wave";
				typeName="NUMBER";
				defaultValue="0.4";
				expression="_this setVariable ['_threshold', _value];";
			};
			class CustomBasePower_Attribute
			{
				property="DNBT_RespawnForces_Module_customBasePower";
				control="Edit";
				displayName="Custom Base Power";
				tooltip="Set custom starting base power, set to -1 for automatic";
				typeName="NUMBER";
				defaultValue="-1";
				expression="_this setVariable ['_customBasePower', _value];";
			};
			class PlayerRange_Attribute
			{
				property="DNBT_RespawnForces_Module_playerRange";
				control="Edit";
				displayName="Player Disable Range";
				typeName="NUMBER";
				defaultValue="0";
				expression="_this setVariable ['_playerRange', _value];";
			};
			class ExtraArgs_Attribute
			{
				property="DNBT_RespawnForces_Module_ExtraArgs";
				control="Edit";
				displayName="Arguments";
				typeName="STRING";
				defaultValue="''";
				expression="_this setVariable ['_ExtraArgs', _value];";
			};
		};

		class ModuleDescription
		{
			description="Spawns forces from the compiler pool. Can toggle between dynamic selection waves or whole-pool dumping.";
			sync[]={};
		};
	};

	// ==========================================
	// 4. PLAYER SPAWN HANDLER MODULE
	// ==========================================
	class DNBT_PlayerSpawnHandler: Module_F
	{
		scope=2;
		displayName="DNBT Player Spawn Handler";
		author="DNBT";
		category="DNBT_Spawn_MODULES";
		icon="\spawn\icon_spawn_ca.paa";
		function="DNBT_fnc_PlayerSpawnHandler";
		functionPriority=3;
		isGlobal=0;
		isTriggerActivated=1;
		isDisposable=1;

		class Attributes
		{
			class Side_Attribute
			{
				property="DNBT_PlayerSpawnHandler_side";
				control="Combo";
				displayName="Side";
				typeName="STRING";
				defaultValue="'west'";
				expression="_this setVariable ['_side', _value];";
				class values
				{
					class west { name="BLUFOR"; value="west"; default=1; };
					class east { name="OPFOR"; value="east"; };
					class resistance { name="INDEPENDENT"; value="resistance"; };
					class civilian { name="CIVILIAN"; value="civilian"; };
				};
			};
			class SpawnRadius_Attribute
			{
				property="DNBT_PlayerSpawnHandler_SpawnRadius";
				control="Edit";
				displayName="Spawn Radius";
				typeName="NUMBER";
				defaultValue="50";
				expression="_this setVariable ['_SpawnRadius', _value];";
			};
			class MaxSpot_Attribute
			{
				property="DNBT_PlayerSpawnHandler_maxSpot";
				control="Checkbox";
				displayName="Maximise Spotting Capabilities";
				tooltip="If checked, sets all spawned units to maximum spotting distance and minimum spotting reaction times.";
				typeName="NUMBER";
				defaultValue="true";
				expression="_this setVariable ['_maxSpot', _value];";
			};
			class ExtraArgs_Attribute
			{
				property="DNBT_PlayerSpawnHandler_ExtraArgs";
				control="Edit";
				displayName="Arguments";
				typeName="STRING";
				defaultValue="''";
				expression="_this setVariable ['_ExtraArgs', _value];";
			};
		};

		class ModuleDescription
		{
			description="Spawns non-player compiled groups at start. Upon global variable trigger, respawns secondary groups, restores player loadout/vehicle, and reconstructs player group.";
			sync[]={};
		};
	};

	// ==========================================
	// 5. CRITICAL ASSET SPAWNER MODULE
	// ==========================================
	class DNBT_CriticalAssetSpawner_Module: Module_F
	{
		scope=2;
		displayName="DNBT Critical Asset Spawner";
		author="DNBT";
		category="DNBT_Spawn_MODULES";
		icon="\spawn\icon_spawn_ca.paa";
		function="DNBT_fnc_CriticalAssetSpawner";
		functionPriority=3;
		isGlobal=0;
		isTriggerActivated=1;
		isDisposable=1;

		class Attributes
		{
			class Side_Attribute
			{
				property="DNBT_CriticalAssetSpawner_Module_side";
				control="Combo";
				displayName="Side";
				typeName="STRING";
				defaultValue="'west'";
				expression="_this setVariable ['_side', _value];";
				class values
				{
					class west { name="BLUFOR"; value="west"; default=1; };
					class east { name="OPFOR"; value="east"; };
					class resistance { name="INDEPENDENT"; value="resistance"; };
					class civilian { name="CIVILIAN"; value="civilian"; };
				};
			};
			class TargetCount_Attribute
			{
				property="DNBT_CriticalAssetSpawner_Module_targetCount";
				control="Edit";
				displayName="Target Asset Count";
				tooltip="The constant number of active groups this module will maintain.";
				typeName="NUMBER";
				defaultValue="3";
				expression="_this setVariable ['_targetCount', _value];";
			};
			class SpawnRadius_Attribute
			{
				property="DNBT_CriticalAssetSpawner_Module_SpawnRadius";
				control="Edit";
				displayName="Spawn Radius";
				typeName="NUMBER";
				defaultValue="50";
				expression="_this setVariable ['_SpawnRadius', _value];";
			};
			class MaxSpot_Attribute
			{
				property="DNBT_CriticalAssetSpawner_Module_maxSpot";
				control="Checkbox";
				displayName="Maximise Spotting Capabilities";
				typeName="NUMBER";
				defaultValue="true";
				expression="_this setVariable ['_maxSpot', _value];";
			};
			class ExtraArgs_Attribute
			{
				property="DNBT_CriticalAssetSpawner_Module_ExtraArgs";
				control="Edit";
				displayName="Arguments";
				typeName="STRING";
				defaultValue="''";
				expression="_this setVariable ['_ExtraArgs', _value];";
			};
		};

		class ModuleDescription
		{
			description="Spawns and automatically replenishes a set number of critical assets from synchronized compilers.";
			sync[]={};
		};
	};
};

class CfgFunctions
{
	class DNBT
	{
		class Modules
		{
			class AssetCompiler
			{
				description="AssetCompiler";
				file="\spawn\assetCompiler.sqf";
			};

			class reinf
			{
				description="Unified Spawn Script Handler";
				file="\spawn\reinforcements.sqf";
			};

			class reinfi
			{
				description="REINF1";
				file="\spawn\rInit.sqf";
				preinit=1;
			};

			class PlayerSpawnHandler
			{
				description="Player Spawn Handler";
				file="\spawn\playerSpawnHandler.sqf";
			};

			class CriticalAssetSpawner
			{
				description="Critical Asset Spawner";
				file="\spawn\criticalAssetSpawner.sqf";
			};
		};	
	};
};