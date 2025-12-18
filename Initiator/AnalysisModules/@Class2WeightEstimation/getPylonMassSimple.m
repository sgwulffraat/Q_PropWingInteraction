function [PylonResults] = getPylonMassSimple(obj,DuctMass)
%% Function Description

% This is basically a lower order method based on a guessed overall pylon
% fraciton

%% Input
Fraction = 0.30;    % [-]

%% Pylon Mass
PylonResults.Mass = DuctMass*Fraction;

end

