% Digitized Roskam Part VI Figure 10.14
% Ratio of vertical tail Aspect Ratio in presence of fuselage to that of isolated tail

function [Ratio_FI] = FigRatioFI(~,imp)

Taperref = [0.6;1.0] ;

    Curve(1,:) = [0.353541	1.16941	1.45949	1.59093	1.63173	1.52748	1.34618	1.20113	1.13314	1.09235	1.07422	1.05156	1.03796	1.03796	1.0289];
    
    Curve(2,:) = [0.00906516	0.979037	1.30538	1.46856	1.50028	1.40963	1.25552	1.14674	1.08329	1.06516	1.04249	1.03343	1.03343	1.02436	1.02436];
    
    if imp.VTail.Tapers <= 0.6
        Curve = Curve(1,:);
    else
        Curve = interp1(Taperref,Curve,imp.VTail.Tapers,'spline','extrap') ;
    end

% fuselage depth at quarter chord of vertical t
Xfuselage = imp.Fuselage.Geometry.X ;
Zfuselage = imp.Fuselage.Geometry.Z ;

VTQuarterChordPosition = imp.VTail.Position(1)+imp.VTail.Chords(1)/4;
[~,T] = min(abs(VTQuarterChordPosition-Xfuselage(1,:)));
SL = Xfuselage(1,T);
row = find(Xfuselage(1,:)==SL) ;
LocalFuselageDepth =  max(Zfuselage(:,row)) ;

% Interpolate figure for given x
x = imp.VTail.Span/LocalFuselageDepth;
xaxis = 0:0.5:7 ;
Ratio_FI = interp1(xaxis,Curve,x,'spline','extrap');
end
