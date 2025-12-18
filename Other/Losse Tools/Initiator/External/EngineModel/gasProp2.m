function x = gasProp2(tref,molFrac)
    
    t       = tref/1000;
    uniR    = 8.314472;

%% Chemical Properties    
    
    %% 1: Nitrogen (N2)
    
        A(1)=	26.09200;
        B(1)=	8.218801;
        C(1)=	-1.976141;
        D(1)=	0.159274;
        E(1)=	0.044434;

        molW(1) = 28.01348;

    %% 2: Oxygen (O2)
    
        A(2)=	29.65900;
        B(2)=	6.137261;
        C(2)=	-1.186521;
        D(2)=	0.095780;
        E(2)=	-0.219663;

        molW(2) = 31.9988;

    %% 3: Argon (AR)

        A(3)=	20.78600;
        B(3)=	2.825911e-7;
        C(3)=	-1.464191e-7;
        D(3)=	1.092131e-8;
        E(3)=	-3.661371e-8;

        molW(3) = 39.948;

    %% 4: Carbon Dioxide  (CO2)

        if tref<=1200
            A(4)=	24.99735;	
            B(4)=	55.18696;	
            C(4)=	-33.69137;	
            D(4)=	7.948387;	
            E(4)=	-0.136638;	
        else
            A(4)=	58.16639;
            B(4)=	2.720074;
            C(4)=	-0.492289;
            D(4)=	0.038844;
            E(4)=	-6.447293;
        end

        molW(4) = 44.0095;
        
    %% 5: Water (H2O)

        if tref<=1700
            A(5)=	30.09200;	
            B(5)=	6.832514;	
            C(5)=	6.793435;	
            D(5)=	-2.534480;	
            E(5)=	0.082139;	
        else
            A(5)=	30.09200;	
            B(5)=	6.832514;	
            C(5)=	6.793435;	
            D(5)=	-2.534480;	
            E(5)=	0.082139;	
        end

        molW(5) = 18.0153;

%% cp of each specie
    
    cp = (A + B.*t + C.*t.^2 + D.*t.^3 + E./(t.^2))./molW;
    
%% molar mass of the gas
    
    molmassGas      = sum(molFrac.*molW);
    
%% gas properties
    
    cpGas           = sum(cp.*molFrac)*1000;
    RG              = uniR./molmassGas*1000;
    gGas            = cpGas/(cpGas-RG);

%%

    x = [cpGas, gGas, RG];
end



