function x = unchoked(pr,tt1,E_n,molFrac)

    gp1   =  getGasProp(tt1,molFrac);
    g1    =  gp1(2);
    cp1   =  gp1(1);
    R1    =  gp1(3);
    
    dt   =  E_n*tt1*(1-(1/pr)^((g1-1)/g1));
    C    =  (2*cp1*dt)^0.5;
    tt2  =  tt1-dt;
    gp2  =  getGasProp(tt2,molFrac);
    cp2  =  gp2(1);
    g2   =  gp2(2);
    R2   =  gp2(3);
    
    x    =  [C,cp1,tt2,R1,g2];
end