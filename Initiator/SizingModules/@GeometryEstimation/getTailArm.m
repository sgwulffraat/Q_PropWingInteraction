function [HTailArm, VTailArm, PylonArm] = getTailArm(obj,WingApex)
%% Function Description
% This function is used to determine the horizontal and vertical tail arms. 
% These arms are the distances between 25% MAC of the wing and 25% of 
% the horizontal/vertical stabilizer, or 25% of the chord of the Ducted 
% Fan. The tail arms are given in METERS. 

% NOTE that WingApex is required as an input, since this function is
% also used in HorizontalStabilityEstimation. In this function the value 
% of WingApex varies often, so this function ensures that the right
% values is always used.

% Nick van den Dungen (2016)

%% Input
% Wing
Wing        = obj.Aircraft.Parts.MainWing;

%% Determine Wing Aerodynamic Center [m]
% This position is assumed as 25% of the MAC

% Determine the original location of the wing LEMAC 
[MAC, MACpos] = Wing.meanAeroChord;
LEMACorig = MACpos(1);

% Determine how much the wing has been shifted from its original location
WingShift = WingApex - Wing.Position(1);
% move the LEMAC from original location(determined by Wing.meanAeroChord) to new location
LEMAC = LEMACorig + WingShift;

%% Tail Arm [m]
EngineParts = obj.Aircraft.findPart('Engine',true);
EType        = EngineParts{1}.Type;

if strcmp(EType, 'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail',true)) && isempty(obj.Aircraft.findPart('VerticalTail',true))
    % DUUC 
    Engine      = EngineParts{1};
    Duct        = Engine.Nacelle;
    Pylon       = Engine.Pylon;
    HTailArm    = (Duct.Position(1)+0.25*Duct.Section.Chord)-(LEMAC+0.25*MAC);
    VTailArm    = HTailArm;
    PylonArm    = (Pylon.Position(1)+0.25*Pylon.RootChord)-(LEMAC+0.25*MAC);
        
elseif strcmp(obj.Aircraft.Type, 'Conventional') || strcmp(obj.Aircraft.Type, 'Bizjet')
    HTail       = obj.Aircraft.findPart('HorizontalTail');
    VTail       = obj.Aircraft.findPart('VerticalTail');
    EqHTail     = HTail.equivalentWing;
    EqVTail     = VTail.equivalentWing;
    HTailArm    = (EqHTail.MACLEPosition(1)+0.25*EqHTail.MAC)-(LEMAC+0.25*MAC);
    VTailArm    = (EqVTail.MACLEPosition(1)+0.25*EqVTail.MAC)-(LEMAC+0.25*MAC); 
    PylonArm    = [];
end


end

