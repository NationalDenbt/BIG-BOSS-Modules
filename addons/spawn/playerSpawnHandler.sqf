/*
    DNBT_PlayerSpawnHandler.sqf
    
    Handler module script for DNBT_PlayerSpawnHandler.
    - Spawns DNBT_OtherGroupsPool at mission start using SpawnRGroup.
    - Listens for global variable trigger flag.
    - Upon flag reception:
        1. Spawns DNBT_OtherGroupsPool again.
        2. Teleports player back to module location (or respawns/teleports player vehicle).
        3. Reconstructs player group so all original units are present.
        4. Fully heals and rearms player and the entire player group.
*/

private _logic = _this select 0;

if (!isServer) exitWith {};

// Module config parameters
private _side        = call compile (_logic getVariable "_side");
private _SpawnPos    = [getPos _logic];
private _SpawnRadius = _logic getVariable ["_SpawnRadius", 10];
private _ExtraArgs   = _logic getVariable ["_ExtraArgs", ""];
private _maxSpot     = _logic getVariable ["_maxSpot", true];

// Wait until compiler attaches all synchronized data
[_logic, 15] call DNBT_fnc_waitForCompilers;

private _playerLoadout    = _logic getVariable ["DNBT_PlayerLoadout", []];
private _playerVehData   = _logic getVariable ["DNBT_PlayerVehicleData", []];
private _playerGroupPool = _logic getVariable ["DNBT_PlayerGroupPool", []];
private _otherGroupsPool = _logic getVariable ["DNBT_OtherGroupsPool", []];

private _modulePos = getPosATL _logic;
private _moduleDir = getDir _logic;

private _playerGroup = group player;
private _groupSize = count (units _playerGroup);

//respawn, 0 = idle, 1 = group exhausted, 2 = respawn requested for next turn, 3 = respawn demand 
_playerGroup setVariable ["DNBT_startingSize", _groupSize];

// Apply the Killed Event Handler to everyone in the group
{
    _x addEventHandler ["Killed", {
        params ["_unit", "_killer"];
        
        // ONLY trigger if the respawn system is currently idle (0)
        if ((missionNamespace getVariable ["DNBT_respawnPlayer", 0]) == 0) then 
        {
            private _currentGroup = group _unit;
            private _aliveCount = {alive _x} count (units _currentGroup); 
            private _startingSize = _currentGroup getVariable "DNBT_startingSize";
            
            // If alive units drop below 25% of the starting size or 2 or less
            if ((_aliveCount <= (_startingSize * 0.25)) or (_aliveCount <= 2)) then
            {
                missionNamespace setVariable ["DNBT_respawnPlayer", 1, true];
            };
        };
    }];
} forEach (units _playerGroup);

// Client-side Death / Redeploy Visual FX
DNBT_fnc_playRedeployFX = {
    [] spawn {
        // Red Flash / Radial Blur Impact
        private _blur = PPeffectCreate ["DynamicBlur", 400];
        _blur PPeffectEnable true;
        _blur PPeffectAdjust [8];
        _blur PPeffectCommit 0.1;

        private _color = PPeffectCreate ["ColorCorrections", 1500];
        _color PPeffectEnable true;
        _color PPeffectAdjust [1, 1, 0, [0.5, 0, 0, 0.8], [1, 1, 1, 0], [0.2, 0.2, 0.2, 0]];
        _color PPeffectCommit 0.1;

        sleep 0.15;

        // Fade to Black
        cutText ["", "BLACK OUT", 1.5];

        sleep 1.5;

        // Display "YOU HAVE DIED" on the black screen
        titleText ["<t color='#FF0000' size='2' font='PuristaBold'>YOU HAVE DIED... RESPAWNING</t>", "PLAIN DOWN", -1, true, true];

        sleep 4;

        // Cleanup PP Effects while screen is black
        _blur PPeffectAdjust [0];
        _blur PPeffectCommit 0;
        _color PPeffectAdjust [1, 1, 0, [0, 0, 0, 0], [1, 1, 1, 1], [0.15, 0.15, 0.15, 0]];
        _color PPeffectCommit 0;

        sleep 0.5;

        PPeffectDestroy _blur;
        PPeffectDestroy _color;

        // Fade back in once teleport/respawn completes
        waitUntil { (missionNamespace getVariable ["DNBT_respawnPlayer", 0]) == 0 };

        // Clear death text and fade screen back in
        titleText ["", "PLAIN"];
        cutText ["", "BLACK IN", 2];
    };
};

// 3. Add the action menu item to the player.
// It uses a dynamic condition so it only shows up when DNBT_respawnPlayer is exactly 1.
player addAction 
[
    "<t color='#FF0000'>Squad Exhausted: Request Redeploy</t>", 
    {
        params ["_target", "_caller", "_actionId", "_arguments"];
        
        missionNamespace setVariable ["DNBT_respawnPlayer", 2, true];
    },
    nil, 
    6, 
    true, 
    true, 
    "", 
    "(missionNamespace getVariable 'DNBT_respawnPlayer') == 1 && alive player", // Dynamic condition
    5
];

// ========================================================================
// PLAYER DAMAGE INTERCEPTION (HandleDamage)
// ========================================================================
player addEventHandler ["HandleDamage", {
    params ["_unit", "_selection", "_damage", "_source", "_projectile", "_hitIndex", "_instigator", "_hitPoint"];
    
    // Check total overall unit damage or fatal hit
    if (_damage >= 1) then {
        _damage = 0; // Cancel fatal damage
        
        // Prevent repeated executions if redeploy is already processing
        private _currentState = missionNamespace getVariable ["DNBT_respawnPlayer", 0];
        if (_currentState < 2) then {
            missionNamespace setVariable ["DNBT_respawnPlayer", 3, true];
            
            // Trigger visual death effect on player client
            [] remoteExec ["DNBT_fnc_playRedeployFX", _unit];
        };
    };
    
    _damage
}];

// ========================================================================
// 1. AT MISSION START: SPAWN ENTIRE DNBT_OtherGroupsPool
// ========================================================================
{
    [_SpawnPos, _SpawnRadius, _side, _x, _maxSpot, _ExtraArgs] call SpawnRGroup;
} forEach _otherGroupsPool;


// ========================================================================
// 2. TRIGGER MONITORING THREAD
// ========================================================================
[_logic, _side, _SpawnPos, _SpawnRadius, _maxSpot, _ExtraArgs, _modulePos, _moduleDir, _playerLoadout, _playerVehData, _playerGroupPool, _otherGroupsPool] spawn {
    params [
        "_logic", "_side", "_SpawnPos", "_SpawnRadius", "_maxSpot", "_ExtraArgs", 
        "_modulePos", "_moduleDir", "_playerLoadout", "_playerVehData", 
        "_playerGroupPool", "_otherGroupsPool"
    ];

    while { true } do 
    {
        sleep 1;

        if ((missionNamespace getVariable "DNBT_respawnPlayer") == 3) then 
        {
            // --- A. SPAWN OTHER GROUPS POOL AGAIN ---
            {
                [_SpawnPos, _SpawnRadius, _side, _x, _maxSpot, _ExtraArgs] call SpawnRGroup;
            } forEach _otherGroupsPool;

            //private _playerGrp = group player;

            // Reset player reputation
            private _rating = rating player;
            if (_rating < 0) then 
            {
                player addRating (abs _rating); 
            };

          // --- C. PLAYER & VEHICLE RESTORATION / TELEPORT ---
            private _newVeh = objNull;
            if !(_playerVehData isEqualTo []) then {
                private _vehInfo    = _playerVehData select 0;
                private _vehClass   = _vehInfo select 0;
                private _pylons     = _vehInfo select 1;
                private _playerRole = _vehInfo select 2;
                private _vehCustom  = _vehInfo select 3;

                // Eject and cleanup current vehicle if player is inside one
                if ((vehicle player) != player) then {
                    private _oldVeh = vehicle player;
                    moveOut player;
                    deleteVehicle _oldVeh;
                };

                // Respawn vehicle at module position
                private _safeVehPos = [_modulePos, _SpawnRadius, _vehClass] call DNBT_fnc_findClearVehiclePos; 
                _newVeh = createVehicle [_vehClass, _safeVehPos, [], 0];
                _newVeh setDir _moduleDir;

                private _heliData = _vehInfo param [4, []];
                if !(_heliData isEqualTo []) then {
                    _newVeh setVariable ["DNBT_HeliData", _heliData, true];
                };

                [_newVeh, _vehCustom select 0, _vehCustom select 1] call BIS_fnc_initVehicle;

                // Restore pylons
                {
                    _newVeh setPylonLoadOut [(_forEachIndex + 1), _x];
                } forEach _pylons;

                // Teleport player back into vehicle position occupied at start
                switch (toLower (_playerRole select 0)) do {
                    case "driver":    { player moveInDriver _newVeh; };
                    case "commander": { player moveInCommander _newVeh; };
                    case "gunner":    { player moveInGunner _newVeh; };
                    case "turret":   { player moveInTurret [_newVeh, _playerRole select 1]; };
                    case "cargo":    { player moveInCargo [_newVeh, _playerRole select 1]; };
                    default          { player moveInAny _newVeh; };
                };

                _newVeh setDamage 0;
                _newVeh setVehicleAmmo 1;
            } 
            else 
            {
                // Ground teleport to module position
                player setPosATL _modulePos;
                player setDir _moduleDir;
            };

            // Heal and rearm player
            player setDamage 0;
            if !(_playerLoadout isEqualTo []) then 
            {
                player setUnitLoadout _playerLoadout;
            } 
            else 
            {
                player setVehicleAmmo 1;
            };

            private _playerIsLeader = _logic getVariable ["DNBT_PlayerIsLeader", false];

            // --- D. LEAVE OLD GROUP IN PLACE & CREATE NEW GROUP FOR PLAYER ---
            private _oldGrp = group player;

            // 1. If player was leader, assign leadership of the old group to a surviving AI
            private _survivingAI = (units _oldGrp) select { !isPlayer _x && alive _x };
            if (count _survivingAI > 0) then {
                _oldGrp selectLeader (_survivingAI select 0);
            };

            // 2. Spawn fresh group at base using SpawnRGroup (or create empty group if player was solo)
            private _newGrp = if !(_playerGroupPool isEqualTo []) then {
                [_SpawnPos, _SpawnRadius, _side, _playerGroupPool, _maxSpot, _ExtraArgs] call SpawnRGroup
            } else {
                createGroup _side
            };

            if (!isNil "_newGrp" && { !isNull _newGrp }) then {
                private _playerIsLeader = _logic getVariable ["DNBT_PlayerIsLeader", true];
                private _aiLeaderCandidate = leader _newGrp;

                // Seat AI co-crew into _newVeh if player respawned in a vehicle
                if (!isNull _newVeh) then {
                    {
                        if (!isPlayer _x && { alive _x }) then {
                            _x moveInAny _newVeh;
                        };
                    } forEach (units _newGrp);
                };

                // Move player into the new group
                [player] joinSilent _newGrp;

                // Manage leadership in the new group
                if (_playerIsLeader) then {
                    _newGrp selectLeader player;
                } else {
                    if (!isNull _aiLeaderCandidate) then {
                        _newGrp selectLeader _aiLeaderCandidate;
                    };
                };

                // Update starting size for the new group
                private _newGroupSize = count (units _newGrp);
                _newGrp setVariable ["DNBT_startingSize", _newGroupSize, true];

                // add heli rtb data if applicable
                private _rtbHeli = _newGrp getVariable ["DNBT_RTBHeli", []];
                if !(_rtbHeli isEqualTo []) then {
                    _newVeh setVariable ["DNBT_RTBHeli", _rtbHeli, true];
                };

                // Attach Killed EH to the new group's units
                {
                    _x setDamage 0;
                    _x setVehicleAmmo 1;
                    if (vehicle _x != _x) then {
                        (vehicle _x) setDamage 0;
                        (vehicle _x) setVehicleAmmo 1;
                    };

                    _x removeAllEventHandlers "Killed";
                    _x addEventHandler ["Killed", 
                    {
                        params ["_unit", "_killer"];
                        
                        // ONLY trigger if the respawn system is currently idle (0)
                        if ((missionNamespace getVariable ["DNBT_respawnPlayer", 0]) == 0) then 
                        {
                            private _currentGroup = group _unit;
                            private _aliveCount = {alive _x} count (units _currentGroup); 
                            private _startingSize = _currentGroup getVariable ["DNBT_startingSize", 1];
                            
                            if ((_aliveCount <= (_startingSize * 0.25)) or (_aliveCount <= 2)) then {
                                missionNamespace setVariable ["DNBT_respawnPlayer", 1, true];
                            };
                        };
                    }];
                } forEach (units _newGrp);
            };

            // Reset trigger flag
            missionNamespace setVariable ["DNBT_respawnPlayer", 0, true];
        };
    };
};