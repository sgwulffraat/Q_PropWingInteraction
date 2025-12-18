%%% Calculates the Inertia of Horizontal Tail by DATCOM Method
function I = HTInertia(~,Part,HTWeight,HTCG,AircraftCG)

% Call some variables
SweepLE = Part.SweepsLE;
RootChord = Part.RootChord;
TipChord = RootChord*Part.Tapers ;
Span = Part.Span;

% Get Ca, Cb, Cc & Ko
A = [RootChord,Span*tand(SweepLE)/2,Span*tand(SweepLE)/2+TipChord] ;
Ca = min(A) ;
Cc = max(A) ;
Cb = median(A) ;
Ko = 0.771 ;                                                                % Assumption DATCOM eqn8.1r

% Get the pitching inertia
rho = HTWeight/(0.5*(-Ca+Cb+Cc));
Wx = (rho/6)*(-Ca^2+Cb^2+Cc*Cb+Cc^2);                                       % DATCOM eqn8.1i
I = (rho/12)*(-Ca^3+Cb^3+Cc^2*Cb+Cc*Cb^2+Cc^3);                             % DATCOM eqn8.1j
Ioy = Ko*(I-(Wx)^2/HTWeight);                                               % DATCOM eqn8.1k

% Digitize DATCOM Figure 8.1.26
CentroidalDistance = HTCG(2) ;
ForK1 = CentroidalDistance/(Span/6*((RootChord+2*TipChord)/(RootChord+TipChord))) ;
Xaxis = [0.765856 0.80899 0.870041 0.938588 1.01563 1.09149 1.1894 1.2482 1.29835 1.3518] ;
Yaxis = [0.452148 0.527307 0.654859 0.791704 0.948246 1.10086 1.29691 1.41272 1.51402 1.62839] ;
DesiredXAxis = 0.7:0.02:1.4 ;
InterpolatedCurve = interp1(Xaxis,Yaxis,DesiredXAxis,'linear','extrap') ;
[~,T] = min(abs(DesiredXAxis-ForK1));
SL = DesiredXAxis(T) ;
row = find(DesiredXAxis==SL) ; 
K1 = InterpolatedCurve(row);

Iox = HTWeight*Span^2*K1/24*(RootChord+3*TipChord)/(RootChord+TipChord) ;
Ioz = Iox+Ioy ;

Inertia = zeros(3,3) ;
Inertia(1,1) = Iox + HTWeight  * ((HTCG(2)-AircraftCG(2))^2 + (HTCG(3)-AircraftCG(3))^2) ;
Inertia(2,2) = Ioy + HTWeight  * ((HTCG(1)-AircraftCG(1))^2 + (HTCG(3)-AircraftCG(3))^2) ;
Inertia(3,3) = Ioz + HTWeight  * ((HTCG(1)-AircraftCG(1))^2 + (HTCG(2)-AircraftCG(2))^2) ;
Inertia(1,3) = HTWeight  * (HTCG(1)-AircraftCG(1)) * (HTCG(3)-AircraftCG(3)) ;
Inertia(3,1) = Inertia(1,3) ;

I = Inertia ;
end