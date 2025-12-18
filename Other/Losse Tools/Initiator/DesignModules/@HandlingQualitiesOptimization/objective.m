function [J] = objective(x,obj,Aero,AircraftData,CDf0,CDi0,HTWeight0,LQR,CCD)
%% Obtain the reference wing area from the Initiator Aircraft object
Wing = obj.Aircraft.findPart('MainWing');
Tail = obj.Aircraft.findPart('HorizontalTail');
Fuselage = obj.Aircraft.findPart('Fuselage');
%% Renormalize the design variables and obtain the aspect ratio
X(1) = (Tail.Span^2/Tail.Area);
X(2) = x(1)*Tail.Area;
X(3) = Tail.SweepsLE;
X(4) = x(2)*Wing.Position(1);
X(5) = Tail.Tapers;
%% Create the Horizontal Tail planform
HT = HTplanform(X,obj,LQR,CCD);
%% Function that computed the horizontal tail weight using Raymer's method
[Weight] = HTWeight(obj,HT,Fuselage,AircraftData);
%% Drag Estimation - Parasite and Induced
[CDf,CDi] = DragCalc(obj,HT,Aero,AircraftData);
%% Performance Index - contains aerodynamic and weight terms
% The values are scaled so to make them comparable
J(1,1) = CDf/CDf0;
J(2,1) = CDi/CDi0;
J(3,1) = Weight/HTWeight0;

end

