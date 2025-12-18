function x = molarMix(massFrac1,massFrac2,m1,m2)   % molFrac1 & molFrac2 are molar fraction
%% 1: Nitrogen (N2)                              % molar weight g/mol
    molW(1) = 28.01348;  

%% 2: Oxygen (O2)
    molW(2) = 31.9988;

%% 3: Argon (AR)
    molW(3) = 39.948;

%% 4: Carbon Dioxide  (CO2)
    molW(4) = 44.0095;
    
%% Water (H2O)
    molW(5) = 18.0153;

%% Calculation

    
    massWeight1         = m1*massFrac1;
    massWeight2         = m2*massFrac2;
    massWeight3         = massWeight1+massWeight2;
    massFrac3           = massWeight3./sum(massWeight3);
    

    x = massFrac3;

end