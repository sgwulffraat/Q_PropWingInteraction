function [AircraftData] = LoadingDiagramDuctedFan(obj,AircraftData)
%--------------------------------------------------------------------------
% THIS FUNCTION WORKS FOR UNCONVENTIONAL AIRCRAFT WITH A DUCTED FAN
% PROPULSIVE EMPENNAGE

% This function looks a lot like LoadingDiagram.m, however it is slightly
% different. It takes the original wing location as the aft position, since
% this is then still complient with the HorizontalEffectiveness
% requirement, and therefore you don't need to update the
% Class2WeightEstimation.

% This function shifts the wing forward, and analyzes the cg shift. 

% Nick van den Dungen (2016)
%--------------------------------------------------------------------------

%% Determine Wing Shifts
Wing = obj.Aircraft.findPart('MainWing');
[MAC,LEMAC] = Wing.meanAeroChord;
LEMAC_original = LEMAC(1);
LEMAC = LEMAC_original;
FuselageLength = obj.Aircraft.Parts.Fuselage.Length;

% Wingshifts [m]
WingShiftAbsolute = AircraftData.WingShift*FuselageLength;
WingShifts = [1 0 -1]*WingShiftAbsolute;

%% Determine Tail-Less CG and Mass

% Determine CG and mass of aircraft less wing group
CG_wingless = (AircraftData.WeightResults.OEM*AircraftData.WeightResults.OEM_CG(1) - AircraftData.WeightResults.WingGroup.Mass*AircraftData.WeightResults.WingGroup.CG(1))/...
                (AircraftData.WeightResults.OEM-AircraftData.WeightResults.WingGroup.Mass);
Mass_wingless = AircraftData.WeightResults.OEM-AircraftData.WeightResults.WingGroup.Mass;

% Original CG limits
CGminOrig   = (AircraftData.WeightResults.CGfly(1,1)-LEMAC)/MAC;
CGmaxOrig   = (AircraftData.WeightResults.CGfly(2,1)-LEMAC)/MAC;

%% Wing Shift Protocol

for i = 1:length(WingShifts)
    
    % Define wingshift [m]
    WingShift = WingShifts(i);
    
    % Update wing location [m]
    UpdatedWingCG(i)    = AircraftData.WeightResults.WingGroup.CG(1)+WingShift;
    UpdatedLEMAC(i)     = LEMAC+WingShift;
    UpdatedWingApex(i)  = Wing.Position(1)+WingShift;
    % Updated OEM CG location [m]
    UpdatedOEMCG(i,:)   = zeros(1,3); % First make a new line
    UpdatedOEMCG(i,1)   = (CG_wingless*Mass_wingless + UpdatedWingCG(i)*AircraftData.WeightResults.WingGroup.Mass)/(Mass_wingless+AircraftData.WeightResults.WingGroup.Mass);

    % Assign the y and z CG co-ordinates as the orig OEM
    UpdatedOEMCG(i,2) = AircraftData.WeightResults.OEM_CG(2);
    UpdatedOEMCG(i,3) = AircraftData.WeightResults.OEM_CG(3);
    
    % Determine total aircraft CG with shifted wing using functions from class 2 weight estimation
    Class2Handle                = obj.Controller.getModuleHandle('Class2WeightEstimation');
    obj.WeightResults           = AircraftData.WeightResults; % assigned because it is used in the getAircraftCG function
    [~,CGfly,~,~,~,~,CGlimits]  = Class2Handle.getAircraftCG(AircraftData.WeightResults.OEM,UpdatedOEMCG(i,:),80+i);
    % Select min and max CG values
    if strcmp(obj.Aircraft.Type, 'DUUCs')
        % To make DUUC HorizontalStabilityEstimation easier, only look at
        % the CG shifts in flight. The loading diagram is mostly only on
        % ground valuable. NOTE that all CG limits calculated above are
        % done with the ORIGINAL WING POSITIONS!!
        if (CGfly(1,1)-LEMAC_original)/MAC <= CGlimits.Harmonic.Payload
            % CGselectMin occurs during aircraft loading, hence this will
            % not happen during flight. This is later essential for control
            % @Stall
            CGselectMin = CGlimits.Harmonic.Payload*MAC+LEMAC_original;
        else
            CGselectMin = CGfly(1,1);
        end
        if (CGfly(2,1)-LEMAC_original)/MAC >= CGlimits.Harmonic.OEM
            % CGselectMax occurs during aircraft loading, hence this will
            % not happen during flight. This is later essential for
            % neutral stability. 
            CGselectMax = CGlimits.Harmonic.OEM*MAC+LEMAC_original;
        else
            CGselectMin = CGfly(2,1);
        end
        % Check what ferry is the active constraint for CGmax. 
        if CGlimits.Ferry.Fuel >= CGselectMax
            CGselectMax = CGlimits.Ferry.Fuel*MAC+LEMAC_original;
        end
    else
        % Standard protocal: take the maximum limits from the aircraft
        % payload range diagram.
        CGselectMin = CGfly(1,1);
        CGselectMax = CGfly(2,1);
    end
    
    CGminX(i) = CGselectMin;
    CGmaxX(i) = CGselectMax;
    
    CGmin(i) = (CGselectMin-UpdatedLEMAC(i))/MAC;
    CGmax(i) = (CGselectMax-UpdatedLEMAC(i))/MAC;  
    
    CGshift(i) = CGmax(i)-CGmin(i);
end

%% Fitting Parameters
WingApexFit = [UpdatedWingApex Wing.Position(1)];
CGminFit    = [CGmin CGminOrig];
CGmaxFit    = [CGmax CGmaxOrig];
OEMCG       = [UpdatedOEMCG; AircraftData.WeightResults.OEM_CG];

% fit the CG shift with a ploynomial function for more accurate interpolation
CGminPoly = polyfit(WingApexFit,CGminFit,2);
CGmaxPoly = polyfit(WingApexFit,CGmaxFit,2);

% Add data to struct
% AircraftData.LEMAC          = [UpdatedLEMAC LEMAC];
% AircraftData.OEM_CG         = OEMCG;
% AircraftData.CGminX         = [CGminX AircraftData.WeightResults.CGfly(1,1)];
% AircraftData.CGmaxX         = [CGmaxX AircraftData.WeightResults.CGfly(2,1)];
% AircraftData.OEM_XCG_LEMAC  = (AircraftData.OEM_CG(:,1)-[UpdatedLEMAC LEMAC]')./MAC;
% AircraftData.CGfit          = [{CGminPoly} {CGmaxPoly}];
% AircraftData.WingApexFit    = WingApexFit;
AircraftData.LEMAC          = UpdatedLEMAC;
AircraftData.OEM_CG         = UpdatedOEMCG;
AircraftData.CGminX         = CGminX;
AircraftData.CGmaxX         = CGmaxX;
AircraftData.OEM_XCG_LEMAC  = (AircraftData.OEM_CG(:,1)-AircraftData.LEMAC')./MAC;
AircraftData.CGfit          = [{CGminPoly} {CGmaxPoly}];
AircraftData.WingApexFit    = UpdatedWingApex;

%% Plot CG Limits
% fig_CG_range = obj.Controller.getFigure(94);
% set(fig_CG_range,'Name','CG range');
% clf
% hold on
% grid on
%     % CG ranges
%     plot((AircraftData.CGminX-AircraftData.LEMAC)/MAC, AircraftData.WingApexFit/FuselageLength, 'b.-', 'DisplayName', 'x_{cg} Forward')
%     plot((AircraftData.CGmaxX-AircraftData.LEMAC)/MAC, AircraftData.WingApexFit/FuselageLength, 'r.-', 'DisplayName', 'x_{cg} Aft')  
%     % Current wing position
%     plot([CGminOrig CGmaxOrig], Wing.Position(1)/FuselageLength.*[1 1], 'kx--', 'DisplayName', 'Current wing location')
% xlabel('x from LEMAC [x/MAC]')
% ylabel('x_{WingApex}/L_{fuselage}')
% legend(gca,'show','Location','East');
% hold off
%  
% figure
% plot(UpdatedWingApex, CGshift, '.-')
% 

