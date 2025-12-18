function mc = coolingFlow2(mg, Tg, cpg, Tc,ngv,turbineNumber,Tb)

    leakage = 1;
    % value of b and s need to be selected

    if turbineNumber == 1

        if ngv == 1
            s   = 1.5;
            b   = 0.03;
        else
            s   = 1.0;
            b   = 0.04;
        end
    
    elseif turbineNumber == 2

        if ngv == 1
            s   = 1.5;
            b   = 0.03;
        else
            s   = 1.0;
            b   = 0.04;
        end
    end
    
    if Tc == 0
        Tc = 800;
    end
    
    ap  = getAirProp(Tc);
    cpc = ap(1);
   
    if Tg ~= Tb 
            Y = ((Tg - Tb)./(Tb-Tc));  % Tc cooling flow temperature
            
            if Y < 0
                Y = 0;
            end

        X  = (Y^s)*(cpg/cpc)*b;    % X=mc/mg=((Tg-Tb)/(Tb-Tc))^s*b*(Cpg/Cpa)
        mc = X*mg/leakage;
    else
        mc = zeros(length(Tg)-1,1);
    end

    mc(mc<=1e-10) = 0;  
end

