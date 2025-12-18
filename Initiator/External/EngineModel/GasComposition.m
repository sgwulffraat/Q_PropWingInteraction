function x  = GasComposition(massFracAir,mdot,mf,FuelType)
%% 1: Nitrogen (N2)
    molW(1) = 28.01348;

%% 2: Oxygen (O2)
    molW(2) = 31.9988;

%% 3: Argon (AR)
    molW(3) = 39.948;

%% 4: Carbon Dioxide  (CO2)
    molW(4) = 44.0095;
    
%% 5: Water (H2O)
    molW(5) = 18.0153;

%% molFrac and CO2 Calculation
     
    if FuelType == 1     
    % C12H23 + yO2 ---> 12CO2 + 11.5H2O + (y-11.5/2-12)O2
        molWFuel        = 167.31125;
        massFlowFuel    = mf;
        molFuel         = massFlowFuel*1000/molWFuel;
        molAir          = mdot*1000/28;
        molCO2          = 12*molFuel;
        molH2O          = 11.5*molFuel;
        molO2           = (11.5/2+12)*molFuel;
        
    elseif FuelType == 2
    % H2 + yO2  ---> H2O + (y-1/2)O2
        molWFuel        = 2.01588;
        massFlowFuel    = mf;
        molFuel         = massFlowFuel*1000/molWFuel;
        molAir          = mdot*1000/28;
        molCO2          = 0*molFuel;
        molH2O          = 1*molFuel;
        molO2           = 0.5*molFuel;
        
    elseif FuelType == 3
    % CH4 + yO2 ---> CO2 + 2H2O + (y-2)O2
        molWFuel        = 16.0425;
        massFlowFuel    = mf;
        molFuel         = massFlowFuel*1000/molWFuel;
        molAir          = mdot*1000/28;
        molCO2          = 1*molFuel;
        molH2O          = 2*molFuel;
        molO2           = 2*molFuel;
        
    end
    
%     moleGas         =  mdot.*massFracAir + [0 -molO2 0 molCO2 molH2O];
%     moleFracGas     =  moleGas./sum(moleGas);
    mCO2        =  molCO2*molW(4)*0.001;
    mH2O        =  molH2O*molW(5)*0.001;
    mO2         =  molO2*molW(2)*0.001;
    massAir     =  massFracAir.*mdot;
    massGas     =  massAir+[0 -mO2 0 mCO2 mH2O];
    massFracGas =  massGas./sum(massGas);

    x = [massFracGas mCO2 mH2O];
end