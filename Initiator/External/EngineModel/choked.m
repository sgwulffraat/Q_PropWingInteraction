function x = choked(pt7,tt7,prc,m,massFrac)

    ap1  = getGasProp(tt7,massFrac);
        cp1  = ap1(1);  % C_p value gas
        g1   = ap1(2);  % gamma gas
        R1   = ap1(3);  % Gas constant (R)
    tc   = tt7*(2/(g1+1));
    pc   = (1/prc)*pt7;

    rho  = pc*10^5/R1/tc;
    
    C   = sqrt(g1*R1*tc);
    A   = m/rho/C;
    ap2 = getGasProp(tc,massFrac);
    g2  = ap2(2);
    x   = [C,A,pc,tc,rho,g2,R1,cp1];
end