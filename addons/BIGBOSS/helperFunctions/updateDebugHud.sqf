params [
	"_hudMode",
	"_turnNumber",
	"_objectiveZoneSettings",
	"_commanderSides",
	"_registeredGroups",
	"_transportPool",
	"_needTransport",
	"_supportPool",
	"_objInfo",
	"_objStates"
];

// _hudMode: 0 = no display, 1 = simple (controller & turns held), 2 = full telemetry
private _reqHoldTurns   = _objectiveZoneSettings param [9, 3];
private _liveGraph      = missionNamespace getVariable ["DNBT_ObjectiveGraph", []];
private _objectiveCount = count _objInfo;

private _s0Name = str (_commanderSides select 0);
private _s1Name = str (_commanderSides select 1);

private _s0Groups = count (_registeredGroups select 0);
private _s1Groups = count (_registeredGroups select 1);

private _s0TransTotal = count (_transportPool select 0);
private _s1TransTotal = count (_transportPool select 1);
private _s0TransAvail = { (_x select 2) getVariable ["DNBT_AssetAvailable", false] } count (_transportPool select 0);
private _s1TransAvail = { (_x select 2) getVariable ["DNBT_AssetAvailable", false] } count (_transportPool select 1);

private _s0LiftQ = count (_needTransport select 0);
private _s1LiftQ = count (_needTransport select 1);

private _s0Supp = count (_supportPool select 0);
private _s1Supp = count (_supportPool select 1);

// Always write single-line telemetry to server RPT
diag_log format [
	"[DNBT TURN %1] Forces (%2:%3grp | %4:%5grp) | Trans (%6/%7 | %8/%9) | LiftQ (%10 | %11) | Supp (%12 | %13)",
	_turnNumber,
	_s0Name, _s0Groups, _s1Name, _s1Groups,
	_s0TransAvail, _s0TransTotal, _s1TransAvail, _s1TransTotal,
	_s0LiftQ, _s1LiftQ,
	_s0Supp, _s1Supp
];

private _hudLines = switch (_hudMode) do {
	case 1: {
		[format ["<t size='1.1' color='#FFD700'>--- TURN %1 ---</t>", _turnNumber]]
	};
	case 2: {
		[
			format ["<t size='1.15' color='#FFD700'>--- DNBT TURN %1 ---</t>", _turnNumber],
			format [
				"<t size='0.85' color='#CCCCCC'>%1: %2 grp | Trn %3/%4 (Q:%5) | Sup %6<br/>%7: %8 grp | Trn %9/%10 (Q:%11) | Sup %12</t>",
				_s0Name, _s0Groups, _s0TransAvail, _s0TransTotal, _s0LiftQ, _s0Supp,
				_s1Name, _s1Groups, _s1TransAvail, _s1TransTotal, _s1LiftQ, _s1Supp
			]
		]
	};
	default { [] };
};

for "_j" from 0 to (_objectiveCount - 1) do 
{
	private _oData  = _objInfo select _j;
	private _oOwner = _oData select 0;
	private _oPos   = _oData select 2;
	private _oGrid  = mapGridPosition _oPos;

	// Resolve turns held from the objective logic / graph node
	private _nodeIdx = _oData param [4, -1];
	if (_nodeIdx == -1) then {
		_nodeIdx = _liveGraph findIf { ((_x select 3) distance2D _oPos) < 1 };
	};

	private _turnsHeld = 0;
	if (_nodeIdx >= 0 && { _nodeIdx < count _liveGraph }) then {
		private _gNode  = _liveGraph select _nodeIdx;
		private _gLogic = _gNode param [1, objNull];
		_turnsHeld = if (!isNull _gLogic) then {
			_gLogic getVariable ["DNBT_obj_holdTurns", _gNode param [11, 0]]
		} else {
			_gNode param [11, 0]
		};
	};

	private _ownerLabel = if (_oOwner == civilian) then { "NONE" } else { toUpper (str _oOwner) };
	private _ownerHex = switch (_oOwner) do {
		case west:       { "#4DA6FF" };
		case east:       { "#FF6666" };
		case resistance: { "#66FF66" };
		default          { "#AAAAAA" };
	};

	// Side 1 State: [0:Phase, 2:Formation, 4:AssignedPwr, 5:AvailPwr, 6:EnemyThreat, 7:Momentum]
	private _s1 = (_objStates select 0) select _j;
	private _s1Phase = _s1 select 0;
	private _s1Form  = _s1 select 2;
	private _s1Assgn = (_s1 select 4) toFixed 1;
	private _s1Avail = (_s1 select 5) toFixed 1;
	private _s1Thrt  = (_s1 select 6) toFixed 1;
	private _s1Mom   = (_s1 select 7) toFixed 1;

	// Side 2 State
	private _s2 = (_objStates select 1) select _j;
	private _s2Phase = _s2 select 0;
	private _s2Form  = _s2 select 2;
	private _s2Assgn = (_s2 select 4) toFixed 1;
	private _s2Avail = (_s2 select 5) toFixed 1;
	private _s2Thrt  = (_s2 select 6) toFixed 1;
	private _s2Mom   = (_s2 select 7) toFixed 1;

	diag_log format [
		"[DNBT TURN %1 | Obj %2 Grid %3 | Owner %4 | Held %5/%6] %7 [%8/%9] Pwr:%10/%11 Thr:%12 Mom:%13 || %14 [%15/%16] Pwr:%17/%18 Thr:%19 Mom:%20",
		_turnNumber, _j, _oGrid, _ownerLabel, _turnsHeld, _reqHoldTurns,
		_s0Name, _s1Phase, _s1Form, _s1Avail, _s1Assgn, _s1Thrt, _s1Mom,
		_s1Name, _s2Phase, _s2Form, _s2Avail, _s2Assgn, _s2Thrt, _s2Mom
	];

	switch (_hudMode) do {
		case 1: {
			_hudLines pushBack format [
				"<t size='0.95' color='%1'>Obj %2 (Grid %3): %4 | Held: %5/%6</t>",
				_ownerHex, _j, _oGrid, _ownerLabel, _turnsHeld, _reqHoldTurns
			];
		};
		case 2: {
			_hudLines pushBack format [
				"<br/><t size='0.95' color='%1'>Obj %2 (Grid %3) [%4] | Held: %5/%6</t><br/>" +
				"<t size='0.85'>  %7 [%8 | %9] Pwr:%10/%11 Thr:%12 Mom:%13<br/>" +
				"  %14 [%15 | %16] Pwr:%17/%18 Thr:%19 Mom:%20</t>",
				_ownerHex, _j, _oGrid, _ownerLabel, _turnsHeld, _reqHoldTurns,
				_s0Name, _s1Phase, _s1Form, _s1Avail, _s1Assgn, _s1Thrt, _s1Mom,
				_s1Name, _s2Phase, _s2Form, _s2Avail, _s2Assgn, _s2Thrt, _s2Mom
			];
		};
	};
};

// Display silent HUD only when _hudMode is 1 (simple) or 2 (full)
if (_hudMode > 0) then 
{
	private _parsedHud = parseText (_hudLines joinString "<br/>");
	_parsedHud remoteExec ["hintSilent", 0];
};