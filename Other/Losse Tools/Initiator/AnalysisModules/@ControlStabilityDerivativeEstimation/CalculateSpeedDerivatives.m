% Function to calculate the speed derivatives, see Roskam VI Ch 10.2.1
% (D. Decloedt, 2016)

function [SD] = CalculateSpeedDerivatives(obj,imp,aero)
%% HARDCODED
F = 2;                                                                      % Fudge factor: wavedrag is underpredicted (no pylons and problems with interference)

%% Drag-due-to-speed (CDu)
% Calculate wavedrag
% WaveDragResult = obj.Controller.getModuleResults('WaveDragEstimation');
% CDw = WaveDragResult.CDw;
% M = WaveDragResult.M;
% 
% % Delete zero elements
% k = find(CDw,1,'last');
% CDw = CDw(1:k);
% M = M(1:k);
% 
% % Find the derivative
% Derivative = diff(CDw)./diff(M);
M1 = aero.Mach;
% tmp = abs(M-M1);
% [~, idx] = min(tmp);
% DCDwDM = Derivative(idx);
DCDwDM = 0.05;

% Calculate and store CDu
SD.CDu = F*M1*DCDwDM;                                                         % Eqn 10.10

%% Thrust-due to speed derivative
% For jet engines it may be assumed that the thrust is independent of the
% airspeed, therefore:
SD.CTxu = 0;

% For propellor aircraft: implement chapter 6 in Roskam VI
end