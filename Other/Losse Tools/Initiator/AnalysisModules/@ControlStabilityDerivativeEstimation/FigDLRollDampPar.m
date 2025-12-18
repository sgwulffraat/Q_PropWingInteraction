% Digitized Roskam Part VI Figure 10.36
% Drag-due-to-lift roll damping paramter

function [DLRollDampPar] = FigDLRollDampPar(~,WingPart)

% Call the QC sweep from WingPart
Sweep = WingPart.SweepQC;                                             

% Set-up interpolatioon
ReferenceSweepAngle = [0;10;20;30;40;50;60]; 
Curve(1,:) = [-0.0341333 -0.0170963 -0.0141333 -0.0104296 -0.00968889 -0.00820741 -0.00746667 -0.00672593 -0.00672593 -0.00746667] ;
Curve(2,:) = [-0.0393185 -0.0215407 -0.0148741 -0.0119111 -0.0104296 -0.00968889 -0.0104296 -0.00968889 -0.00968889 -0.00894815];
Curve(3,:) = [-0.0504296 -0.0267259 -0.0200593 -0.0148741 -0.0133926 -0.0119111 -0.0119111 -0.0126519 -0.0119111 -0.0119111];    
Curve(4,:) = [-0.0659852 -0.0363556 -0.0267259 -0.0200593 -0.0185778 -0.0163556 -0.0148741 -0.0133926 -0.0119111 -0.0126519];        
Curve(5,:) = [-0.101541 -0.0519111 -0.0356148 -0.0296889 -0.0245037 -0.0230222 -0.0193185 -0.0193185 -0.0170963 -0.0163556];            
Curve(6,:) = [-0.167467 -0.0867259 -0.0615407 -0.0474667 -0.0400593 -0.0356148 -0.0289481 -0.0282074 -0.0252444 -0.023763];
Curve(7,:) = [-0.305985 -0.165985 -0.118578 -0.0904296 -0.0756148 -0.063763 -0.0548741 -0.0482074 -0.043763 -0.0415407];       

% Interpolation for the given sweep angle
Curve = interp1(ReferenceSweepAngle,Curve,Sweep,'linear','extrap');

% Interpolate for aspect ratio
x = WingPart.AR ; 
xAxis = 1:1:10 ; 
DLRollDampPar = interp1(xAxis,Curve,x,'linear','extrap') ;
end