classdef FuselageConfigurator < SizingModule
    %FUSELAGECONFIGURATOR Module to produce a fuselage for both inside-out
    %and outside-in methods. Called in GeometryEstimation by default.
    
    properties (Access = public)
        FCplotting = true;
        FCplotdebug = false;
    end
    
    methods
        function obj = FuselageConfigurator(controllerHandle)
            obj = obj@SizingModule(controllerHandle);
            obj.DefaultModuleInput.FuselageSections = obj.Controller.getSetting('FuselageFractions');
            obj.DefaultModuleInput.TopCabinShift = 0.3; % fraction of larger cabin's length placed in front
            obj.DefaultModuleInput.LengthScalingFactor = 1;
            
            obj.DefaultModuleInput.NoseShapeFactor      = obj.Controller.getSetting('DefaultNoseShapeFactor');
            obj.DefaultModuleInput.TailShapeFactor      = obj.Controller.getSetting('DefaultTailShapeFactor');
            obj.DefaultModuleInput.NosePinchAngle       = 0;
            obj.DefaultModuleInput.TailPinchAngle       = 0;
            obj.DefaultModuleInput.NoseDroop            = obj.Controller.getSetting('NoseDroop');
            obj.DefaultModuleInput.UpSweep              = obj.Controller.getSetting('UpSweep');
            obj.DefaultModuleInput.DefFZ                = obj.Controller.getSetting('DefaultRelativeFloorZPosition');
            obj.DefaultModuleInput.FrameSpacing         = 0.5; % Default spacing between fuselage frames, meters
            obj.DefaultModuleInput.AftRatioWidth        = obj.Controller.getSetting('DefaultAftRatioWidth');
            obj.DefaultModuleInput.AftRatioHeight       = obj.Controller.getSetting('DefaultAftRatioHeight');
            obj.DefaultModuleInput.LEfairingShape       = [0.8 0.3 1-0.5];
            obj.DefaultModuleInput.TEfairingShape       = [0.7 0.5 1-0.2];
            obj.DefaultModuleInput.AreaLav              = obj.Controller.getSetting('average_lavatory_area');
            obj.DefaultModuleInput.AreaGPP              = obj.Controller.getSetting('galley_area_per_passenger');
            obj.DefaultModuleInput.PaxpLav              = obj.Controller.getSetting('lavatory_per_passenger');
            obj.DefaultModuleInput.AisleWidth           = obj.Controller.getSetting('aisle_widths');
            obj.DefaultModuleInput.CabinHeight          = obj.Controller.getSetting('AisleHeight'); % Cabin height, meters
            obj.DefaultModuleInput.CabinLengthRatios    = [2.0 0.6];        % initial ratio of BWB cabin section length to first section [centre, aft]
            obj.DefaultModuleInput.CabinWidthRatios     = [2.2 2.2];       % initial ratio of BWB cabin section width to first section [centre, aft]
            obj.DefaultModuleInput.CockpitWidth         = 4;                % default width of the cockpit section [m]
            obj.DefaultModuleInput.ConvergenceMargin    = obj.Controller.getSetting('InsideOutMargin');

            obj.DefaultModuleInput.FloorMargin          = obj.Controller.getSetting('DefaultHeightMargin'); % meters
            obj.DefaultModuleInput.CargoMargin          = obj.Controller.getSetting('CargobayMargin'); % meters
            obj.DefaultModuleInput.HullMargin           = 0.1; % Structural thickness of the hull [meters]
            obj.DefaultModuleInput.FloorOffset          = obj.Controller.getSetting('FloorOffset'); % upwards: cabin 1 floor, cabin 2 floor [meters]
            obj.DefaultModuleInput.Circularity          = 0.7; % Only for straight-oval
            
            obj.DefaultModuleInput.xFrontSparRoot       = obj.Controller.getSetting('MainWingXPosition');
            obj.DefaultModuleInput.WingBoxLength        = 0.05; % fraction of fuselage length, is updated automatically
            obj.DefaultModuleInput.FreightFraction      = obj.Controller.getSetting('DefaultFreightFraction');
            obj.DefaultModuleInput.FreightMass          = 0;
            obj.DefaultModuleInput.FreightPackaging     = obj.Controller.getSetting('FreightPackingEfficiency');
            obj.DefaultModuleInput.ContainerCutoff      = obj.Controller.getSetting('DefaultContainerCutoff');
            obj.DefaultModuleInput.CargoDensity         = obj.Controller.getSetting('CargoDensity');
            obj.DefaultModuleInput.BulkMargin           = obj.Controller.getSetting('BulkMargin');
            obj.DefaultModuleInput.maxSlope             = tand(7); % Maximum slope of center airfoil between center sections

            obj.DefaultModuleInput.EndStepSize          = 0.01; % iterative step size to fit cabin (meters)
            obj.DefaultModuleInput.NoseBluntness        = obj.Controller.getSetting('NoseBluntness');
            obj.DefaultModuleInput.TailBluntness        = obj.Controller.getSetting('TailBluntness');
            obj.DefaultModuleInput.BoatTailAngle        = deg2rad(obj.Controller.getSetting('BoatTailAngle'));
            obj.DefaultModuleInput.CabinMargin          = 0.05; % Margin between cabin top/bottom and airfoil curve, fraction of cabin height
                       
        end
        
        [Section] = InsideOutOptimization(obj,Input,FuselagePart,x0,Pinch,H);
        fighandle = plotSection(obj,Section,w,h,restore,subplots);
        fighandle = PlotCabin(obj,cabins);
        
    end
    
    methods (Static)
        Section     = getSection(h1,h2,h3,yC,rMargin);
    end
    
    methods (Access = private)
        [Center,SectionsCenter,Container]            = getCenterGeometry(obj,FuselagePart,CenterInput,IOOinput);
        [Nose,SectionsNose,NosePinchAngle,Cockpit]   = getNoseGeometry(obj,FuselagePart,Center,SectionsCenter,NoseDroop,EndInput,IOOinput)
        [Tail,SectionsTail,TailShape,TailPinchAngle] = getTailGeometry(obj,FuselagePart,Center,SectionsCenter,UpSweep,EndInput,IOOinput)
        [NoseShape]                                  = getNoseWidth(obj,NSL,dEnd,NB,TaperAngle,uGridSize)
        [TailShape,BTA]                              = getTailWidth(obj,TSL,dStart,AftRatioWidth,BTA,TaperAngle,FL,uGridSize)
        [Windows]                                    = getWindows(obj,Cabin,Sections,FrameSpacing);
        [af,afc]                            = getCenterAirfoil(obj,uGridSize,FL,Midpoint,CenterSection,CenterAirfoil,CenterBernstein)
        [x0, w]                             = getFloorCorners(obj,CenterAirfoil,ContinousAirfoil,CabinHeight,FuselagePart,CornerWidths)
        [Sections]                          = getSections(obj,x0,w,CabinHeight,CenterAirfoil,Cabin)
        [Cabins,CLout]                      = getCabins(obj,Cabins,CabinInput,IOOinput,NPA,TPA,CLin);
        [Cabin,CLnew,FeasibleCabin]         = FillCabin( obj, Cab, CabinInput, Lpf, Lpr, FPWR, APWR, Ltot )
        [EmergencyExits,Type3,Regulation]   = getEmergencyExits(obj, Cabin,HighDensPax )
        [LEcurve,TEcurve] = getPlanformShape(obj,Fuselage,FL,Sections)
        [highDensPax] = getHighDensPax(obj,Cab);
        [pax,length] = getPaxLength(obj,nonEC);
        runParafuse(obj);
    end
    
end

% Jelle Boersma (2015)