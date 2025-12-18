function createLandingGear(obj,MainGears,NoseGear,overwrite)

if overwrite
    % Remove existing landing gear
    partNames = fieldnames(obj.Aircraft.Parts);
    gearParts = partNames(cellfun(@(P) isa(obj.Aircraft.Parts.(P),'LandingGear'), partNames));
    for i = 1:length(gearParts)
      obj.Aircraft.Parts = rmfield(obj.Aircraft.Parts,gearParts(i));
    end
end
  
%% Main gears

for i = 1:length(MainGears)
    signs = [1,-1];
    for j = 1:2 % Symmetry
        % Create landing gear object
        nr = (2*i)-1+j-1; % unique number per main gear strut
        
        MainGearPart = LandingGear(['Main Gear ' num2str(nr)],obj.Controller);
        MainGearPart.Type = 'MainGear';
        MainGearPart.Location = MainGears(i).Location;
        MainGearPart.Position = MainGears(i).Position.*[1 signs(j) 1];
        MainGearPart.Length = MainGears(i).Length;
        MainGearPart.NRows = MainGears(i).NRows;
        MainGearPart.NWheelsPerRow = MainGears(i).NWheelsPerRow;
        MainGearPart.TyreDiameter = MainGears(i).TyreDiameter;
        MainGearPart.TyreThickness = MainGears(i).TyreThickness;
        
        % Attach to Initiator object
        obj.Aircraft.addPart(MainGearPart);
    end
end

%% Nose gear

% Create landing gear object
NoseGearPart = LandingGear('Nose Gear',obj.Controller);
NoseGearPart.Type = 'NoseGear';
NoseGearPart.Location = NoseGear.Location;
NoseGearPart.Position = NoseGear.Position;
NoseGearPart.Length = NoseGear.Length;
NoseGearPart.NRows = 1;
NoseGearPart.NWheelsPerRow = NoseGear.Nwheels;
NoseGearPart.TyreDiameter = NoseGear.TyreDiameter;
NoseGearPart.TyreThickness = NoseGear.TyreThickness;

% Attach to Initiator object
obj.Aircraft.addPart(NoseGearPart);

end