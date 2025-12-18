% Digitized Roskam Figure 10.12
% Empirical factor for estimating side-force due to sideslip of a single vertical tail

function [Kv] = FigKv(~,VTail,Geometry)

KvCurve = [0.788 0.788 0.788 0.788 0.788 0.830 0.921 1.00 1.00 1.00 1.00 1.00 1.00]; 
% Fuselage geometry
X = Geometry.X ;
Z = Geometry.Z ;

% fuselage depth at quarter chord of vertical tail
VTQCPosition = VTail.Position(1)+VTail.Chords(1)/4;
[~,T] = min(abs(VTQCPosition-X(1,:)));
SL = X(1,T);
row = find(X(1,:)==SL) ;
% FuselageDepth = max(Zfuselage(:,row))-min(Zfuselage(:,row)) ;
FuselageDepth = max(Z(:,row)) ;

x = VTail.Span/FuselageDepth; 
xAxis = 0:0.5:6 ; 
DesiredAxisPoints = 0:0.1:6 ;
DesiredCurvePoints = interp1(xAxis,KvCurve,DesiredAxisPoints) ;

[~,T] = min(abs(x-DesiredAxisPoints));
SL = DesiredAxisPoints(T);
row = find(DesiredAxisPoints==SL) ;

Kv = DesiredCurvePoints(row) ;

end

%% Other way shown in Tilbe's code: the values seem not to correspond to the values that can be deduced from figure 10.12

% fuselage depth at quarter chord of vertical tail
%VTQuarterChordPosition = VerticalTail.Position(1)+VerticalTail.RootChord/4;
%[~,T] = min(abs(VTQuarterChordPosition-X(1,:)));
%SL = X(1,T);
%row = find(X(1,:)==SL) ;
% FuselageDepth = max(Zfuselage(:,row))-min(Zfuselage(:,row)) ;
%FuselageDepth = max(Z(:,row));
% if VerticalTail.Span/FuselageDepth <2
%     kv = 0.75 ;
% elseif VerticalTail.Span/FuselageDepth>2 & VerticalTail.Span/FuselageDepth <3.5
%     kv = (1/6)*(VerticalTail.Span/FuselageDepth)+5/12 ;
% else
%     kv = 1 ;
% end