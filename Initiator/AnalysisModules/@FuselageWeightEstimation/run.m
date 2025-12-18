function run(obj)
%RUN ClassIIV weight estimation for the oval fuselage
runFWE = obj.Controller.getSetting('EnableFWE');

if runFWE && ~isfield(obj.ModuleInput, 'totalMass')
%     fprintf('FuselageWeightEstimation assumes first cabin to be main cabin,\n i.e. this cabin lies on the floor of the trapezoid structure\n and its height is the trapezoid height.\n')

    % save(strcat('InitiatorObject_', obj.Aircraft.Name), 'obj')
    %% Preparation of the variables
    % Get the most up to date weight information
    if ~isempty(fieldnames(obj.ModuleInput)) && isfield(obj.ModuleInput,'WeightResults')
        obj.AircraftWeightData = obj.ModuleInput.WeightResults;
    else
        weightData = obj.Controller.getModuleResults('Class2WeightEstimation');
        weightData.Total = weightData.HarmonicMission;
        weightData.Cargo = obj.Aircraft.Requirements.CargoMass;
        weightData.Pax = obj.Aircraft.Requirements.Pax;
        obj.AircraftWeightData = weightData;
    end
    
    % mach = obj.Aircraft.Requirements.CruiseMach;
    % AeroModule = obj.Controller.getModuleHandle('AVLAero');
    % AeroResults = obj.Controller.getModuleResults('AVLAero');
    % cruiseAlpha = AeroResults.MTOMCruise.Alpha;
    % cruiseTrim = AeroResults.MTOMCruise.elevator;
    
    % Atm = Atmosphere(obj.Aircraft.Requirements.Altitude);
    % obj.AircraftAeroData.Totals = AeroResults.MTOMCruise;
    % obj.AircraftAeroData.Totals.DynamicPressure = 0.5*Atm.Density*(mach*Atm.SpeedOfSound)^2;
    
    % obj.AircraftAeroData.StripForces = AeroModule.getStripForces(mach, cruiseAlpha, cruiseTrim);
    % obj.AircraftAeroData.SurfaceData = AeroModule.getSurfaceResults(mach, cruiseAlpha, cruiseTrim);
    % obj.AircraftAeroData.Derivatives = AeroModule.getStabilityDerivatives(mach, cruiseAlpha, cruiseTrim);
	
	obj.AircraftAeroData = obj.Controller.getModuleResults('AVLVLM');

    % Make sure the fuselage geometry is available
    FuselagePart = obj.Aircraft.findPart('Fuselage');
    FuselagePart.getGeometry;

    Sections = FuselagePart.Sections;
    startX = Sections.x0(1);
    lastX = Sections.x0(end);
    FrameSpacing = obj.ModuleInput.FuselageFrameSpacing;

    nSections = floor((lastX-startX)/FrameSpacing);
    newFrameSpacing = (lastX-startX)/nSections;
    obj.ModuleInput.FuselageFrameSpacing = newFrameSpacing;

    if numel(Sections.x0) < nSections
        newX0 = linspace(startX, lastX, nSections);
        Sections.r1 = interp1(Sections.x0, Sections.r1, newX0);
        Sections.r2 = interp1(Sections.x0, Sections.r2, newX0);
        Sections.r3 = interp1(Sections.x0, Sections.r3, newX0);

        Sections.a1 = interp1(Sections.x0, Sections.a1, newX0);
        Sections.a2 = interp1(Sections.x0, Sections.a2, newX0);
        Sections.a3 = interp1(Sections.x0, Sections.a3, newX0);

        Sections.r1zcenter = interp1(Sections.x0, Sections.r1zcenter, newX0);
        Sections.r2zcenter = interp1(Sections.x0, Sections.r2zcenter, newX0);
        Sections.r3zcenter = interp1(Sections.x0, Sections.r3zcenter, newX0);

        Sections.r1ycenter = interp1(Sections.x0, Sections.r1ycenter, newX0);
        Sections.r2ycenter = interp1(Sections.x0, Sections.r2ycenter, newX0);
        Sections.r3ycenter = interp1(Sections.x0, Sections.r3ycenter, newX0);

        Sections.h1 = interp1(Sections.x0, Sections.h1, newX0);
        Sections.h2 = interp1(Sections.x0, Sections.h2, newX0);
        Sections.h3 = interp1(Sections.x0, Sections.h3, newX0);

        Sections.w = interp1(Sections.x0, Sections.w, newX0);
        Sections.w2 = interp1(Sections.x0, Sections.w2, newX0);

        Sections.beta = interp1(Sections.x0, Sections.beta, newX0);

        Sections.area = interp1(Sections.x0, Sections.area, newX0);

        Sections.x0 = newX0;
    end
    obj.Sections = Sections;

    % Get the pressure load acting on the fuselage
    % Pressure load (psi_to_pa)*safety_factor*differential_pressure
    obj.Loads.DifferentialPressure.Burst   =  0.0689475729e5*obj.ModuleInput.BurstPressureSafetyFactor*obj.ModuleInput.MaximumCabinDifferentialPressure;
    obj.Loads.DifferentialPressure.Landing =  0.0689475729e5*obj.ModuleInput.SafetyFactor*             obj.ModuleInput.MinimumCabinDifferentialPressure;

    if obj.ModuleInput.UseCabinAltitude
        CruiseAtm = Atmosphere(obj.Aircraft.Requirements.Altitude);
        CabinAtm  = Atmosphere(obj.ModuleInput.CabinAltitude);
        DifferentialPressure = CabinAtm.Pressure-CruiseAtm.Pressure;

        obj.Loads.DifferentialPressure.Cruise  =  obj.ModuleInput.SafetyFactor*DifferentialPressure;
    else % use the absolute psi pressure difference
        obj.Loads.DifferentialPressure.Cruise  =  0.0689475729e5*obj.ModuleInput.SafetyFactor*obj.ModuleInput.MaximumCabinDifferentialPressure;
    end

    %% Materials
    obj.SkinMaterial    = Material(obj.ModuleInput.SkinMaterial);
    obj.FrameMaterial   = Material(obj.ModuleInput.FrameMaterial);
    obj.FacingMaterial  = Material(obj.ModuleInput.FacingMaterial);
    obj.CoreMaterial    = Material(obj.ModuleInput.CoreMaterial);
    obj.CargoFloorMaterial = Material(obj.ModuleInput.CargoFloorMaterial);

    %% Calculation Settings
    obj.AnalyzeIndividualPanels = false;

    %% Weight estimation method

    % Educated guess of the thichkness of structural members

    getLongitudinalLoads(obj);   % determine the bending moment distribution and shear distribution
    getLateralLoads(obj);        % determine the bending load of the wing carried by the trapezoid
    getTransverseLoads(obj);     % determine the loads acting on the trapezoid structure

    N = numel(obj.Sections.x0)-1;

    PrevRes = obj.Controller.getModuleResults('FuselageWeightEstimation');
    if isfield(PrevRes, 'savename')
        try
            save_res = load(sprintf('Opt_Settings/FWE_Convergence_data_%s',PrevRes.savename),'save_res');
            FuselageResults = save_res.save_res;
            obj.Results.Frames = FuselageResults.Frames;

            ThicknessGuess = FuselageResults.Additional.SmearedThickness;
            ThicknessGuess = TransposeFuckedUpResults(ThicknessGuess);

            if length(ThicknessGuess.Arc1.Skin) ~= N
                error('Invalid thickness data!')
            else
                fprintf('Using previously computed thicknesses as first guess... \n');
            end
        catch
            ThicknessGuess = firstThicknessEstimate(obj);
        end
    else
        ThicknessGuess = firstThicknessEstimate(obj);
    end
    generateLoadCases(obj);

    getPressureLoads(obj); % determine the lineload in the skin and trapezoid due to pressurization

    % Part 1: Loads on the members
    X_thickness_guess = ThicknessToX(ThicknessGuess, N);
    X_thickness_res = zeros(size(X_thickness_guess));
    iter = 0;
    maxiter = 25;
    tol = 0.01;
    prevdiff = [0 0];
    while max(abs(X_thickness_res./X_thickness_guess-1))>tol && iter < maxiter
        fprintf('Iteration %d, Max Abs Deviation: %f \n', iter,max(abs(X_thickness_res./X_thickness_guess-1)) );
        fprintf('Iteration %d, Amount of deviating variables: %d \n', iter,sum(abs(X_thickness_res./X_thickness_guess-1)>tol) );
        diff = [X_thickness_guess(abs(X_thickness_res./X_thickness_guess-1)>tol) ...
            X_thickness_res(abs(X_thickness_res./X_thickness_guess-1)>tol)];
        diff = [diff diff(:,2)./diff(:,1)-1];
    %     if sum(abs(X_thickness_res./X_thickness_guess-1)>tol)  < 10
    %         diff
    %     end
        if size(diff,1) == size(prevdiff,1)
            if diff(:,1) == prevdiff(:,2)
                break;
            end
        end
        prevdiff = diff;
        if iter ~= 0
            ThicknessGuess = XToThickness(X_thickness_res, N, Thickness_res.Composite);
            X_thickness_guess = ThicknessToX(ThicknessGuess, N);
        end
        [LoadsMembers, Thickness] = getLongitudinalLoadsMembers( obj, ThicknessGuess );
        Loadcases = getLoadcases(obj, LoadsMembers, Thickness);
        Thickness_res = sizeSections(obj, Thickness, Loadcases);
        X_thickness_res = ThicknessToX(Thickness_res, N);

        iter = iter + 1;
    end
    fprintf('Final Max Abs Deviation: %f \n',max(abs(X_thickness_res./X_thickness_guess-1)) );
    fprintf('Final Amount of deviating variables: %d \n',sum(abs(X_thickness_res./X_thickness_guess-1)>tol) );

    %reshape(X_thickness_res, N, 18)
    %reshape(X_thickness_res./X_thickness_guess-1, N, 18)

    if iter == maxiter
       fprintf('FusWeightEst took too many iterations for %s \n', obj.Aircraft.Name)
    end

    % Convert x to Thickness struct
    if strcmp(obj.SkinMaterial.Name,'Carbon-fiber-reinforced polymer')
        [Results, Thickness_res] = getMassComposite(obj, Thickness_res, Loadcases);
    else
        [Results, Thickness_res] = getMass(obj, Thickness_res, Loadcases);
    end

    obj.Results.MassBreakdown = Results.MassBreakdown;

    obj.Results.Mass = Results.Mass;
    obj.Results.CG = Results.CG;
    obj.Results.Frames = Results.Frames;

    % Emprical weight estimation methods (for comparison)
    obj.Results.Torenbeek = TorenbeekMass(obj);
    obj.Results.Raymer = RaymerMass(obj);
    obj.Results.Howe = HoweMass(obj);
    obj.Results.Nicolai = NicolaiMass(obj);

    % Smeared frame thickness
    Thickness_res.Arc1.Smeared = Thickness_res.Arc1.Skin + Thickness_res.Arc1.Stringer + Thickness_res.Arc1.Frame;
    Thickness_res.Arc2.Smeared = Thickness_res.Arc2.Skin + Thickness_res.Arc2.Stringer + Thickness_res.Arc2.Frame;
    Thickness_res.Arc3.Smeared = Thickness_res.Arc3.Skin + Thickness_res.Arc3.Stringer + Thickness_res.Arc3.Frame;

    obj.Results.Additional.Loads = obj.Loads;
    obj.Results.Additional.LoadCases = Loadcases;
    obj.Results.Additional.SmearedThickness = Thickness_res;

    obj.PlotResults();

    % Thickness_res = rmfield(Thickness_res, 'PlotBooms');
    % Thickness_res = rmfield(Thickness_res, 'PlotShear');
    % Thickness_res = rmfield(Thickness_res, 'PlotStress');

    save_res = obj.Results;

    %obj.Results.Additional.SmearedThickness = Thickness_res; % re-set thickness results without plotting output
    obj.Results = rmfield(obj.Results, 'Additional');
    obj.Results = rmfield(obj.Results, 'Frames');

    if ~isfield(PrevRes, 'savename')
        symbols = ['a':'z' 'A':'Z' '0':'9'];
        MAX_ST_LENGTH = 10;
        stLength = MAX_ST_LENGTH;
        nums = randi(numel(symbols),[1 stLength]);
        Seq = symbols (nums);
    else
        Seq = PrevRes.savename;
    end
    save(sprintf('Opt_Settings/FWE_Convergence_data_%s',Seq),'save_res')
    obj.Results.savename = Seq;
    obj.Results
else % Don't run FWE
    if ~isempty(fieldnames(obj.ModuleInput)) && isfield(obj.ModuleInput,'WeightResults')
        obj.AircraftWeightData = obj.ModuleInput.WeightResults;
    else
        weightData = obj.Controller.getModuleResults('Class2WeightEstimation');
        weightData.Total = weightData.HarmonicMission;
        weightData.Cargo = obj.Aircraft.Requirements.CargoMass;
        weightData.Pax = obj.Aircraft.Requirements.Pax;
        obj.AircraftWeightData = weightData;
    end
    if obj.ModuleInput.UseCabinAltitude
        CruiseAtm = Atmosphere(obj.Aircraft.Requirements.Altitude);
        CabinAtm  = Atmosphere(obj.ModuleInput.CabinAltitude);
        DifferentialPressure = CabinAtm.Pressure-CruiseAtm.Pressure;

        obj.Loads.DifferentialPressure.Cruise  =  obj.ModuleInput.SafetyFactor*DifferentialPressure;
    else % use the absolute psi pressure difference
        obj.Loads.DifferentialPressure.Cruise  =  0.0689475729e5*obj.ModuleInput.SafetyFactor*obj.ModuleInput.MaximumCabinDifferentialPressure;
    end
    
    if isfield(obj.ModuleInput, 'totalMass') && ~isnan(obj.ModuleInput.totalMass)
        factor = obj.ModuleInput.totalMass / obj.AircraftWeightData.Parts.Fuselage.Mass;
    else
        factor = 1;
    end

    obj.Results.Mass = obj.AircraftWeightData.Parts.Fuselage.Mass * factor;
    obj.Results.CG = obj.AircraftWeightData.Parts.Fuselage.CG;
    obj.Results.Torenbeek = TorenbeekMass(obj);
    obj.Results.Raymer = RaymerMass(obj);
    obj.Results.Howe = HoweMass(obj);
    obj.Results.Nicolai = NicolaiMass(obj);

end

if isfield(obj.ModuleInput, 'totalMass') && ~isnan(obj.ModuleInput.totalMass)
    obj.Results.Mass = obj.ModuleInput.totalMass;
    disp(['Using fuselage mass from input file: ' num2str(obj.ModuleInput.totalMass) ' kg']);
end

run@AnalysisModule(obj);
end

function structure = TransposeFuckedUpResults(structure)
    names = fieldnames(structure);
    for i=1:length(names)
       s = size(structure.(names{i}));
       if isstruct(structure.(names{i}))
          structure.(names{i}) = TransposeFuckedUpResults(structure.(names{i}));
       elseif s(1) == 1 && s(2) > 1
           structure.(names{i}) = structure.(names{i})';
       end
    end
end

function x = ThicknessToX(Thickness, N)
    x = zeros(18*N,1);
    x(1:N) = Thickness.Arc1.Skin;
    x(N+1:2*N) = Thickness.Arc2.Skin;
    x(2*N+1:3*N) = Thickness.Arc3.Skin;

    % Smeared stringer thickness
    x(3*N+1:4*N) = Thickness.Arc1.Stringer;
    x(4*N+1:5*N) = Thickness.Arc2.Stringer;
    x(5*N+1:6*N) = Thickness.Arc3.Stringer;
    
    % Trapezoid thickness of facing
    x(6*N+1:7*N) = Thickness.Ceiling.Facings;
    x(7*N+1:8*N) = Thickness.Wall.Facings;
    x(8*N+1:9*N) = Thickness.Floor.Facings;

    % Trapezoid thickness of core
    x(9*N+1:10*N) = Thickness.Ceiling.Core;
    x(10*N+1:11*N) = Thickness.Wall.Core;
    x(11*N+1:12*N) = Thickness.Floor.Core;

    x(12*N+1:13*N) = Thickness.Arc1.w;
    x(13*N+1:14*N) = Thickness.Arc2.w;
    x(14*N+1:15*N) = Thickness.Arc3.w;
    
    x(15*N+1:16*N) = Thickness.Arc1.p;
    x(16*N+1:17*N) = Thickness.Arc2.p;
    x(17*N+1:18*N) = Thickness.Arc3.p;
    
%     x(18*N+1:19*N) = Thickness.SkinModulus(:,1);
%     x(19*N+1:20*N) = Thickness.SkinModulus(:,2);
%     x(20*N+1:21*N) = Thickness.SkinModulus(:,3);
%     
%     x(21*N+1:22*N) = Thickness.StringerModulus(:,1);
%     x(22*N+1:23*N) = Thickness.StringerModulus(:,2);
%     x(23*N+1:24*N) = Thickness.StringerModulus(:,3);
end

function Thickness = XToThickness(x, N, compositeStruct)
    Thickness.Arc1.Skin      = x(1:N);
    Thickness.Arc2.Skin      = x(N+1:2*N);
    Thickness.Arc3.Skin      = x(2*N+1:3*N);

    % Smeared stringer thickness
    Thickness.Arc1.Stringer  = x(3*N+1:4*N);
    Thickness.Arc2.Stringer  = x(4*N+1:5*N);
    Thickness.Arc3.Stringer  = x(5*N+1:6*N);

    % Trapezoid thickness of facing
    Thickness.Ceiling.Facings= x(6*N+1:7*N);
    Thickness.Wall.Facings   = x(7*N+1:8*N);
    Thickness.Floor.Facings  = x(8*N+1:9*N);

    % Trapezoid thickness of core
    Thickness.Ceiling.Core   = x(9*N+1:10*N);
    Thickness.Wall.Core      = x(10*N+1:11*N);
    Thickness.Floor.Core     = x(11*N+1:12*N);
    
    Thickness.Arc1.w = x(12*N+1:13*N);
    Thickness.Arc2.w = x(13*N+1:14*N);
    Thickness.Arc3.w = x(14*N+1:15*N);

    Thickness.Arc1.p = x(15*N+1:16*N);
    Thickness.Arc2.p = x(16*N+1:17*N);
    Thickness.Arc3.p = x(17*N+1:18*N);
    
    Thickness.Composite = compositeStruct;
    
%     Thickness.SkinModulus(:,1) = x(18*N+1:19*N);
%     Thickness.SkinModulus(:,2) = x(19*N+1:20*N);
%     Thickness.SkinModulus(:,3) = x(20*N+1:21*N);
%     
%     Thickness.StringerModulus(:,1) = x(21*N+1:22*N);
%     Thickness.StringerModulus(:,2) = x(22*N+1:23*N);
%     Thickness.StringerModulus(:,3) = x(23*N+1:24*N);
end

function Weight = TorenbeekMass(obj)
% Emperical weight estimation from Toorenbeek
    % Parts
    FuselagePart = obj.Aircraft.findPart('Fuselage');
    AllWings = obj.Aircraft.findPart('allwings',true);
    
    % Expand boxwing into its parts
    remove = [];
    for i = 1:length(AllWings)
        if isa(AllWings{i},'BoxWing')
            [~,~,~,Components] = AllWings{i}.getGeometry;
            AllWings = [AllWings Components];
            remove = [remove i];
        end
    end
    AllWings(remove) = [];
    
    for i=1:length(AllWings)
         AllWingTypes{i} = AllWings{i}.Type;
    end
    MainWingPart = AllWings(strcmp(AllWingTypes,'MainWing'));
    MainWingPart = MainWingPart{1};  
   
 

    % has horizontal tail
    Engines = obj.Aircraft.findPart('Engine',true);
    if strcmp(Engines{1}.Type,'DuctedFan') && isempty(obj.Aircraft.findPart('HorizontalTail')) && isempty(obj.Aircraft.findPart('VerticalTail')) 
        [lt, ~] = GeometryEstimation.getTailArm(obj, MainWingPart.Position(1));
    else
        if any(strcmp(AllWingTypes,'HorizontalTail'))
            HorizontalTailPart = AllWings(strcmp(AllWingTypes,'HorizontalTail'));
            HorizontalTailPart = HorizontalTailPart{1};
            lt = abs(HorizontalTailPart.Position(1)+HorizontalTailPart.RootChord/4 - MainWingPart.Position(1)+MainWingPart.RootChord/4);
        else
            lt = abs(FuselagePart.Length - MainWingPart.Position(1)+MainWingPart.RootChord/4);
        end
    end


    % Derive dive speed from atmospheric method
    Flow = Atmosphere(obj.Controller.Aircraft.Requirements.Altitude);
    CruiseMach = obj.Controller.Aircraft.Requirements.CruiseMach;
    CruiseAirspeed = CruiseMach*Flow.SpeedOfSound;
    DiveSpeed = 1.25*CruiseAirspeed;

    % Tail length, fuselage width, fuselage height
    [X,~,~] = FuselagePart.Surface.WallThin.getGeometry;
    bf = FuselagePart.Cabins{1}.FloorArea/(X(1,end)-X(1,1));
    hf = max(max(FuselagePart.Surface.OML.Z)-min(FuselagePart.Surface.OML.Z));

    % Wetted area of the fuselage
    WettedArea.Nose = 2*(FuselagePart.Surface.Nose.surfaceArea);
    WettedArea.Center= 2*(FuselagePart.Surface.Center.surfaceArea);
    WettedArea.Aft = 2*(FuselagePart.Surface.Aft.surfaceArea);
    WettedArea.OML = WettedArea.Nose + WettedArea.Center + WettedArea.Aft;

    % Engine on aft fuselage
    AllParts = obj.Aircraft.findPart('allparts');
    for i=1:length(AllParts)
        AllPartClass{i} = class(AllParts{i});
    end
    AllEngines = AllParts(strcmp(AllPartClass,'Engine'));
    AllEnginesLocations = zeros(1,length(AllEngines));
    for i=1:length(AllEngines)
        % if engine is on fuselage and aft of mainwing this is true
        AllEnginesLocations(i) = AllEngines{i}.Position(1) > MainWingPart.Position(1) && strcmp(AllEngines{i}.Location,FuselagePart.Name);
    end

    AllGears = AllParts(strcmp(AllPartClass,'LandingGear'));
    AllGearsLocations = zeros(1,length(AllGears));
    for i=1:length(AllGears)
        % if gear is on fuselage
        AllGearsLocations(i) = strcmp(AllGears{i}.Location,FuselagePart.Name);
    end

    extra = 0;
    if any(AllEnginesLocations)
        extra = extra + 0.04;
    end
    if sum(AllGearsLocations) > 1
        extra = extra + 0.07;
    end

    Weight = 0.23 * sqrt(DiveSpeed*lt/(bf+hf))*WettedArea.OML^1.2*(1+extra); % 8 percent to account for pressurization
end

function Weight = RaymerMass(obj)
    % Emperical weight estimation from Raymer
    weightEstimationResults = obj.Controller.getModuleResults('Class2WeightEstimation');
    weightEstimationResults.Total = weightEstimationResults.HarmonicMission;

    FuselagePart = obj.Aircraft.findPart('Fuselage');
    %MainWingParts = obj.Aircraft.findPart('MainWing',true);

    %MFM Hoogreef set cell array to false to make "isa" function to work
    MainWingParts = obj.Aircraft.findPart('MainWing');

    if isa(MainWingParts,'BoxWing')
        EQwing = MainWingParts.FrontWing.equivalentWing;
    else
        EQwing = MainWingParts(1).equivalentWing;
    end

    %MFM Hoogreef overwrite to have cell array for later calculation
    MainWingParts = obj.Aircraft.findPart('MainWing',true);

    % Weight data from the class 1 weight estimation
    Wdesign = kg2lb(weightEstimationResults.Total.MTOM);

    % Two cargo doors
    Kdoor = 1.12; 

    % If low-wing, landing gear is assumed at fuselage, else on the wing
    if isfield(obj.Aircraft.ConfigurationParameters,'WingLocation')
        if ~strcmpi(obj.Aircraft.ConfigurationParameters.WingLocation,'Low')
            Klg = 1.12;
        else
            Klg = 1;
        end
    else
        Klg = 1;
    end

    % Total load factor
    Nz = obj.Controller.getSetting('MaxLoadFactor') * ...
        obj.Controller.getSetting('SafetyFactor');

    % Length of the fuselage
    L = m2ft(FuselagePart.Length);

    % Estimation of the local diameter of the fuselage
    D = m2ft(mean(max(FuselagePart.Surface.OML.Y, [], 1))*2);
    %D = m2ft(FuselagePart.Floors.Total.Center/(WallThinX(1,end)-WallThinX(1,1)));
    Sf = m2ft(FuselagePart.surfaceArea,2);
    %m2ft for EQwing.Span!! 20-7-2015
    Kws = 0.75*((1+2*EQwing.Taper)/(1+EQwing.Taper))*(m2ft(EQwing.Span)*length(MainWingParts)*tand(EQwing.Sweep(0))/L);

    Weight = 0.328*Kdoor*Klg*(Wdesign*Nz)^0.5 * L^0.25 * Sf^0.302 * (1+Kws)^0.04 * (L/D)^0.1;
    Weight = lb2kg(Weight);
end

function Weight = HoweMass(obj)
    % Emperical weight estimation from Howe
    FuselagePart = obj.Aircraft.findPart('Fuselage');
    %Floors = FuselagePart.Floors;
    %[X,~,~] = FuselagePart.Surface.WallThin.getGeometry;

    c2 = 0.79;
    p = obj.Loads.DifferentialPressure.Cruise/1e5;
    L = FuselagePart.Length;
    B = mean(max(FuselagePart.Surface.OML.Y, [], 1))*2;
    %B = Floors.Total.Center/(X(1,end)-X(1,1));
    H = max(max(FuselagePart.Surface.OML.Z)) - min(min(FuselagePart.Surface.OML.Z));

    Weight = c2*p*(9.75+5.84*B)*(2*L/(B+H)-1.5)*(B+H)^2;
end

function Weight = NicolaiMass(obj)
% Emperical weight estimation from Nicolai
    % Parts
    FuselagePart = obj.Aircraft.findPart('Fuselage');
    %Floors = FuselagePart.Floors;

    % Weight data from the class 1 weight estimation
    weightEstimationResults = obj.Controller.getModuleResults('Class2WeightEstimation');
    weightEstimationResults.Total = weightEstimationResults.HarmonicMission;
    Wto = weightEstimationResults.Total.MTOM;
    Wto = kg2lb(Wto); % lbs

    % Total load factor
    Nz = obj.Controller.getSetting('MaxLoadFactor') * ...
        obj.Controller.getSetting('SafetyFactor');

    % Derive dive speed from atmospheric method
    Flow = Atmosphere(obj.Controller.Aircraft.Requirements.Altitude);
    CruiseMach = obj.Controller.Aircraft.Requirements.CruiseMach;
    CruiseAirspeed = CruiseMach*Flow.SpeedOfSound;
    DiveSpeed = 1.25*CruiseAirspeed;
    DiveSpeed = 1.94384 * DiveSpeed; % knots

    % Diameter
    [X,~,~] = FuselagePart.Surface.WallThin.getGeometry;
    bf = mean(max(FuselagePart.Surface.OML.Y, [], 1))*2;
    %bf = Floors.Total.Center/(X(1,end)-X(1,1));
    hf = max(max(FuselagePart.Surface.OML.Z)-min(FuselagePart.Surface.OML.Z));
    D = (hf+bf)/2;
    D = m2ft(D);

    %Fusleage length
    L = FuselagePart.Length;
    L = m2ft(L); % ft

    Weight = 200*( (Wto*Nz/1e5)^.286 * (L/10)^.857 * (D+D)/10 * (DiveSpeed/100)^.338  )^1.1;
    Weight = lb2kg(Weight); % kg
end