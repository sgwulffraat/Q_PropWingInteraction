function [layout,fuselage] = getLandingGearLayout(obj,Nwheels)
% Function to provide the feasible landing gear layouts, given a number of
% wheels. Some number of wheels have multiple feasible layouts.
% Struts is the number of struts in total.
% wheels is the number of wheel per strut. If 2 values are given, the first
% value is for the wing, second for the fuselage.

% Place gears on fuselage if the wing location is high, unless prescribed
% in input (e.g. in engine)
if isfield(obj.Aircraft.Parts, 'MainGear1')
    if strcmpi(obj.Aircraft.ConfigurationParameters.WingLocation,'High') && strcmpi(obj.Aircraft.Parts.MainGear1.Location,'Main Wing')
        fuselage = false;
    elseif strcmpi(obj.Aircraft.ConfigurationParameters.WingLocation,'High') 
        fuselage = true;
    elseif strcmpi(obj.Aircraft.Type,'Prandtl')
        fuselage = true;
    elseif strcmpi(obj.Aircraft.Type,'BlendedWingBody')
        fuselage = true;
    elseif strcmpi(obj.Aircraft.Type, 'DUUC')
        fuselage = true;
    else % Otherwise, default on the wing or both
        fuselage = false;
    end
elseif strcmpi(obj.Aircraft.ConfigurationParameters.WingLocation,'High') 
    fuselage = true;
elseif strcmpi(obj.Aircraft.Type,'Prandtl')
    fuselage = true;
elseif strcmpi(obj.Aircraft.Type,'BlendedWingBody')
    fuselage = true;
elseif strcmpi(obj.Aircraft.Type, 'DUUC')
    fuselage = true;
else % Otherwise, default on the wing or both
    fuselage = false;
end

if Nwheels == 2
    layout.struts = 2;
    layout.wheels = 1;
elseif Nwheels == 4
    layout.struts = 2;
    layout.wheels = 2;
elseif Nwheels == 6
    layout.struts = 3;
    layout.wheels = [2 2];
    if fuselage
        layout.struts = 2;
        layout.wheels = 4;
    end
elseif Nwheels == 8
    layout.struts = 2;
    layout.wheels = 4;
elseif Nwheels == 10
    layout.struts = 3;
    layout.wheels = [4 2]; % A340-200
    if fuselage
        layout.struts = 2;
        layout.wheels = 6; % B777
    end
elseif Nwheels == 12
    layout(1).struts = 2;
    layout(1).wheels = 6; % B777
    layout(2).struts = 3;
    layout(2).wheels = [4 4]; % A340-500
    if fuselage
        layout = layout(1);
    end
elseif Nwheels == 14 || Nwheels == 16
    layout(1).struts = 3;
    layout(1).wheels = [6 4];
    layout(2).struts = 4;
    layout(2).wheels = [4 4]; % B747
    if fuselage
        layout = layout(2);
    end
elseif Nwheels == 18 || Nwheels == 20
    layout(1).struts = 4;
    layout(1).wheels = [6 4];
    layout(2).struts = 4;
    layout(2).wheels = [4 6]; % A380
else % Last resort, always six wheels per strut
    layout.struts = ceil(Nwheels/6);
    layout.wheels = 6;
end

end
