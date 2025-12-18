function [x,y,z,spline] = bsplinefit(obj,p0,p1,p2,ps,pe,gridSize)
% Shape function which will use Bezier splines to fit a curve through
% points p0, p1 and p2. The direction in p0 and p2 is towards ps and pe,
% respectively. All points are given in (x,y,z) format (1x3).
% The choice of ps and pe might make a fit through p1 impossible!
%
% J.Y. Boersma (2015)

% Test values
% p0 = [0 0 0];
% p1 = [3 1 0.5];
% p2 = [4 1.2 0.6];
% ps = [0 -1 0];
% pe = [6 1.5 0.7];

% Tangency vectors
V0 = p0-ps; % Points from ps to p0
V2 = p2-pe; % Points from pe to p2

% Guarantee convex spline: spline should stay in volume between p0 and p2.
% Therefore, the vectors V0 and V2 can not be scaled outside these bounds.
% Scaling factors m and n for V0 and V2 are limited by mmax and nmax.
V = p2-p0;
R0 = abs(V./V0);
R2 = abs(V./V2);
mmax = min(R0(~isinf(R0)));
nmax = min(R2(~isinf(R2)));

% Options for the optimization
options = optimset('Display','notify-detailed','Algorithm','interior-point','TolFun',1e-6);

% Initial value
X = [mmax, nmax]./2;
lb = [mmax, nmax]./5; % to guarantee some tangency, not completely 0
ub = [mmax, nmax];

[Y,~,exitflag] = fmincon(@(X) Objective(X,p0,p1,p2,V0,V2,gridSize*10),X,[],[],[],[],lb,ub,[],options);

if exitflag < 1;
    obj.showMessage(['Shape Function had error flag: ' exitflag '. Check help fmincon for details.'])
end

% Calculate final curve using correct gridsize
[~,spline] = Objective(Y,p0,p1,p2,V0,V2,gridSize);
x = spline(:,1);
y = spline(:,2);
z = spline(:,3);

% % Plot results
% figure
% plot3(x,y,z)
% hold on
% plotlist([p0; p1; p2],'xk')
% plotlist(cp,'o--r')
% hold off
% axis equal

end

function [offset,spline] = Objective(X,p0,p1,p2,V0,V2,N)
% This function creates the Bezier spline.

m = X(1);
n = X(2);

% Bezier spline control points
cp = [p0; ...      starting point
      p0+m*V0; ... tangency point for p0, scaled by V0
      p2+n*V2; ... tangency point for p2, scaled by V2
      p2];       % end point
bp = bernsteinMatrix(length(cp)-1,linspace(0,1,N));
spline = bp*cp;

Verror = spline-(ones(N,1)*p1);     % Vectors from spline points to p1
Derror = sqrt(sum((Verror.^2).'));  % Absolute distance of vectors
offset = min(Derror);               % Offset is the minimum distance

end