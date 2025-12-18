function [CDf,Swet] = wingDrag(obj,theWing,Transition,CL)
%WINGDRAG

%% Data
Mach = obj.Aircraft.Requirements.CruiseMach;
ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);

% Get wing data
equivalentWing = theWing.equivalentWing(false);
if isfield(equivalentWing, 'Planform')
    Splan = equivalentWing.Planform;
else
    Splan = theWing.planform;
end
Swet = theWing.surfaceArea;

theFuselage = obj.Aircraft.findPart('Fuselage');

if theWing.Symmetric && Geometry.intersect(theFuselage,theWing)
    % Subtract area convered by fuselage
    intersectionPos = theFuselage.Diameter/equivalentWing.Span;
    inboardSection = find(theWing.SectionPositions < intersectionPos,1,'last');
    chords = theWing.getChords;
    intersectionChord = chords(inboardSection) + ...
        (theWing.SectionPositions(inboardSection+1) - intersectionPos)/...
        (theWing.SectionPositions(inboardSection+1) - theWing.SectionPositions(inboardSection)) * ...
        (chords(inboardSection+1) - chords(inboardSection));
    CoveredPlanformArea = theFuselage.Diameter*0.5*(theWing.RootChord+intersectionChord);
    Swet = Swet - 2*CoveredPlanformArea;
    Splan = Splan - CoveredPlanformArea;
    % exposed mean geometric chord
    MGC_exposed = Splan/(theWing.Span-theFuselage.Diameter);
elseif theWing.Symmetric && ~Geometry.intersect(theFuselage,theWing)    %for example for boxwing with rear wing on vtail
    MGC_exposed = Splan/(theWing.Span);
elseif ~theWing.Symmetric
    % This is used for BWB aircraft since the outer wing span and area is only the one side (not symmetric)
    Splan = Splan*2;
    Swet = Swet*2;
    % exposed mean geometric chord
    MGC_exposed = Splan/(2*theWing.Span);
end


% T/C ratio
for i = 1:length(theWing.SectionPositions)
    AF = theWing.Sections(i);
    AFshared = AF.formatAirfoil./AF.Chord;
    [tcRatios(i),idx] = max(AFshared(:,4));
    maxThickness(i) = AFshared(idx,1);
end

% Weighted average of TC ratios
% Should be at the mean geometric chord position, not a weighted average, but that is ignored atm.
tcRatio = sum((tcRatios(1:end-1)+diff(tcRatios)./2).*diff(theWing.SectionPositions))/sum(diff(theWing.SectionPositions));
maxThickness = sum((maxThickness(1:end-1)+diff(maxThickness)./2).*diff(theWing.SectionPositions))/sum(diff(theWing.SectionPositions));

%% Friction drag

% Wing - fuselage interference factor
if ~isempty(theFuselage) && Geometry.intersect(theFuselage,theWing)
    ReFusi = ATM.Density * Mach * ATM.SpeedOfSound * theFuselage.Length / ATM.DynamicViscosity;
    R_wb = interp2(obj.Data.ReynoldsFus, obj.Data.M1, obj.Data.Rwb, ReFusi, Mach);
else
    R_wb = 1;
end

% Lifting surface correction factor
% Sweep should be measured at max t/c
sweepAngle = equivalentWing.Sweep(maxThickness);
if cosd(sweepAngle) < min(obj.Data.cosLambda)
    sweepAngle = acosd(min(obj.Data.cosLambda))-.1; % subtract 1 to stay within interpolation range
end
if cosd(sweepAngle) > max(obj.Data.cosLambda)
    sweepAngle = acosd(max(obj.Data.cosLambda))+.1;
end

R_ls = interp2(obj.Data.cosLambda, obj.Data.M2, obj.Data.Rls, cosd(sweepAngle),Mach);

% Reynolds number of the wing
Re = ATM.Density * Mach * ATM.SpeedOfSound * MGC_exposed / ATM.DynamicViscosity;

% Skin friction coefficient
CF = 0*CL;
ReTr = interp1(Transition(:,1),Transition(:,2:3),CL,'linear','extrap');
for i=1:length(CL)
    CF_upper = skinFriction(equivalentWing.MAC,Re,ReTr(i,1),Mach);
    CF_lower = skinFriction(equivalentWing.MAC,Re,ReTr(i,2),Mach);
    CF(i) = (CF_upper+CF_lower)/2;
end

% Thickness ratio factor 
L = 0.6/maxThickness; % Raymer (page 283)

% Calculation of total friction drag coefficient of the wing
CDf = R_wb * R_ls * CF * (1 + L*tcRatio + 100* tcRatio^4) * Swet / obj.Aircraft.Reference.Area;

obj.Results.yWing = equivalentWing.MACLEPosition(2)+equivalentWing.ApexPosition(2);
obj.Results.CFw=CF(1);
obj.Results.cw = equivalentWing.MAC;




end

