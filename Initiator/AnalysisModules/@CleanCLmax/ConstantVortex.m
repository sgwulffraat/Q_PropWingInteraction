function [CPdiff,Cl,CD] = ConstantVortex(obj,AFdata,Alpha,Mach,InfluenceMatrix)


if Mach > 0.6
    Mach = 0.6;
    
end





% Determine run case 

            if isempty(Alpha) == 1
                    Runcase = 'Cl'; % Output = [CPdiff,a_eff]
            elseif ~isempty(Alpha) == 1
                    Runcase = 'AOA'; % Output = [CPdiff,Cl]
            end



switch Runcase
    case 'Cl'
        
        
        
 aoa_init =[0 5]; %Angle of Attack
 for kk = 1:length(aoa_init)
     
aoa = aoa_init(kk)*pi/180; %AOA in radians
X = AFdata;             %Airfoil coordinates
xp = X(:,1);            %Airfoil X co-ordinates
yp = X(:,2);            %Airfoil Y co-ordinates
n = length(xp)-1;       %No. of Panels


% Influence Matrix
a = InfluenceMatrix;
   


% Assemble the Right hand Side of the Matrix system
rhs = zeros(n+1,1);
xm = zeros(n,1);

for i = 1:n
    xm(i,1) = 0.5*(xp(i+1) + xp(i));
    ym = 0.5*(yp(i+1) + yp(i));
    rhs(i,1) = (ym*cos(aoa) - xm(i)*sin(aoa));
end

% Solve the system of equations
gamma = a\rhs;

CP = zeros(n,1);
cl1 = zeros(1,n);
cd1 =zeros(1,n);
% Find aerodynamic parameters of interest
for i = 1:n
    CP(i,1) = 1 - gamma(i)*gamma(i);
    dx(i) = xp(i+1) - xp(i);
    dy(i) = yp(i+1) - yp(i);
    cl1(i) = CP(i)*(dx(i)*cos(aoa) - dy(i)*sin(aoa));
    cd1(i) = CP(i)*(dx(i)*sin(aoa) + dy(i)*cos(aoa));
end

% Compressibility correction
% Cl(kk) = sum(cl1)* (1/sqrt(1-Mach^2)); 
% CD(kk) = sum(cd1)* (1/sqrt(1-Mach^2)); 

Cl(kk) = sum(cl1); 
CD(kk) = sum(cd1); 
 end 
% a_eff = interp1(Cl,aoa_init,Clin,'linear','extrap');
% CD_eff = interp1(aoa_init,CD,a_eff,'linear','extrap');

CPdiff = [];





    case 'AOA'
       
% Create panel code inputs
aoa =Alpha*pi/180;      %Angle of Attack
xp = AFdata(:,1);       %Airfoil X co-ordinates
yp = AFdata(:,2);       %Airfoil Y co-ordinates
n = length(xp)-1;       %No. of Panels

% Influence Matrix
a = InfluenceMatrix;

% Assemble the Right hand Side of the Matrix system
rhs = zeros(n+1,1);
xm = zeros(n,1);

for i = 1:n
    xm(i,1) = 0.5*(xp(i+1) + xp(i));
    ym = 0.5*(yp(i+1) + yp(i));
    rhs(i,1) = (ym*cos(aoa) - xm(i)*sin(aoa));
end

% Solve the system of equations
gamma = a\rhs;

CP = zeros(n,1);
% Find aerodynamic parameters of interest
for i = 1:n
    CP(i,1) = 1 - gamma(i)*gamma(i);
end

% Compressibility correction
CP = CP * (1/sqrt(1-Mach^2));


% Find difference between CP_peak and CP_TE
CP_peak = min(CP);
CP_TE = CP(1);                                          % Collocation points go from TE - LE - TE Hence, CP_TE = CP(1) or CP(end)
CPdiff = abs(CP_peak - CP_TE);    

Cl = [];
CD = [];




    otherwise       
end
%% Plot panel distribution
% if isempty(Clin) == 1
% figure(2)
% % plot(X(:,1),X(:,2),'r+')
% % hold on
% % plot(X(:,1),X(:,2),'k')
% % hold on
% plot(xp(:,1),CP(:,1),'k.')
% xlabel('x-axis')
% ylabel('y-axis')
% title('Airfoil discretization')
% axis equal
% end
end