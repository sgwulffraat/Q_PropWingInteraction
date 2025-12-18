% Digitized Roskam Part VI Figure 8.115
% Effect of fuselage segment location on upwash gradient

function [DEDA] = FigFES(~,xi,Cf,i)

if i~=5
    % Get curve and interpolate
    Curve = [1.71739 1.38043 1.28261 1.20652 1.17391 1.13043 1.1087 1.08696 1.06522 1.06522];
    x = xi/Cf ;
    xAxis = 0.2:0.2:2.0 ; 
    DEDA = interp1(xAxis,Curve,x,'linear','extrap') ;
else
    % Get curve and interpolate
    Curve = [3.93478 3.46739 2.59783 2.11957 1.8587 1.79348];
    x = xi/Cf ;
    xAxis = 0:0.2:1.0 ; 
    DEDA = interp1(xAxis,Curve,x,'linear','extrap') ;
end

end