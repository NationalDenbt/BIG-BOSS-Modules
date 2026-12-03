class CfgPatches
{
    class DNBT_Framework_Modules
    {
        units[] = {"DNBT_ModuleCommander1", "DNBT_ModuleCommander2"};
        requiredVersion = 1.0;
        requiredAddons[] = {"A3_Modules_F", "3DEN"};
    };
};

class CfgFactionClasses
{
    class NO_CATEGORY;
    class DNBT_Commander_MODULES: NO_CATEGORY
    {
        displayName = "DNBT Commanders";
        priority = 2;
        side = 7;
    };
};

class CfgFunctions
{
    class DNBT
    {
        class CommanderModule
        {
            class initCommanderModule 
            {
                file = "\commander\initCommanderModule.sqf";
            };
        };
    };
};

class CfgVehicles
{
    class Module_F;

    // ==========================================
    // 1. COMMANDER 1 MODULE
    // ==========================================
    class DNBT_ModuleCommander1: Module_F
    {
        scope = 2; 
        displayName = "DNBT Commander 1";
        category = "DNBT_Commander_MODULES";
        icon = "\commander\icon_commander1_ca.paa";
        function = "DNBT_fnc_initCommanderModule";
        functionPriority = 1; 
        isGlobal = 0; 
        isTriggerActivated = 0;
        isDisposable = 0;

        class Attributes
        {
            class Commander1Side_Attribute
            {
                property = "DNBT_ModuleCommander1Settings_side";
                control = "Combo";
                displayName = "Commander Side";
                typeName = "STRING";
                defaultValue = "'west'";
                expression = "_this setVariable ['_side', _value];";
                class values
                {
                    class west { name = "BLUFOR"; value = "west"; default = 1; };
                    class east { name = "OPFOR"; value = "east"; };
                    class resistance { name = "INDEPENDENT"; value = "resistance"; };
                };
            };

            class Commander1ShowDeployTracking_Attribute
            {
                property = "DNBT_ModuleCommander1Settings_showDeployTracking";
                control = "Checkbox";
                displayName = "Show Deployment Tracking";
                tooltip = "Display debug deployment markers for squads commanded by Commander 1";
                typeName = "NUMBER";
                defaultValue = "true";
                expression = "_this setVariable ['_showDeployTracking', _value];";
            };

            class Commander1DefendOnly_Attribute
            {
                property = "DNBT_ModuleCommander1Settings_defendOnly";
                control = "Checkbox";
                displayName = "Defend Only";
                tooltip = "When active, this commander can defend and retake objectives but cannot deep capture objectives to advance the frontline";
                typeName = "NUMBER";
                defaultValue = "false";
                expression = "_this setVariable ['_defendOnly', _value];";
            };

            class Commander1ShowMarker_Attribute
            {
                property = "DNBT_ModuleCommander1Settings_showMarker";
                control = "Checkbox";
                displayName = "Show HQ Marker";
                tooltip = "Display an HQ marker colored to the commander's side at the module location";
                typeName = "NUMBER";
                defaultValue = "true";
                expression = "_this setVariable ['_showMarker', _value];";
            };

            class Commander1Flag_Attribute
            {
                property = "DNBT_ModuleCommander1Settings_flag";
                control = "FlagTexture";
                displayName = "Commander Flag";
                tooltip = "Select the flag for the commander";
                typeName = "STRING";
                defaultValue = "'\A3\Data_F\Flags\Flag_nato_CO.paa'";
                expression = "_this setVariable ['_flag', _value];";
            };
        };
    };

    // ==========================================
    // 2. COMMANDER 2 MODULE
    // ==========================================
    class DNBT_ModuleCommander2: Module_F
    {
        scope = 2; 
        displayName = "DNBT Commander 2";
        category = "DNBT_Commander_MODULES";
        icon = "\commander\icon_commander2_ca.paa";
        function = "DNBT_fnc_initCommanderModule";
        functionPriority = 1; 
        isGlobal = 0; 
        isTriggerActivated = 0;
        isDisposable = 0;

        class Attributes
        {
            class Commander2Side_Attribute
            {
                property = "DNBT_Module2CommanderSettings_side";
                control = "Combo";
                displayName = "Commander Side";
                typeName = "STRING";
                defaultValue = "'east'";
                expression = "_this setVariable ['_side', _value];";
                class values
                {
                    class west { name = "BLUFOR"; value = "west"; };
                    class east { name = "OPFOR"; value = "east"; default = 1; };
                    class resistance { name = "INDEPENDENT"; value = "resistance"; };
                };
            };

            class Commander2ShowDeployTracking_Attribute
            {
                property = "DNBT_Module2CommanderSettings_showDeployTracking";
                control = "Checkbox";
                displayName = "Show Deployment Tracking";
                tooltip = "Display debug deployment markers for squads commanded by Commander 2";
                typeName = "NUMBER";
                defaultValue = "true";
                expression = "_this setVariable ['_showDeployTracking', _value];";
            };

            class Commander2DefendOnly_Attribute
            {
                property = "DNBT_Module2CommanderSettings_defendOnly";
                control = "Checkbox";
                displayName = "Defend Only";
                tooltip = "When active, this commander can defend and retake objectives but cannot deep capture objectives to advance the frontline";
                typeName = "NUMBER";
                defaultValue = "false";
                expression = "_this setVariable ['_defendOnly', _value];";
            };

            class Commander2ShowMarker_Attribute
            {
                property = "DNBT_Module2CommanderSettings_showMarker";
                control = "Checkbox";
                displayName = "Show HQ Marker";
                tooltip = "Display an HQ marker colored to the commander's side at the module location";
                typeName = "NUMBER";
                defaultValue = "true";
                expression = "_this setVariable ['_showMarker', _value];";
            };

            class Commander2Flag_Attribute
            {
                property = "DNBT_ModuleCommander2Settings_flag";
                control = "FlagTexture";
                displayName = "Commander Flag";
                tooltip = "Select the flag for the commander";
                typeName = "STRING";
                defaultValue = "'\A3\Data_F\Flags\Flag_csat_CO.paa'";
                expression = "_this setVariable ['_flag', _value];";
            };
        };
    };
};