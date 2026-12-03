class CfgPatches
{
	class DNBT_Types
	{
		author="DNBT";
		name="DNBT_Types";
		units[]={
			"DNBT_Module_Type_INF",
			"DNBT_Module_Type_IAT",
			"DNBT_Module_Type_IAA",
			"DNBT_Module_Type_IRC",
			"DNBT_Module_Type_IAS",
			"DNBT_Module_Type_LTV",
			"DNBT_Module_Type_APC",
			"DNBT_Module_Type_IFV",
			"DNBT_Module_Type_TNK",
			"DNBT_Module_Type_VAT",
			"DNBT_Module_Type_VRC",
			"DNBT_Module_Type_VAA"
		};
		requiredVersion=1.0;
		requiredAddons[]={"A3_Modules_F"};
		version="4.02";
		weapons[]={};
	};
	class DNBT_Types_Aux
	{
		author="DNBT";
		name="DNBT_Types_Aux";
		units[]={
			"DNBT_Module_Type_AXL",
			"DNBT_Module_Type_AXH",
			"DNBT_Module_Type_VSP"
		};
		requiredVersion=1.0;
		requiredAddons[]={"A3_Modules_F"};
		version="4.02";
		weapons[]={};
	};
};

class CfgFactionClasses
{
	class NO_CATEGORY;
	class DNBT_Types_MODULES: NO_CATEGORY
	{
		displayName="DNBT Types";
	};
	class DNBT_Types_Aux_MODULES: NO_CATEGORY
	{
		displayName="DNBT Types Aux";
	};
};

class CfgVehicles
{
	class Logic;
	class Module_F: Logic
	{
		class AttributesBase
		{
			class Default;
		};
		class ModuleDescription;
	};
	
	// ==========================================
	// 1. INF GENERIC INFANTRY TYPE ASSIGNER MODULE
	// ==========================================
	class DNBT_Module_Type_INF: Module_F
	{
		scope=2;
		displayName="INFANTRY: Generic Infantry";
		author="DNBT";
		category="DNBT_Types_MODULES";
		icon = "\types\icon_type_ca.paa";
		function="DNBT_fnc_VarAssigner";
		functionPriority=1; 
		isGlobal=0;
		isTriggerActivated=0;
		isDisposable=1;

		class Attributes: AttributesBase
		{
			class ModuleDescription: ModuleDescription 
			{
				control = "ModuleInfo";
				property="DNBT_Module_Type_INF_Val";
				typeName="STRING";
				defaultValue="'INF'"; 
				expression="_this setVariable ['_assignedType', _value, true];";
			};
		};

		class ModuleDescription: ModuleDescription
		{
			description="Generic infantry, may have AT or AA capabilities for self protection but will not be assigned reactively. Intended for large squads foming the core part of a combat group.<br/><br/>Stamps the 'INF' type tag variable onto all synchronized groups.";
			sync[]={};
		};
	};

	// ==========================================
	// 2. IAT AT INFANTRY TYPE ASSIGNER MODULE
	// ==========================================
	class DNBT_Module_Type_IAT: Module_F
	{
		scope=2;
		displayName="INFANTRY: AT Infantry";
		author="DNBT";
		category="DNBT_Types_MODULES";
		icon = "\types\icon_type_ca.paa";
		function="DNBT_fnc_VarAssigner";
		functionPriority=1; 
		isGlobal=0;
		isTriggerActivated=0;
		isDisposable=1;

		class Attributes: AttributesBase
		{
			class ModuleDescription: ModuleDescription 
			{
				control = "ModuleInfo";
				property="DNBT_Module_Type_IAT_Val";
				typeName="STRING";
				defaultValue="'IAT'"; 
				expression="_this setVariable ['_assignedType', _value, true];";
			};
		};

		// Your master description text framework
		class ModuleDescription: ModuleDescription
		{
			description="Dedicated Anti-Tank teams. Will be assigned responsively to armoured threats, and deployed near roads to form ambushes<br/><br/>Stamps the 'IAT' type tag variable onto all synchronized groups.";
			sync[]={};
		};
	};

	// ==========================================
	// 3. IAA AA INFANTRY TYPE ASSIGNER MODULE
	// ==========================================
	class DNBT_Module_Type_IAA: Module_F
	{
		scope=2;
		displayName="INFANTRY: AA Infantry";
		author="DNBT";
		category="DNBT_Types_MODULES";
		icon = "\types\icon_type_ca.paa";
		function="DNBT_fnc_VarAssigner";
		functionPriority=1; 
		isGlobal=0;
		isTriggerActivated=0;
		isDisposable=1;

		class Attributes: AttributesBase
		{
			class ModuleDescription: ModuleDescription 
			{
				control = "ModuleInfo";
				property="DNBT_Module_Type_IAA_Val";
				typeName="STRING";
				defaultValue="'IAA'"; 
				expression="_this setVariable ['_assignedType', _value, true];";
			};
		};

		class ModuleDescription: ModuleDescription
		{
			description="Decicated Anti-Air teams. Will be assigned to high up, open ground away from from the objective centre. Intended to proveide overwatch coverage.<br/><br/>Stamps the 'IAA' type tag variable onto all synchronized groups.";
			sync[]={};
		};
	};

	// ==========================================
	// 4. IRC RECON INFANTRY TYPE ASSIGNER MODULE
	// ==========================================
	class DNBT_Module_Type_IRC: Module_F
	{
		scope=2;
		displayName="INFANTRY: Recon Infantry";
		author="DNBT";
		category="DNBT_Types_MODULES";
		icon = "\types\icon_type_ca.paa";
		function="DNBT_fnc_VarAssigner";
		functionPriority=1; 
		isGlobal=0;
		isTriggerActivated=0;
		isDisposable=1;

		class Attributes: AttributesBase
		{
			class ModuleDescription: ModuleDescription 
			{
				control = "ModuleInfo";
				property="DNBT_Module_Type_IRC_Val";
				typeName="STRING";
				defaultValue="'IRC'"; 
				expression="_this setVariable ['_assignedType', _value, true];";
			};
		};

		class ModuleDescription: ModuleDescription
		{
			description="Recon infanty. Will be assigned to hilltops, forests and deep flanks. These teams may also be sent on special missions off-objective.<br/><br/>Stamps the 'IRC' type tag variable onto all synchronized groups.";
			sync[]={};
		};
	};

	// ==========================================
	// 5. IAS ASSAULT INFANTRY TYPE ASSIGNER MODULE
	// ==========================================
	class DNBT_Module_Type_IAS: Module_F
	{
		scope=2;
		displayName="INFANTRY: Assault Infantry";
		author="DNBT";
		category="DNBT_Types_MODULES";
		icon = "\types\icon_type_ca.paa";
		function="DNBT_fnc_VarAssigner";
		functionPriority=1; 
		isGlobal=0;
		isTriggerActivated=0;
		isDisposable=1;

		class Attributes: AttributesBase
		{
			class ModuleDescription: ModuleDescription 
			{
				control = "ModuleInfo";
				property="DNBT_Module_Type_IAS_Val";
				typeName="STRING";
				defaultValue="'IAS'"; 
				expression="_this setVariable ['_assignedType', _value, true];";
			};
		};

		class ModuleDescription: ModuleDescription
		{
			description="Assault infantry. Assigned to urban areas and main objectives. Intended to fight close up. Shotguns, AT grneades, etc.<br/><br/>Stamps the 'IAS' type tag variable onto all synchronized groups.";
			sync[]={};
		};
	};

	// ==========================================
	// 6. LTV LIGHT VEHICLE TYPE ASSIGNER MODULE
	// ==========================================
	class DNBT_Module_Type_LTV: Module_F
	{
		scope=2;
		displayName="TRANSPORT: Light Vehicle";
		author="DNBT";
		category="DNBT_Types_MODULES";
		icon = "\types\icon_type_ca.paa";
		function="DNBT_fnc_VarAssigner";
		functionPriority=1; 
		isGlobal=0;
		isTriggerActivated=0;
		isDisposable=1;

		class Attributes: AttributesBase
		{
			class ModuleDescription: ModuleDescription 
			{
				control = "ModuleInfo";
				property="DNBT_Module_Type_LTV_Val";
				typeName="STRING";
				defaultValue="'LTV'"; 
				expression="_this setVariable ['_assignedType', _value, true];";
			};
		};

		class ModuleDescription: ModuleDescription
		{
			description="Light transport vehicle. Lightly armoured or unarmoured armed vehicle. <br/><br/>Stamps the 'LTV' type tag variable onto all synchronized groups.";
			sync[]={};
		};
	};

	// ==========================================
	// 7. APC TYPE ASSIGNER MODULE
	// ==========================================
	class DNBT_Module_Type_APC: Module_F
	{
		scope=2;
		displayName="TRANSPORT: APC";
		author="DNBT";
		category="DNBT_Types_MODULES";
		icon = "\types\icon_type_ca.paa";
		function="DNBT_fnc_VarAssigner";
		functionPriority=1; 
		isGlobal=0;
		isTriggerActivated=0;
		isDisposable=1;

		class Attributes: AttributesBase
		{
			class ModuleDescription: ModuleDescription 
			{
				control = "ModuleInfo";
				property="DNBT_Module_Type_APC_Val";
				typeName="STRING";
				defaultValue="'APC'"; 
				expression="_this setVariable ['_assignedType', _value, true];";
			};
		};

		class ModuleDescription: ModuleDescription
		{
			description="Armoured but lightly armed transport vehicle.<br/><br/>Stamps the 'APC' type tag variable onto all synchronized groups.";
			sync[]={};
		};
	};

	// ==========================================
	// 8. IFV TYPE ASSIGNER MODULE
	// ==========================================
	class DNBT_Module_Type_IFV: Module_F
	{
		scope=2;
		displayName="TRANSPORT: IFV";
		author="DNBT";
		category="DNBT_Types_MODULES";
		icon = "\types\icon_type_ca.paa";
		function="DNBT_fnc_VarAssigner";
		functionPriority=1; 
		isGlobal=0;
		isTriggerActivated=0;
		isDisposable=1;

		class Attributes: AttributesBase
		{
			class ModuleDescription: ModuleDescription 
			{
				control = "ModuleInfo";
				property="DNBT_Module_Type_IFV_Val";
				typeName="STRING";
				defaultValue="'IFV'"; 
				expression="_this setVariable ['_assignedType', _value, true];";
			};
		};

		class ModuleDescription: ModuleDescription
		{
			description="Medium armour.<br/><br/>Stamps the 'IFV' type tag variable onto all synchronized groups.";
			sync[]={};
		};
	};

	// ==========================================
	// 9. TANK TYPE ASSIGNER MODULE
	// ==========================================
	class DNBT_Module_Type_TNK: Module_F
	{
		scope=2;
		displayName="VEHICLE: Tank";
		author="DNBT";
		category="DNBT_Types_MODULES";
		icon = "\types\icon_type_ca.paa";
		function="DNBT_fnc_VarAssigner";
		functionPriority=1; 
		isGlobal=0;
		isTriggerActivated=0;
		isDisposable=1;

		class Attributes: AttributesBase
		{
			class ModuleDescription: ModuleDescription 
			{
				control = "ModuleInfo";
				property="DNBT_Module_Type_TNK_Val";
				typeName="STRING";
				defaultValue="'TNK'"; 
				expression="_this setVariable ['_assignedType', _value, true];";
			};
		};

		class ModuleDescription: ModuleDescription
		{
			description="Tank, heavy armour. Prefer central attacks and open ground.<br/><br/>Stamps the 'TNK' type tag variable onto all synchronized groups.";
			sync[]={};
		};
	};

	// ==========================================
	// 10. AT VEHICLE TYPE ASSIGNER MODULE
	// ==========================================
	class DNBT_Module_Type_VAT: Module_F
	{
		scope=2;
		displayName="VEHICLE: AT";
		author="DNBT";
		category="DNBT_Types_MODULES";
		icon = "\types\icon_type_ca.paa";
		function="DNBT_fnc_VarAssigner";
		functionPriority=1; 
		isGlobal=0;
		isTriggerActivated=0;
		isDisposable=1;

		class Attributes: AttributesBase
		{
			class ModuleDescription: ModuleDescription 
			{
				control = "ModuleInfo";
				property="DNBT_Module_Type_VAT_Val";
				typeName="STRING";
				defaultValue="'VAT'"; 
				expression="_this setVariable ['_assignedType', _value, true];";
			};
		};

		class ModuleDescription: ModuleDescription
		{
			description="Vehicle with specialised dedicated AT capability. Will react and deploy similarly to AT infantry.<br/><br/>Stamps the 'VAT' type tag variable onto all synchronized groups.";
			sync[]={};
		};
	};

	// ==========================================
	// 11. VRC VEHICLE TYPE ASSIGNER MODULE
	// ==========================================
	class DNBT_Module_Type_VRC: Module_F
	{
		scope=2;
		displayName="VEHICLE: Recon";
		author="DNBT";
		category="DNBT_Types_MODULES";
		icon = "\types\icon_type_ca.paa";
		function="DNBT_fnc_VarAssigner";
		functionPriority=1; 
		isGlobal=0;
		isTriggerActivated=0;
		isDisposable=1;

		class Attributes: AttributesBase
		{
			class ModuleDescription: ModuleDescription 
			{
				control = "ModuleInfo";
				property="DNBT_Module_Type_VRC_Val";
				typeName="STRING";
				defaultValue="'VRC'"; 
				expression="_this setVariable ['_assignedType', _value, true];";
			};
		};

		class ModuleDescription: ModuleDescription
		{
			description="Recon vehicle. Deployment similar to recon infantry. May also be assigned special misisons off-objective.<br/><br/>Stamps the 'VRC' type tag variable onto all synchronized groups.";
			sync[]={};
		};
	};

	// ==========================================
	// 12. VAA VEHICLE TYPE ASSIGNER MODULE
	// ==========================================
	class DNBT_Module_Type_VAA: Module_F
	{
		scope=2;
		displayName="VEHICLE: AA";
		author="DNBT";
		category="DNBT_Types_MODULES";
		icon = "\types\icon_type_ca.paa";
		function="DNBT_fnc_VarAssigner";
		functionPriority=1; 
		isGlobal=0;
		isTriggerActivated=0;
		isDisposable=1;

		class Attributes: AttributesBase
		{
			class ModuleDescription: ModuleDescription 
			{
				control = "ModuleInfo";
				property="DNBT_Module_Type_VAA_Val";
				typeName="STRING";
				defaultValue="'VAA'"; 
				expression="_this setVariable ['_assignedType', _value, true];";
			};
		};

		class ModuleDescription: ModuleDescription
		{
			description="Dedicated anti-air vehicles. May be assigned off-objective to provide air defence to wider area.<br/><br/>Stamps the 'VAA' type tag variable onto all synchronized groups.";
			sync[]={};
		};
	};

	//===================================================================
	//							TYPES AUX
	//===================================================================

	// ==========================================
	// 13. AXL VEHICLE TYPE ASSIGNER MODULE
	// ==========================================
	class DNBT_Module_Type_AXL: Module_F
	{
		scope=2;
		displayName="LAND TRANSPORT";
		author="DNBT";
		category="DNBT_Types_Aux_MODULES";
		icon = "\types\icon_type_ca.paa";
		function="DNBT_fnc_VarAssigner";
		functionPriority=1; 
		isGlobal=0;
		isTriggerActivated=0;
		isDisposable=1;

		class Attributes: AttributesBase
		{
			class ModuleDescription: ModuleDescription 
			{
				control = "ModuleInfo";
				property="DNBT_Module_Aux_Type_AXL_Val";
				typeName="STRING";
				defaultValue="'AXL'"; 
				expression="_this setVariable ['_assignedType', _value, true];";
			};

			class AllowTransport_Attribute
			{
				property="DNBT_Module_Aux_Type_AXL_AllowTransport";
				control="Combo";
				displayName="Transport Type";
				typeName="STRING";
				defaultValue="'1'";
				expression="_this setVariable ['_allowTransport', _value];";
				class values
				{
					class transport { name="Transport"; value="1"; default=1; };
					class transportspecial { name="Transport Special"; value="2"; };
				};
			};
		};

		class ModuleDescription: ModuleDescription
		{
			description="Land transport pool vehicle.";
			sync[]={};
		};
	};

	// ==========================================
	// 14. HELICOPTER VEHICLE TYPE ASSIGNER MODULE
	// ==========================================
	class DNBT_Module_Type_AXH: Module_F
	{
		scope=2;
		displayName="HELICOPTER";
		author="DNBT";
		category="DNBT_Types_Aux_MODULES";
		icon = "\types\icon_type_ca.paa";
		function="DNBT_fnc_VarAssigner";
		functionPriority=1; 
		isGlobal=0;
		isTriggerActivated=0;
		isDisposable=1;

		class Attributes: AttributesBase
		{
			class ModuleDescription: ModuleDescription 
			{
				control = "ModuleInfo";
				property="DNBT_Module_Aux_Type_AXH_Val";
				typeName="STRING";
				defaultValue="'AXH'"; 
				expression="_this setVariable ['_assignedType', _value, true];";
			};

			class AllowTransport_Attribute
			{
				property="DNBT_Module_Aux_Type_AXH_AllowTransport";
				control="Combo";
				displayName="Allow transport";
				typeName="STRING";
				defaultValue="'1'";
				expression="_this setVariable ['_allowTransport', _value];";
				class values
				{
					class none { name="None"; value="0"; };
					class transport { name="Transport"; value="1"; default=1; };
					class transportspecial { name="Transport Special"; value="2"; };
				};
			};

			class HeliSize_Attribute
			{
				property = "DNBT_Module_Aux_Type_AXH_HeliSize";
				control = "Combo";
				displayName = "Helicopter Size";
				tooltip = "Minimum landing zone radius (10m, 15m, 20m)";
				typeName = "STRING";
				defaultValue = "'10'";
				expression = "_this setVariable ['_heliSize',_value];";
				class values
				{
					class small { name = "Small"; value = "10"; };
					class medium { name = "Medium"; value = "15"; default = 1; };
					class large { name = "Large"; value = "20"; };
				};
			};

			class AllowCAS_Attribute
			{
				property="DNBT_Module_Aux_Type_AXH_AllowCAS";
				control="Checkbox";
				displayName="Allow CAS";
				tooltip="Enable CAS (anti-infantry) missions";
				typeName="NUMBER";
				defaultValue="false";
				expression="_this setVariable ['_allowCAS', _value];";
			};

			class AllowAT_Attribute
			{
				property="DNBT_Module_Aux_Type_AXH_AllowAT";
				control="Checkbox";
				displayName="Allow AT";
				tooltip="Enable AT missions";
				typeName="NUMBER";
				defaultValue="false";
				expression="_this setVariable ['_allowAT', _value];";
			};

			class AllowRecon_Attribute
			{
				property="DNBT_Module_Aux_Type_AXH_AllowRecon";
				control="Checkbox";
				displayName="Allow Recon";
				tooltip="Enable recon missions";
				typeName="NUMBER";
				defaultValue="false";
				expression="_this setVariable ['_allowRecon', _value];";
			};
		};

		class ModuleDescription: ModuleDescription
		{
			description="Helicopter vehicle.";
			sync[]={};
		};
	};

	// ==========================================
	// 12. VSP SUPPORT VEHICLE TYPE ASSIGNER MODULE
	// ==========================================
	class DNBT_Module_Type_VSP: Module_F
	{
		scope=2;
		displayName="SUPPORT VEHICLE";
		author="DNBT";
		category="DNBT_Types_Aux_MODULES";
		icon = "\types\icon_type_ca.paa";
		function="DNBT_fnc_VarAssigner";
		functionPriority=1; 
		isGlobal=0;
		isTriggerActivated=0;
		isDisposable=1;

		class Attributes: AttributesBase
		{
			class ModuleDescription: ModuleDescription 
			{
				control = "ModuleInfo";
				property="DNBT_Module_Aux_Type_VSP_Val";
				typeName="STRING";
				defaultValue="'VSP'"; 
				expression="_this setVariable ['_assignedType', _value, true];";
			};
		};

		class ModuleDescription: ModuleDescription
		{
			description="Support vehicle to repair/rearm other vehicles in the field.<br/><br/>Stamps the 'VSP' type tag variable onto all synchronized groups.";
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
			class VarAssigner
			{
				description="Assigns variables to synchronized objects";
				file="\types\varAssigner.sqf";
			};
		};	
	};
};