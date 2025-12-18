function x = bleedportsec(pt1,comp)
    
    found = 0;
    pcomp  = comp(:,1);
    for l = 1:length(pcomp)
        if pt1 < pcomp(l) && found == 0
            bleedportTur   = l;
            found          = 1;
        end
    end

    x  =  bleedportTur;
end