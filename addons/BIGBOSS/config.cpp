#include "CfgFunctions.hpp"

class CfgPatches
{
    class DNBT_BIGBOSS_Module
    {
        units[] = {"DNBT_ModuleBIGBOSS"};
        requiredVersion = 1.0;
        requiredAddons[] = {"A3_Modules_F", "3DEN"};
    };
};

class CfgFactionClasses
{
    class NO_CATEGORY;
    class DNBT_BIGBOSS_MODULES: NO_CATEGORY
    {
        displayName = "DNBT BIG BOSS";
        priority = 2;
        side = 7;
    };
};

class CfgVehicles
{
    class Module_F;

    class DNBT_ModuleBIGBOSS: Module_F
    {
        scope = 2;
        displayName = "DNBT BIG BOSS";
        author = "DNBT";
        category = "DNBT_BIGBOSS_MODULES";
        icon = "\BIGBOSS\icon_bigboss_ca.paa";
        function = "DNBT_fnc_initBIGBOSS";
        functionPriority = 10; // Runs after Commander, Objective, and Spawn modules initialize
        isGlobal = 0;         // Server-only execution
        isTriggerActivated = 1; // Starts immediately if unsynced, or waits for synced trigger(s)
        isDisposable = 1;

        class Attributes
        {
            class StartupDelay_Attribute
            {
                property = "DNBT_ModuleBIGBOSS_startupDelay";
                control = "Edit";
                displayName = "Startup Delay";
                tooltip = "Seconds to wait at mission start before BIG BOSS initializes";
                typeName = "NUMBER";
                defaultValue = "1";
                expression = "_this setVariable ['_startupDelay', _value];";
            };
            
            class TurnTime_Attribute
            {
                property = "DNBT_ModuleBIGBOSS_turnTime";
                control = "Edit";
                displayName = "Turn Duration";
                tooltip = "Seconds between BIG BOSS turns";
                typeName = "NUMBER";
                defaultValue = "120";
                expression = "_this setVariable ['_turnTime', _value];";
            };

            class IdleRedeploy_Attribute
            {
                property = "DNBT_ModuleBIGBOSS_idleRedeploy";
                control = "Edit";
                displayName = "Idle Redeploy";
                tooltip = "Number of idle turns before a stationed squad is pulled back to redeploy";
                typeName = "NUMBER";
                defaultValue = "2";
                expression = "_this setVariable ['_idleRedeploy', _value];";
            };

            class ExhaustThreshold_Attribute
            {
                property = "DNBT_ModuleBIGBOSS_exhaustThreshold";
                control = "Edit";
                displayName = "Group Exhaustion Threshold";
                tooltip = "Strength ratio below which depleted groups are deregistered";
                typeName = "NUMBER";
                defaultValue = "0.25";
                expression = "_this setVariable ['_exhaustThreshold', _value];";
            };

            class UnloadDebug_Attribute
            {
                property = "DNBT_ModuleBIGBOSS_unloadDebug";
                control = "Checkbox";
                displayName = "Show Unload Point Markers";
                tooltip = "Display debug markers for all unload positions and intermediate routes";
                typeName = "NUMBER";
                defaultValue = "false";
                expression = "_this setVariable ['_unloadDebug', _value];";
            };

            class MapDebug_Attribute
            {
                property = "DNBT_ModuleBIGBOSS_mapDebug";
                control = "Combo";
                displayName = "Terrain Debug";
				typeName="STRING";
				defaultValue="'0'";
				expression = "_this setVariable ['_mapDebug', _value];";
                class values
                {
                    class NONE     { name = "None"; value = "0"; default = 1; };
                    class BOUNDARY { name = "Boundary"; value = "1"; };
                    class FULL     { name = "Full"; value = "2"; };
                };
            };

            class HudMode_Attribute
            {
                property = "DNBT_ModuleBIGBOSS_hudMode";
                control = "Combo";
                displayName = "Dialog Display";
                tooltip = "Controls the on-screen turn telemetry hint";
                typeName = "STRING";
                defaultValue = "'1'";
                expression = "_this setVariable ['_hudMode', _value];";
                class values
                {
                    class NONE    { name = "None"; value = "0"; };
                    class SIMPLE  { name = "Simple"; value = "1"; default = 1; };
                    class FULL    { name = "Full"; value = "2"; };
                };
            };
        };

        class ModuleDescription
        {
            description = "BIG BOSS controller. Place once per mission.";
            sync[] = {};
        };
    };
};