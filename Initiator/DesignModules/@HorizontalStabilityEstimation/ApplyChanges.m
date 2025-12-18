function ApplyChanges(obj,AircraftData,OptimumWingPosition,Planform)
%--------------------------------------------------------------------------
% This MATLAB script applies changes to the Initiator, regarding the
% optimum wing position, the redsign of the stabilizing surface(s)
% planforms and the redesigned landing gear. When the engines are
% wing-mounted, also the engines are shifted to the optimum wing position.
% 
% Written by: Quinten Jansen (2014)
% Corrected and modified by Malcom Brown (2015)
% DUUC by: Nick van den Dungen (2016)
% Corrected and modified by Maurice Hoogreef (2017)
%--------------------------------------------------------------------------
%% Execute the changes to the Initiator

Wing = obj.Aircraft.findPart('MainWing');
Fuselage = obj.Aircraft.findPart('Fuselage');
MAC = Wing.meanAeroChord;

% Apply changes to the wing position
WingPositionInitial = Wing.Position(1);

% Change the position of the wing to the optimum position
Wing.Position(1) = OptimumWingPosition;

% Determine the shift in the wing position
WingShift = OptimumWingPosition - WingPositionInitial;

% Write to ModuleInput struct
MI.MainWingXPosition = OptimumWingPosition/Fuselage.Length;

% Apply changes to the horizontal tail
if ((strcmp(obj.Aircraft.Type,'Conventional') || ...
   strcmp(obj.Aircraft.Type,'Bizjet') || ...
   strcmp(obj.Aircraft.Type,'ThreeSurface')))  && ~(strcmp(AircraftData.EngineType(1),'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail')))

    % Obtain the horizontal stabilizer
    HorizontalStabilizer = obj.Aircraft.findPart('HorizontalTail');
    oldHTarea = HorizontalStabilizer.Area;
    
    % Apply changes to the tail
    HorizontalStabilizer.Span = Planform.Tail.Span;
    HorizontalStabilizer.Area = Planform.Tail.Area;
    HorizontalStabilizer.RootChord = Planform.Tail.RootChord;  
    
    % Calculate volume coefficient for geometry estimation
    % Write module inputs for Geometry Estimation
    [MAC,X] = Wing.meanAeroChord;
    armLength = Fuselage.Length-X(1)+MAC/4; % definition used in G.E.
    MI.HTVolumeCoeff = HorizontalStabilizer.Area*armLength/(MAC*obj.Aircraft.Reference.Area);
   
elseif strcmp(AircraftData.EngineType(1),'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail'))  
    %MH: update for DUUC
    %update duct diameter & propeller
    Engines = obj.Aircraft.findPart('Engine',true);
    newRPM = Planform.rpmNew;
    Duct            = Engines{1}.Nacelle;                       % [-]       Duct object
    RevProperties   = getRevProperties(Duct);                       % [-]       Revolution properties

    equivalentAreaOld = RevProperties.Sproj*length(Engines);
    
    for i=1:length(Engines)
         Fan = Engines{i}.Fan;
         Fan.RPM = newRPM;
    end
    %check whether properties of engines are recalculated!
    
% % %     %To update the DUUC design, modify HTailEffectiveness in the
% % %     %settingsfile
% % %     HTailEffectivenessOld = obj.Controller.Settings.htaileffectiveness;
% % %     obj.Controller.Settings.htaileffectiveness = Planform.HTailEffectiveness;
% % %     MI.HTailEffectiveness = Planform.HTailEffectiveness;
% % %     DUUCmessage = sprintf('HTailEffectiveness changed with: %1.2f%%',(Planform.HTailEffectiveness-HTailEffectivenessOld)/HTailEffectivenessOld*100);
% % %     obj.showMessage(DUUCmessage);
% % %     disp(['HTailEffectiveness changed from ', num2str(HTailEffectivenessOld), ' to ' , num2str(Planform.HTailEffectiveness)]);

end

% Apply changes to the canard
if strcmp(obj.Aircraft.Type,'Canard') || ...
   strcmp(obj.Aircraft.Type,'ThreeSurface')  

    % Obtain the canard
    Canard = obj.Aircraft.findPart('Canard');

    % Apply changes to the canard
    Canard.Span = Planform.Canard.Span;
    Canard.Area = Planform.Canard.Area;
    Canard.RootChord = Planform.Canard.RootChord;
    
    % Canard volume coefficient
    armLength = OptimumWingPosition-Canard.Position(1);
    MI.CVolumeCoeff = Canard.Area*armLength/(MAC*obj.Aircraft.Reference.Area);
       
end

% Find and shift any engines that are located on the wing by the wing shift
Engines = obj.Aircraft.findPart('Engine');
for i = 1:AircraftData.NumberOfEngines
    if strcmp(Engines{i}.Location,'Main Wing')
        Engines{i}.Position(1) = Engines{i}.Position(1) + WingShift;
    end
end

%  Define the wing message
if WingShift < 0 
    WingMessage = sprintf('wing shifted fore by: %1.2f%% MAC',abs(WingShift)/MAC*100);
elseif WingShift > 0
    WingMessage = sprintf('wing shifted aft by: %1.2f%% MAC',abs(WingShift)/MAC*100);
else
    WingMessage = sprintf('wing not shifted');
end
disp(['WingApex changed from ', num2str(WingPositionInitial/Fuselage.Length), ' to ' , num2str(OptimumWingPosition/Fuselage.Length)]);

obj.showMessage(WingMessage);
%MH check for DUUC if ~isempty(Planform) && ~strcmp(obj.Aircraft.Type, 'DUUC')
if ~(strcmp(AircraftData.EngineType(1),'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail'))  )
    AreaMessage = sprintf('Tail area changed by: %1.2f%%',(Planform.Tail.Area-oldHTarea)/oldHTarea*100);
    obj.showMessage(AreaMessage);
else
    AreaMessage = sprintf('Equivalent tail area changed by: %1.2f%%, RPM updated accordingly',(Planform.equivalentArea-equivalentAreaOld)/equivalentAreaOld*100);
    obj.showMessage(AreaMessage);
end
%end
 
%% Pass new geometry to Geometry Estimation & Design Convergence

obj.Controller.writeModuleInput('GeometryEstimation',MI);

end