function [RadialPositions, ChordDistribution, PitchDistribution] = getFanGeometry(obj)
%% Function Description
% This function is used to load geometric properties out of the propeller
% database

% Nick van den Dungen (2016)

%% Get Fan Radial Data
FanData = importdata(strcat(['Data/PropellerDB/', num2str(obj.BladeName), '/Geometry.dat']), ' '); % NOTE that the first line is only text and no data
% Get geometry, and make sure that these are row vectors
rR = FanData.data(:,1)';        % Radial distribution   [-]
cR = FanData.data(:,2)';        % Chord distribution    [-]
Beta = FanData.data(:,3)';      % Pitch destribution    [-]

% Maximum radial position
rRmax = 0.999;

% Set initial values
RadialPositions     = rR;     
ChordDistribution   = cR;
PitchDistribution   = Beta;

%% Get SpanFinnerRatio Setting
if isfield(obj.Controller.Settings, lower('SpinnerFanRatio'))
    obj.SpinnerFanRatio = obj.Controller.getSetting('SpinnerFanRatio');
else
    obj.SpinnerFanRatio = rR(1);
end

%% Correct Radial Distribution with SpinnerFanRatio
% It is possible that the propeller inputs do not match the spinner span
% ratio. Therefore the first radial position should be updated

% NOTE that the SpinnerFanRatio cannot be higher than the 2nd
% RadialPosition, otherwise the aerodynamic properties become messed up 
if obj.SpinnerFanRatio > rR(2)
    error('SpinnerFanRatio is larger than RadialPositions(2)')
else
    RadialPositions(1) = obj.SpinnerFanRatio;
end

if RadialPositions(1)  < rR(1)
    % SpinnerFanRatio lies outside the RadialPositions vector, so
    % extrapolate and take the SpinnerFanRatio as 1st value
    ChordDistribution(1) = interp1(rR, cR, RadialPositions(1), 'spline');
    PitchDistribution(1) = interp1(rR, Beta, RadialPositions(1), 'spline');    
else
    % SpinnerFanRatio lies within the RadialPositions vector, so
    % interpolate and take the SpinnerFanRatio as 1st value
    cR1 = interp1(rR, cR, obj.SpinnerFanRatio);                             % Interpolate to get 1st local chord value
    Beta1 = interp1(rR, Beta, obj.SpinnerFanRatio);                         % Interpolate to get 1st local pitch value
    ChordDistribution(1) = cR1;
    PitchDistribution(1) = Beta1;
end

%% Correct Radial Distribution with Propeller Tip Value


% It is possible that the propeller inputs do not match the final radial 
% position. Therefore the last radial position should be updated

% NOTE final RadialPosition cannot be higher than rRmax, otherwise other
% propeller analysis tools get messed up

if RadialPositions(end) < rRmax
    % RadialPositions(end) lies below rRmax, so extrapolate and update the
    % final blade section
    RadialPositions(end) = rRmax;
    ChordDistribution(end) = interp1(rR, cR, RadialPositions(end), 'spline');
    PitchDistribution(end) = interp1(rR, Beta, RadialPositions(end), 'spline');    
else
    % RadialPositions(end) lies beyond rRmax, so interpolate and update the
    % final blade section
    RadialPositions(end) = rRmax;   
    cRend   = interp1(rR, cR, rRmax);     % Interpolate to get 1st local chord value
    Betaend = interp1(rR, Beta, rRmax);   % Interpolate to get 1st local pitch value
    ChordDistribution(end) = cRend;
    PitchDistribution(end) = Betaend;
end

end % End of getFanGeometry.m

