function [c_uneq, c_eq] = NonLinConstraints(x,obj,Aero,AircraftData,LQR,CCD)
% This script contains all the main functions that are called during the
% optimization, as well as the definition of the constraints (Xplots and
% Handling Qualities).

% Written by: Dario Cosenza (2016)
%% Obtain aircrafts parts from the Initiator
Tail = obj.Aircraft.findPart('HorizontalTail');
Wing = obj.Aircraft.findPart('MainWing');
%% Renormalization of design variables
% The Tail Area does not come from the Initiator at this stage, but rather
% from the estimation of the first run of HorizontalStabilityEstimation.
% This way the results will be consistent with the first guess of the
% module. 
X(1) = (Tail.Span^2/Tail.Area);
X(2) = x(1)*Tail.Area;
X(3) = Tail.SweepsLE;
X(4) = x(2)*Wing.Position(1);
X(5) = Tail.Tapers;

%% Create the Horizontal Tail planform
HT = HTplanform(X,obj,LQR,CCD);
%% Run the function that computes all the necessary aerodynamic parameters
[Aero] = AeroParam(obj,Aero,AircraftData,HT);
%% Calculation of Aero Stability and Control Derivatives - Roskam Book VI
[Derivatives,Aero] = DerivativesEstimation(obj,Aero,AircraftData,HT);
%% Create the reduced order short period model
[LTI] = FindDynamics(obj,Derivatives,AircraftData,Aero);
%% Determine whether to run the SAS design or not
if LQR || CCD
    %% LQR Design
    [Ac, K] = SASdesign(obj,LTI,x,LQR,CCD);
    [LTI.Wn,LTI.zeta] = damp(Ac);
    %% Run the Routh algorithm with SAS
    [RouthSP, Psp, omega_sp] = RouthAlgorithm(obj,LTI,Ac,Aero,Derivatives,LQR,CCD,AircraftData);
else
    %% Run the Routh Algorithm without SAS
    Ac = LTI.ShortPeriod.A;
    [LTI.Wn,LTI.zeta] = damp(Ac);
    [RouthSP, Psp,omega_sp] = RouthAlgorithm(obj,LTI,Ac,Aero,Derivatives,LQR,CCD,AircraftData);
end

%% Factor needed for the logic constructs
limit = 0.76;
%% Constraints on the Pole placement - Conditions on real part and amplitude of the roots
if LQR || CCD && (AircraftData.DampingRatio >= limit)
    c_uneq_FD =  [-(Psp.p0), -(Psp.p1),...
                 -(Psp.p2), -(RouthSP.Matrices.R_x(1,2)),...
                 -(RouthSP.Matrices.R_x(2,1)), -(RouthSP.Matrices.R_x(2,2)),...
                 -(RouthSP.Matrices.R_x(3,1)),...
                 -(RouthSP.Matrices.R_a(4,1)),...
                 -(RouthSP.Matrices.R_a(5,1)), -(RouthSP.Matrices.R_a(6,1))];
             
elseif LQR || CCD && (AircraftData.DampingRatio < limit) 
    c_uneq_FD =  [-(Psp.p0), -(Psp.p1),...
                 -(Psp.p2), -(RouthSP.Matrices.R_x(1,2)),...
                 -(RouthSP.Matrices.R_x(2,1)), -(RouthSP.Matrices.R_x(2,2)),...
                 -(RouthSP.Matrices.R_x(3,1)),...
                  (AircraftData.DampingRatio/LTI.zeta(1) -1),(omega_sp/LTI.Wn(1) -1)];
                                
elseif ~LQR && ~CCD && (AircraftData.DampingRatio >= limit)
    c_uneq_FD =  [-(Psp.p0), -(Psp.p1),...
                 -(Psp.p2), -(RouthSP.Matrices.R_x(1,2)),...
                 -(RouthSP.Matrices.R_x(2,1)), -(RouthSP.Matrices.R_x(2,2)),...
                 -(RouthSP.Matrices.R_x(3,1)),...
                 -(RouthSP.Matrices.R_a(4,1)),...
                 -(RouthSP.Matrices.R_a(5,1)), -(RouthSP.Matrices.R_a(6,1))];
elseif ~LQR && ~CCD && (AircraftData.DampingRatio < limit)
    c_uneq_FD =  [-(Psp.p0), -(Psp.p1),...
                 -(Psp.p2), -(RouthSP.Matrices.R_x(1,2)),...
                 -(RouthSP.Matrices.R_x(2,1)), -(RouthSP.Matrices.R_x(2,2)),...
                 -(RouthSP.Matrices.R_x(3,1)),...
                  (AircraftData.DampingRatio/LTI.zeta(1) -1),(omega_sp/LTI.Wn(1) -1)];
end

%% Run the script that creates the X-plots - Taken from HorizontalStabilityEstimation
[StickFixedNPSM,~,ControlStall,ControlTakeoffRotation,CGminX,CGmaxX] = CGLimits(obj,Aero,AircraftData,HT,LQR,CCD);
%% Define the constraints on Cg position for current tail size
c_uneq_XPlot = [CGmaxX(1) - StickFixedNPSM, max(ControlStall,ControlTakeoffRotation) - CGminX(1)];
%% Assemble the complete inequality constraints vector - FD+Xplot
if LQR || CCD
   c_uneq = [c_uneq_FD,c_uneq_XPlot];
   c_eq = [];
else
   c_uneq = [c_uneq_FD, c_uneq_XPlot];
   c_eq = [];
end
end

