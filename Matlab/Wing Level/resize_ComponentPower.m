% Calculates power share per component for specified shaft power ratio and
% obj. Assumes total shaft power to remain constant with new phi.

function [WP_or, WP] = resize_ComponentPower(obj, phi)
    C = obj.Controller;

    WPs = C.Results.Class1Hybrid.HEPDesign.WPdes.minWS;

    eta = C.Aircraft.PerformanceParameters.Eta; 

    % total power per unit weight
    s12 = 1/WPs.s1 + 1/WPs.s2;

    % recalculate power loading for new shaft power share
    share = phi;

    % component powers per unit weight
    P.s1 = s12*(1-share);
    P.s2 = s12*share;
    P.e2 = P.s2/eta.EM2;
    P.e1 = P.e2/eta.PM;
    P.gb = P.e1/eta.EM1;
    P.gt = (P.gb+P.s1)/eta.GB;
    %P.f = P.gt/eta.GT;

    % new power loading per component
    WP.gt = 1/P.gt;
    %WP.f = 1/P.f;
    WP.EM1 = 1/P.e1 ;
    WP.EM2 = 1/P.e2;
    WP.s1 = 1/P.s1;
    WP.s2 = 1/P.s2;
    WP.gb = 1/P.gb;
    
    WP_or = WPs;

end

