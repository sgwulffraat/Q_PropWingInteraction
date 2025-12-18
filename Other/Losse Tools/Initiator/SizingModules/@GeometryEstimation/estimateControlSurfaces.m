function estimateControlSurfaces(obj)
%ESTIMATECONTROLSURFACES Estimates HT, VT and canard dimensions with
%volume-ceofficient methods (Raymer)

% Volume-coefficient definition given in Roskam III - figure 8.1, page 189.
%    or in Raymer figure 6.2, page 111.
% Reference area definition given in Roskam VI - figures 2.8-9, page 12

MainWing = obj.Aircraft.findPart('MainWing');

[xRef,~,~] = obj.getReferenceDimensions;
defaultFoil = obj.ModuleInput.DefaultAirfoil;

if strcmpi(obj.Aircraft.Type, 'BlendedWingBody')
    [MWMAC,MACloc] = MainWing.meanAeroChord(true);
else
    [MWMAC,MACloc] = MainWing.meanAeroChord;
end



MWArea = obj.Aircraft.Reference.Area;


%% Horizontal Tail

HTailPart = obj.Aircraft.findPart('HorizontalTail');

if ~isempty(HTailPart)
    HTVolumeCoeff = obj.ModuleInput.HTVolumeCoeff;
    HTAspectRatio = obj.ModuleInput.HTAspectRatio;
    HTTaper       = obj.ModuleInput.HTTaper;
    armLength = xRef - MACloc(1);

    if isfield(obj.Aircraft.ConfigurationParameters,'TailAirfoil')
        airfoil = obj.Aircraft.ConfigurationParameters.TailAirfoil;
    else
        airfoil = defaultFoil;
    end
    sections = Airfoil.empty;
   
    for i = 1:2
        sections(i) = Airfoil(obj.Controller,airfoil);
        sections(i).TcRatio = obj.ModuleInput.HT_TcRatio;
    end
    HTailPart.Sections = sections; % Has to be defined first!
    HTArea = (HTVolumeCoeff * MWMAC * MWArea / armLength);
    HTailPart.SweepsLE = abs(MainWing.SweepsLE(end)) + 5; % Raymer
    HTailPart.Dihedrals = mean(MainWing.Dihedrals);
    
    HTailPart.Area = HTArea;
    HTailPart.Span = sqrt(HTArea*HTAspectRatio);
    HTailPart.RootChord = 2*HTArea / (HTailPart.Span*(1 + HTTaper));
    HTailPart.Tapers = HTTaper;
    HTailPart.SectionPositions = [0 1];
    HTailPart.SparPositions = obj.ModuleInput.SparPositions;
    hasTank = obj.Controller.getSetting('HTailFuelTank');
    if ~isnan(hasTank) && hasTank
        HTailPart.FuelTank.HasTank = true;
        HTailPart.FuelTank.SpanPosition = obj.ModuleInput.HTailFuelTankSpanPosition;
    else
        HTailPart.FuelTank.HasTank = false;
    end
    while any(HTailPart.Sweeps(0.25) < 0)
        HTailPart.SweepsLE = HTailPart.SweepsLE+1;
    end   
end

%% Vertical Tail
VTailParts = obj.Aircraft.findPart('VerticalTail',true);

if ~isempty(VTailParts)
    if isfield(obj.Aircraft.ConfigurationParameters,'TailType')
        tailType = lower(obj.Aircraft.ConfigurationParameters.TailType);
    else
        tailType = 'standard';
    end
    VTVolumeCoeff = obj.ModuleInput.VTVolumeCoeff;
    if strcmp(tailType,'ttail')
        VTAspectRatio = obj.ModuleInput.VTTAspectRatio;
        VTTaper = obj.ModuleInput.VTTTaper;
    else
        VTAspectRatio = obj.ModuleInput.VTAspectRatio;
        VTTaper = obj.ModuleInput.VTTaper;
    end
    
    armLength = xRef - MACloc(1);
    VTArea = (VTVolumeCoeff * MainWing.Span * MWArea) / armLength;
    
    % Define airfoil sections
    if isfield(obj.Aircraft.ConfigurationParameters,'TailAirfoil')
        airfoil = obj.Aircraft.ConfigurationParameters.TailAirfoil;
    else
        airfoil = defaultFoil;
    end
    
    if strcmp(tailType,'vtail')
        VTailAngle = obj.ModuleInput.VTailAngle;
        if isnan(VTailAngle)
            error('VTailAngle not set in settings.xml!');
        end
        VTArea = VTArea / sind(VTailAngle);
    end
       
    n = length(VTailParts);
    area = (VTArea/n);
    if isa(MainWing,'BoxWing')
        mainWingSweep = abs(MainWing.FrontWing.SweepsLE(end));
    else
        mainWingSweep = abs(MainWing.SweepsLE(end));
    end
    
    if mainWingSweep < 10 % Raymer
        tailSweep = 20;
    else
        tailSweep = mainWingSweep + 10;
    end
    
    for i = 1:n
        sections = Airfoil.empty;
        for j = 1:2
            sections(j) = Airfoil(obj.Controller,airfoil);
            sections(j).TcRatio = obj.ModuleInput.VT_TcRatio;
        end
        
        % Area
        VTailParts{i}.Sections = sections; % Has to be defined first!
        VTailParts{i}.Area = area;
        
        VTailParts{i}.Symmetric = false;
        VTailParts{i}.Span = sqrt(area*VTAspectRatio);
        VTailParts{i}.RootChord = 2*area / (VTailParts{i}.Span*(1 + VTTaper));
        VTailParts{i}.Tapers = VTTaper;
        VTailParts{i}.SectionPositions = [0 1];
        VTailParts{i}.SparPositions = obj.ModuleInput.SparPositions;
        if obj.Controller.getSetting('VTailFuelTank')
            VTailParts{i}.FuelTank.HasTank = true;
            VTailParts{i}.FuelTank.SpanPosition = obj.ModuleInput.VTailFuelTankSpanPosition;           
        else
            VTailParts{i}.FuelTank.HasTank = false;
        end
        
        % Sweep angle
        if isfield(obj.ModuleInput,'VTSweep')
            VTailParts{i}.SweepsLE = obj.ModuleInput.VTSweep;
        else
            VTailParts{i}.SweepsLE = tailSweep;
        end
    end
end


%% Canard
CanardParts = obj.Aircraft.findPart('Canard',true);
if ~isempty(CanardParts)
    CVolumeCoeff = obj.ModuleInput.CVolumeCoeff;
    CAspectRatio = obj.ModuleInput.CAspectRatio;
    CTaper = obj.ModuleInput.CTaper;
    if strcmp(obj.Aircraft.Type,'Canard')
        armFrac = obj.ModuleInput.MainWingXPosition - obj.ModuleInput.CanardCanardXPosition;
        angle = 0;
    elseif strcmp(obj.Aircraft.Type,'ThreeSurface')
        armFrac = obj.ModuleInput.MainWingXPosition - obj.ModuleInput.TSACanardXPosition;
        angle = obj.ModuleInput.CanardAngle; % Fixed angle of attack for TSA canard
    else
        armFrac = MACloc(1)/xRef;
        angle = 0;
    end
    armLength = armFrac * xRef;
    CArea = CVolumeCoeff * MWMAC * MWArea / armLength;
    
    if isfield(obj.Aircraft.ConfigurationParameters,'TailAirfoil')
        airfoil = obj.Aircraft.ConfigurationParameters.TailAirfoil;
    else
        airfoil = defaultFoil;
    end
    sections = Airfoil.empty;
    for i = 1:2
        sections(i) = Airfoil(obj.Controller,airfoil);
    end
    
    n = length(CanardParts);
    area = CArea/n;
    for i = 1:n
        CanardParts{i}.Sections = sections; % Has to be defined first!
        CanardParts{i}.Span = sqrt(area*CAspectRatio);
        CanardParts{i}.RootChord = 2*area / (CanardParts{i}.Span*(1 + CTaper));
        CanardParts{i}.Tapers = CTaper;
        CanardParts{i}.SweepsLE = 0.9 * abs(MainWing.SweepsLE(end)); % Statistics from DB
        CanardParts{i}.Sections = sections;
        CanardParts{i}.SectionPositions = [0 1];
        CanardParts{i}.Dihedrals = mean(MainWing.Dihedrals)*-0.5;
        CanardParts{i}.SparPositions = obj.ModuleInput.SparPositions;
    end
end

%% Dorsal Fin

DfinParts = obj.Aircraft.findPart('DorsalFin',true);
if ~isempty(DfinParts)
    RootLengthFraction = obj.ModuleInput.DorsalFinRootLengthFraction;
    DorsalFinLESweep = obj.ModuleInput.DorsalFinLESweep;
   
    n = length(DfinParts);
    for i = 1:n
        DfinParts{i}.SweepLE = DorsalFinLESweep;
        DfinParts{i}.RootChord = RootLengthFraction*VTailParts{end}.RootChord;
    end
    
end

%% Ducted Fan Sizing for DUUC
% This section should be used to update the ducted fan geometry to ensure
% longitudinal static stability. 



% if strcmp(obj.Aircraft.Type, 'DUUC')
% Engines = obj.Aircraft.findPart('Engine',true);
% if strcmpi(Engines{1}.Type,'ductedfan')
% %     PylonStabilityMode = obj.Controller.getSetting('PylonStabilityMode');
%     
% %     DFSmethod = 'AspectRatio';
% % 
% %     switch DFSmethod
% %         case 'Optimization'
% %             obj.estimateDuctedFanSystem;
% %         case 'Manual'
% %             obj.estimateDuctedFanSystemManual;
% %         case 'Newton'
% %             obj.estimateDuctedFanSytemNewton;
% %         case 'Interpolate'
% %             obj.estimateDuctedFanSystemInterpolate;
% %         case 'Fast'
% %             GeometryEstimation.estimateDuctedFanSystemFast(obj,[],[]);
% %         case 'Simple'
% %             obj.estimateDuctedFanSystemSimple;
% %         case 'AspectRatio'
%             obj.estimateDuctedFanSytemAR;
% %     end
% end
%       

end
