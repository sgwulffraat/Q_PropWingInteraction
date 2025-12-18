function [x c m3] = flowMix(m1,m2,tt1,tt2,massFrac1,massFrac2)

    m3         =  m1 + m2;
    massFrac3  =  molarMix(massFrac1,massFrac2,m1,m2);   % molar Fraction
    
    gp1        =  getGasProp(tt1,massFrac1);
    
    if   m2 ~= 0
        ap     =  getAirProp(tt2);
    else
        ap     =  [0 0];
    end
    
    cp1        =  gp1(1);
    cp2        =  ap(1);
    cp3        =  (cp1*m1+cp2*m2)/m3;
    
    Q          =  cp1*m1*tt1+cp2*m2*tt2;
    X          =  Q/m3;                  % cp3*tt3
    k          =  1; 
    while k==1
        tt3    =  X/cp3;
        gp2    =  getGasProp(tt3,massFrac3);
        cp31   =  gp2(1);
        error  =  abs(cp31-cp3);
        if  error < 1e-3
            k  =  0;
        else
            cp3 = cp31;
        end
    end
    
    
    x  =  tt3;
    c  =  massFrac3;
    
end