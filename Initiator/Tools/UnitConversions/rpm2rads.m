function [rads] = rpm2rads(rpm)
%% Function Description
% This function converts revolutions-per-minute to radial-per-second

%% Calculation
rps     = rpm/60;
rads    = rps*2*pi;


end

