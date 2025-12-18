function [XDAT, YUDAT, YLDAT, PHETE, PHETEP, TC] = createAirfoilDAT(obj, liftingSurface, HingeLines)

Shared = liftingSurface.Sections(1).Shared;
Xup = Shared(:,1);
Yup = Shared(:,2);
Xlo = Shared(:,1);
Ylo = Shared(:,3);

NX = 48; 
beta=linspace(0,pi,NX)';
% Parameters for Digital DATCOM
XDAT=(0.5*(1-cos(beta)));
YUDAT = interp1(Xup,Yup,XDAT,'linear',0);
YLDAT = interp1(Xlo,Ylo,XDAT,'linear',0);

% Calculate PHETE for control surfaces
X_PH = [0.99; 0.9];
Y_U = interp1(Xup,Yup,X_PH,'linear',0);
Y_L = interp1(Xlo,Ylo,X_PH,'linear',0);

PHETE = 0.5*(diff(Y_U-Y_L)/-diff(X_PH)); % Digital Datcom pg 39 tan(phi_TE/2)

% Calculate PHETE for control surfaces
X_PH = [0.99; 0.95];
Y_U = interp1(Xup,Yup,X_PH,'linear',0);
Y_L = interp1(Xlo,Ylo,X_PH,'linear',0);

PHETEP = 0.5*(diff(Y_U-Y_L)/-diff(X_PH)); % Digital Datcom pg 39 tan(phi_TE/2)

% Calculate the thickness of the airfoil at the hingeline for plain flaps
TC = interp1(Shared(:,1),Shared(:,4),HingeLines,'spline');

end
