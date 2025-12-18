%% Function to compute gamma terms for critical D-term determination
% In this function the values of the ten gamma terms used in the critical
% D-term determination are computed (see Plates.determineCriticalDterm.m).

% input
% alphas, betas: coefficients of shear buckling equation denominator
% aob: aspect ratio of the plate

% output
% Gam1, Gam2, ..., Gam10: gamma terms

function [Gam1 Gam2 Gam3 Gam4 Gam5 Gam6 Gam7 Gam8 Gam9 Gam10] = ...
                                           getGammaTerms(alphas,betas,aob)

% Set alpha's and beta's for D1^2 term
alp1 = alphas(1);
alp2 = alphas(2);
alp3 = alphas(3);
bet1 = betas(1);
bet2 = betas(2);
bet3 = betas(3);

% Compute Gamma-terms for given alpha's, beta's and AR
Gam1 = alp1*bet1;
Gam2 = alp2*bet2*aob^8;
Gam3 = alp3*bet3*aob^4;
Gam4 = 4*alp3*bet3*aob^4;
Gam5 = (alp1*bet2+alp2*bet1)*aob^4;
Gam6 = (alp1*bet3+alp3*bet1)*aob^2;
Gam7 = 2*(alp1*bet3+alp3*bet1)*aob^2;
Gam8 = (alp2*alp3+alp3*bet2)*aob^6;
Gam9 = 2*(alp2*bet3+alp3*bet2)*aob^6;
Gam10= 4*alp3*bet3*aob^4;

end