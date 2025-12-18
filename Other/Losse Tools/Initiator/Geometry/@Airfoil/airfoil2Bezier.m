function [CP_u,CP_l] = airfoil2Bezier(obj,order,Upper,Lower)
% Fits a Bezier spline of 'order' to the (X,Y) data of an airfoil side.
% The order has to be 3 or higher, default is 5.
% The order of the spline is one less than the number of points used.

%% Check inputs
if nargin==1
    order = 5;
elseif order<3
    error('Order of a Bezier fit should be 3 or higher to represent an airfoil!')
end

% Select data
if nargin<3
    A.Upper = obj.Upper;
    A.Lower = obj.Lower;
else
    A.Upper = Upper;
    A.Lower = Lower;
end

% Run the optimization for both sides individually
sides = {'Upper','Lower'};
for i=1:2;
    side = sides{i};
    
    X = A.(side)(:,1);
    Y = A.(side)(:,2);
    
    chord = max(X);

    %% Initial condition
    % control points fitted onto the known airfoil, times 2
    xCP = linspace(0,chord,order);
    yCP = interp1(X,Y,xCP(2:end))*1.2;

    CP0 = [0 0; [xCP; yCP(1) yCP]'];

    %% Design vector
    % Optimization designed to produce a blunt leading edge and sharp, possibly
    % open trailing edge. Hence, not all X and Y values of the control points
    % are modified: The edges are fixed, as well as the X of the second point 
    % (blunt tangency condition).

    % (order-2 x values, order-1 y values)
    % The variables have to be 1 column or row
    x0 = [CP0(3:end-1,1); CP0(2:end-1,2)];

    % Bounds
    %           x bounds                y bounds
    lb = [zeros(order-1,1);       -10*ones(order-2,1)]; % y of LE has to be positive
    ub = [ ones(order-2,1)*chord;  10*ones(order-1,1)];

    % Determine whether Y values are the upper or lower side
    if trapz(X,Y)<0
        % Reverse bounds of y coordinate of control point of LE
        lb(order-1,1) = -10;
        ub(order-1,1) = 0;
    end

    %% Run optimizer

    % Optimization options has more evaluations, as they are cheap and the
    % optimization might require alot if the Order is high.
    opts = optimset('display','notify-detailed','MaxFunEvals',10^4);

    % Use fmincon
    [xOut,Error] = fmincon(@(x) objective(x,CP0,X,Y),x0,[],[],[],[],lb,ub,[],opts);

    %% Output

    % Add leading and trailing edge control points
    xCPout = [0; 0; xOut(1:order-2); chord];
    yCPout = [0; xOut(order-1:end); yCP(end)];
    CPs = [xCPout, yCPout];

    % Store results into the output struct
    CP.(side) = CPs;
    
end
CP_u = CP.Upper;
CP_l = CP.Lower;

end

function Error = objective(x,CP0,X,Y)
% Calculate cumulative error of spline of cps to airfoil data (X,Y).

% Create control points
n = (length(x)-1)/2;
xCP = [CP0(1:2,1); x(1:n); CP0(end,1)];
yCP = [CP0(2,1); x(n+1:end); CP0(end,2)];
cps = [xCP,yCP];

% Evaluate control points to obtain airfoil side
Yspline = Airfoil.Bezier2side(cps,X);

% Use some scaling to improve the fit on the leading edge
scaling = cos(linspace(0,pi/2.1,length(X))).^3';
% Determine error
Error = sum(scaling.*((Yspline-Y).^2))*10^6; % normalization factor
end