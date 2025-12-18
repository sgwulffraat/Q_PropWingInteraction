function [RibWeight] = CalculateRibMass(~,MainWing,Density)
% Function to determine the rib weight, based on the work of T. Mutluay
% (D.Decloedt, 2016)

% Get required data
kr = 0.5*10^-3 ;                                                            % Anemaat Assumption (Ref 16 T. Mutluay thesis)
tref = 1.0 ;                                                                % Anemaat Assumption (Ref 16 T. Mutluay thesis) [m]
A = MainWing.Area ;                                                         % Call the Wing Area
tc = MainWing.TcRatios;                                                     % Call the tc ratios
tr = tc(1);
tt = tc(end);

% Calculate rib weight
RibWeight = kr*Density*A*(tref+(tr+tt)/2)  ;                                % [kg]
end