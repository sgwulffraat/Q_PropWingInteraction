function mu = Figure1_ESDUF020107(bf_b, taper)
% CALCULCATE THE FACTOR MU FOR CONTROL AT SPAN POSITIONS bf_b

% see also ESDU Item "Flaps 02.01.07"
% bf_b is a vector containing the 2 fractions with start and end of
% elevator (going ouboard)

% information from figure 1
bflap_b = 0:0.1:1;
Tapers = 0:0.25:1;
mu_0 = [0 0.19 0.36 0.51 0.64 0.75 0.84 0.905 0.96 0.99 1];
mu_025 = [0 0.155 0.295 0.425 0.54 0.65 0.745 0.83 0.895 0.95 1];
mu_050 = [0 0.13 0.25 0.37 0.48 0.58 0.68 0.77 0.85 0.93 1];
mu_075 = [0 0.115 0.225 0.33 0.435 0.535 0.635 0.73 0.825 0.91 1];
mu_1 = 0:0.1:1;
mu_n = [mu_0; mu_025; mu_050; mu_075; mu_1];

mu = zeros(1,length(bf_b));
% interpolate to obtain the values belonging to the two section points
% (start and end)
mu(1) = interp2(bflap_b,Tapers,mu_n,bf_b(1),taper,'cubic');
mu(2) = interp2(bflap_b,Tapers,mu_n,bf_b(2),taper,'cubic');

mu = diff(mu); % as elevator is going outboard, diff can be used, otherwise, should use -diff

end