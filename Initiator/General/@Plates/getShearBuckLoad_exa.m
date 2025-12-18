%% Critical shear buckling load function (exact solution)
% In this function the critical shear buckling load of a plate is
% determined with the exact solutions in equation 6.19 and 6.28-6.30 in
% Kassapoglou (2010).

% input
% plate: structure with plate definition
%      .a: plate width in x-/11-direction
%      .b: plate width in y-/22-direction
%      .layup: stacking sequence of the plate
%      .mat: material ply properties of the laminate

% output
% Nxycr: critical shear buckling load

function [Nxycr] = getShearBuckLoad_exa(plate)

% Determine aspect ratio
aob = plate.a/plate.b;

% Possibly adjust plate dimensions and lay-up if the aspect ratio is 
% larger than one
if aob <= 1
    a = plate.a;
    b = plate.b;
    layup = plate.layup;
    ABD = Stringers.CLPTsymmetric(layup,plate.mat);
    D   = ABD(4:6,4:6);
elseif aob > 1
    a = plate.b;
    b = plate.a;
    aob = 1/aob;
    layup = plate.layup-90;
    ABD = Stringers.CLPTsymmetric(layup,plate.mat);
    D   = ABD(4:6,4:6);
end

% Determine Nxycr if 0.5 <= aob <= 1.0
if aob <= 1 && aob >= 0.5
    D1 = D(1,1)+D(2,2)*aob^4+2*(D(1,2)+2*D(3,3))*aob^2;
    D2 = D(1,1)+81*D(2,2)*aob^4+18*(D(1,2)+2*D(3,3))*aob^2;
    D3 = 81*D(1,1)+D(2,2)*aob^4+18*(D(1,2)+2*D(3,3))*aob^2;
    Nxycr1 = (pi^4*b/a^3)/sqrt(14.28/D1^2+40.96/D1/D2+40.96/D1/D3);
% Determine Nxycr for 0 <= aob < 0.5
elseif aob < 0.5
    % Determine Nxycr at aob = 0.5
    D1 = D(1,1)+D(2,2)*0.5^4+2*(D(1,2)+2*D(3,3))*0.5^2;
    D2 = D(1,1)+81*D(2,2)*0.5^4+18*(D(1,2)+2*D(3,3))*0.5^2;
    D3 = 81*D(1,1)+D(2,2)*0.5^4+18*(D(1,2)+2*D(3,3))*0.5^2;
    Nxycr1 = (pi^4*b/a^3)/sqrt(14.28/D1^2+40.96/D1/D2+40.96/D1/D3);
    % Determine Nxycr at aob = 0.0
    options = optimset('Algorithm','trust-region-dogleg','Display','off');
    x = fsolve(@(x) Plates.fun_Nxy(x,D(1,1),D(1,2),D(2,2),D(3,3)),[pi/4;1],options);
    alp = x(1);
    AR = x(2);
    Nxycr2 = abs(pi^2/(2*AR^2*a^2*tan(alp))*...
                 (D(1,1)*(1+6*tan(alp)^2*AR^2+tan(alp)^4*AR^4)+2*...
                 (D(1,2)+2*D(3,3))*(AR^2+AR^4*tan(alp)^2)+D(2,2)*AR^4));
end

% Determine critical shear buckling load
if aob >= 0.5 && aob <= 1.0
    Nxycr = Nxycr1;
elseif aob < 0.5 && aob > 0
    slope = 2*(Nxycr1-Nxycr2);
    trans = Nxycr2;
    Nxycr = slope*aob+trans;
elseif aob == 0
    Nxycr = Nxycr2;
end
    
end