function [CanardDerivatives] = CalculateCanardControlDerivatives(obj,Canard,CanardControl,CanardArea,CanardMeanChord,MainWingArea,CanardAspectRatio,MainWingMeanChord,CL_alpha_c,eta_c,CanardACPosition,AircraftCG,AirfoilLiftCurveSlope)
 
% Presented method is applicable where the ratio of canard span to local fuselage width is larger than 3.0. check!
 
%% The drag-due-to-canardcontrol 
% The drag-due-to-canard-incidince derivative CD_ic
CL_ih = eta_c*(CanardArea/MainWingArea)*CL_alpha_c; %eqn10.91
CL_c = CL_ih*CanardControl.Deflection ; % eqn 8.119
e_c = 0.8;
CD_ic = 2*(CL_c/(pi()*CanardAspectRatio*e_c))*CL_alpha_c*eta_c; 

% canardvator span factor (pg259)
Kb_canard = FigKb(obj,Canard.Tapers,CanardControl.InboardPosition,CanardControl.OutboardPosition);

% correction factor which accounts for nonlineartities at high deflection angles
k_canardcorrection = FigKFactor(obj,CanardControl.Deflection,Canard,CanardControl.Chord); % fig 8.13

cl_delta_theory_canard = FigFlapLiftEffectiveness(obj,CanardMeanChord,CanardControl.Chord,Canard.TcRatios); % Fig 8.14
cl_delta_fraction_canard = FigLiftCorrection(obj,CanardMeanChord,CanardControl.Chord,AirfoilLiftCurveSlope); %  Fig 8.15

alphafraction = FigARCRE(obj,CanardAspectRatio,CanardMeanChord,CanardControl.Chord); % fig 8.53
alpha_deltac = Kb_canard*cl_delta_fraction_canard*cl_delta_theory_canard*(k_canardcorrection/AirfoilLiftCurveSlope)*alphafraction ; %eqn 10.102

CD_cc = alpha_deltac*CD_ic ;

%% lift-due-to-canardcontrol derivative CL_cc
% lift-due-to-canard-incidince derivative CL_ic
CL_ic = eta_c*(CanardArea/MainWingArea)*CL_alpha_c;

CL_cc = alpha_deltac*CL_ic ;

%% The pitching-moment-due-to-canardcontrol derivative Cm_cc
% pitching-moment-due-to-canard-incidince derivative Cm_ic
V_c_mean = (CanardACPosition(1)/MainWingMeanChord-AircraftCG(1)/MainWingMeanChord)*(CanardArea/MainWingArea) ; % eqn 10.74
Cm_ic = -CL_alpha_c*eta_c*V_c_mean ;

Cm_cc = alpha_deltac*Cm_ic ;

%% Result
CanardDerivatives = struct('CDcanardcontrol',CD_cc,'CLcc',CL_cc,'Cmcc',Cm_cc);
save('CanardControlDerivatives.mat','CanardDerivatives') ;
end
