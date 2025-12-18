% Digitized Roskam Figure 10.8
% Wing fuselage interference factor

function [Ki] = FigKi(~,imp)
% the z distance of the wing to fuselage centerline (Fig 10.9)
zw = imp.zw ; 

% maximum body height at wing-body intersection
df = imp.Fuselage.Diameter;

x = zw/(df/2) ;

if  x >= 0 % Low wing 
    Curve = [1 1.05 1.1 1.15 1.2 1.25 1.3 1.35 1.4 1.45 1.5];

elseif x < 0 % High wing
    Curve = [1.00478 1.08436 1.17032 1.24991 1.34064 1.42818 1.50618 1.60009 1.68287 1.76404 1.84522];

end

x = abs(x) ; 
xAxis = 0:0.1:1 ;
Ki = interp1(xAxis,Curve,x,'linear','extrap') ;
end