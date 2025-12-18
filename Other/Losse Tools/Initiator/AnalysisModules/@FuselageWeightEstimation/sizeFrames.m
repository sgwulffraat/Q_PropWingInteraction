function frame = sizeFrames(obj)
% Calculate the thickness of the frames such that the global buckling of
% the fuselage does not occur. The method is adapted from "Weight-strength
% analysis of aircraft structures" by Shanley
Sections = obj.Sections;

% Obtain moment from the load cases

Moment = max(obj.AvgValues(obj.Loadcases.Total.Moment),[],2);
LargestRadius = max([obj.AvgValues(Sections.r1)',obj.AvgValues(Sections.r3)'],[],2);
FuselageHeight = obj.AvgValues(Sections.h1+Sections.h2+Sections.h3)';
FrameSpacing = obj.ModuleInput.FuselageFrameSpacing;
YoungModulus = obj.FrameMaterial.YoungModulus;

% C-frame with web height, a, flange width, b, and thickness, t,
% I = 3/12*t*a^3+1/6*t*a^3
% A = t*(a+2*b)
% Simplified with b = a/3 and t = a/60
% I = 1/240*a^4
% A = 1/36*a^2
% k = I/A^2 = 5.4
k = 5.4;
Cf = 1/16000; % Shanley constant

c1 = Cf*(2*LargestRadius).^2.*Moment;
c2 = FrameSpacing;
EIreq = c1./c2;
Ireq = EIreq./YoungModulus;
FrameArea = sqrt(Ireq/k);

% Only valid for C-frame as described above
FrameHeight = sqrt(FrameArea*36);
FrameThickness = FrameHeight/60;

SmearedFrameThickness = FrameThickness/FrameSpacing;

obj.AdditionalResults.FrameHeight = FrameHeight;
obj.AdditionalResults.FrameThickness = FrameThickness;

frame.Arc1 = SmearedFrameThickness;
frame.Arc2 = SmearedFrameThickness;
frame.Arc3 = SmearedFrameThickness;
end