function result = getFuselageWeight(obj,FusePart,Method)
%GETFUSELAGEWEIGHT Calculates the fuselage weight with Raymer, Torenbeek's 
% and the GD empirical methods and takes their average, 
% method of the Class2WeightEstimation

% Global variables
FuselagePart    =   obj.Aircraft.findPart('Fuselage');
MainWingParts   =   obj.Aircraft.findPart('MainWing');
Engines         =   obj.Aircraft.findPart('Engine');
fusEnAll        =   cellfun(@(p) strcmpi(p.Location,FuselagePart.Name),Engines);
fusEn           =   any(fusEnAll);
Flow            =   Atmosphere(obj.Controller.Aircraft.Requirements.Altitude);
CruiseMach      =   obj.Controller.Aircraft.Requirements.CruiseMach;
CruiseAirspeed  =   CruiseMach*Flow.SpeedOfSound;
DiveSpeed       =   obj.Controller.getSetting('DiveMachFactor')*CruiseAirspeed;
Wdesign         =   kg2lb(obj.WeightResults.HarmonicMission.MTOM);

% Correction if composites are used
if obj.Aircraft.ConfigurationParameters.CompositeStructures(1) == 1
    Kcomp = obj.Controller.getSetting('CompositeCorrection');
    Kcomp = Kcomp(1);
else
    Kcomp = 1;
end

switch Method
    case 'Raymer'
       % Here correction factor for composites is not applied, because 
       % this method is not part of Roskam
        
        if isa(MainWingParts{1},'BoxWing')
            EQwing = MainWingParts{1}.FrontWing.equivalentWing;
        else
            EQwing = MainWingParts{1}.equivalentWing;
        end
        % addition to Raymers cargo door estimation since 3 or more doors
        % are sometimes needed and seems 0.06 is added per door - M. Brown
        noCargoDoors = obj.Controller.getSetting('NumberOfCargodoors');
        Kdoor = 1+0.06*noCargoDoors;
        
        % If not-wing, landing gear is assumed at fuselage, else on the fuselage
        if isfield(obj.Aircraft.ConfigurationParameters,'WingLocation')
            if ~strcmpi(obj.Aircraft.ConfigurationParameters.WingLocation,'Low')
                Klg = 1.12;
            else
                Klg = 1;
            end
        else
            Klg = 1;
        end 
        Nz = obj.Controller.getSetting('MaxLoadFactor') * ...
        obj.Controller.getSetting('SafetyFactor');
        L = m2ft(FusePart.Length);
        D = m2ft(FusePart.Diameter);
        Sf = m2ft(FusePart.surfaceArea,2);
        Kws = 0.75*((1+2*EQwing.Taper)/(1+EQwing.Taper))*...                % *length(MainWingParts)???
                (m2ft(EQwing.Span)*tand(EQwing.Sweep(0))/L); 
        weight = lb2kg(0.328*Kdoor*Klg*(Wdesign*Nz)^0.5 * L^0.25 * ...      % Fuselage Weight [kg]
            Sf^0.302 * (1+Kws)^0.04 * (L/D)^0.1); 
    
    case 'GD'
        Kinl = 1;                                                           % In case of buried engine 1.25
        Rho_avg = ft2m((kg2lb((Flow.Density+Atmosphere(0).Density)/2)),3);  % Average density [lb/ft^3]
        Qdive_avg= pa2psf(Rho_avg*DiveSpeed^2/2);                           % Dynamic pressure during dive speed [psf]
        hf = m2ft(max(max(FuselagePart.Surface.OML.Z)...                    % Fuselage height [ft]
            -min(FuselagePart.Surface.OML.Z)));            
        lf = m2ft(FuselagePart.Length);                                     % Fuselage Length [ft]
        weight = Kcomp*lb2kg(2*10.43*Kinl^1.42*(Qdive_avg/100)^0.283*...    % Fuselage Weight [kg]
            (Wdesign/1000)^0.95*(lf/hf)^0.71);
        
    case 'Torenbeek'
        HorizontalTail = obj.Aircraft.findPart('HorizontalTail');
        LGs = obj.Aircraft.findPart('landinggear');
        Kf_lg = 1; % Gear on fuselage factor
        for i = 1:length(LGs)
            if strcmpi(LGs{i}.Type,'MainGear') && strcmpi(LGs{i}.Location,'Fuselage')
                Kf_lg = 1.07;
                break
            end
        end
        Kf_p = 1.08; % 8 percent to account for pressurization
        if strcmp(obj.Aircraft.Type, 'Prandtl')
            frontwing = obj.Aircraft.Parts.MainWing.FrontWing;
            rearWing = obj.Aircraft.Parts.MainWing.RearWing;
            lt = m2ft(rearWing.equivalentWing.MACLEPosition(1) - frontwing.equivalentWing.MACLEPosition(1));
        elseif strcmp(obj.Aircraft.Type, 'DUUC') || (isempty(HorizontalTail) && fusEn)
            % In case of the DUUC use the 25% chord point of the nacelle to
            % compute the tail arm
            Engine = Engines{find(fusEnAll,1,'first')}; 
            Nacelle     = Engine.Nacelle;
            MainWing    = obj.Aircraft.Parts.MainWing;
            lt = m2ft((Nacelle.MACLEPosition(1)+0.25*Nacelle.Section.Chord) ...       % Tail arm
                - (MainWing.equivalentWing.MACLEPosition(1)+0.25*MainWing.equivalentWing.MAC));             
        else
            % Conventional tails
            
            lt = m2ft(HorizontalTail.equivalentWing.MACLEPosition(1) ...       % Tail arm
                - MainWingParts.equivalentWing.MACLEPosition(1));
        end
        bf = m2ft(2*max(max(FuselagePart.Surface.OML.Y)));                                          % fuselage width
        hf = m2ft(max(max(FuselagePart.Surface.OML.Z)-min(FuselagePart.Surface.OML.Z)));            % fuselage height
        VD = ms2kts(DiveSpeed);
        WA = m2ft(FusePart.surfaceArea,2);
        weight= Kcomp*lb2kg(0.021 * sqrt(VD*lt/(bf+hf))*WA^1.2*Kf_p*Kf_lg); 
end

% Write results
result.Mass = weight;
result.CG = FuselagePart.getCG;

end