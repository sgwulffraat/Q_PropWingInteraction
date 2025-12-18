function [PylonCleanArea] = getPylonCleanArea(obj)
%% Function Description
% This function is used to determine the "clean" pylon horizontal surface
% area. 

% Nick van den Dungen (2016)

%% Input

Engine      = obj.Aircraft.Parts.Engine1;
Pylon       = Engine.Pylon;
Centerbody  = Engine.Centerbody;
Duct        = Engine.Nacelle;
Fuselage    = obj.Aircraft.Parts.Fuselage;

%% Net Surface Area
Chord       = Pylon.RootChord;                                      % [m]       Pylon chord length
SpanNet     = abs(Pylon.Position(2))-abs(Pylon.ParentPoint(2));     % [m]       Horizontal span
TotArea     = Pylon.Area;                                           % [m^2]     Total surface area

% Fuselage Overlap
if abs(Pylon.ParentPoint(2))<Fuselage.Diameter/2
    dYfus = Fuselage.Diameter/2-abs(Pylon.ParentPoint(2));          % [m]       Horizontal span minus fuselage radius
    AreaFuselage = dYfus*Chord;                                     % [m^2]     Area enclosed by the fuselage
else
    AreaFuselage = 0;
end

% CenterBody Overlap
if strcmp(Engine.Location, 'Fuselage')
    dYcb    = Centerbody.Outer;                                     % [m]       Overlapping airfoil thickness
    Ccb     = max(Centerbody.Section.Upper(:,2));                   % [m]       Airfoil thickness
    AreaCenterBody = Centerbody.Section.area/2;                     % [m^2]     Half the area of an airfoil, only valid for symmetric airfoils!
    AreaCB  = dYcb*Ccb;                                             % [m^2]     Area enclosed by the centerbody airfoil
else
    AreaCB  = 0;
end
%% Duct Overlap

% Check if duct TE is in pylon 
if Duct.Position(1)+Duct.Section.Chord > Pylon.Position(1)
    dXduct = Duct.Position(1)+Duct.Section.Chord-Pylon.Position(1); % [m]       Overlapping duct surface in x-direction    
    dYduct = Duct.Outer-Centerbody.Outer;                           % [m]       Overlapping duct surface in y-direction, without the centerbody surface    
    AreaDuct = dXduct * dYduct;                                     % [m^2]     Overlapping duct surface area
    if AreaDuct > dYduct*Chord                                      % [m^2]     If pylon is completely inside the duct, take the maximum area which the duct can cover of the pylon
        AreaDuct = dYduct*Chord;
    end

else
    AreaDuct = 0;
end
    
%% Substract Overlapping Areas
PylonCleanArea = TotArea-AreaFuselage-AreaCB-AreaDuct;              % [m^2]     Netto pylon clean area

if PylonCleanArea<0
    PylonCleanArea = 0;                                             % [m^2]     Prevent that the pylon area becomes negative, hence it has a limit of 0 which means that the pylon is completely in the duct
end



end

