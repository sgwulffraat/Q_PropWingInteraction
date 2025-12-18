function [x0, w] = getFloorCorners(obj,CenterAirfoil,ContinousAirfoil,CabinHeight,FuselagePart,CornerWidths)
% Produce outer points of the floor planform for the outside-in method.

    FL = FuselagePart.Length;
    NSL = FuselagePart.NoseShapeFactor*FL;
    TSL = FuselagePart.TailShapeFactor*FL;

	% Cut fuselage airfoil at floor (c1) and ceiling (c2) heights
	c1 = sort(polyxpoly(ContinousAirfoil(:,1),ContinousAirfoil(:,2),[0;1e9],[0 0]));
	c2 = sort(polyxpoly(ContinousAirfoil(:,1),ContinousAirfoil(:,2),[0;1e9],CabinHeight*ones(1,2)));
	if length(c1)>2; c1=c1(1:2);end
	if length(c2)>2; c2=c2(1:2);end
    
    % Use limiting dimensions for nose and tail length
	NL = max([min(c1) min(c2) FuselagePart.NoseLength]);    
	CL = min([max(c1) max(c2) FL-FuselagePart.TailLength])-NL;

	% The unique stations of the cabin
	x0Cabin = [NL NSL FL-TSL NL+CL];
    
    % Build floor
    % x0 of the sections have to correspond to the CenterAirfoil
    x0 = CenterAirfoil(CenterAirfoil(:,1)>=NSL & CenterAirfoil(:,1)<=FL-TSL,1);
    w = spline(x0Cabin, CornerWidths./2, x0);

end