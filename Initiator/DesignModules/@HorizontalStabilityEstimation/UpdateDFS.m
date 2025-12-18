function [Planform, Intersections, HTresNew] = UpdateDFS(obj, AircraftData, HTresults, Aero)
%% Function Description
% This function is used to determine the optimal wingposition, and to
% determine its updated HTailEffectiveness

% Nick van den Dungen (2016)

%% Make PolyFits
% Since the wing shift results in almost linear behaviour, this gives a
% nice fit, and is quick to calculate.

% Stability Lines
StickFixedNPSMpoly              = polyfit(HTresults.StickFixedNPSM, HTresults.MainWingFuselageX, 1);
StickFixedNPSMpolywing          = polyfit(HTresults.MainWingFuselageX, HTresults.StickFixedNPSM, 1);
StickFixedNPpoly                = polyfit(HTresults.StickFixedNP, HTresults.MainWingFuselageX, 1); 
StickFixedNPpolywing            = polyfit(HTresults.MainWingFuselageX, HTresults.StickFixedNP, 1);
% Controllability Lines
ControlStallpoly                = polyfit(HTresults.ControlStall, HTresults.MainWingFuselageX, 1); 
ControlStallpolywing            = polyfit(HTresults.MainWingFuselageX, HTresults.ControlStall, 1); 
ControlTakeoffRotationpoly      = polyfit(HTresults.ControlTakeoffRotation, HTresults.MainWingFuselageX, 1); 
ControlTakeoffRotationpolywing  = polyfit(HTresults.MainWingFuselageX, HTresults.ControlTakeoffRotation, 1); 
ControlTakeoffRotationPpoly      = polyfit(HTresults.ControlTakeoffRotationP, HTresults.MainWingFuselageX, 1); 
ControlTakeoffRotationPpolywing  = polyfit(HTresults.MainWingFuselageX, HTresults.ControlTakeoffRotationOEI, 1); 
% CG Lines
CGminpoly                       = polyfit(HTresults.CGmin, HTresults.MainWingFuselageX, 1);
CGminpolywing                   = polyfit(HTresults.MainWingFuselageX, HTresults.CGmin, 1);
CGmaxpoly                       = polyfit(HTresults.CGmax, HTresults.MainWingFuselageX, 1);
CGmaxpolywing                   = polyfit(HTresults.MainWingFuselageX, HTresults.CGmax, 1);
OEMCGpoly                       = polyfit(HTresults.OEM_XCG_LEMAC, HTresults.MainWingFuselageX, 1);
OEMCGpolywing                   = polyfit(HTresults.MainWingFuselageX, HTresults.OEM_XCG_LEMAC, 1);
    
%% Determine Intersections

% Choose criteria for TO. See Torenbeek p323-324 section 9.4: for T-Tails and fuselage
% mounted aircraft, the aft c.g. should be used instead of the front c.g.
TOcriteria = 'CGfront'; 
% TOcriteria = 'CGaft';

% Stability
StickFixedNPSMintersect     = (CGmaxpoly(2)-StickFixedNPSMpoly(2))/(StickFixedNPSMpoly(1)-CGmaxpoly(1));
StickFixedNPSMwing          = polyval(StickFixedNPSMpoly,StickFixedNPSMintersect);
StickFixedNPintersect       = (CGmaxpoly(2)-StickFixedNPpoly(2))/(StickFixedNPpoly(1)-CGmaxpoly(1));
StickFixedNPwing            = polyval(StickFixedNPpoly,StickFixedNPintersect);
% Controllability           
ControlStallintersect       = (CGminpoly(2)-ControlStallpoly(2))/(ControlStallpoly(1)-CGminpoly(1));
ControlStallwing            = polyval(ControlStallpoly,ControlStallintersect);
if strcmp(TOcriteria, 'CGfront')
    ControlTakeoffRotationintersect     = (CGminpoly(2)-ControlTakeoffRotationpoly(2))/(ControlTakeoffRotationpoly(1)-CGminpoly(1));
    ControlTakeoffRotationwing          = polyval(ControlTakeoffRotationpoly,ControlTakeoffRotationintersect);
    ControlTakeoffRotationPintersect  = (CGminpoly(2)-ControlTakeoffRotationPpoly(2))/(ControlTakeoffRotationPpoly(1)-CGminpoly(1));
    ControlTakeoffRotationPwing       = polyval(ControlTakeoffRotationPpoly,ControlTakeoffRotationPintersect);
else
    ControlTakeoffRotationintersect     = (CGmaxpoly(2)-ControlTakeoffRotationpoly(2))/(ControlTakeoffRotationpoly(1)-CGmaxpoly(1));
    ControlTakeoffRotationwing          = polyval(ControlTakeoffRotationpoly,ControlTakeoffRotationintersect);
    ControlTakeoffRotationPintersect  = (CGmaxpoly(2)-ControlTakeoffRotationPpoly(2))/(ControlTakeoffRotationPpoly(1)-CGmaxpoly(1));
    ControlTakeoffRotationPwing       = polyval(ControlTakeoffRotationPpoly,ControlTakeoffRotationPintersect);
end

% Add Intersections to struct
Intersections.StickFixedNPSM.X               = StickFixedNPSMintersect;
Intersections.StickFixedNPSM.Wing            = StickFixedNPSMwing;
Intersections.StickFixedNP.X                 = StickFixedNPintersect;
Intersections.StickFixedNP.Wing              = StickFixedNPwing;
Intersections.ControlStall.X                 = ControlStallintersect;
Intersections.ControlStall.Wing              = ControlStallwing;
Intersections.ControlTakeoffRotation.X       = ControlTakeoffRotationintersect;
Intersections.ControlTakeoffRotation.Wing    = ControlTakeoffRotationwing;
Intersections.ControlTakeoffRotationP.X       = ControlTakeoffRotationPintersect;
Intersections.ControlTakeoffRotationP.Wing    = ControlTakeoffRotationPwing;


%% Determine Limit Cases

% The logic described in this section is used to figure out what the
% required wing position should be, which satisfies the controllability and
% stability requirements of HorizontalStabilityEstimation,

% Determine the limit, and CLa. NOTE that all CLa of each flightmode should
% be the same, since this is a DFS specific parameter

% Check which TO-criteria is used for the c.g. In the case of the CGfront,
% the most forward x point depends on ControlStall and ControlTakeoff. If
% the TOcriteria is depends on CGaft, the most forward x point only depends
% on ControlStall.
if strcmp(TOcriteria, 'CGfront')
    if ControlTakeoffRotationwing < ControlStallwing 
        % If the ControlTakeoffRotation intersection point lies above the
        % ControllStall intersection point, this means that the Takeoff
        % rotaiton is the critical condition
        ControlLimit.LimitCase = 'ControlTakeoffRotation';
        ControlLimit.Wing = ControlTakeoffRotationwing;
        CLa = HTresults.CLa.Tail.Takeoff(1);
    else 
        ControlLimit.LimitCase = 'ControlStall';
        ControlLimit.Wing = ControlStallwing;
        CLa = HTresults.CLa.Tail.Landing(1);
    end
end

% Determine if it is allowed to have a marginally stable aircraft. If so,
% then the StickFixedNP becomes the active constraint. Otherwise
% StickFixedNPSM is active, which then includes the static margin
MarginallyStable = false;

if MarginallyStable
    StabilityLimit.LimitCase = 'StickFixedNP';
    StabilityLimit.Wing = StickFixedNPwing;
else
    StabilityLimit.LimitCase = 'StickFixedNPSM';
    StabilityLimit.Wing = StickFixedNPSMwing;
end

% Check copliance in case of active control constraint
ControlCompliance.CGmin                     = polyval(CGminpolywing,ControlLimit.Wing);
ControlCompliance.CGmax                     = polyval(CGmaxpolywing,ControlLimit.Wing);
ControlCompliance.StickFixedNP              = polyval(StickFixedNPpolywing,ControlLimit.Wing);
ControlCompliance.StickFixedNPSM            = polyval(StickFixedNPSMpolywing,ControlLimit.Wing);
ControlCompliance.ControlTakeoffRotation    = polyval(ControlTakeoffRotationpolywing,ControlLimit.Wing);
ControlCompliance.ControlStall              = polyval(ControlStallpolywing,ControlLimit.Wing);

% Check compliance in case of active stability constraint
StabilityCompliance.CGmin                   = polyval(CGminpolywing,StabilityLimit.Wing);
StabilityCompliance.CGmax                   = polyval(CGmaxpolywing,StabilityLimit.Wing);
StabilityCompliance.StickFixedNP            = polyval(StickFixedNPpolywing,StabilityLimit.Wing);
StabilityCompliance.StickFixedNPSM          = polyval(StickFixedNPSMpolywing,StabilityLimit.Wing);
StabilityCompliance.ControlTakeoffRotation  = polyval(ControlTakeoffRotationpolywing,StabilityLimit.Wing);
StabilityCompliance.ControlStall            = polyval(ControlStallpolywing,StabilityLimit.Wing);

% A most forward wing results in the best aircraft design, since it reduces
% the tail arm --> reduced downforce --> reduced trim drag. Therefore first
% check which one of the two bounds has the most fwd wing position. The
% control constraint should always give a feasible result, since the
% aircraft is allowed to be marginally stable (even unstable with fancy
% fly-by-wire).

% Check if stability limit gives more fwd wing than the control limit
if StabilityLimit.Wing < ControlLimit.Wing
    % Check if the Control constraints, at the stability limit wing location
    % are met
    if   StabilityCompliance.ControlTakeoffRotation < StabilityCompliance.CGmin...
            && StabilityCompliance.ControlStall < StabilityCompliance.CGmin
        Limit = StabilityLimit;
    else % If the control limits are not met, then choose the control constraint
        Limit = ControlLimit;
    end
else % If the stability limit does not give a more fwd wing location than the control limit, choose the control limit
    Limit = ControlLimit;
end

%% Manual Limit Choice
% % Control Limit has to be the active constraint
% Limit = ControlLimit;
% % Limit = StabilityLimit;
% if ControlCompliance.StickFixedNP < ControlCompliance.CGmax 
%     warning('Aircraft is neutrally instable! Stall limit is chosen as active constraint for wing positioning')
% end

%% Determine New Wing Position [m]
MainWingXnew    = Limit.Wing;
WingPosNew      = MainWingXnew*AircraftData.FuselageLength;

%% Determine Controllability and Stability Values for the New Wing Position
HTresNew.ActiveConstraint       = Limit;
HTresNew.MainWingXnew           = MainWingXnew;
HTresNew.StickFixedNPSM         = polyval(StickFixedNPSMpolywing,MainWingXnew);
HTresNew.StickFixedNP           = polyval(StickFixedNPpolywing,MainWingXnew);
HTresNew.ControlTakeoffRotation = polyval(ControlTakeoffRotationpolywing,MainWingXnew);
HTresNew.ControlTakeoffRotationOEI = polyval(ControlTakeoffRotationPpolywing,MainWingXnew);
HTresNew.ControlStall           = polyval(ControlStallpolywing,MainWingXnew);
HTresNew.CGmin                  = polyval(CGminpolywing,MainWingXnew);
HTresNew.CGmax                  = polyval(CGmaxpolywing,MainWingXnew);
HTresNew.OEMCG                  = polyval(OEMCGpolywing,MainWingXnew);

% Check Control Limits
if round(HTresNew.ControlTakeoffRotation,3) <= round(HTresNew.CGmin,3)
    CheckFlags.ControlTakeoffRotation = true;
else
    CheckFlags.ControlTakeoffRotation = false;
end
if round(HTresNew.ControlStall,3) <= round(HTresNew.CGmin,3)
    CheckFlags.ControlStall = true;
else
    CheckFlags.ControlStall = false;
end

% Check Stability Limits
if round(HTresNew.StickFixedNP,3) >= round(HTresNew.CGmax,3)
    CheckFlags.StickFixedNP = true;
else
    CheckFlags.StickFixedNP = false;
end
if round(HTresNew.StickFixedNPSM,3) >= round(HTresNew.CGmax,3)
    CheckFlags.StickFixedNPSM = true;
else
    CheckFlags.StickFixedNPSM = false;
end

% Update Static Margin
HTresNew.StaticMarginOriginal = HTresNew.StickFixedNP - HTresNew.StickFixedNPSM;
if ~CheckFlags.StickFixedNPSM
    HTresNew.StickFixedNPSMnew = HTresNew.CGmax;
    HTresNew.StaticMarginNew = round(HTresNew.StickFixedNP - HTresNew.StickFixedNPSMnew,3);
    if HTresNew.StaticMarginNew < 0
        warning('!!Aircraft is neutrally instable --> Static Margin=0!!')
        HTresNew.StaticMarginNew = 0;
        HTresNew.StickFixedNPSMnew = HTresNew.StickFixedNP;
    else
        disp(['HorizontalStabilityEstimation: Static Margin changed from ', num2str(HTresNew.StaticMarginOriginal), ' to ', num2str(HTresNew.StaticMarginNew)]);
    end
else
    HTresNew.StaticMarginNew = HTresNew.StaticMarginOriginal;
end

% Add CheckFlag to results struct
HTresNew.CheckFlags = CheckFlags;

%% Plot HorizontalStabilityEstimation for the New Wing Position
fig_HorStabResNew = figure(92);
set(fig_HorStabResNew,'Name',strcat(['Horizontal Stability Plot for New Wing Position = ', num2str(MainWingXnew)]));
clf
hold on
% MAC line
plot([ 0 1], [0 0], 'k--', 'DisplayName', 'Mean Aerodynamic Chord');
% CG Locations
plot(HTresNew.OEMCG,0,'kx', 'MarkerSize', 15, 'DisplayName', 'X_{CG} OEM');   
plot(HTresNew.CGmin,0,'bo', 'MarkerSize', 15, 'DisplayName', 'X_{CG} Forward');   
plot(HTresNew.CGmax,0,'ro', 'MarkerSize', 15, 'DisplayName', 'X_{CG} Aft');   
% Neutral Point Locations
plot(HTresNew.ControlStall,0,'b^', 'MarkerSize', 10, 'DisplayName', 'Control at stall')
plot(HTresNew.ControlTakeoffRotation,0,'gv', 'MarkerSize', 10, 'DisplayName', 'Control at takeoff')
% plot(HTresNew.ControlTakeoffRotationOEI,0,'c^', 'MarkerSize', 10, 'DisplayName', 'Control at takeoff OEI')
if CheckFlags.StickFixedNPSM
    plot(HTresNew.StickFixedNPSM,0,'r.', 'MarkerSize', 20, 'DisplayName', strcat(['Neutral stability with margin = ', num2str(HTresNew.StaticMarginOriginal)]));
else
    plot(HTresNew.StickFixedNPSMnew,0,'r.', 'MarkerSize', 20, 'DisplayName', strcat(['Neutral stability with updated margin = ', num2str(HTresNew.StaticMarginNew)]));
end
plot(HTresNew.StickFixedNP, 0,'c.', 'MarkerSize', 20, 'DisplayName', 'Neutral stability')
legend(gca,'show','Location','South');
xlabel('x_{cg} from LEMAC [x/MAC]');
title(strcat(['MainWingXPosition = ', num2str(MainWingXnew)]));
set(gca,'YTick',[]);

%% Determine New HorizontalStabilityEffectiveness

% Determine the location of the wing LEMAC 
Wing = obj.Aircraft.findPart('MainWing');
[MAC, MACpos] = Wing.meanAeroChord;
LEMACorig = MACpos(1);

% determine how much the wing has been shifted from its original location
WingShift = WingPosNew - Wing.Position(1);
% move the LEMAC from original location(determined by Wing.meanAeroChord) to new location
LEMAC = LEMACorig + WingShift;

% Tail Arm [m]
[Lh, ~] = GeometryEstimation.getTailArm(obj, WingPosNew);

% Determine new HTailEff
HTeffNew = AircraftData.TailArea/AircraftData.WingArea * Lh/AircraftData.MAC * CLa;

%% Update Planform

Planform.HTailEffectiveness = HTeffNew;
Planform.WingApexOpt = WingPosNew;
   
end

