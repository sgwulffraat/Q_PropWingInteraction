function [obj,Planform] = PlanformDesign(obj,Input,WingApexOpt)
%--------------------------------------------------------------------------
% This MATLAB script redesignes the planform(s) of the stabilizing
% surface(s). The initial taper ratio, aspect ratio and sweep angle are
% held fixed. These parameters are based on a database of similiar aircraft
% and are assumed to be appropriate start values. Corresponding to these
% initial values, the new span, root chord, tip chord and mean aerodynamic
% chord are calculated.
%
% Written by: Quinten Jansen (2014)
% Modified and corrected by: Malcom Brown (2015)

AreaRatio.Tail = Input;

%% Redesign the planform(s) of the stabilizing surface(s)

% Define planform structure
Planform = struct;

% Obtain the wing
Wing = obj.Aircraft.findPart('MainWing');

% Obtain the wing area
WingArea = Wing.Area;
Engines = obj.Aircraft.findPart('Engine',true);

% Conventional aircraft
if (strcmp(obj.Aircraft.Type,'Conventional') == 1 ||...
   strcmp(obj.Aircraft.Type,'Bizjet') == 1) && ~(strcmp(Engines{1}.Type,'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail')))
    
    % Obtain the horizontal stabilizer
    Tail = obj.Aircraft.findPart('HorizontalTail');
    
    % Calculate the initial tail aspect ratio
    TailAspectRatio = Tail.Span^2/Tail.Area;
    
    % Keep the initial taper ratio and the initial aspect ratio, all other
    % parameters will follow.
    Planform.Tail.AspectRatio = TailAspectRatio;
    Planform.Tail.TaperRatio = Tail.Tapers(1);
    
    % Determine the horizontal stabilizer area
    Planform.Tail.Area = AreaRatio.Tail*WingArea;
    
    Planform.Tail.Span = sqrt(Planform.Tail.Area*TailAspectRatio);
    
    % Determine the root chord
    Planform.Tail.RootChord = 2*Planform.Tail.Area/(Planform.Tail.Span*(1+Planform.Tail.TaperRatio));
    % Determine the airspeed ratio based on tail type
    switch lower(obj.Aircraft.ConfigurationParameters.TailType)
        case {'standard','cruciform'}
        dihedral_sign = 1;
        case 'ttail'
        dihedral_sign = -1;
    end
    if isequal(dihedral_sign,sign(Tail.Dihedrals))
        Planform.Tail.Dihedrals = Tail.Dihedrals;
    else 
        Planform.Tail.Dihedrals = dihedral_sign*Tail.Dihedrals;
    end
    % Canard aircraft
elseif strcmp(obj.Aircraft.Type,'Canard') == 1
    
    % Obtain the canard
    Canard = obj.Aircraft.findPart('Canard');
    
    % Calculate the initial tail aspect ratio
    CanardAspectRatio = Canard.Span^2/Canard.Area;
    
    % Keep the initial taper ratio and the initial aspect ratio, all other
    % parameters will follow.
    Planform.Canard.AspectRatio = CanardAspectRatio;
    Planform.Canard.TaperRatio = Canard.Tapers(1);
    
    % Determine the new canard area
    Planform.Canard.Area = AreaRatio.Canard*WingArea;
    
    % Maintain the initial aspect ratio which is based on the database of
    % previous aircraft and is a good start point. With the new area the new
    % span can be determined
    Planform.Canard.Span = sqrt(Planform.Canard.Area*CanardAspectRatio);
    
    % Determine the root chord
    Planform.Canard.RootChord = 2*Planform.Canard.Area/(Planform.Canard.Span*(1+Planform.Canard.TaperRatio));
    
    % Three-surface aircraft
elseif strcmp(obj.Aircraft.Type,'ThreeSurface') == 1
    
    for i = 1:length(obj.AircraftData.Canard.AreaRatio)
        
        %% Obtain the horizontal stabilizer
        Tail = obj.Aircraft.findPart('HorizontalTail');
        
        % Calculate the initial tail aspect ratio
        TailAspectRatio = Tail.Span^2/Tail.Area;
        
        % Keep the initial taper ratio and the initial aspect ratio, all other
        % parameters will follow.
        Planform.Tail.AspectRatio = TailAspectRatio;
        Planform.Tail.TaperRatio = Tail.Tapers(1);
        
        % Determine the horizontal stabilizer area
        Planform.Tail.Area(i) = AreaRatio.Tail(i)*WingArea;
        
        % Maintain the initial aspect ratio which is based on the database of
        % previous aircraft and is a good start point. With the new area the new
        % span can be determined
        Planform.Tail.Span(i) = sqrt(Planform.Tail.Area(i)*TailAspectRatio);
        
        % Determine the root chord
        Planform.Tail.RootChord(i) = 2*Planform.Tail.Area(i)/(Planform.Tail.Span(i)*(1+Planform.Tail.TaperRatio));
        
        %% Obtain the canard
        Canard = obj.Aircraft.findPart('Canard');
        
        % Calculate the initial tail aspect ratio
        CanardAspectRatio = Canard.Span^2/Canard.Area;
        
        % Keep the initial taper ratio and the initial aspect ratio, all other
        % parameters will follow.
        Planform.Canard.AspectRatio = CanardAspectRatio;
        Planform.Canard.TaperRatio = Canard.Tapers(1);
        
        % Determine the horizontal stabilizer area
        Planform.Canard.Area(i) = AreaRatio.Canard(i)*WingArea;
        
        % Maintain the initial aspect ratio which is based on the database of
        % previous aircraft and is a good start point. With the new area the new
        % span can be determined
        Planform.Canard.Span(i) = sqrt(Planform.Canard.Area(i)*CanardAspectRatio);
        
        % Determine the root chord
        Planform.Canard.RootChord(i) = 2*Planform.Canard.Area(i)/(Planform.Canard.Span(i)*(1+Planform.Canard.TaperRatio));
        
    end
    
elseif (strcmp(Engines{1}.Type,'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail')))
    %% Updated DUUC Design
    % Horizontal Stability Estimation results in a new TailSize area [m^2],
    % which is similar to the total horizontal projected surface area of the
    % ducted fans of the DUUC.

     Swing       = obj.Aircraft.Reference.Area;                                  % [m^2] Wing surface area                                 
     ShNew      = AreaRatio.Tail*Swing;                                         % [-]   Horizontal projected surface area of ALL ducts   
     
     noEng = length(Engines);
     ShNewPerEngine = ShNew/noEng;                      %equivalent area per duct
     RevProperties = getRevProperties(Engines{1}.Nacelle);
     AR = RevProperties.ARref;                          %current reference AR for duct (otherwise resizing doesn't work)
     
     diameterNacelleNew = sqrt(ShNewPerEngine*AR);             %nacelle diameter
     diameterPropNew = diameterNacelleNew - Engines{1}.FanTipClearance;
     
     Mtip = obj.Controller.getSetting('MaxPropTipMach');
     AtmCr = Atmosphere(obj.Aircraft.Requirements.Altitude);
     
     rpmNew = sqrt((Mtip^2-obj.Aircraft.Requirements.CruiseMach^2)*AtmCr.SpeedOfSound^2*3600/(pi^2*diameterPropNew^2)); %rewritten formula for prop diameter sizing to determine new RPM
     Planform.rpmNew = rpmNew;
     Planform.WingApexOpt = WingApexOpt;
     Planform.equivalentArea = ShNew;
     
     %length follows diameter in estimate engine, diameter follows rpm
     %determine different RPM to resize the propeller & duct!
     
%     
%     HTeffData   = GeometryEstimation.getHTailEffectiveness(obj, 'Design', WingApexOpt);  % [-]   Get current CLa of the ducted fan system, NOTE that this is parameter is independent of the tail arm       
%     CLa         = HTeffData.CLalpha;
%     [Lh, ~]     = GeometryEstimation.getTailArm(obj,WingApexOpt);               % [m]   Get tail arm based on optimal wing position
%     
%     % Update HTailEffectiveness
%     Planform.HTailEffectiveness = Shproj/Swing * Lh/MAC * CLa;



end

end 