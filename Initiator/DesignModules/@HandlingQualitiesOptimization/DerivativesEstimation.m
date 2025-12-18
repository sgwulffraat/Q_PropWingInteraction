function [Derivatives,Aero] = DerivativesEstimation(obj,Aero,AircraftData,HT)
% This function computed the aerodynamic stability and control derivatives.
% Expect for some minor modifications, the method is pulled from the
% derivatives estimation module in the Initiator.

%% Preliminary Calculations
Wing = obj.Aircraft.findPart('MainWing');
%% Obtain Equivalent Wing Data
EqWing = equivalentWing(Wing);
WingSweepHC = EqWing.Sweep(0.5);
WingSweepLE = EqWing.Sweep(0);
WingTcRatios = Wing.TcRatios;
%% Lift curve slope of the wing at Mach = 0
CL_alpha_wing_M0_1 = (2*pi*EqWing.AR)/(2+sqrt(4+((EqWing.AR)/Aero.Eta)^2*...
                     (1+((tand(WingSweepHC)^2)))));
Aero.CLa.Wing.M0 = CL_alpha_wing_M0_1;
%% Factors calculated from the figures 
% wing-fuselage interference factor 
[Rwf,Reynolds,Aero] = FigRwf(Aero,obj) ; % Fig 4.1
% lifting surface correction factor;
RLS = FigRLS(obj,Aero,WingSweepLE); % Fig 4.2 
% turbulent flat plate friction coefficient
cf_wing = FigSFC(obj,Aero,Reynolds); % Fig 4.3
% airfoil thickness location parameter (Figure 4.4)
% This term for now is hardcoded, but this number is going to be removed
ATLP = 1.2;
% Get the mean tc ratio (Figrure (4.5)
TcRatio_MeanChord = mean(Wing.TcRatios) ;
%% Calculation of CD0 of the wingI
CD0_wing = Rwf*RLS*cf_wing*(1+ATLP*TcRatio_MeanChord+100*...                % Eqn 4.6
    (TcRatio_MeanChord)^4)*(2*Wing.Area)/Wing.Area ;
Aero.CD0.Wing = CD0_wing;
%% Calculation of the updated tail arm
[MAC, MACpos] = Wing.meanAeroChord;
LEMACorig = MACpos(1);
% determine how much the wing has been shifted from its original location
WingShift = HT.Wing.Apex - Wing.Position(1);
% move the LEMAC from original location(determined by Wing.meanAeroChord) to new location
LEMAC = LEMACorig + WingShift;
% Determine the moment arm of the tail between aerodynamic centers (assumed at 0.25MAC)
Lh = HT.MAC_QCposition(1) - (LEMAC + 0.25*MAC);   %This has to be updated to the actual MAC
% Obtain CG location in cruise, MTOM
CGlocation = (AircraftData.WeightResults.TotalCGHarmonic(1)-LEMAC)/MAC;  %This has to be updated to the actual MAC
%CGlocation = (AircraftData.WeightResults.OEM_CG(1)-LEMAC)/MAC;
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%                   ANGLE OF ATTACK DERIVATIVES                         %%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% CDa - Drag due to Angle of Attack
Derivatives.CDalpha = 2*Aero.CL.Clean/(pi*EqWing.AR*0.9)*Aero.CLa.Wing.Cruise; 
%% CLa - Lift due to change in angle of attack
%% Computation of the complete CLa, Wing + Body + Tail
Aero.CLa.Total = Aero.CLa.WingFuselage.Cruise+(Aero.CLa.Tail.Cruise*Aero.VhV*...
                (1-AircraftData.HTData.DEHDA.Jet)*(HT.Area/Wing.Area));                   
Derivatives.CLalpha = Aero.CLa.Total;
AircraftData.Cla = Aero.CLa.Tail.Cruise;
%% CMa - Pitching moment due to change in angle of attack
%% Try also the results coming from this equations and see what happens
Aero.XAC.CompleteAircraft.Cruise = (Aero.XAC.WingFuselage.Cruise + (Aero.CLa.Tail.Cruise/Aero.CLa.WingFuselage.Cruise)*...
                                    Aero.VhV*(HT.Area/Wing.Area)*(Lh/MAC)*(1-AircraftData.HTData.DEHDA.Jet))/...    %Check the aerodynamic center
                                   (1 + (Aero.CLa.Tail.Cruise/Aero.CLa.WingFuselage.Cruise)*Aero.VhV*...
                                   (HT.Area/Wing.Area)*(1-AircraftData.HTData.DEHDA.Jet));
Aero.dCM_dCL = (CGlocation - Aero.XAC.CompleteAircraft.Cruise);                                                      %% Does the static margin go in here as well?
Derivatives.CMalpha = Aero.dCM_dCL*Aero.CLa.Total;
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%                  ANGLE OF ATTACK RATE DERIVATIVES                     %%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% CLadot - Lift due to change in angle of attack rate
% The method for evaluating the wing CLadot is valid only for triangular
% wings, therefore only the contribution of the tail is going to be taken
% into account.
Derivatives.CLadot = 2*Aero.CLa.Tail.Cruise*Aero.VhV*AircraftData.HTData.DEHDA.Jet*...
                     (HT.Area/Wing.Area)*(Lh/MAC);                    % Roskam eq. 6.3
%% CMadot - Change in pitching moment due to change in angle of attack rate
% The same applies here, only the tail contribution is taken into account.
Derivatives.CMadot = -2*Aero.CLa.Tail.Cruise*Aero.VhV*AircraftData.HTData.DEHDA.Jet*...
                     (HT.Area/Wing.Area)*(Lh/MAC)^2;                  %Roskam eq. 6.5
% Here the term xh/c is defined in the same way as the tail arm, therefore
% we have the square term.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%                        PITCH RATE DERIVATIVES                         %%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% CLq - Lift due to change in pitch rate
Xw = -(CGlocation - Aero.XAC.Wing.Cruise);
CLq_wing_M0 = (0.5 + (2*Xw)/MAC)*Aero.CLa.Wing.M0;
Derivatives.CLq_wing = ((EqWing.AR+2*cosd(EqWing.Sweep(0.25)))/(EqWing.AR*Aero.Beta.Cruise+2*...
           cosd(EqWing.Sweep(0.25))))*CLq_wing_M0;
Derivatives.CLq_Tail = 2*Aero.CLa.Tail.Cruise*Aero.VhV*(HT.Area/...
           Wing.Area)*(Lh/MAC);
Derivatives.CLq = Derivatives.CLq_wing + Derivatives.CLq_Tail;
%% CMq - Change in pitching moment due to change in pitch rate
Kw = FigKw(obj,EqWing);
CMq_wing_M0 = -Kw*Aero.CLa.Wing.Cruise*Aero.Eta*cosd(EqWing.Sweep(0.25))*...                                % Eqn 10.77
             ((EqWing.AR*(2*Xw^2+0.5*Xw)/(EqWing.AR+2*cosd(EqWing.Sweep(0.25)))+...
             (1/24)*(EqWing.AR^3*(tand(EqWing.Sweep(0.25)))^2)/...
             (EqWing.AR+6*cos(EqWing.Sweep(0.25)))+1/8));                                                   % Check this equation
Derivatives.CMq_wing = CMq_wing_M0*(((EqWing.AR^3*(tand(EqWing.Sweep(0.25)))^2)/(EqWing.AR*Aero.Beta.Cruise+6*...       % Eqn 10.76
           cosd(EqWing.Sweep(0.25)))+3/Aero.Beta.Cruise)/((EqWing.AR^3*(tand(EqWing.Sweep(0.25)))^2)/...
          (EqWing.AR+6*cos(EqWing.Sweep(0.25)))+3));
Derivatives.CMq_Tail = -2*Aero.CLa.Tail.Cruise*Aero.VhV*(HT.Area/Wing.Area)*(Lh/MAC)^2;
Derivatives.CMq = Derivatives.CMq_wing  + Derivatives.CMq_Tail;


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%                      ELEVATOR CONTROL DERIVATIVES                     %%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%
%% Compute preliminary data
%
AircraftData.Elevator.Span = AircraftData.e1*HT.Span;
AircraftData.Elevator.MeanChord = AircraftData.e2*HT.MAC;
AircraftData.Elevator.Eta_in = ((HT.Span-AircraftData.Elevator.Span)/2)/ ...
(AircraftData.Elevator.Span/2);
AircraftData.Elevator.Eta_out = 1;



%% CDde - Drag due to elevator deflection
Kb = FigKb(obj,AircraftData,HT);                                        % Fig 8.52
k = FigKFactor(obj,AircraftData,HT) ;                                             % Fig 8.13
cl_delta_theory = FigFlapLiftEffectiveness(obj,WingTcRatios,AircraftData,HT);             % Fig 8.14
cl_delta_fraction = FigLiftCorrection(obj,AircraftData,Aero,HT);                  % Fig 8.15
ARCRE = FigARCRE(obj,HT,AircraftData);                            % Fig 8.53                                                  
alpha_deltae = Kb*(cl_delta_fraction)*cl_delta_theory*k/...                % Eqn 10.94
               Aero.CLa.Tail.Cruise*ARCRE ;        
% Lift due to stabilizer incidence derivative
CL_ih = Aero.VhV*(HT.Area/Wing.Area)*Aero.CLa.Tail.Cruise;               % Eqn 10.91
% Lift coefficient carried by the horizontal stabilizer based on wing area
% Elevator.deflection = 0;
% CL_h = CL_ih*Elevator.Deflection ;                                          % Eqn 8.119
% Drag-due-to-stabilizer-incidence derivative
CD_ih = 2*(Aero.CL.Clean/(pi*HT.AR*0.95))*Aero.CLa.Tail.Cruise*Aero.VhV*(HT.Area/Wing.Area);    % Eqn 10.89

% Drag-due-to-elevator deravitive
Derivatives.CDde = alpha_deltae*CD_ih;                     	               % Eqn 10.93
%% CLde - Lift due to elevator deflection
Derivatives.CLde = alpha_deltae*CL_ih; 
%% Cmde - Pitching moment due to elevator deflection
% pitching moment due to stabilizer incidence derivative
%Derivatives.CMde = -Derivatives.CLde*(Lh/MAC);
Cm_ih = -(Aero.CLa.Tail.Cruise)*Aero.VhV*(HT.Area/Wing.Area)*(Lh/MAC);                           % Eqn10.92
Derivatives.CMde = alpha_deltae*Cm_ih;                       % Eqn10.96
%% CDu - Drag due to speed
F = 2; 
DCDwDM = 0.05;
Derivatives.CDu = F*DCDwDM*Aero.Mach.Cruise;
%% Clu - Lift due to speed
Derivatives.CLu = (0.8^2/(1-0.8^2))*Aero.CL.Clean;
%% Cmu - Pitching moment due to speed -> Change in AC negligible in subsonic
Derivatives.Cmu = 0;

end

