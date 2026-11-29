//Reads the hardcoded type variable from the placed module 
//and applies it to all synchronized editor objects and groups.

private _logic = _this select 0;

// Grab the pre-determined type string set by the specific module's config
private _baseTypeString = _logic getVariable ["_assignedType", "Empty"];

{
    private _typeString = _baseTypeString;

    // Case 1: The synchronized object is a vehicle
    if (_x isKindOf "AllVehicles" && !(_x isKindOf "Man")) then {
        
        private _vehicleCrew = crew _x;
        
        // CRITICAL CHECK: Only execute if the vehicle has crew placed inside it
        if !(_vehicleCrew isEqualTo []) then {
            
            // stamp auxiliary settings if the vehicle is a helicopter
            if (_typeString == "AXH") then 
            {
                private _allowTransport = call compile (_logic getVariable "_allowTransport");
                if (_allowTransport == 2) then {_typeString = "STH"} else {_typeString = "TPH"};

                private _heliSize = call compile (_logic getVariable "_heliSize");
                private _allowCAS = _logic getVariable "_allowCAS";
                private _allowAT = _logic getVariable "_allowAT";
                private _allowRecon = _logic getVariable "_allowRecon";
                
                _allowTransport = (_allowTransport > 0);

                private _heliData = [_allowTransport, _heliSize, _allowCAS, _allowAT, _allowRecon];
                _x setVariable ["DNBT_HeliData", _heliData, true];

                // Stamp the group as well
                private _crewGrp = group (_vehicleCrew select 0);
                if !(isNull _crewGrp) then {
                    _crewGrp setVariable ["DNBT_HeliData", _heliData, true];
                };
            };

            //get special or regular mode for land transport pool vehicles
            if (_typeString == "AXL") then 
            {
                private _allowTransport =  call compile (_logic getVariable "_allowTransport");
                if (_allowTransport == 2) then {_typeString = "STL"} else {_typeString = "TPL"};
            };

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