params [];

/*
INFANTRY TYPES
INF	 	Generic infantry, may have AT or AA capabilities for self protection but will not be assigned reactively. 
		Intended for large squads foming the core part of a combat group.
IAT		Dedicated Anti-Tank teams. Will be assigned responsively to armoured threats, and deployed near roads to 
		form ambushes.
IAAI	Decicated Anti-Air teams. Will be assigned to high up, open ground away from from the objective centre.
		Intended to proveide overwatch coverage.
IRC		Recon infanty. Will be assigned to hilltops, forests and deep flanks. These teams may also be sent on
		special missions off-objective.
IAS		Assault infantry. Assigned to urban areas and main objectives. Intended to fight close up. Shotguns, AT
		grneades, etc.

VEHICLE TYPES (TRANSPORT)
LTV		Light vehicle. Lightly armoured or unarmoured armed vehicle. Combined deployment weighting will favour
		attached infantry squad.
APC		Armoured but lightly armed vehicle. Combined deployment weighting will favour attached infantry squad.
IFV		Medium armour. Combined deployment will favour IFV over attached troops.

VEHICLE TYPES (STANDALONE)
TNK		Tank, heavy armour. Prefer central attacks and open ground.
vAT		Vehicle with specialised dedicated AT capability. Will react and deploy similarly to AT infantry.
vRC		Recon vehicle. Deployment similar to recon infantry. May also be assigned special misisons off-objective.
VAA		Dedicated anti-air vehicles. May be assigned off-objective to provide air defence to wider area.
*/

//set terrain base weights 	   [INF, IAT, IAA, IRC, IAS, LTV, APC, IFV, TNK, VAT, VRC, VAA]
private _wTerrainEMPTY       = [2.5, 1.5, 1.5, 1.0, 0.5, 3.0, 3.5, 4.0, 4.8, 3.5, 3.0, 2.5]; // Open fields favour tanks/heavy vehicles and standard inf
private _wTerrainWATER       = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]; // Impassable terrain for standard ground units
private _wTerrainFOREST      = [3.0, 3.0, 1.2, 4.2, 2.5, 1.5, 2.0, 2.0, 0.8, 2.0, 3.2, 1.0]; // Favours recon, infantry cover; reduces heavy vehicles
private _wTerrainDENSEFOREST = [2.5, 2.5, 0.5, 4.8, 3.0, 0.5, 0.5, 0.5, 0.0, 1.0, 2.5, 0.0]; // Extreme infantry/recon bias; completely blocks tanks
private _wTerrainSTRUCTURE   = [3.5, 2.5, 0.8, 2.0, 5.0, 1.5, 2.0, 2.5, 1.0, 1.8, 1.5, 0.5]; // 2+ buildings; priority for IAS, but slightly higher vehicle weights for sparse structures
private _wTerrainNOACCESS    = [2.5, 1.5, 1.5, 2.0, 0.5, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]; // Isolated pocket; 0 weight for ALL vehicles, infantry accessible only

//set terrain modifiers (added to base weight)
private _mTerrainMOUNTAIN   = [1.5, 1.0, 3.0, 3.5, 1.0, 0.5, 0.5, 0.5, 0.0, 0.5, 1.5, 1.5]; // Rough terrain; high ground for AA, Recon, and light assets
private _mTerrainROAD       = [1.0, 4.2, 0.5, 1.0, 1.0, 4.2, 4.2, 4.5, 3.5, 4.2, 3.0, 2.0]; // Transit routes; massive draw for AT ambushes and all vehicles
private _mTerrainHILLTOP    = [1.5, 1.5, 4.8, 4.5, 0.5, 1.0, 1.0, 1.5, 1.5, 2.0, 3.5, 3.0]; // Overwatch positions; highly prized by IAAI and Recon (IRC/vRC)
private _mTerrainVISIBILITY = [1.0, 4.0, 2.0, 4.5, 0.5, 1.0, 1.0, 1.5, 1.5, 2.0, 3.5, 1.0]; // Added when position has clear view of objective

//set zone modifiers (only applied during zone weights phase - flattened for better squad distribution)
private _zmFLANK   			= [1.2, 1.5, 1.2, 2.5, 0.8, 1.8, 1.5, 1.2, 0.8, 1.2, 2.2, 1.2]; // Moderate flank bias for recon/light assets
private _zmCENTRE       	= [1.8, 1.2, 1.2, 0.8, 1.5, 1.5, 2.0, 2.2, 2.5, 1.5, 1.0, 1.5]; // Balanced push toward center axis
private _zmOBJECTIVE    	= [2.0, 1.2, 0.8, 0.5, 2.5, 1.0, 1.8, 2.0, 1.5, 1.2, 0.8, 1.0]; // Mild pull toward main objective zone

//deploy modifiers (only applied during deployment phase)
private _dmTerrainROAD		= [0.5, 3.8, 0.0, 0.5, 0.5, 2.8, 2.8, 3.0, 2.0, 3.8, 2.0, 1.0]; // Compounded road deployment modifier for active AT/vAT ambushes and vehicles
private _dmTerrainHILLTOP	= [0.5, 0.5, 4.2, 4.2, 0.0, 0.5, 0.5, 1.0, 1.0, 1.0, 2.5, 2.0]; // Compounded hilltop deployment to cement AA/Recon overwatch
private _dmTerrainALT		= [1.0, 1.0, 4.0, 3.5, 0.0, 0.5, 0.5, 1.0, 0.5, 1.0, 2.0, 3.0]; // High altitude bias for AA cover and high-ground recon
private _dmTerrainDIST		= [3.0, 3.0, 0.2, 0.5, 4.0, 0.8, 1.2, 1.5, 1.2, 0.8, 0.5, 0.2]; // Diluted distance modifier to spread out homogeneous forces across the grid

/*
//set terrain base weights 		[INF, IAT, AAI, IRC, IAS, LTV, APC, IFV, TNK, VAT, VRC, VAA]
private _wTerrainEMPTY       = 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
private _wTerrainWATER       = 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
private _wTerrainFOREST      = 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
private _wTerrainDENSEFOREST = 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
private _wTerrainSTRUCTURE   = 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
private _wTerrainNOACCESS    = 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];

//set terrain modifiers (added to base weight) [SMALL, INF, TANK]
private _mTerrainMOUNTAIN   = 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
private _mTerrainROAD       = 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
private _mTerrainHILLTOP    = 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];

//set zone modifiers (only applied during zone weights phase) [SMALL, INF, TANK]
private _zmFLANK   			= 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
private _zmCENTRE       	= 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
private _zmOBJECTIVE    	= 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0];

//deploy modifiers (only applied during deployment phase) [SMALL, INF, TANK]
private _dmTerrainROAD		= 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]; //added to base weight alongside previous road modifier
private _dmTerrainHILLTOP	= 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]; //added to base weight alongside previous hilltop modifier
private _dmTerrainALT		= 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]; //normalised alt difference between points (0 to 1) * _dmTerrainALT, added to base weight
private _dmTerrainDIST		= 	[0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]; //normalised distance to objective (reversed so closer is higher) (0 to 1) * _dmTerrainDIST, added to base weight
*/

private _weightsArray = 
[
	[
		_wTerrainEMPTY, _wTerrainWATER, _wTerrainFOREST, _wTerrainDENSEFOREST, _wTerrainSTRUCTURE, _wTerrainNOACCESS
 	],[
		_mTerrainMOUNTAIN, _mTerrainROAD, _mTerrainHILLTOP, _mTerrainVISIBILITY
 	],[
		_zmFLANK, _zmCENTRE, _zmOBJECTIVE
	],[
		_dmTerrainROAD, _dmTerrainHILLTOP, _dmTerrainALT, _dmTerrainDIST
 	]
];
_weightsArray;