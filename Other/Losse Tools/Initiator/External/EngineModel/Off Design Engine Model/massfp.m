% --------------------------------------------------------------------
% function massfp(Tt, f, M, Tt_T, Pt_P, MFP)
% purpose: returns mass flow parameter
% inputs:   Tt (total temperature)
%           f (fuel-air ratio)
%           M (Mach number)
% outputs:  Tt_T (Total temperature ratio)
%           Pt_P (Total pressure ratio)
%           MFP (mass flow parameter)
% 
% written by: Erwin Kok
% --------------------------------------------------------------------

function [Tt_T, Pt_P, MFP] = massfp(Tt, f, M)
global GASDATA

[Tt, ht, Prt, cpt, Rt, gammat, at] = fair(1,f,Tt,0,0);
V = M*at/(1+(gammat-1)/2*M^2);
h = ht-V^2/2;
[T, h, Pr, cp, R, gamma, a] = fair(2,f,0,h,0);
V_n = M*a;

if (V~=0)
    V_error = (V-V_n)/V;
else
    V_error = V-V_n;
end

while(abs(V_error)> 0.001)
    V = V_n;
    h = ht-V^2/2;
    [T, h, Pr, cp, R, gamma, a] = fair(2,f,0,h,0);
    V_n = M*a;

    if (V~=0)
        V_error = (V-V_n)/V;
    else
        V_error = V-V_n;
    end
end

Tt_T = Tt/T;
Pt_P = Prt/Pr;
MFP = (M/Pt_P)*sqrt(gamma/R*Tt_T);

return
    