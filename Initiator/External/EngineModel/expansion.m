function [x,c,mcv] = expansion(pt1,tt1,mh,stages,P,e_m,e,massFrac,mbReq,massFracAir,Tcooling,turbineNumber,Tb)
%% Variables Declaration
    
    ptv     = zeros(2*stages+1,1);
    ttv     = zeros(2*stages+1,1);
    gv      = zeros(2*stages+1,1);
    cpv     = zeros(2*stages+1,1);
    dtv     = zeros(2*stages+1,1);
    prv     = zeros(2*stages+1,1);
    trv     = zeros(2*stages+1,1);
    

    leakage = 1;
%% Variable Initialization    
    
    gp  = getGasProp(tt1,massFrac);
       
    Rv(1,1)     = gp(3);
    gv(1,1)     = gp(2);
    cpv(1,1)    = gp(1);
  
    
    ptv(1,1)    = pt1;
    ttv(1,1)    = tt1;
    mhv(1,1)    = mh;
       
    
%% Power Requirement (assumption: equal per stage)

    P   = P/stages/e_m;

%% Calculation (temperature and pressure ratio)    
    
    mcv = zeros(length(mbReq),1);

    for k = 1:length(mbReq)
        mcv(k,1)  = mbReq(k,1).*leakage;
    end
        
    for i=1:2*stages
      
      if mod(i,2) == 1 % stator
         
        [x,c]     = flowMix(mhv(i,1),mcv(i,1),ttv(i,1),Tcooling,massFrac,massFracAir);
      
        ttv(i+1,1)= x;
        massFrac  = c;
        mhv(i+1,1)= mhv(i,1)+mcv(i,1);
        ptv(i+1)  = ptv(i,1);
        
        gp  = getGasProp(ttv(i+1,1),massFrac);
        
        cpv(i+1,1) = gp(1);
        gv(i+1,1)  = gp(2);
        Rv(i+1,1)  = gp(3);
        
        ngvmbv     = coolingFlow2(mhv(i,1),ttv(i,1),cpv(i,1),Tcooling,1,turbineNumber,Tb);
        mcv(i,1)   = ngvmbv;
        
      else               % rotor
         
        dT        = P/mhv(i,1)/cpv(i,1);
        tt2       = ttv(i,1)-dT;
        tr        = ttv(i,1)/tt2;
      
        g         = gv(i,1);
        n         = e*((g-1)/g);
        pr        = tr^(1/n);
        ptv(i+1,1)= ptv(i,1)/pr;
      
        [x,c]     = flowMix(mhv(i,1),mcv(i,1),tt2,Tcooling,massFrac,massFracAir);   % main flow mixed with cooling
        ttv(i+1,1)= x;
        massFrac  = c;
        mhv(i+1,1) = mhv(i,1)+ mcv(i,1);
        
        gp        = getGasProp(ttv(i+1,1),massFrac);
        gv(i+1,1) = gp(2);
        cpv(i+1,1)= gp(1);
        Rv(i+1,1) = gp(3);
        
        mbv       = coolingFlow2(mhv(i,1),ttv(i,1),cpv(i,1),Tcooling,0,turbineNumber,Tb);
        mcv(i,1)  = mbv;
        
      end 

    end
    
    
    x   = [ptv,ttv,gv,cpv,dtv,prv,trv,mhv,Rv];
    c   = massFrac;
end