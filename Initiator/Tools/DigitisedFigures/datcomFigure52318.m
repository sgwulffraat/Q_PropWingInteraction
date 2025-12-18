function [KN] = datcomFigure52318(XposCG,fusLength,bodySideArea,h1,h2,bodyHeight,bodyWidth)
% Calculation of the empirical factor K_N related to the sideslip
% derivative C_n_beta for body + wing-body interference
% From Datcom figure 5.2.3.1-8

% Datcom parameter names are in between parentheses
% XposCG (x_m) = x-position of the CG, measured from the fuselage nose
% fusLength (l_B) = body or fuselage length
% bodySideArea (S_B_s) = body side area
% h1 = body height at one quarter of the fuselage length
% h2 = body height at three quarters of the fuselage length
% bodyHeight (h) = maximum body height
% bodyWidth (w) = maximum body width

% xl is always between 0.1 and 0.8
% Not valid for l_B^2/S_BS > 25: very, very slender bodies
% Not valid for h1 < 0.5*h2
% Not valid for h/w lower than 0.4 or higher than 2.5

lS = (fusLength^2)/bodySideArea;
xl = XposCG/fusLength;
h1h2 = sqrt(h1/h2);
hw = bodyHeight/bodyWidth;

if lS <= 2.5
    y1 = 3.1429*xl+2.8857;
elseif lS > 2.5 && lS <= 3
    D1 = 3.1429*xl+2.8857;
    D2 = 3.1429*xl+2.4857;
    y1 = interp1([2.5 3],[D1 D2],lS);
elseif lS > 3 && lS <= 4
    D1 = 3.1429*xl+2.4857;
    D2 = 3.1429*xl+1.8857;
    y1 = interp1([3 4],[D1 D2],lS);
elseif lS > 4 && lS <= 5
    D1 = 3.1429*xl+1.8857;
    D2 = 3.1429*xl+1.3857;
    y1 = interp1([4 5],[D1 D2],lS);
elseif lS > 5 && lS <= 6
    D1 = 3.1429*xl+1.3857;
    D2 = 3.1429*xl+0.9857; 
    y1 = interp1([5 6],[D1 D2],lS);
elseif lS > 6 && lS <= 7
    D1 = 3.1429*xl+0.9857; 
    D2 = 3*xl+0.7;
    y1 = interp1([6 7],[D1 D2],lS);
elseif lS > 7 && lS <= 8
    D1 = 3*xl+0.7;
    D2 = 3*xl+0.4;
    y1 = interp1([7 8],[D1 D2],lS);
elseif lS > 8 && lS <= 10
    D1 = 3*xl+0.4;
    D2 = 3*xl+0.2;
    y1 = interp1([8 10],[D1 D2],lS);
elseif lS > 10 && lS <= 14
    D1 = 3*xl+0.2;
    D2 = 3*xl-0.2;
    y1 = interp1([10 14],[D1 D2],lS);
elseif lS > 14 && lS <= 20
    D1 = 3*xl-0.2;
    D2 = 3*xl-0.5;
    y1 = interp1([14 20],[D1 D2],lS);
elseif lS > 20 && lS <= 25
    y1 = 3*xl-0.5;
else
    error('the equations used are not valid for l_B^2/S_B_S > 25')
end
    
if h1h2 < 0.7
    error('the equations used are not valid for sqrt(h1/h2) < 0.7, see Obert I-16')
elseif h1h2 >= 0.7 && h1h2 <= 0.8
    x1 = 0.7692*y1;
elseif h1h2 > 0.8 && h1h2 <= 1
    D1 = 0.7692*y1;
    D2 = y1;
    x1 = interp1([0.8 1],[D1 D2],h1h2);
elseif h1h2 > 1 && h1h2 <= 1.2
    D1 = y1;
    D2 = 1.1765*y1;
    x1 = interp1([1 1.2],[D1 D2],h1h2);
elseif h1h2 > 1.2 && h1h2 <= 1.4
    D1 = 1.1765*y1;
    D2 = 1.3793*y1;
    x1 = interp1([1.2 1.4],[D1 D2],h1h2);
elseif h1h2 > 1.4 && h1h2 <= 1.6
    D1 = 1.3793*y1;
    D2 = 1.6*y1;
    x1 = interp1([1.4 1.6],[D1 D2],h1h2);
elseif h1h2 > 1.6 && h1h2 <= 1.7
    x1 = 1.6*y1;
else
    error('the equations used are not valid for sqrt(h1/h2) > 1.7, see Obert I-16')
end

if hw < 0.4
    error('the equations used are not valid for h/w < 0.4, see Obert I-16')
elseif hw >= 0.4 && hw <= 0.5
    y2 = -0.5*x1;
elseif hw > 0.5 && hw <= 0.6
    D1 = -0.5*x1;
    D2 = -0.66*x1;
    y2 = interp1([0.5 0.6],[D1 D2],hw);
elseif hw > 0.6 && hw <= 0.8
    D1 = -0.66*x1;
    D2 = -0.88*x1;
    y2 = interp1([0.6 0.8],[D1 D2],hw);
elseif hw > 0.8 && hw <= 1
    D1 = -0.88*x1;
    D2 = -1.02*x1;
    y2 = interp1([0.8 1],[D1 D2],hw);
elseif hw > 1 && hw <= 2
    D1 = -1.02*x1;
    D2 = -1.16*x1;
    y2 = interp1([1 2],[D1 D2],hw);
elseif hw > 2 && hw <= 2.5
    y2 = -1.16*x1;
else
    error('the equations used are not valid for h/w > 2.5, see Obert I-16')
end

if -y2 < 0.5
    KN = 0;
else
    KN = 0.001*(-y2-0.5);  
end

end