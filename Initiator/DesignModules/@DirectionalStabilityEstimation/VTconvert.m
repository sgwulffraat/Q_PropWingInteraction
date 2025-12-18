function [Tail,Inputs] = VTconvert(obj,X,Inputs,I2O)
% Convert the vertical tail between Initiator and Obert definitions.
% Initiator: Trailing edge of root on camber line of fuselage.
% Obert: Mid-chord line on camber line of fuselage.
% 
% Inputs:
% X: Real [Span, Aspect Ratio, SweepsLE, Tapers] values
% Inputs: Input struct used within VToptimization
% I2O: boolean. true = convert from Initiator to Obert
%               false = convert from Obert to Initiator

plotter = false; % To check conversion, set to true

% Tail planform
Tail = obj.VTplanform(X,Inputs);
xOL = Tail.Outline(:,1);
zOL = Tail.Outline(:,2);

% Original location of root
zOriginal = Tail.Position(3);

% Camber line of fuselage
xCamberLine = Inputs.CenterAirfoil(:,1);
zCamberLine = sum(Inputs.CenterAirfoil(:,2:3),2)./2;

% Convert planform according to the definition in Obert figure I-19
if I2O % From Initiator to Obert
    % Mid-chord line of tail
    x = [(xOL(1)+xOL(2)), xOL(3)+xOL(4)]./2;
    z = [(zOL(1)+zOL(2)), zOL(3)+zOL(4)]./2;

else % From Obert to Initiator   
    % Trailing edge line of tail
    x = xOL(2:3)';
    z = zOL(2:3)';
end

% Extend line 10 meters downwards to ensure intersection
offset = 10;
xLine = [x(1)-offset*(diff(x)/diff(z)), x];
zLine = [z(1)-offset, z];

% Extend camber line 10 meters backwards to ensure intersection
newX = xCamberLine(end)+offset;
zCamberLine(end+1) = interp1(xCamberLine,zCamberLine,newX,'linear','extrap');
xCamberLine(end+1) = newX;

% Intersection
[xIntersection,zIntersection] = polyxpoly(xCamberLine,zCamberLine,xLine,zLine);
dz = zOriginal-zIntersection;

if plotter
    figure
    title('Conversion comparison');
    hold on
    plotlist([xOL,zeros(size(xOL)),zOL],'-o')
    plotlist([xCamberLine,zeros(size(xCamberLine)),zCamberLine])
    plot3(xLine,zeros(size(xLine)),zLine,'o-')
    plot3(xIntersection,0,zIntersection,'rx')
    axis equal
    axis([min(xOL(:))-2, max(xOL(:))+2, -1,1, min(zOL(:))-2, max(zOL(:))+2])
    view([0, 0]);
end

% Define new planform
RootChord = Tail.RootChord + (Tail.RootChord-Tail.TipChord)/Tail.Span * dz;
Span = Tail.Span + dz;
Area = Span*(RootChord+Tail.TipChord)/2;
Tapers = Tail.TipChord/RootChord;

Inputs.Position(1) = Inputs.Position(1) - dz*diff(xOL(2:3))/diff(zOL(2:3));
Inputs.Position(3) = Inputs.Position(3) - dz;

% Make new planform
Tail = obj.VTplanform([Span,Area,Tail.SweepsLE,Tapers],Inputs);

if plotter
    xOL = Tail.Outline(:,1);
    zOL = Tail.Outline(:,2);
    plotlist([xOL,zeros(size(xOL)),zOL],'-o')
    hold off
end

end

%% Original conversion by Ton Hettema

% %% The vertical tail position, span, and area are defined differently 
% % in the Initiator than in Obert I-19. The vertical tail area as defined 
% % in the initiator is closer to the reference area, as the z-position
% % is defined as the aft intersection of the fuselage and vertical tail.
% % The span, root chord, and surface area of the vertical tail are
% % therefore redefined to the cross-section of mid-chord with mid-fuselage.
% fuselageLength = fuselage.Length;       % Fuselage length, l_B
% ZF = fuselage.CenterAirfoil(:,2);       % Fuselage centerline z coordinates
% % X and Z coordinates of the mid-chord position of the VT root and tip
% % chord
% vrX = VTposition0(1)+0.5*VTRootChordRef0;
% vrZ = VTposition0(3);
% vtX = VTposition0(1)+VTspanRef0*tand(VTsweepLE0)+0.5*VTtipChord0;
% vtZ = VTposition0(3)+VTspanRef0;
% % X coordinates of the fuselage aft end position and VT position and the
% % accompanying Z positions for the fuselage center line
% faX = fuselageLength;
% faXaft = ceil(fuselage.uGridSize);
% faZ = max(ZF(faXaft,:));
% fbX = VTposition0(1);
% fbXfront = floor((fbX/fuselageLength)*fuselage.uGridSize);
% fbXaft = ceil((fbX/fuselageLength)*fuselage.uGridSize);
% fbZT = mean([ZF(fbXfront) ZF(fbXaft)]);
% fbZB = mean([ZF(fbXfront) ZF(fbXaft)]);
% fbZ = fbZT-0.5*(fbZT-fbZB);
% % Calculating the lines through the VT mid-chord and the fuselage center,
% % and their intersection point. This point is the mid-chord position (XX,ZZ)
% % for the VT root chord as defined in Obert I-19, 
% eqVslope = (vtZ-vrZ)/(vtX-vrX);
% eqFslope = (faZ-fbZ)/(faX-fbX);
% XX = (vrZ-fbZ-(eqVslope*vrX)+(eqFslope*fbX))/(eqFslope-eqVslope);
% ZZ = eqFslope*XX+(fbZ-eqFslope*fbX);
% 
% % Redefining the VT span, root chord, position, area, aspect ratio, taper,
% % etc.
% VTspan0 = VTspanRef0+VTposition0(3)-ZZ;
% VTRootChord0 = VTRootChordRef0+((VTRootChordRef0-VTtipChord0)/VTspanRef0) ...
%     *(VTspan0-VTspanRef0);       % Vertical tail root chord according to the definition on I-19
% VTarea0 = VTspan0*((VTRootChord0+VTtipChord0)/2);    % Vertical tail area according to the definition on I-19, S_V 
% VTAR0 = VTspan0^2/VTarea0;
% VTtaper0 = VTtipChord0/VTRootChord0;