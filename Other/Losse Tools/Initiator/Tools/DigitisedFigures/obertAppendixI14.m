function [DeltaCybetaFL,DeltaCnbetaFL] = obertAppendixI14(rudderAngle,flapAngle)
% Prediction of the effect of flap deflection on tail-off side force and
% yawing moment due to sideslip.
% From Obert: Static Directional Stability and Control of Transport Aircraft
% Appendix I-14

load('DeltaCyb_Flaps.mat');

Drudder = interp1(DeltaCyb.rudderAngle,DeltaCyb.value,rudderAngle,'linear','extrap');
DeltaCybetaFL = interp1(DeltaCyb.flapAngle,Drudder,flapAngle,'linear','extrap');

load('DeltaCnb_Flaps.mat');

Drudder = interp1(DeltaCnb.rudderAngle,DeltaCnb.value,rudderAngle,'linear','extrap');
DeltaCnbetaFL = interp1(DeltaCnb.flapAngle,Drudder,flapAngle,'linear','extrap');

end