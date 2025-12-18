function [CLcOuterRatio,zs,ys] = getLiftDistribution(obj,MTOM)
% This function designs a target lift distribution for the BWB over the fuselage-wing combination
% It is not fully required or functional and therfore still work in progress
% results from this function could be used as targets for wing design during later optimisations
% MTH Brown (2017)

ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
CLcTotal = MTOM*ATM.Gravity/(ATM.Density*obj.Aircraft.Requirements.CruiseSpeed^2);

referenceSpan = obj.Aircraft.Reference.Span;
Fuselage = obj.Aircraft.findPart('Fuselage');
w = Fuselage.Diameter/2;

DistType = obj.Controller.getSetting('BWBLiftDist');

if strcmpi(DistType,'ElipTri')
        
    syms ai bi
    
    eqn1 = 0 == bi^2*(1-w^2/ai^2)/(referenceSpan/2-w) - bi^2*w/ai^2;
    
    % eqn2 = L == 0.5*(pi/2 - atan(sqrt(bi^2*(1-w^2/ai^2))/w))*ai*bi + ...
    %     span*sqrt(bi^2*(1-w^2/ai^2))/4;
    
    eqn2 = 0 == 0.5*(pi/2 - atan(sqrt(bi^2*(1-w^2/ai^2))/w))*ai*bi + ...
        referenceSpan*sqrt(bi^2*(1-w^2/ai^2))/4 - CLcTotal;
    
    Out = solve([eqn1,eqn2],[ai,bi]);
    
    ao = sym2poly(Out.ai);
    bo = sym2poly(Out.bi);
    
    x = linspace(0,w,20);
    y = sqrt(bo^2*(1-x.^2/ao^2));
    h = sqrt(bo^2*(1-w^2/ao^2));
    
    figure()
    plot(x,y,'g');
    hold on
    plot([w,referenceSpan/2],[h,0],'b');
    axis equal
    
elseif strcmpi(DistType,'Tri')
    
    bo = 4*CLcTotal/referenceSpan;
    h = bo/(referenceSpan/2)*(referenceSpan/2-w);
    
    CLcOuterRatio = 0.5*(referenceSpan/2-w)*h / CLcTotal;
    
    
    
elseif strcmpi(DistType,'Elip')
    a = referenceSpan/2;
    b = 4*CLcTotal/(pi*referenceSpan/2);
    h = sqrt(b^2*(1-w^2/((referenceSpan/2)^2)));
    alpha = atan(h/w);
    A1 = a*b/2*(alpha - atan((b-a)*sin(2*alpha)/(b+a+(b-a)*cos(2*alpha))));
    A2 = 0.5*w*h;
    CLcOuterRatio = (A1-A2) / CLcTotal;
    
    ys = linspace(0,a,50);
    zs = sqrt((1-ys.^2/a^2)*b^2);
    
else
    error('Unknown lift distribution form')
end



end