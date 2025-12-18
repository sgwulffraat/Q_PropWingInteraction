% Digitized Roskam Part VI Figure 10.40
% Correction constant for wing contribution to pitch damping
% (D. Decloedt,2015)

function [Kw] = FigKw(obj,MainWing)

a = MainWing.AR;                                                            % Parameter
aref = [2 4 6 6.5 7 7.5 8 8.5 9 9.5 10 12];                                 % Reference Parameter
Curvepoints = [0.7 0.7	0.7 0.71 0.72 0.745 0.8 0.855 0.88 0.89 0.9 0.9];   % Corresponding Values

% Get KW
Kw = interp1(aref,Curvepoints,a,'spline','extrap') ;
end
