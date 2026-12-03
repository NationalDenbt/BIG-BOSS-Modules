params [];

/*
INFANTRY TYPES
INF	 	Generic infantry, may have AT or AA capabilities for self protection but will not be assigned reactively. 
		Intended for large squads foming the core part of a combat group.
IAT		Dedicated Anti-Tank teams. Will be assigned responsively to armoured threats, and deployed near roads to 
		form ambushes.
IAA		Decicated Anti-Air teams. Will be assigned to high up, open ground away from from the objective centre.
		Intended to proveide overwatch coverage.
IRC		Recon infanty. Will be assigned to hilltops, forests and deep flanks. These teams may also be sent on
		special missions off-objective.
IAS		Assault infantry. Assigned to urban areas and main objectives. Intended to fight close up. Shotguns, AT
		grneades, etc.

VEHICLE TYPES (TRANSPORT)
LTV		Light vehicle. Lightly armoured or unarmoured armed vehicle.
APC		Armoured but lightly armed vehicle.
IFV		Medium armour.

VEHICLE TYPES (STANDALONE)
TNK		Tank, heavy armour. Prefer central attacks and open ground.
VAT		Vehicle with specialised dedicated AT capability. Will react and deploy similarly to AT infantry.
VRC		Recon vehicle. Deployment similar to recon infantry. May also be assigned special misisons off-objective.
VAA		Dedicated anti-air vehicles. May be assigned off-objective to provide air defence to wider area.

*/
//                  	[INF,       IAT,        IAA,            IRC,        IAS,        LTV,            APC,            IFV,            TNK,        VAT,            VRC,        VAA         ]
private _basePower =    [3,         2,          1,              1,          2,          1,              2,              3,              4,          2,              1,          2           ];
private _typeMarkers = [["b_inf",   "b_inf",    "b_antiair",    "b_recon",  "b_inf",    "b_motor_inf",  "b_mech_inf",   "b_mech_inf",   "b_armor",  "b_motor_inf",  "b_recon",  "b_antiair" ],
						["o_inf",   "o_inf",    "o_antiair",    "o_recon",  "o_inf",    "o_motor_inf",  "o_mech_inf",   "o_mech_inf",   "o_armor",  "o_motor_inf",  "o_recon",  "o_antiair"	],
						["n_inf",   "n_inf",    "n_antiair",    "n_recon",  "n_inf",    "n_motor_inf",  "n_mech_inf",   "n_mech_inf",   "n_armor",  "n_motor_inf",  "n_recon",  "n_antiair" ]];
private _vehicleType =  [0,         0,          0,              0,          0,          2,              2,              2,              1,          1,              1,          1           ];  
//vehicle type: 0 = infanty, 1 = standalone veh, 2 = transport veh, 3 = combined

private _squadInfo = [_basePower, _typeMarkers, _vehicleType];
_squadInfo;