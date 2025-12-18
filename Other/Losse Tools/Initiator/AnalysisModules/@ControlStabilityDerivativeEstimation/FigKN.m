% Digitized Roskam Figure 10.28
% Factor accounting for wing-fuselage interference with directional stability

function [KN,Sbs] = FigKN(~,imp)

% Call the center fuselage
Center = imp.Fuselage.Center;
Y = imp.Fuselage.Geometry.Y;
Xb = Center(:,1);
Zb = Center(:,4);

% Determine the following properties
xm = imp.AircraftCG(1);                                                     % xm -- x distance to c.g.
lf = imp.Fuselage.Length;                                                   % Fuselage length  
Sbs =trapz(Xb,Zb);                                                          % Body side area
h = max(Zb);                                                                % Maximum body height
wf = max(max(Y(:,:))-min(Y(:,:)));                                          % Maximum body width

% Height 1
length1 = lf/4;                                                             
[~,T1] = min(abs(length1-Xb(:)));
height1 = Zb(T1);

% Height 2
length2 = 0.75*lf;                                                            
[~,T2] = min(abs(length2-Xb(:)));
height2 = Zb(T2);

%% Part I
x = xm/lf;
parameter = lf^2/Sbs;

% Set up curves for interpolation
ReferenceParameter = [2.5;3;4;5;6;7;8;10;14;20];

Curve1(1,:) =   [4.12621	4.45631	4.76699	5.09709	5.4466	5.71845	6.04854	6.37864];
Curve1(2,:) =   [3.66019	4.00971	4.33981	4.65049	5.01942	5.34951	5.67961	6.00971];
Curve1(3,:) =   [3.23301	3.54369	3.83495	4.14563	4.47573	4.78641	5.09709	5.38835];
Curve1(4,:) =   [2.70874	3.03883	3.3301	3.66019	4.00971	4.28155	4.59223	4.8835];
Curve1(5,:) =   [2.33981	2.63107	3       3.27184 3.58252 3.91262 4.20388 4.53398];
Curve1(6,:) =   [2.02913	2.30097	2.61165	2.90291	3.21359	3.52427	3.87379	4.14563];
Curve1(7,:) =   [1.66019	1.99029	2.28155	2.59223	2.90291	3.21359	3.48544	3.81553];
Curve1(8,:) =   [1.42718	1.73786	2.04854	2.33981	2.6699	2.96117	3.29126	3.60194];
Curve1(9,:) = 	[1.1165     1.42718	1.71845	1.99029	2.32039	2.63107	2.8835	3.19417];
Curve1(10,:) =  [0.864078   1.07767 1.38835 1.69903 1.99029 2.28155 2.61165 2.90291];

% Interpolate for given "parameter" 
Curve1 = interp1(ReferenceParameter,Curve1,parameter,'linear','extrap');

% Interpolate for given "x"
xAxis = 0.1:0.1:0.8 ;
YPoint =interp1(xAxis,Curve1,x,'linear','extrap') ;


%% Part II
parameter2 = sqrt(height1/height2);

% Set up curves for interpolation
ReferenceParameter2 = [0.8;1.0;1.2;1.4;1.6];

Curve2(1,:) = [0 0.8 1.6 2.4 3.2 4.0 4.8];
Curve2(2,:) = [0 1.0 2.0 3.0 4.0 5.0 6.0];
Curve2(3,:) = [0 1.2 2.4 3.6 4.8 6.0 7.2];
Curve2(4,:) = [0 1.4 2.8 4.2 5.6 7.0 8.4];
Curve2(5,:) = [0 1.6 3.2 4.8 6.4 8.0 9.6];

% Interpolate for given "parameter2"
Curve2 = interp1(ReferenceParameter2,Curve2,parameter2,'linear','extrap');

% Find the point where Ypoint intersects the graph
yAxis = 0:1:6 ; 
XPoint = interp1(yAxis,Curve2,YPoint,'linear','extrap') ;

%% Part III
parameter3 = h/wf;

% Set up curves for interpolation
ReferenceParameter3 = [0.5;0.6;0.8;1;2];

Curve3(1,:) = [-0.000426593	5.82E-05	0.000562327	0.0010277	0.00155125	0.00207479	0.00255956];
Curve3(2,:) = [-0.000426593	0.000232687	0.000872576	0.00155125	0.00222992	0.00286981	0.00352909];
Curve3(3,:) = [-0.000426593	0.000445983	0.00133795	0.00222992	0.00306371	0.00395568	0.00478947];
Curve3(4,:) = [-0.000407202	0.000639889	0.00162881	0.00263712	0.00362604	0.00463435	0.00558449];
Curve3(5,:) = [-0.000445983	0.000756233	0.00191967	0.00306371	0.00424654	0.00533241	0.00643767];

% Interpolate for given "parameter3"
Curve3 = interp1(ReferenceParameter3,Curve3,parameter3,'spline','extrap');

% find the point where Xpoint intersects the graph
xAxis2 = 0:1:6 ; 
KN = interp1(xAxis2,Curve3,XPoint,'linear','extrap') ;
end