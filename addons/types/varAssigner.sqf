//Reads the hardcoded type variable from the placed module 
//and applies it to all synchronized editor objects and groups.

private _logic = _this select 0;

// Grab the pre-determined type string set by the specific module's config
private _typeString = _logic getVariable ["_assignedType", "Empty"];

{
    // Case 1: The synchronized object is a vehicle
    if (_x isKindOf "AllVehicles" && !(_x isKindOf "Man")) then {
        
        private _vehicleCrew = crew _x;
        
        // CRITICAL CHECK: Only execute if the vehicle has crew placed inside it
        if !(_vehicleCrew isEqualTo []) then {
            
            // Stamp the vehicle object itself so the compiler can read it
            _x setVariable ["DNBT_GroupType", _typeString, true];
            
            // Stamp every individual crew member inside the vehicle
            {
                _x setVariable ["DNBT_GroupType", _typeString, true];
            } forEach _vehicleCrew;
            
            // Stamp the vehicle crew's group asset structure
            private _crewGrp = group (_vehicleCrew select 0);
            if !(isNull _crewGrp) then {
                _crewGrp setVariable ["DNBT_GroupType", _typeString, true];
            };
        };
        
    } else {
        // Case 2: The synchronized object is a standard infantry unit
        _x setVariable ["DNBT_GroupType", _typeString, true];
        
        private _grp = group _x;
        if !(isNull _grp) then {
            _grp setVariable ["DNBT_GroupType", _typeString, true];
        };
    };
    
} forEach (synchronizedObjects _logic);