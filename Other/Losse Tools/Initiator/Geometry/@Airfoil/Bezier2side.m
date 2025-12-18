function y = Bezier2side(cps,Xin)
% Transform Bezier control points to Y-coordinates of 1 airfoil side.

bPoints = bernsteinMatrix(length(cps)-1,linspace(0,1,501));
C = bPoints*cps;
y = interp1(C(:,1),C(:,2),Xin);

end