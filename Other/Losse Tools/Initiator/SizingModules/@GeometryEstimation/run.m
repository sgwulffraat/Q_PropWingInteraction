function run(obj)
%RUN Run method for the GeometryEstimation module

% Get weight results from moduleinput, if available
if ~isempty(obj.ModuleInput) && isfield(obj.ModuleInput,'WeightResults')
    if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
       obj.WeightResults = obj.Controller.getModuleResults('Class1Hybrid');
       if isfield(obj.WeightResults,'WS')
          obj.WeightResults = obj.ModuleInput.WeightResults;
          mainWingLoading = obj.Controller.getModuleResults('Class1Hybrid').WS;
       else %hybrid config but not hybrid controller!
          obj.WeightResults = obj.ModuleInput.WeightResults;
          WS_TWResults = obj.Controller.getModuleResults('WingThrustLoading');      
          mainWingLoading = WS_TWResults.WS;
       end
    else
        obj.WeightResults = obj.ModuleInput.WeightResults;
        WS_TWResults = obj.Controller.getModuleResults('WingThrustLoading');
        mainWingLoading = WS_TWResults.WS;
    end
else
    if isfield(obj.Aircraft.ConfigurationParameters,'HybridConfiguration')
       obj.WeightResults = obj.Controller.getModuleResults('Class1Hybrid');
       if isfield(obj.WeightResults,'WS')
          mainWingLoading = obj.WeightResults.WS;
       else %hybrid config but not hybrid controller!
          obj.WeightResults = obj.Controller.getModuleResults('Class1WeightEstimation');
          WS_TWResults = obj.Controller.getModuleResults('WingThrustLoading');      
          mainWingLoading = WS_TWResults.WS;
       end
    else
        obj.WeightResults = obj.Controller.getModuleResults('Class1WeightEstimation');
        WS_TWResults = obj.Controller.getModuleResults('WingThrustLoading');
        mainWingLoading = WS_TWResults.WS;
    end
end

MTOM = obj.WeightResults.HarmonicMission.MTOM;

CruiseAtmosphere = Atmosphere(obj.Aircraft.Requirements.Altitude);
g = CruiseAtmosphere.Gravity;

obj.Aircraft.Reference.Area = (MTOM*g)/mainWingLoading;
obj.ReferenceArea = obj.Aircraft.Reference.Area;

% Different design sequence for each aircraft type
switch obj.Aircraft.Type
    case {'Conventional','Bizjet','DUUC'}
        obj.estimateFuselage;
        obj.estimateWing;
        obj.positionWing;
        obj.estimateControlSurfaces;
        obj.estimateEngines;
        obj.positionControlSurfaces;
        obj.positionEngines;
        obj.estimatePylons;
        
        FCresults = obj.Controller.getModuleResults('FuselageConfigurator');
        if ~isfield(FCresults,'Container')
            FCresults.Container = [];
        end
        obj.getCargo(FCresults.Container);
        
    case 'BlendedWingBody'
        % iterates untill the difference between wing and fuselage sizing has converged (root chord shows this)
        error = inf;
        Span = sqrt(obj.Aircraft.ConfigurationParameters.WingAspectRatio*obj.Aircraft.Reference.Area)/2-5;
        Area = (obj.Aircraft.Reference.Area * 0.4)/2;
        Taper = 0.3;
        wingRootPrev = 2*Area/(Span*(1+Taper));
        deltaError = inf;
        errorPrev = inf;
        while error > 1e-2 && deltaError > 1e-3
            obj.Controller.resetModule('FuselageConfigurator');
            obj.estimateFuselage;
            obj.estimateWing;
            obj.positionWing;
            wing = obj.Aircraft.findPart('MainWing');
            error = abs(wing.RootChord - wingRootPrev); 
            deltaError = abs(errorPrev - error);
            errorPrev = error;
            wingRootPrev = wing.RootChord;
            if error <= 1e-2 || deltaError <= 1e-3
                obj.Controller.resetModule('FuselageConfigurator');
                obj.estimateFuselage;
            end
        end
        obj.estimateControlSurfaces;
        obj.positionControlSurfaces;
        obj.estimateEngines;
        obj.positionEngines;
        obj.estimatePylons;
        
        FCresults = obj.Controller.getModuleResults('FuselageConfigurator');
        if ~isfield(FCresults,'Container')
            FCresults.Container = [];
        end
        obj.getCargo(FCresults.Container);
        
    case {'Canard','ThreeSurface'}
        obj.estimateFuselage;
        obj.estimateWing;
        obj.positionWing;
        
        CVolumeCoeff = obj.Controller.getSetting('CanardVolumeCoefficient');
        
        deviation = Inf;
        lastIter = 0;
        totalArea = obj.ReferenceArea;
        while deviation >= 0.1
            MainWing = obj.Aircraft.findPart('MainWing');
            if strcmp(obj.Aircraft.Type,'Canard')
                armFrac = obj.Controller.getSetting('MainWingXPosition') - ...
                    obj.Controller.getSetting('CanardCanardXPosition');
            elseif strcmp(obj.Aircraft.Type,'ThreeSurface')
                armFrac = obj.Controller.getSetting('MainWingXPosition') - ...
                    obj.Controller.getSetting('TSACanardXPosition');
            end
            [xRef,~,~] = obj.getReferenceDimensions;
            armLength = armFrac * xRef;
            S_Sw = 1 + CVolumeCoeff * MainWing.meanAeroChord * (1/armLength);
            obj.ReferenceArea = totalArea / S_Sw;
            obj.estimateWing;
            obj.estimateControlSurfaces;
            deviation = abs(lastIter - MainWing.planform);
            lastIter = MainWing.planform;
        end
        
        obj.estimateEngines;
        obj.positionEngines;
        obj.estimatePylons;
        
        FCresults = obj.Controller.getModuleResults('FuselageConfigurator');
        if ~isfield(FCresults,'Container')
            FCresults.Container = [];
        end
        obj.getCargo(FCresults.Container);
        
    case 'Prandtl'
        obj.estimateFuselage;
        obj.estimateWing;
        obj.estimateControlSurfaces;
        obj.estimateEngines;
        obj.positionControlSurfaces;
        obj.positionWing;
        obj.positionEngines;
        obj.estimatePylons;
        
        FCresults = obj.Controller.getModuleResults('FuselageConfigurator');
        if ~isfield(FCresults,'Container')
            FCresults.Container = [];
        end
        obj.getCargo(FCresults.Container);
end

MainWings = obj.Aircraft.findPart('MainWing',true);
Sref = (MTOM*g)/mainWingLoading;
MAC = MainWings{1}.meanAeroChord;

% Lifting fuselage parameters
FuselagePart = obj.Aircraft.findPart('Fuselage');
if isa(FuselagePart,'Fuselage') && strcmp(obj.Aircraft.Type,'OvalBlendedWingBody')
    FuseWingArea = FuselagePart.planform;
    MAC = (MAC*Sref + FuselagePart.meanAeroChord*FuseWingArea)/(Sref + FuseWingArea);
end

% Aircraft fuel volume estimation
obj.estimateFuelVolume;

obj.Aircraft.Reference.Chord = MAC;
obj.Aircraft.Reference.Span = sqrt(obj.Aircraft.Reference.Area * obj.Aircraft.ConfigurationParameters.WingAspectRatio);

run@SizingModule(obj);

end