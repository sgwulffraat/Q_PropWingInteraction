function x = bleedport(mbReq,comp)
    
    numZeros       =  sum(mbReq == 0);                              % count the rows with value of zero
    q              =  length(mbReq)-numZeros(1)+1;
    x              =  length(mbReq):-1:q;                           % calculate which row the cooling mass is zero
    mbReq(x,:)     =  [];                                           % empty rows with value of zero
    
    pcomp          =  comp(:,1);                                    % hpc pressure at each stage
    
    bleedportTur   =  zeros(1,length(mbReq));                
    
    sizeofVector   =  size(mbReq);
    
    for m = 1:sizeofVector(1)                                       % pressure of cooling flow from hpc is higher than corresponding turbine stages
        found  =  0;
        for l = 1:length(pcomp)
           if mbReq(m,2) < pcomp(l) && found == 0
               bleedportTur(m) = l;
               found           = 1;
           end
        end
    end
    
    x  =  bleedportTur;
end