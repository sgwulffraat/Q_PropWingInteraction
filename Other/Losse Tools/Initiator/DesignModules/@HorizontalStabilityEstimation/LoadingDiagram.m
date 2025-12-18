function [AircraftData] = LoadingDiagram(obj,AircraftData)
%--------------------------------------------------------------------------
% This MATLAB script sets up the loading diagram of the aircraft for three
% different wing positions. The an extreme forward positioned wing, an
% extreme aft positioned wing and the default wing position. For each
% loading diagram the forward and aft center of gravity positions are
% determined. These center of gravity positions are the basis of the center
% of gravity ranges plot, required for the x-plot analysis.
% Written by: Malcom Brown - 2016
%--------------------------------------------------------------------------
%% Obtain the required parts

Wing = obj.Aircraft.findPart('MainWing');
[MAC,LEMAC] = Wing.meanAeroChord;
LEMAC = LEMAC(1);

WingShift = AircraftData.WingShift*obj.Aircraft.Parts.Fuselage.Length;

% Determine CG and mass of aircraft less wing group
%this depends on landing gear position! if the main gear is on the wing, it
%needs to move with the wing group!!
CG_wingless = (AircraftData.WeightResults.OEM*AircraftData.WeightResults.OEM_CG(1) - AircraftData.WeightResults.WingGroup.Mass*AircraftData.WeightResults.WingGroup.CG(1))/...
                (AircraftData.WeightResults.OEM-AircraftData.WeightResults.WingGroup.Mass);
Mass_wingless = AircraftData.WeightResults.OEM-AircraftData.WeightResults.WingGroup.Mass;


% shift wing group forward and determine forward OEM CG
FwdWingCG = AircraftData.WeightResults.WingGroup.CG(1)-WingShift; 
LEMAC_fwd = LEMAC-WingShift;
WingApex_fwd = Wing.Position(1)-WingShift;
FwdOEMCG(1)  = (CG_wingless*Mass_wingless + FwdWingCG*AircraftData.WeightResults.WingGroup.Mass)/(Mass_wingless+AircraftData.WeightResults.WingGroup.Mass);

% shift wing group aft and determine aft OEM CG
AftWingCG = AircraftData.WeightResults.WingGroup.CG(1)+WingShift;
LEMAC_aft = LEMAC+WingShift;
WingApex_aft = Wing.Position(1)+WingShift;
AftOEMCG(1)  = (CG_wingless*Mass_wingless + AftWingCG*AircraftData.WeightResults.WingGroup.Mass)/(Mass_wingless+AircraftData.WeightResults.WingGroup.Mass);

% Assign the y and z CG co-ordinates as the orig OEM
FwdOEMCG(2) = AircraftData.WeightResults.OEM_CG(2);
FwdOEMCG(3) = AircraftData.WeightResults.OEM_CG(3);
AftOEMCG(2) = AircraftData.WeightResults.OEM_CG(2);
AftOEMCG(3) = AircraftData.WeightResults.OEM_CG(3);

% Determine total aircraft CG with shifted wing using functions from class 2 weight estimation
Class2Handle = obj.Controller.getModuleHandle('Class2WeightEstimation');
obj.WeightResults = AircraftData.WeightResults; % assigned because it is used in the getAircraftCG function
[~,CGflyFwd] = Class2Handle.getAircraftCG(AircraftData.WeightResults.OEM,FwdOEMCG,80,'Center-of-Gravity shift - FWD OEM cg');
[~,CGflyAft] = Class2Handle.getAircraftCG(AircraftData.WeightResults.OEM,AftOEMCG,82,'Center-of-Gravity shift - AFT OEM cg');

CGminFwd = (CGflyFwd(1,1)-LEMAC_fwd)/MAC;
CGmaxFwd = (CGflyFwd(2,1)-LEMAC_fwd)/MAC;
CGminAft = (CGflyAft(1,1)-LEMAC_aft)/MAC;
CGmaxAft = (CGflyAft(2,1)-LEMAC_aft)/MAC;
CGminOrig = (AircraftData.WeightResults.CGfly(1,1)-LEMAC)/MAC;
CGmaxOrig = (AircraftData.WeightResults.CGfly(2,1)-LEMAC)/MAC;

CGminFit = [CGminFwd CGminOrig CGminAft];
CGmaxFit = [CGmaxFwd CGmaxOrig CGmaxAft];
WingApexFit = [WingApex_fwd Wing.Position(1) WingApex_aft];

% fit the CG shift with a ploynomial function for more accurate interpolation
CGminPoly = polyfit(WingApexFit,CGminFit,2);
CGmaxPoly = polyfit(WingApexFit,CGmaxFit,2);

% Add OEM data
AircraftData.OEM_XCG_LEMAC  = ([FwdOEMCG(1) AircraftData.WeightResults.OEM_CG(1) AftOEMCG(1)] - [LEMAC_fwd LEMAC LEMAC_aft])./AircraftData.MAC;
AircraftData.CGfit = [{CGminPoly} {CGmaxPoly}];

