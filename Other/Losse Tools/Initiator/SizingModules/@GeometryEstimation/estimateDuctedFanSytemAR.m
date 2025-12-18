function estimateDuctedFanSytemAR(obj)
% This function is used to size the ducted fan system. The
% rpm and AR are retrieved from the settings file.

% Basically it just runs estimateEngines.

% Nick van den Dungen (2016)

%% Geometry update function

% Estimate Engines
obj.estimateEngines;
obj.positionEngines;
obj.estimatePylons;
    

end

