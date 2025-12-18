function Section = getSection(h1,h2,h3,yC,rMargin)
% Produce section, uniquely defined with h1, h2, h3 and yC. 
% All radii are increased by rMargin, default 0.

if nargin==4
    rMargin = 0;
end

%% yB
% Calculate yB using pre-derived equation, obtained with a Matlab 
% solve of equation 2-10 found in Kristian Schmidt thesis, for the
% variable wc (ceiling width), here used as yB (y-coordinate of B).
%
% The equation has the quadratic form (QF) commonly known as:
%   a*x^2 + b*x + c = 0
% with solutions:
%   x = (-b ± sqrt(b^2-4ac)) / 2a

a = yC;
b = h1*h3+h2*h3-yC^2;
c = -h1*yC*(h2+h3);
yB = (-b + sqrt(b^2-4*a*c)) / (2*a);

%% Compute arcs
r1 = (yB^2 + h1^2)/(2*h1);
a1 = asin(yB/r1);

r3 = (yC^2 + h3^2)/(2*h3);
a3 = asin(yC/r3);

beta = atan((yB-yC)/h2);
a2 = pi-a1-a3;
BC = sqrt((yB-yC)^2+h2^2); % distance B to C
r2 = sqrt(BC^2/(1-cos(a2))/2);

r2b = BC/2 / sin(a2/2);
r2c = BC/2 / cos((pi-a2)/2);

%% Centers, unaffected by a margin
Section.r1ycenter = 0;
Section.r2ycenter = yC - r2*sin(a3);
Section.r3ycenter = 0;
Section.r1zcenter = h2 + h1 - r1;
Section.r2zcenter = r2*cos(a3);
Section.r3zcenter = r3 - h3;

%% Add margin
r1 = r1 + rMargin;
r2 = r2 + rMargin;
r3 = r3 + rMargin;
h1 = h1 + rMargin;
h3 = h3 + rMargin;
yB = sin(a1)*r1;
yC = sin(a3)*r3;

%% Complete section
Section.r1 = r1;
Section.r2 = r2;
Section.r3 = r3;
Section.h  = h1+h2+h3;
Section.h1 = h1;
Section.h2 = h2;
Section.h3 = h3;
Section.a1 = a1;
Section.a3 = a3;
Section.a2 = a2;
Section.beta = beta;
Section.w  = yC;
Section.w2 = yB;
Section.area  = (r1^2*a1 + r2^2*a2 + r3^2*a3 - ...
                (Section.r3zcenter-Section.r1zcenter)*Section.r2ycenter)/2;
Section.area1 = r1^2*a1/2 - yB*(r1-h1)/2;
Section.area3 = r3^2*a3/2 - yC*(r3-h3)/2;
Section.area2 = Section.area-Section.area1-Section.area3;
Section.d     = 2*(Section.r2ycenter+r2);

end