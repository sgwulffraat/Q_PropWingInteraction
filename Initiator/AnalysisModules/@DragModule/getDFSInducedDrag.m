function [CDind] = getDFSInducedDrag(obj, TailLiftCoefficient)
%% Function Description
% This function is used to make a crude estimation of the lift induced drag
% of the ducted fan system, given that it provides a certain tail lift. 
% The total induced drag of the ducted fan system is based on the weighted
% average of the induced drag of the ducted fan ans pylon. 

% NOTE that since the ducted fans are axi-symmetric, the input
% TailLiftCoefficient should be normalized to have a positive value
%???
% Nick van den Dungen (2016-2017)

%% Settings

e.DFS   = 2.0;      % [-] Oswald span efficiency factor for ring wings
e.Pylon = 0.95;     % [-] Oswald span efficiency factor for planar wings

%% Get HorizontalTailEffectiveness Data
HTdata  = GeometryEstimation.getHTailEffectiveness(obj, 'Design', []);
%% Determine Component Lift Coefficients
CLh.DFS     = abs(TailLiftCoefficient) * sum(HTdata.ShDFS)/HTdata.TailArea;
CLh.Pylon   = abs(TailLiftCoefficient) * sum(HTdata.ShPylon)/HTdata.TailArea;
CLh.Tail    = abs(TailLiftCoefficient);

%% Determine Induced Drag Coefficient
%with respect to main wing reference area for inclusion in drag polar!
CDind.DFS   = CLh.DFS^2/(pi*HTdata.AspectRatio(1)*e.DFS)*HTdata.TailArea/obj.Aircraft.Reference.Area;
CDind.Pylon = CLh.Pylon^2/(pi*HTdata.PylonAspectRatio*e.Pylon)*HTdata.TailArea/obj.Aircraft.Reference.Area;
CDind.Tail  = ((CDind.DFS * sum(HTdata.ShDFS) + CDind.Pylon * sum(HTdata.ShPylon))/HTdata.TailArea);

end

