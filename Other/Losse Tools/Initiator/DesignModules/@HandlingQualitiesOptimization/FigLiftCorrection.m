% Digitized Roskam Figure 8.15 
% Correction Factor for Plain Flap Lift

function [CLdelta_fraction] = FigLiftCorrection(obj,AircraftData,Aero,HT)

% Wing = obj.Aircraft.findPart('MainWing');
% [MAC, ~] = Wing.meanAeroChord;
% Call Variables and compute ratio
% if strcmp(Wing.Type,'MainWing')
%     CLalpha = aero.CL_alpha_wing;
% elseif strcmp(Wing.Type,'HorizontalTail')
%     CLalpha = aero.CL_alpha_ht;
% elseif strcmp(Wing.Type,'VerticalTail')
%     CLalpha = aero.CL_alpha_vt;
%end
CLalpha_theory = 2*pi;
ratio = 0.9;


% Set-up for interpolation
ReferenceParameter = transpose(0.7:0.02:1);
FractionCurve(1,:) = [0.354635 0.384759 0.412567 0.436898 0.455437 0.477451 0.498307 0.516845 0.535383 0.553922];
FractionCurve(2,:) = [0.403298 0.428788 0.454278 0.47861 0.501783 0.52148 0.540018 0.557398 0.57246 0.588681];
FractionCurve(3,:) = [0.445009 0.475134 0.500624 0.524955 0.545811 0.567825 0.582888 0.599109 0.610695 0.622282];
FractionCurve(4,:) = [0.487879 0.524955 0.549287 0.571301 0.590998 0.607219 0.622282 0.635027 0.651248 0.662834];
FractionCurve(5,:) = [0.531907 0.567825 0.594474 0.614171 0.630392 0.645455 0.659358 0.672103 0.686007 0.698752];
FractionCurve(6,:) = [0.578253 0.61533 0.638503 0.655882 0.674421 0.688324 0.70107 0.711497 0.724242 0.732353];
FractionCurve(7,:) = [0.618806 0.653565 0.676738 0.6918 0.706863 0.720766 0.732353 0.743939 0.754367 0.763636];
FractionCurve(8,:) = [0.657041 0.696435 0.713815 0.731194 0.746257 0.757843 0.767112 0.776381 0.786809 0.797237];
FractionCurve(9,:) = [0.70107 0.733512 0.750891 0.765954 0.77754 0.789127 0.796078 0.80303 0.813458 0.819251];
FractionCurve(10,:) = [0.739305 0.771747 0.785651 0.798396 0.808824 0.819251 0.826203 0.834314 0.842424 0.850535];
FractionCurve(11,:) = [0.778699 0.805348 0.821569 0.834314 0.842424 0.847059 0.856328 0.862121 0.867914 0.876025];
FractionCurve(12,:) = [0.822727 0.844742 0.855169 0.864439 0.869073 0.877184 0.884135 0.886453 0.894563 0.900357];
FractionCurve(13,:) = [0.862121 0.88066 0.892246 0.896881 0.899198 0.90615 0.910784 0.916578 0.918895 0.920053];
FractionCurve(14,:) = [0.907308 0.917736 0.923529 0.929323 0.929323 0.935116 0.938592 0.940909 0.944385 0.946702] ;
FractionCurve(15,:) = [0.947861 0.953654 0.961765 0.95713 0.964082 0.966399 0.965241 0.967558 0.971034 0.972193] ;
FractionCurve(16,:) = [0.995365 0.991889 0.994207 0.994207 0.991889 0.996524 0.994207 0.991889 0.991889 0.994207] ;

% Interpolate for given fraction
FractionCurve = interp1(ReferenceParameter,FractionCurve,ratio,'linear','extrap');

% Interpolate for given CFC
CFC = AircraftData.Elevator.MeanChord/HT.MAC; 
CFCAxis = [0.0529841	0.101923	0.152056	0.201592	0.250531	0.300663	0.350796	0.399735	0.449867	0.49821] ;
CLdelta_fraction = interp1(CFCAxis,FractionCurve,CFC,'linear','extrap');
end