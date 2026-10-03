class CfgPatches
{
    class DNBT_Framework_Modules
    {
        units[] = {"DNBT_ModuleCommanderSettings"};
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
    class DNBT_ModuleCommanderSettings: Module_F
    {
        scope = 2; 
        displayName = "DNBT Commander Settings";
        category = "DNBT_Commander_MODULES";
        function = "DNBT_fnc_initCommanderModule";
        functionPriority = 1; 
        isGlobal = 1; 
        isTriggerActivated = 0;
        isDisposable = 0;

        class Attributes
        {
            class Commander1Side_Attribute
			{
				property = "DNBT_ModuleCommanderSettings_c1side";
				control = "Combo";
				displayName = "Commander 1 Side";
				typeName = "STRING";
				defaultValue = "'west'";
				expression="_this setVariable ['_side1', _value];";
				class values
				{
					class west { name = "BLUFOR"; value = "west"; default = 1; };
					class east { name = "OPFOR"; value = "east"; };
					class resistance { name = "INDEPENDENT"; value = "resistance"; };
					class civilian { name = "CIVILIAN"; value = "civilian"; };
				};
			};

            class Commander2Side_Attribute
			{
				property = "DNBT_ModuleCommanderSettings_c2side";
				control = "Combo";
				displayName = "Commander 2 Side";
				typeName = "STRING";
				defaultValue = "east";
				defaultValue = "'resistance'";
				expression="_this setVariable ['_side2', _value];";
				class values
				{
					class west { name = "BLUFOR"; value = "west"; };
					class east { name = "OPFOR"; value = "east"; default = 1; };
					class resistance { name = "INDEPENDENT"; value = "resistance"; };
					class civilian { name = "CIVILIAN"; value = "civilian"; };
				};
			};
        };
    };
};
