function wingTaper = getTaper(obj,wingSweepQC)
% Get taper ratio, dependent on sweep angle

%% Raymer figure has a trendline through a large range
% of both postive and negative sweep angles, with a 
% large error in the conventional range (20-35 deg).

% wingTaper = raymerFigure423(wingSweepQC);

%% The Torenbeek figure shows highly scattered data
% which fits the conventional range. A linear trend
% has a large R^2 value, but proves to be more robust.
% Data can be found in DigitizedFigures folder.

wingTaper = 0.2*(2-wingSweepQC*pi/180);   % Linear fit from R. Vos (Torenbeek Figure 7.11)

if isfield(obj.ModuleInput,'WingTaper')
    wingTaper = obj.ModuleInput.WingTaper;
end
    
end