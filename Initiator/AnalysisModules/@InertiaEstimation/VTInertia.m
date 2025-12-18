%%% Calculates the Inertia of Vertical Tail by DATCOM Method
function I = VTInertia(~,VTail,VTWeight,VTCG,AircraftCG)

% Call variables
SweepLE = VTail.SweepsLE;
Cr = VTail.RootChord;
Ct = Cr*VTail.Tapers ;
Span = VTail.Span;

% Find Ca, Cb & Cc
A = [Cr,Span*tand(SweepLE),Span*tand(SweepLE)+Ct] ;
Ca = min(A) ;
Cc = max(A) ;
Cb = median(A) ;
Ko = 0.771 ;                                                                % Assumption DATCOM 8.1

% Pitching inertia
rho = VTWeight/(0.5*(-Ca+Cb+Cc));                                           
Wx = (rho/6)*(-Ca^2+Cb^2+Cc*Cb+Cc^2);                                       % DATCOM eqn8.1i
I = (rho/12)*(-Ca^3+Cb^3+Cc^2*Cb+Cc*Cb^2+Cc^3) ;                            % DATCOM eqn8.1j
Ioz = Ko*(I-(Wx)^2/VTWeight) ;                                              % DATCOM eqn8.1k

% Digitized vertical stabilizer rolling factor graph (DATCOM Fig.8.1.27)
CentroidalDistance = VTCG(3) ; 
ForK1 = CentroidalDistance/(Span/3*((Cr+2*Ct)/(Cr+Ct))) ;
Xaxis = [0.534436 0.571227 0.615594 0.679439 0.743283 0.811456 0.848248 0.902353 0.95213 1.00299];
Yaxis = [0.120154 0.201278 0.299709 0.447896 0.592839 0.755087 0.840538 0.972501 1.09581 1.20722];
DesiredXAxis = 0.5:0.02:1.0 ;
InterpolatedCurve = interp1(Xaxis,Yaxis,DesiredXAxis) ;
[~,T] = min(abs(DesiredXAxis-ForK1));
SL = DesiredXAxis(T) ;
row = find(DesiredXAxis==SL) ; 
K1 = InterpolatedCurve(row);

Iox = VTWeight*Span^2*K1/18*(1+(2*Cr*Ct)/(Cr+Ct)^2) ;
Ioy = Iox+Ioz ;

Inertia = zeros(3,3) ;
Inertia(1,1) = Iox + VTWeight  * ((VTCG(2)-AircraftCG(2))^2 + (VTCG(3)-AircraftCG(3))^2) ;
Inertia(2,2) = Ioy + VTWeight  * ((VTCG(1)-AircraftCG(1))^2 + (VTCG(3)-AircraftCG(3))^2) ;
Inertia(3,3) = Ioz + VTWeight  * ((VTCG(1)-AircraftCG(1))^2 + (VTCG(2)-AircraftCG(2))^2) ;
Inertia(1,3) = VTWeight  * (VTCG(1)-AircraftCG(1)) * (VTCG(3)-AircraftCG(3)) ;
Inertia(3,1) = Inertia(1,3) ;

I = Inertia ;
end