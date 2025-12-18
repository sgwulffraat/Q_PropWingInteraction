%% Determine of critical D-term for shear buckling optimization
% In this function the derivative of shear buckling equation is used to
% determine which of the four terms is most critical for shear buckling so
% that it is known which term should be increased.

% input
% plate.ABD: ABD matrix of the laminate
% plate.aob: aspect ratio of the plate

% output
% Dsens: string giving the critical D-term (D11, D22, D12 or D66)
% normSlopes: normalized slopes of every D-term

function [Dsens normSlopes] = determineCriticalDterm(plate)

% Get D-terms from the plate that is defined
D11 = plate.ABD(4,4);
D22 = plate.ABD(5,5);
D12 = plate.ABD(4,5);
D66 = plate.ABD(6,6);

% Get aspect ratio of the plate
aob = plate.aob;

% Set alpha- and beta-terms for D1^2 and get Gamma-terms
alphas = [1 1 2];
betas = [1 1 2];
[Gam1 Gam2 Gam3 Gam4 Gam5 Gam6 Gam7 Gam8 Gam9 Gam10] = ...
                                        Plates.getGammaTerms(alphas, betas, aob);

% Compute coefficients for D1^2 derivative
% w.r.t. D11
c1 = Gam1;
c2 = Gam5*D22 + Gam6*D12 + Gam7*D66;
c3 = Gam2*D22^2 + Gam3*D12^2 + Gam4*D66^2 + Gam8*D22*D12 + Gam9*D22*D66 ...
                                                           + Gam10*D12*D66;
% w.r.t. D22
d1 = Gam2;
d2 = Gam5*D11 + Gam8*D12 + Gam9*D66;
d3 = Gam1*D11^2 + Gam3*D12^2 + Gam4*D66^2 + Gam6*D11*D12 + Gam7*D11*D66 ...
                                                           + Gam10*D12*D66;
% w.r.t. D12
e1 = Gam3;
e2 = Gam6*D11 + Gam8*D22 + Gam10*D66;
e3 = Gam1*D11^2 + Gam2*D22^2 + Gam4*D66^2 + Gam5*D11*D22 + Gam7*D11*D66 ...
                                                            + Gam9*D22*D66;
% w.r.t. D66
f1 = Gam4;
f2 = Gam7*D11 + Gam9*D22 + Gam10*D12;
f3 = Gam1*D11^2 + Gam2*D22^2 + Gam3*D12^2 + Gam5*D11*D22 + Gam6*D11*D12 ...
                                                            + Gam8*D22*D12;

% Set alpha- and beta-terms for D1*D2 and get Gamma-terms
alphas = [1 1 2];
betas = [1 81 18];
[Gam1 Gam2 Gam3 Gam4 Gam5 Gam6 Gam7 Gam8 Gam9 Gam10] = ...
                                        Plates.getGammaTerms(alphas, betas, aob);

% Compute coefficients for D1*D2 derivative
% w.r.t. D11
g1 = Gam1;
g2 = Gam5*D22 + Gam6*D12 + Gam7*D66;
g3 = Gam2*D22^2 + Gam3*D12^2 + Gam4*D66^2 + Gam8*D22*D12 + Gam9*D22*D66 ...
                                                           + Gam10*D12*D66;                                                       
% w.r.t. D22
h1 = Gam2;
h2 = Gam5*D11 + Gam8*D12 + Gam9*D66;
h3 = Gam1*D11^2 + Gam3*D12^2 + Gam4*D66^2 + Gam6*D11*D12 + Gam7*D11*D66 ...
                                                           + Gam10*D12*D66;
% w.r.t. D12
i1 = Gam3;
i2 = Gam6*D11 + Gam8*D22 + Gam10*D66;
i3 = Gam1*D11^2 + Gam2*D22^2 + Gam4*D66^2 + Gam5*D11*D22 + Gam7*D11*D66 ...
                                                            + Gam9*D22*D66;
% w.r.t. D66
j1 = Gam4;
j2 = Gam7*D11 + Gam9*D22 + Gam10*D12;
j3 = Gam1*D11^2 + Gam2*D22^2 + Gam3*D12^2 + Gam5*D11*D22 + Gam6*D11*D12 ...
                                                            + Gam8*D22*D12;
                                                        
% Set alpha- and beta-terms for D1*D3 and get Gamma-terms
alphas = [1 1 2];
betas = [81 1 18];
[Gam1 Gam2 Gam3 Gam4 Gam5 Gam6 Gam7 Gam8 Gam9 Gam10] = ...
                                        Plates.getGammaTerms(alphas, betas, aob);

% Compute coefficients for D1*D3 derivative
% w.r.t. D11
k1 = Gam1;
k2 = Gam5*D22 + Gam6*D12 + Gam7*D66;
k3 = Gam2*D22^2 + Gam3*D12^2 + Gam4*D66^2 + Gam8*D22*D12 + Gam9*D22*D66 ...
                                                           + Gam10*D12*D66;
% w.r.t. D22
l1 = Gam2;
l2 = Gam5*D11 + Gam8*D12 + Gam9*D66;
l3 = Gam1*D11^2 + Gam3*D12^2 + Gam4*D66^2 + Gam6*D11*D12 + Gam7*D11*D66 ...
                                                           + Gam10*D12*D66;
% w.r.t. D12
m1 = Gam3;
m2 = Gam6*D11 + Gam8*D22 + Gam10*D66;
m3 = Gam1*D11^2 + Gam2*D22^2 + Gam4*D66^2 + Gam5*D11*D22 + Gam7*D11*D66 ...
                                                            + Gam9*D22*D66;
% w.r.t. D66
n1 = Gam4;
n2 = Gam7*D11 + Gam9*D22 + Gam10*D12;
n3 = Gam1*D11^2 + Gam2*D22^2 + Gam3*D12^2 + Gam5*D11*D22 + Gam6*D11*D12 ...
                                                            + Gam8*D22*D12;                                                        

% Compute the slopes of the D buckling term
slopeD11 = -14.28*(2*c1*D11+c2)/(c1*D11^2+c2*D11+c3)^2 ...
           -40.96*(2*g1*D11+g2)/(g1*D11^2+g2*D11+g3)^2 ...
           -40.96*(2*k1*D11+k2)/(k1*D11^2+k2*D11+k3)^2;
slopeD22 = -14.28*(2*d1*D22+d2)/(d1*D22^2+d2*D22+d3)^2 ...
           -40.96*(2*h1*D22+h2)/(h1*D22^2+h2*D22+h3)^2 ...
           -40.96*(2*l1*D22+l2)/(l1*D22^2+l2*D22+l3)^2;
slopeD12 = -14.28*(2*e1*D12+e2)/(e1*D12^2+e2*D12+e3)^2 ...
           -40.96*(2*i1*D12+i2)/(i1*D12^2+i2*D12+i3)^2 ...
           -40.96*(2*m1*D12+m2)/(m1*D12^2+m2*D12+m3)^2;
slopeD66 = -14.28*(2*f1*D66+f2)/(f1*D66^2+f2*D66+f3)^2 ...
           -40.96*(2*j1*D66+j2)/(j1*D66^2+j2*D66+j3)^2 ...
           -40.96*(2*n1*D66+n2)/(n1*D66^2+n2*D66+n3)^2;
       
% Normalize the slope values w.r.t. the minimum value
minSlope = min([slopeD11 slopeD22 slopeD12 slopeD66]);

normSlopeD11 = slopeD11/minSlope;
normSlopeD22 = slopeD22/minSlope;
normSlopeD12 = slopeD12/minSlope;
normSlopeD66 = slopeD66/minSlope;

% Now the maximum slope is the critical one
[~,ind] = max([normSlopeD11 normSlopeD22 normSlopeD12 normSlopeD66]);

% Set output to give the critical slope
if ind == 1
    Dsens = 'D11';
elseif ind == 2
    Dsens = 'D22';
elseif ind == 3
    Dsens = 'D12';
else
    Dsens = 'D66';
end

normSlopes = [normSlopeD11 normSlopeD22 normSlopeD12 normSlopeD66];

end