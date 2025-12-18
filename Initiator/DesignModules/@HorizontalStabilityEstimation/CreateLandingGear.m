function CreateLandingGear(obj,MainGear,NoseGear,overwrite)

if overwrite
    % Remove existing landing gear
    partNames = fieldnames(obj.Aircraft.Parts);
    gearParts = partNames(cellfun(@(P) isa(obj.Aircraft.Parts.(P),'LandingGear'), partNames));
    for i = 1:length(gearParts)
      obj.Aircraft.Parts = rmfield(obj.Aircraft.Parts,gearParts{i});
    end
end

if ~isfield(MainGear,'SecondLocation')
  MainGear.SecondLocation = MainGear.Location;
end
  

% Add landing gear to aircraft geometry
MainGearPart1 = LandingGear('Main Gear 1',obj.Controller);
MainGearPart1.Type = 'MainGear';
MainGearPart1.Location = MainGear.Location;
MainGearPart1.Position = MainGear.Position;
MainGearPart1.Length = MainGear.Length;
MainGearPart1.NRows = MainGear.NRows;
MainGearPart1.NWheelsPerRow = MainGear.NWheelsPerRow;
MainGearPart1.TyreDiameter = MainGear.TyreDiameter;
MainGearPart1.TyreThickness = MainGear.TyreThickness;

MainGearPart2 = LandingGear('Main Gear 2',obj.Controller);
MainGearPart2.Type = 'MainGear';
MainGearPart2.Location = MainGear.SecondLocation;
MainGearPart2.Position = MainGear.Position .* [1 -1 1];
MainGearPart2.Length = MainGear.Length;
MainGearPart2.NRows = MainGear.NRows;
MainGearPart2.NWheelsPerRow = MainGear.NWheelsPerRow;
MainGearPart2.TyreDiameter = MainGear.TyreDiameter;
MainGearPart2.TyreThickness = MainGear.TyreThickness;

if MainGear.NshockStruts == 4
  MainGearPart3 = LandingGear('Main Gear 3',obj.Controller);
  MainGearPart3.Type = 'MainGear';
  MainGearPart3.Location = MainGear.FuseGearLocation;
  MainGearPart3.Position = MainGear.FuseGearPosition;
  MainGearPart3.Length = MainGear.FuseGearLength;
  MainGearPart3.NRows = MainGear.NRows;
  MainGearPart3.NWheelsPerRow = MainGear.NWheelsPerRow;
  MainGearPart3.TyreDiameter = MainGear.TyreDiameter;
  MainGearPart3.TyreThickness = MainGear.TyreThickness;

  MainGearPart4 = LandingGear('Main Gear 4',obj.Controller);
  MainGearPart4.Type = 'MainGear';
  MainGearPart4.Location = MainGear.FuseGearLocation;
  MainGearPart4.Position = MainGearPart3.Position .* [1 -1 1];
  MainGearPart4.Length = MainGear.FuseGearLength;
  MainGearPart4.NRows = MainGear.NRows;
  MainGearPart4.NWheelsPerRow = MainGear.NWheelsPerRow;
  MainGearPart4.TyreDiameter = MainGear.TyreDiameter;
  MainGearPart4.TyreThickness = MainGear.TyreThickness;
end

NoseGearPart = LandingGear('Nose Gear',obj.Controller);
NoseGearPart.Type = 'NoseGear';
NoseGearPart.Location = NoseGear.Location;
NoseGearPart.Position = NoseGear.Position;
NoseGearPart.Length = NoseGear.Length;
NoseGearPart.NRows = 1;
NoseGearPart.NWheelsPerRow = NoseGear.Nwheels;
NoseGearPart.TyreDiameter = MainGear.TyreDiameter;
NoseGearPart.TyreThickness = MainGear.TyreThickness;

obj.Aircraft.addPart(MainGearPart1);
obj.Aircraft.addPart(MainGearPart2);
if MainGear.NshockStruts == 4
  obj.Aircraft.addPart(MainGearPart3);
  obj.Aircraft.addPart(MainGearPart4);
end
obj.Aircraft.addPart(NoseGearPart);

end