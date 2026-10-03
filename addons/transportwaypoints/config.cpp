class CfgPatches
{
    class DNBT_Unload_Module
    {
        units[] = {"DNBT_ModuleUnloadPosition"};
        requiredVersion = 1.0;
        requiredAddons[] = {"A3_Modules_F", "3DEN"};
    };
};

class CfgFactionClasses
{
    class NO_CATEGORY;
    class DNBT_Commander_MODULES: NO_CATEGORY
    {
        displayName = "DNBT Commander";
        priority = 2;
        side = 7;
    };
};

class CfgFunctions
{
    class DNBT
    {
        class UnloadSystem
        {
            class initUnloadModule    
            { 
                file = "\transportwaypoints\initUnloadModule.sqf"; 
            };
        };
    };
};

class CfgVehicles
{
    class Module_F;
    class DNBT_ModuleUnloadPosition: Module_F
    {
        scope = 2; 
        displayName = "DNBT Unload Position";
        category = "DNBT_Commander_MODULES";
        function = "DNBT_fnc_initUnloadModule";
        functionPriority = 2; 
        isGlobal = 1; 
        isTriggerActivated = 0;
        isDisposable = 0;

        class Attributes
        {
            class UnloadSide_Attribute
            {
                property = "DNBT_ModuleUnloadPosition_side";
                control = "Combo";
                displayName = "Owner Side";
                description = "Which commander side handles troop drops at this spot";
                typeName = "STRING";
                defaultValue = "'west'";
                expression = "_this setVariable ['_side',_value];";
                class values
                {
                    class west { name = "BLUFOR"; value = "west"; default = 1; };
                    class east { name = "OPFOR"; value = "east"; };
                    class resistance { name = "INDEPENDENT"; value = "resistance"; };
                    class civilian { name = "CIVILIAN"; value = "civilian"; };
                };
            };
        };
    };

    class DNBT_ModuleIntermediateWaypoint: Module_F
    {
        scope = 2;
        displayName = "DNBT Intermediate Waypoint";
        description = "Sync this module to a DNBT Unload Position module to create an intermediate route step.";
        category = "DNBT_Commander_MODULES";
        function = ""; 
        isGlobal = 1;
        isTriggerActivated = 0;
        isDisposable = 0;
    };
};