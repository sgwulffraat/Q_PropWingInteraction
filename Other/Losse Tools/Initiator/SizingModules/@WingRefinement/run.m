function run(obj)
%RUN Run method for the WingRefinement module

aircraftType = obj.Aircraft.Type;

%% Total Lift Coefficient
%calculated for mid-cruise based on MTOM and MF

%find the most current aircraft weights (class I or class II)
WeightResults = obj.Controller.getModuleResults(obj.Aircraft.WeightMethod);
MTOM = WeightResults.HarmonicMission.MTOM;
FM = WeightResults.HarmonicMission.FM;

%obtain atmospheric data for cruise altitude
Atm = Atmosphere(obj.Aircraft.Requirements.Altitude);

%calculate lift coefficient based on mid-cruise weight
Weight = Atm.Gravity*sqrt(MTOM*(MTOM-FM));
Velocity = obj.Aircraft.Requirements.CruiseMach*Atm.SpeedOfSound;
CLtotal = Weight/(0.5*Atm.Density*Velocity^2*obj.Aircraft.Reference.Area);

%% Twist Design

% obj.refineTwist(CLtotal);


%% RootDesign only valid if there is one MainWings or aircraft type is Prantlplane

%check if root design setting is turned on
if obj.Controller.getSetting('WingRootDesign')
    
    %Conventional, Prandtl and Business Jet should work
    if strcmp(aircraftType,'Prandtl') || strcmp(aircraftType,'Conventional') || strcmp(aircraftType,'Bizjet')
        designRoot = true;
        
    %Canard and ThreeSurface might not be valid due to different Cl
    elseif strcmp(aircraftType,'ThreeSurface') || strcmp(aircraftType,'Canard')
        warning('Wing root airfoil design might not be valid for Canard and Threesurface types. Continuing with wing root design anyway. For disabling see settings file.');
        designRoot = true;
        
    %BlendedWingBody and OvalBlendedWingBody have quite different root
    %designs, wing root airfoil design disabled
    elseif strcmp(aircraftType,'BlendedWingBody') || strcmp(aircraftType,'OvalBlendedWingBody')
        warning('Wing root airfoil design not compatible with BWB types, please disable wing root design in settings file. Wing root design turned off.');
        designRoot = false;
        
    %For undefined (new) configurations wing root airfoil design is allowed
    else
        warning('Aircraft type not recognized. Wing root design might not be valid. Continuing with root design anyway.')
    end
    
else
   designRoot = false;
end

if designRoot
    obj.refineRoot(CLtotal);
end

run@SizingModule(obj);

end