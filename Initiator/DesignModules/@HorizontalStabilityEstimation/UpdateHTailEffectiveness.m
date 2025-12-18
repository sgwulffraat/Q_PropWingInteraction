function UpdateHTailEffectiveness(obj, AircraftData, HTresults)
%% Function Description
% This function is used to update the horizontal tail effectiveness for
% unconventional aircraft, such as the DUUC;

% Nick van den Dungen (2016)

%% Input
HTeff0  = obj.Controller.getSetting('HTailEffectiveness');

%% Check for the Stability Lines
% For a stable aircraft, the stick fixed neutral points should be behind
% the most aft CG. 

if HTresults.StickFixedNPSM(end) > HTresults.CGmaxX(end) && HTresults.StickFixedNP(end) > HTresults.CGmaxX(end)
    StabilityFlag = true;
else
    StabilityFlag = false;
end

%% Check for the Controllability Lines
% For a controllable aircraft, the neutral points should be in front of the
% most front CG.

if HTresults.ControlStall(end) < HTresults.CGminX(end) && HTresults.ControlTakeoffRotation(end) < HTresults.CGminX(end)
    ControlFlag = true;
else
    ControlFlag = false;
end

%% Update HTailEffectiveness
if ~StabilityFlag || ~ControlFlag
    HTeffUpdate = 0.90*HTeff0;
    obj.Controller.Settings.htaileffectiveness0 = HTeff0;
    obj.Controller.Settings.htaileffectiveness = HTeffUpdate;
    MI.HTailEffectiveness = HTeffUpdate;
end

% Update XML files
obj.Controller.writeModuleInput('GeometryEstimation',MI);

% Display
disp(['HTailEffectiveness modified from ', num2str(HTeff0), ' to ', num2str(HTeffUpdate)])


end

