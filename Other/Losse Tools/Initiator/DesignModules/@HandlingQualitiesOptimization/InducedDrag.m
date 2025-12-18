function [CDi,CLht] = InducedDrag(Aero,Lh,CGlocation,obj,MAC,HT,AircraftData)
%% Lift coefficient required to trim the aircraft in cruise condition.
Wing = obj.Aircraft.findPart('MainWing');
%% Compute the CL in cruise
W = AircraftData.WeightResults.HarmonicMission.MTOM;
V0 = Aero.SpeedOfSound.Cruise*Aero.Mach.Cruise;
CL_cruise = (W*9.81)/(0.5*Aero.Density.Cruise*V0^2*Wing.Area);             % Lift coefficient in cruise
%% The equation represents a moment equilibrium around the aerodynamic center
% Torenbeek Equation E-44
% The Cmac comes from DATCOM in the horizontal stability estimation module.
% Sometimes it might be slightly inaccurate, so it needs to be checked.
CLht = (MAC/Lh)*(1/Aero.VhV)*(Wing.Area/HT.Area)*(Aero.CMac.WingFuselage.Cruise + (CL_cruise*...
        (CGlocation - Aero.XAC.WingFuselage.Cruise)));
%% The Oswald factor was found in open literature for the Airbus A320-200 and hardcoded.
% It would have to be recomputed for different aircrafts, or digitize the
% figure in Roskam "Methods for estimating aerodynamic derivatives" such
% that the calculation becomes automatic
K = 1/(pi*HT.AR*0.9803);
CDi = K*CLht^2;

end

