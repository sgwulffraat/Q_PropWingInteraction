function [CSTu,CSTl,zeta_u,zeta_l] = airfoil2CST(obj,N,Upper,Lower)
%% Build a CST coefficient representation of an airfoil, using N coefficients per side.

if nargin == 2
    Upper = obj.Upper;
    Lower = obj.Lower;
end

% Normalize
Chord = max(Upper(:,1));
Upper = Upper./Chord;
Lower = Lower./Chord;

% Split file input into x and y components
Xu = Upper(:,1);
Yu = Upper(:,2);
Xl = Lower(:,1);
Yl = Lower(:,2);

% TE offset from (needs value at x=1)
zeta_u = interp1(Xu,Yu,1,'linear','extrap');
zeta_l = interp1(Xl,Yl,1,'linear','extrap');

%% Upper side

%Define optimization parameters
x0 = ones(N,1);     % First guess CST coefficients
lb = -ones(N,1);    % Lower bound vector of x
ub = 2*ones(N,1);   % Upper bound vector of x

options = optimset('Display','notify-detailed','Algorithm','sqp','TolFun',1e-8,'TolX',1e-8);

%perform optimization
[CSTu,fvalu,~] = fmincon(@(x0) CST_objective(x0,Xu,Yu,zeta_u),x0,[],[],[],[],lb,ub,[],options);

%% Lower side

%Define optimization parameters
x0 = -ones(N,1);    % First guess CST coefficients
lb = -2*ones(N,1);  % Lower bound vector of x
ub = ones(N,1);     % Upper bound vector of x

%perform optimization
[CSTl,fvall,~] = fmincon(@(x0) CST_objective(x0,Xl,Yl,zeta_l),x0,[],[],[],[],lb,ub,[],options);


%% Results

% fprintf('Optimization finished, error of %.4e upper and %.4e lower side.\n',fvalu,fvall);
% 
% save([name '_CST' num2str(N) '.mat'],'CSTu','CSTl');
% 
% figure
% plot(Xu,Yu,Xl,Yl)
% hold on
% [Y_CST_u] = Airfoil.CST2side(CSTu,Xu,zeta_u);
% [Y_CST_l] = Airfoil.CST2side(CSTl,Xl,zeta_l);
% plot(Xu,Y_CST_u,'-o',Xl,Y_CST_l,'-o')
% hold off
% axis equal


end

%% Objective function
function [error] = CST_objective(Coefficients,Xin,Yreal,zeta)
% Get Y coordinates from CST coefficients
Y_CST = Airfoil.CST2side(Coefficients,Xin,zeta);
% Calculate error
error = sum((Yreal - Y_CST).^2);
end

