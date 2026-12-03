class CfgPatches
{
    class DNBT_Objective_Module
    {
        units[] = {
            "DNBT_ModuleObjective",
            "DNBT_ModuleObjectiveSettings",
            "DNBT_ModuleObjectiveGeometrySettings"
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

            class objectiveGeometrySettings
            {
                file = "\objectives\objectiveGeometrySettings.sqf";
            };

            class objectiveConditions
            {
                file = "\objectives\objectiveConditions.sqf";
            };

            class objectiveActivation
            {
                file = "\objectives\objectiveActivation.sqf";
            };

            class buildObjectiveGraph
            {
                file = "\objectives\buildObjectiveGraph.sqf";
                postInit = 1;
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
        icon="\objectives\icon_objective_ca.paa";
        function = "DNBT_fnc_initObjectiveModule";
        functionPriority = 2; 
        isGlobal = 0; 
        isTriggerActivated = 0;
        isDisposable = 0;

        class Attributes
        {
            class ObjectiveSide_Attribute
            {
                property = "DNBT_Objective_side";
                control = "Combo";
                displayName = "Objective Control";
                tooltip = "Set side to control objective at mission start";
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

            class AutoDir_Attribute
			{
				property="DNBT_Objective_autoDir";
				control="Checkbox";
				displayName="Automatic Alignment";
				tooltip="Automatically align module with commanders";
				typeName="NUMBER";
				defaultValue="true";
				expression="_this setVariable ['_autoDir', _value];";
			};

            class ObjectiveAxis_Attribute
            {
                property="DNBT_Objective_axis";
                control="Edit";
                displayName="Objective direction";
                tooltip="Set direction in degrees if automatic alignment unchecked.";
                typeName="NUMBER";
                defaultValue="0";
                expression="_this setVariable ['_direction', _value];";
            };
        };
    };

    // ==========================================
    // 2. OBJECTIVE SETTINGS MODULE (CAPTURE & FRONTLINE RULES)
    // ==========================================
    class DNBT_ModuleObjectiveSettings: Module_F
    {
        scope = 2; 
        displayName = "DNBT Objective Settings";
        category = "DNBT_Objective_MODULES";
        function = "DNBT_fnc_objectiveSettings";
        functionPriority = 1; 
        isGlobal = 0; 
        isTriggerActivated = 0;
        isDisposable = 0;

        class Attributes
        {
            class CaptureTime_Attribute
            {
                property="DNBT_Objective_CaptureTime";
                control="Edit";
                displayName="Capture Time (seconds)";
                typeName="NUMBER";
                defaultValue="120";
                expression="_this setVariable ['_CaptureTime', _value];";
            };
            class HoldTurns_Attribute
            {
                property = "DNBT_Objective_HoldTurns";
                control = "Edit";
                displayName = "Hold Turns to Advance Frontline";
                tooltip = "Consecutive turns an active objective must be held before deactivating and advancing to the next objective.";
                typeName = "NUMBER";
                defaultValue = "5";
                expression = "_this setVariable ['_HoldTurns', _value];";
            };
            class ActivationMode_Attribute
            {
                property = "DNBT_Objective_ActivationMode";
                control = "Combo";
                displayName = "Path Merge Requirement";
                tooltip = "Controls whether ANY or ALL connected prerequisite objectives must be held before unlocking the next objective.";
                typeName = "STRING";
                defaultValue = "'ALL'";
                expression = "_this setVariable ['_ActivationMode', _value];";
                class values
                {
                    class any { name = "ANY Connected Objective (OR)"; value = "ANY"; };
                    class all { name = "ALL Connected Objectives (AND)"; value = "ALL"; default = 1; };
                };
            };
        };
    };

    // ==========================================
    // 3. OBJECTIVE GEOMETRY SETTINGS MODULE (ZONES & DEBUG)
    // ==========================================
    class DNBT_ModuleObjectiveGeometrySettings: Module_F
    {
        scope = 2; 
        displayName = "DNBT Objective Geometry Settings";
        category = "DNBT_Objective_MODULES";
        function = "DNBT_fnc_objectiveGeometrySettings";
        functionPriority = 1; 
        isGlobal = 0; 
        isTriggerActivated = 0;
        isDisposable = 0;

        class Attributes
        {
            class RadiusObjectivePoint_Attribute
            {
                property="DNBT_Objective_RadiusObjectivePoint";
                control="Edit";
                displayName="Radius of objective capture zone";
                tooltip="Metres";
                typeName="NUMBER";
                defaultValue="100";
                expression="_this setVariable ['_RadiusObjectivePoint', _value];";
            };
            class WidthObjectiveCentre_Attribute
            {
                property="DNBT_Objective_WidthObjectiveCentre";
                control="Edit";
                displayName="Width of objective centre zone";
                tooltip="Grid squares";
                typeName="NUMBER";
                defaultValue="5";
                expression="_this setVariable ['_WidthObjectiveCentre', _value];";
            };
            class WidthCentre_Attribute
            {
                property="DNBT_Objective_WidthCentre";
                control="Edit";
                displayName="Width of centre staging zones";
                tooltip="Grid squares";
                typeName="NUMBER";
                defaultValue="7";
                expression="_this setVariable ['_WidthCentre', _value];";
            };
            class DepthCentre_Attribute
            {
                property="DNBT_Objective_DepthCentre";
                control="Edit";
                displayName="Depth of centre staging zones";
                tooltip="Grid squares";
                typeName="NUMBER";
                defaultValue="4";
                expression="_this setVariable ['_DepthCentre', _value];";
            };
            class WidthFlank_Attribute
            {
                property="DNBT_Objective_WidthFlank";
                control="Edit";
                displayName="Width of objective flank zones";
                tooltip="Grid squares";
                typeName="NUMBER";
                defaultValue="4";
                expression="_this setVariable ['_WidthFlank', _value];";
            };
            class DepthFlank_Attribute
            {
                property="DNBT_Objective_DepthFlank";
                control="Edit";
                displayName="Depth of objective flank zones";
                tooltip="Grid squares";
                typeName="NUMBER";
                defaultValue="4";
                expression="_this setVariable ['_DepthFlank', _value];";
            };
            class OffsetFlank_Attribute
            {
                property="DNBT_Objective_OffsetFlank";
                control="Edit";
                displayName="Offset of objective flank zones";
                tooltip="Grid squares";
                typeName="NUMBER";
                defaultValue="1";
                expression="_this setVariable ['_OffsetFlank', _value];";
            };
            class DebugMode_Attribute
            {
                property = "DNBT_Objective_DebugMode";
                control = "Combo";
                displayName = "Debug Mode";
                tooltip = "Set debug mode for drawing objective markers";
                typeName = "STRING";
                defaultValue = "'2'";
                expression = "_this setVariable ['_debug',_value];";
                class values
                {
                    class none { name = "None"; value = "0"; };
                    class centre { name = "Centre Point Only"; value = "1"; };
                    class outlines { name = "Centre Point and Zones"; value = "2"; default = 1; };
                    class terrain { name = "Terrain Squares Only"; value = "3"; };
                    class all { name = "All"; value = "4"; };
                };
            };
        };
    };
};