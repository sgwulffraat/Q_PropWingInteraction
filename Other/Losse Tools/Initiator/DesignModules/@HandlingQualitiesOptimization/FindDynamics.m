function [LTI] = FindDynamics(obj,Derivatives,AircraftData,Aero)

% Creation of the reduced order short period model and calculation of the
% incidence lag constant. The output is then fed to the modified
% Routh-Hurwitz criterion for the analysis of the roots. All the
% calculations are based on the TU Delft Flight Dynamics reader.

%% Find the wing
Wing = obj.Aircraft.findPart('MainWing');
%% Obtain Wing MAC
[MAC, ~] = Wing.meanAeroChord;
c = MAC;
%% Flight Conditions
% Cruise speed
V0 = Aero.SpeedOfSound.Cruise*Aero.Mach.Cruise;
% MTOM 
W = AircraftData.WeightResults.HarmonicMission.MTOM;
% Inertia about the y-axis
Iyy = AircraftData.Inertia.Iyy;
%% Obtain adimensional Mass and Inertia for the analysis
muc = W/(Aero.Density.Cruise*Wing.Area*MAC);
Ky = Iyy/(W*MAC^2);
%% Convert the stability derivative to stability frame
% Stability derivatives
CZa = - Derivatives.CLalpha - Aero.CD0.Wing;
Cma = Derivatives.CMalpha;
CZq = - Derivatives.CLq;
Cmq = Derivatives.CMq;
CZadot = - Derivatives.CLadot;
Cmadot = Derivatives.CMadot;
CZu = - Derivatives.CLu;
CMu = Derivatives.Cmu;
CXa = - Derivatives.CDalpha;
CXu = - Derivatives.CDu;
% Steady state coefficients
CZ0 = -(W*9.81)/(0.5*Aero.Density.Cruise*V0^2*Wing.Area);
CX0 = 0;
% Control derivatives
CXde = -Derivatives.CDde;
CZde = - Derivatives.CLde;
Cmde = Derivatives.CMde;


% Short period reduced order model - TU Delft Flight Dynamics reader
T = [(CZadot - 2*muc)*(c/V0),  0;
      Cmadot*(c/V0),        -2*muc*Ky*(c/V0)];
Q = [- CZa,  - (CZq + 2*muc);
     - Cma,  - Cmq];
S = [-CZde;
     -Cmde];


%% State-space matrices 

LTI.ShortPeriod.A = T\Q;
LTI.ShortPeriod.B = T\S;
LTI.ShortPeriod.C1 = [1,  0;
                      0, (V0/c)];
LTI.ShortPeriod.C = eye(2);
LTI.ShortPeriod.D = zeros(2,1);
LTI.c = c;
LTI.V0 = V0;

%% Create Full System and Extract the Pitch Transfer function - TU Delft Flight Dynamics reader

P = [-2*muc*(c/V0), 0                      , 0     , 0 ;
           0      , (CZadot - 2*muc)*(c/V0), 0     , 0 ;
           0      , 0                      ,-(c/V0), 0 ;
           0      , Cmadot*(c/V0)          , 0     , -2*muc*Ky*(c/V0)];

Y = [-CXu         , - CXa                  , -CZ0  ,0;
     -CZu         , - CZa                  ,  CX0  , -(CZq + 2*muc);
     0            ,   0                    ,  0    , -1            ;
     -CMu         , -Cma                   ,  0    , -Cmq          ];

 R = [ - CXde;
       - CZde;
          0  ;
       - Cmde];
LTI.FullSystem.A = P\Y;
LTI.FullSystem.B = P\R;
LTI.FullSystem.C = eye(4);
LTI.FullSystem.D = zeros(4,1);
%% Create State Space System
LTI.FullSys = ss(LTI.FullSystem.A,LTI.FullSystem.B,LTI.FullSystem.C,LTI.FullSystem.D);
%% Calculation of Incidence lag constant, required for the CAP
LTI.Longitudinal.TransferFunction = tf(LTI.FullSys);
LTI.Longitudinal.PitchTransferFunction = LTI.Longitudinal.TransferFunction(3);
[num , den]= tfdata(LTI.Longitudinal.PitchTransferFunction);
num=num{1,1};
n1=num(3);n2=num(4);n3=num(5);
tt11=((n2/n3)-sqrt(((n2/n3)*(n2/n3))-(4*n1/n3)))/2;
tt12=((n2/n3)+sqrt(((n2/n3)*(n2/n3))-(4*n1/n3)))/2;
tt21=n1/(n3*tt11);
tt22=n1/(n3*tt12);
tt1=[tt11 tt12];
tt2=[tt21 tt22];
[LTI.Longitudinal.Ttheta1, i] = max(abs(tt1));
LTI.Longitudinal.Ttheta2 = tt2(i);

end

