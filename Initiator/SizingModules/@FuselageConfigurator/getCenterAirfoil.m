function [af,afc] = getCenterAirfoil(obj,uGridSize,FL,Midpoint,CenterSection,CenterAirfoil,CenterBernstein)
% Use one of three methods to produce the center airfoil for the outside-in method.

    % CenterSection
    if isvector(CenterSection) % conventional fuselage
        noseperc = CenterSection(1);
        aftperc = CenterSection(2);
        height = CenterSection(3);
        nosedroop = CenterSection(4);
        aftdroop = CenterSection(5);

        % Nose
        an = FL*noseperc;
        b = height/2;
        xn = (1-cos(linspace(0,pi/2,uGridSize)))*an;
        c =-nosedroop*height/an^3*(an-xn).^3;
        ynu = b*sqrt(1-(an-xn).^2/an^2)+c+Midpoint;
        ynl =-b*sqrt(1-(an-xn).^2/an^2)+c+Midpoint;

        % Main
        xm = linspace(noseperc*FL,aftperc*FL,uGridSize); 
        xm = xm(2:end-1);
        ymu = xm*0+height/2+Midpoint;
        yml = xm*0-height/2+Midpoint;

        % Aft
        aa = aftperc*FL;
        xa = linspace(aa,FL,uGridSize);
        yau =    -aftdroop*height/(FL-aa)^3*(xa-aa).^3+b+Midpoint;
        yal = (1-aftdroop)*height/(FL-aa)^3*(xa-aa).^3-b+Midpoint;

        % Airfoil
        af = [xn' ynu' ynl'; xm' ymu' yml'; xa' yau' yal'];

    elseif isstruct(CenterBernstein)
        % CenterBernstein
        X = (1-cos(linspace(0,pi,uGridSize*3)'))/2;
        upper = Airfoil.CST2side(CenterBernstein.upper,X,0)+Midpoint;
        lower = Airfoil.CST2side(CenterBernstein.lower,X,0)+Midpoint;
        af = FL*[X, upper, lower];
    elseif ischar(CenterAirfoil) 
        % CenterAirfoil
        CA = Airfoil(obj.Controller,CenterAirfoil);
        CA.Chord = FL;
        Shared = CA.formatAirfoil;
        af = [Shared(:,1), Shared(:,2:3)+Midpoint];
    else % error
    end
    af(:,4) = af(:,2)-af(:,3); % [m] airfoil height
    afc = [flipud([af(:,1) af(:,2)]); af(2:end,1) af(2:end,3)]; % continuous airfoil
end
