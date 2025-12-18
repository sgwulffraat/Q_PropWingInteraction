function x = combustion(tt1,tt2,tf,mdota,E,massFracGas,pt1,PR,FuelType)
%% This function calculates the state of the air-gas mixture after the comubstion chamber
% FuelType == 1     Kerosene
% FuelType == 2     Hydrogen (H2)
% FuelType == 3     Methane (CH4)   CH4 + 2O2 + 7.52N2 ----> CO2 + 2H2O + 7.52N2
    


%% Fuel Properties
% Fueltype 1 = 
if FuelType == 1 % Kerosene                         
    Qf              =	42.8E6;         % Lower Heating Value Kerosene [MJ/kg] ?
    Hv              =   38.75E3;
    cpf             =   2039.85;
    cpd             =   cpf;
    molWFuel        =   167.31125/1000; % kg
    tref            =   298.15; %Flash Point Temperature Kerosne [K] ?
elseif FuelType == 2 % H2                 
    Qf              =   120*1e6;        % Lower Heating Value Kerosene [MJ/kg] ?             
    propH2          =   H2Prop(tf); 
    molWFuel        =   2.01588/1000;   
    tref            =   298.15;
    cpf             =   propH2(2);
    cpd             =   14304.59;
    Hv              =   0;
elseif FuelType == 3 % Methane 
    % Qp = Hp - Hr = (Hm,H2O+Hm,CO2) - (Hm,CH4+Hm,O2)              
    Qf              =   50E6;           % Lower Heating Value Kerosene [MJ/kg] ?
    Hv              =   0;
    cpf             =   methane(tf);          
    molWFuel        =   16.0425/1000; 
    tref            =   298.15;
    cpd             =   2224.75;
       
end
    
%% Exit Condition of Combustion Chamber  
gp1        = getGasProp(tt1,massFracGas);
cp1        = gp1(1);
R1         = gp1(3);
massFrac1  = massFracGas;
     
        n  = 1;
        
        while n == 1
            % C12H23 + 17.25O2 + 64.86N2 ----> 12CO2 + 11.5H2O + 64.86N2
            
            gp2        = getGasProp(tt2,massFrac1);
            cp2        = gp2(1);
            gamma2     = gp2(2);
            R2         = gp2(3);  
        

            dt         =   tt2-tt1;                   
            deltaQ     =   cpf*tf-cpd*tref;           
            mdotf      =   mdota*cp2*dt/(Qf+deltaQ-Hv/molWFuel)/E;
            
            gascomp    =   GasComposition(massFracGas,mdota,mdotf,FuelType);
    
            massFrac2  =   gascomp(1:5);
            mCO2       =   gascomp(6);
            mH2O       =   gascomp(7);
        
            m          =   abs(massFrac2-massFrac1)./massFrac2;
        
            if max(m)< 1e-3
                n = 0;
            else
                massFrac1 = massFrac2;
            end
        end
        
        if mdotf < 1e-8
            mdotf     = 0;
        end 
        
   
    pt2        =   pt1*PR;
    
    x          =   [mdotf,cp2,pt2,massFrac2,mCO2,mH2O,R2,gamma2];
    
end