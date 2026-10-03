class CfgPatches
{
    class DNBT_Objective_Module
    {
        units[] = {
            "DNBT_ModuleObjective",
            "DNBT_ModuleObjectiveSettings"
        };
        requiredVersion = 1.0;
        requiredAddons[] = {"A3_Modules_F", "3DEN"};
    };
};

class CfgFactionClasses
{
    class NO_CATEGORY;
    class DNBT_Objective_MODULES: NO_CATEGORY
    {
        displayName = "DNBT Objectives";
        priority = 2;
        side = 7;
    };
};

class CfgFunctions
{
    class DNBT
    {
        class ObjectiveSystem
        {
            class initObjectiveModule    
            { 
                file = "\objectives\initObjectiveModule.sqf"; 
            };

            class objectiveSettings    
            { 
                file = "\objectives\objectiveSettings.sqf"; 
            };
        };
    };
};

class CfgVehicles
{
    class Module_F;

    // ==========================================
	// 1. OBJECTIVE MODULE
	// ==========================================
    class DNBT_ModuleObjective: Module_F
    {
        scope = 2; 
        displayName = "DNBT Objective";
        category = "DNBT_Objective_MODULES";
        function = "DNBT_fnc_initObjectiveModule";
        functionPriority = 2; 
        isGlobal = 1; 
        isTriggerActivated = 0;
        isDisposable = 0;

        class Attributes
        {
            class ObjectiveSide_Attribute
            {
                property = "DNBT_Objective_side";
                control = "Combo";
                displayName = "Objective Control";
                description = "Set side to control objective at mission start";
                typeName = "STRING";
                defaultValue = "'civilian'";
                expression = "_this setVariable ['_side',_value];";
                class values
                {
                    class west { name = "BLUFOR"; value = "west"; };
                    class east { name = "OPFOR"; value = "east"; };
                    class resistance { name = "INDEPENDENT"; value = "resistance"; };
                    class civilian { name = "NONE"; value = "civilian"; default = 1; };
                };
            };

            class ObjectiveAxis_Attribute
            {
                property="DNBT_Objective_axis";
                control="Edit";
                displayName="Objective direction";
                typeName="NUMBER";
                defaultValue="0";
                expression="_this setVariable ['_direction', _value];";
            };
        };
    };

    // ==========================================
	// 2. GLOBAL OBJECTIVE SETTINGS MODULE
	// ==========================================
    class DNBT_ModuleObjectiveSettings: Module_F
    {
        scope = 2; 
        displayName = "DNBT Objective Settings";
        category = "DNBT_Objective_MODULES";
        function = "DNBT_fnc_objectiveSettings";
        functionPriority = 1; 
        isGlobal = 1; 
        isTriggerActivated = 0;
        isDisposable = 0;

        class Attributes
        {
            class RadiusObjectivePoint_Attribute
            {
                property="DNBT_Objective_RadiusObjectivePoint";
                control="Edit";
                displayName="Radius of objective capture zone (metres)";
                typeName="NUMBER";
                defaultValue="100";
                expression="_this setVariable ['_RadiusObjectivePoint', _value];";
            };
            class WidthObjectiveCentre_Attribute
            {
                property="DNBT_Objective_WidthObjectiveCentre";
                control="Edit";
                displayName="Width of objective centre zone (grid squares)";
                typeName="NUMBER";
                defaultValue="7";
                expression="_this setVariable ['_WidthObjectiveCentre', _value];";
            };
            class WidthCentre_Attribute
            {
                property="DNBT_Objective_WidthCentre";
                control="Edit";
                displayName="Width of centre staging zones (grid squares)";
                typeName="NUMBER";
                defaultValue="9";
                expression="_this setVariable ['_WidthCentre', _value];";
            };
            class DepthCentre_Attribute
            {
                property="DNBT_Objective_DepthCentre";
                control="Edit";
                displayName="Depth of centre staging zones (grid squares)";
                typeName="NUMBER";
                defaultValue="4";
                expression="_this setVariable ['_DepthCentre', _value];";
            };
            class WidthFlank_Attribute
            {
                property="DNBT_Objective_WidthFlank";
                control="Edit";
                displayName="Width of objective flank zones (grid squares)";
                typeName="NUMBER";
                defaultValue="6";
                expression="_this setVariable ['_WidthFlank', _value];";
            };
            class DepthFlank_Attribute
            {
                property="DNBT_Objective_DepthFlank";
                control="Edit";
                displayName="Depth of objective flank zones (grid squares)";
                typeName="NUMBER";
                defaultValue="4";
                expression="_this setVariable ['_DepthFlank', _value];";
            };
            class OffsetFlank_Attribute
            {
                property="DNBT_Objective_OffsetFlank";
                control="Edit";
                displayName="Offset of objective flank zones (grid squares)";
                typeName="NUMBER";
                defaultValue="2";
                expression="_this setVariable ['_OffsetFlank', _value];";
            };
            class DebugMode_Attribute
            {
                property = "DNBT_Objective_DebugMode";
                control = "Combo";
                displayName = "Debug Mode";
                description = "Set debug mode for drawing objective markers";
                typeName = "STRING";
                defaultValue = "'2'";
                expression = "_this setVariable ['_debug',_value];";
                class values
                {
                    class none { name = "None"; value = "0"; };
                    class centre { name = "Centre point only"; value = "1"; };
                    class outlines { name = "Centre point and zone outlines"; value = "2"; default = 1; };
                    class terrain { name = "Terrain squares only"; value = "3"; };
                    class all { name = "All"; value = "4"; };
                };
            };
        };
    };
};