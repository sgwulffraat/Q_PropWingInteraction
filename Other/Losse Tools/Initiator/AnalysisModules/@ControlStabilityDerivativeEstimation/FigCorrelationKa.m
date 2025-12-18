% Digitized Roskam Figure 10.48 
% Correlation constant for yawing moment due to aileron deflection

function [Ka] = FigCorrelationKa(~,imp)

Taper = imp.EqWing.Tapers;
AR = imp.EqWing.AR;
xin = imp.Aileron.Eta_in ;
xout = imp.Aileron.Eta_out ;

ReferenceTaperRatio = [1.0;0.75;0.5;0.25] ;
ReferenceAspectRatio = [3;4;6;8];

% Taper ratio 1
KaCurve1(1,:) = [-0.358499 -0.358499 -0.359382 -0.358499 -0.361148 -0.359382];
KaCurve1(2,:) = [-0.25872 -0.264901 -0.278146 -0.29404 -0.315232 -0.326711];
KaCurve1(3,:) = [-0.181898 -0.188962 -0.199558 -0.218985 -0.249007 -0.269316] ;
KaCurve1(4,:) = [-0.143929 -0.148344 -0.158057 -0.175717 -0.202208 -0.2234] ;

KaCurveInterpolatedForAR(1,:) = interp1(ReferenceAspectRatio,KaCurve1,AR,'linear','extrap');

% Taper ratio 0.75
KaCurve2(1,:) = [-0.325499 -0.323725 -0.329933 -0.341463 -0.385809 -0.398226];
KaCurve2(2,:) = [-0.258093 -0.25898 -0.262528 -0.280266 -0.307761 -0.324612] ;
KaCurve2(3,:) = [-0.179157 -0.179157 -0.184479 -0.19867 -0.225277 -0.240355];
KaCurve2(4,:) = [-0.136585 -0.137472 -0.14102 -0.158758 -0.181818 -0.19867] ;

KaCurveInterpolatedForAR(2,:) = interp1(ReferenceAspectRatio,KaCurve2,AR,'linear','extrap');

% Taper ratio 0.5
KaCurve3(1,:) = [-0.337029 -0.335255 -0.335255 -0.33969 -0.35388 -0.364523] ;
KaCurve3(2,:) = [-0.24745 -0.24745 -0.250998 -0.256319 -0.269623 -0.279379];
KaCurve3(3,:) = [-0.168514 -0.169401 -0.173836 -0.181818 -0.202217 -0.220843];
KaCurve3(4,:) = [-0.12949 -0.128603 -0.131264 -0.135698 -0.156984 -0.173836];

KaCurveInterpolatedForAR(3,:) = interp1(ReferenceAspectRatio,KaCurve3,AR,'linear','extrap');

% Taper ratio 0.25   
KaCurve4(1,:) = [-0.2837 -0.275771 -0.27489 -0.279295 -0.299559 -0.315419];
KaCurve4(2,:) = [-0.23348 -0.222026 -0.21674 -0.220264 -0.225551 -0.231718] ;
KaCurve4(3,:) = [-0.159471 -0.152423 -0.143612 -0.144493 -0.162115 -0.17533] ;
KaCurve4(4,:) = [-0.119824 -0.113656 -0.109251 -0.104846 -0.125991 -0.142731];

KaCurveInterpolatedForAR(4,:) = interp1(ReferenceAspectRatio,KaCurve4,AR,'linear','extrap');

% Interpolate for given taper
KaCurve = interp1(ReferenceTaperRatio,KaCurveInterpolatedForAR,Taper,'linear','extrap');

% Interpolate for given spanwise position
xAxis = [0 0.2 0.4 0.6 0.8 0.9] ; 
KaInboard = interp1(xAxis,KaCurve,xin,'linear','extrap') ;
KaOutboard = interp1(xAxis,KaCurve,xout,'linear','extrap') ;

% Get result
Ka = KaOutboard-KaInboard ;
end