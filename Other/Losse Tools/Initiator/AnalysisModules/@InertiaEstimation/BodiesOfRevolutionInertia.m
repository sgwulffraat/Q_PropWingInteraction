 %%% Inertia Estimation of Bodies of Revolution by Lumped Masses Method %%%
        
function I = BodiesOfRevolutionInertia(~,Part,Weight,AircraftCG)

% Get the Part Geometry
%[x,y,z] = Part.getGeometry ;

Center = Part.CenterAirfoil;
[x,y,z] = Part.getGeometry;
Xb = Center(:,1);
Zb = Center(:,4);

% Cross section properties
A_cs= zeros(1,length(x(1,:)));
for i = 1:length(x(1,:))     
    zbot(i) = min(z(:,i)) ;      
    ztop(i) = max(z(:,i)) ;
    zcenter(i) = (max(z(:,i))+min(z(:,i)))/2;
    yout(i) = max(y(:,i));
    yout2(i) = min(y(:,i)); 
    ycenter(i) = (max(y(:,i))+min(y(:,i)))/2;
    % for calculation of area, it is assumed to be elipse
    Atop(i) = pi*(ztop(i)-zcenter(i))*(yout(i)-ycenter(i))/2 ;  
    Abot(i) = pi*(zcenter(i)-zbot(i))*(yout(i)-ycenter(i))/2 ;
    A_cs(i) = Atop(i)+Abot(i) ;                                             % area of the cross section  
end

% Calculate the total cross sectional area
TotalA_cs = sum(A_cs) ;
 
%% Calculate Inertia per cross section
% Section/Station Definitions
l = length(x(1,:));                                                         % l --> # fuselage sections 
n = length(x(:,1))/8;                                                       % n --> # stations per half quarter
k = 3*n;                                                                    % k

% Pre-allocate the cross-sectional Inertia's
InertiaXX_cs = zeros(1,l);
InertiaYY_cs = zeros(1,l);
InertiaZZ_cs = zeros(1,l);
InertiaXZ_cs = zeros(1,l);

% Cross-sectional calculations
for i= 1:length(x(1,:))-1 ;
    % Weight at each cross section
    W_cs(i) = Weight*(A_cs(i)/TotalA_cs) ;

    % Calculate rho values  (B/A)
	A_12 = sqrt((yout(i)-ycenter(i))^2+(ztop(i)-zcenter(i))^2) ;
 	A_23 = sqrt((yout(i)-ycenter(i))^2+(zcenter(i)-zbot(i))^2) ;
 	B_12 =  sqrt((y(n,i)-ycenter(i))^2+(z(n,i)-zcenter(i))^2) ;
 	B_23 = sqrt((y(n,i)-ycenter(i))^2+(zcenter(i)-z(k,i))^2) ;
 	rho_12 = B_12/A_12 ;                                                    % if the fuselage is circular --> rho=1/srt(2)=0.7071
 	rho_23 = B_23/A_23 ;
            
    % Radial locations of point masses
  	r1 = ztop(i) - zcenter(i) ;
  	r2 = rho_12*sqrt((ztop(i) - zcenter(i))^2+(yout(i) - ycenter(i))^2) ;    
  	r3 = yout(i) - ycenter(i) ;
  	r4 = rho_23*sqrt((zcenter(i) - zbot(i))^2+(yout(i) - ycenter(i))^2) ;    
  	r5 = zcenter(i) - zbot(i) ;
 	r6 = r4 ;
   	r7 = r3 ;
  	r8 = r2 ;
      
  	% Angular locations of point masses %
   	theta1 = atand((yout(i) - ycenter(i))/(ztop(i) - zcenter(i))) ;
	theta2 = 90-theta1 ;
 	theta3 = atand((zcenter(i) - zbot(i))/(yout(i) - ycenter(i))) ;
  	theta4 = 90-theta3 ;
 	% theta5 = theta4 ;
  	%theta6 = theta3 ;
 	%theta7 = theta2 ;
  	%theta8 = theta1 ;
      
  	alpha1 = theta1 ;
  	alpha2 = (theta1+theta2)/2 ;
   	alpha3 = (theta2+theta3)/2 ;
   	alpha4 = (theta3+theta4)/2 ;
  	alpha5 = theta4 ;
  	alpha6 = alpha4 ;
   	alpha7 = alpha3 ;
   	alpha8 = alpha2 ;
      
  	% Arc length over each point mass %
  	s(1) = r1*degtorad(alpha1) ;   
  	s(2) = r2*degtorad(alpha2) ;
	s(3) = r3*degtorad(alpha3) ;
 	s(4) = r4*degtorad(alpha4) ;
      
	% Floor factor f is 1.0 for nose or tail, 2.0 for the center
    if x(1,i) < Part.NoseLength 
    	ffloor = 1.0 ;   
  	elseif x(1,i) > Part.Length-Part.TailLength 
      	ffloor = 1.0 ;
    else 
      	ffloor = 2.0 ;
    end
  	s(5) = ffloor*r5*degtorad(alpha5) ; 
 	s(6) = r6*degtorad(alpha6) ;
  	s(7) = r7*degtorad(alpha7) ;
   	s(8) = r8*degtorad(alpha8) ; 
  	TotalArcLength = sum(s) ;
      
    % Center of gravity of each point mass %
    xcg = x(1,i) ;                                                          % x location of the center of gravity of point masses is the same as the x location of cross sections      
    ycg(1) = ycenter(i) ;
    zcg(1) = ztop(i)  ;
    ycg(2) = r2*cosd(theta2) ;
    zcg(2) = zcenter(i)+r2*sind(theta2) ;
    ycg(3) = yout(i)-ycenter(i) ;
    zcg(3) = zcenter(i) ;
    ycg(4) = r4*sind(theta4) ;
    zcg(4) = zcenter(i)-r4*cosd(theta4);
    ycg(5) = ycg(1) ;
    zcg(5) = zbot(i)  ;
    ycg(6) = -ycg(4) ;
    zcg(6) = zcg(4) ;
    ycg(7) = -ycg(3) ;
    zcg(7) = zcg(3)  ;
    ycg(8) = -ycg(2) ;
    zcg(8) = zcg(2)  ;
      
    
	% Weight of each point mass %
   	W = zeros(1,8);                                                       % Preallocate for speed
   	for j = 1:8
    	W(j) = W_cs(i)*(s(j)/TotalArcLength) ;
    end
            
 	% Moment of inertias of each point mass %
   	InertiaXX = zeros(1,8);
  	InertiaYY = zeros(1,8);
  	InertiaZZ = zeros(1,8);
   	InertiaXZ = zeros(1,8);
  	for j=1:8
       	InertiaXX(j) = W(j)*((ycg(j)-AircraftCG(2))^2+(zcg(j)-AircraftCG(3))^2) ;
       	InertiaYY(j) = W(j)*((zcg(j)-AircraftCG(3))^2+(xcg-AircraftCG(1))^2) ;
       	InertiaZZ(j) = W(j)*((xcg-AircraftCG(1))^2+(ycg(j)-AircraftCG(2))^2)  ;
      	InertiaXZ(j) = W(j)*((xcg-AircraftCG(1))*(zcg(j)-AircraftCG(3)))  ;
    end
      
   	% Moment of inertias of each cross section %
   	InertiaXX_cs(i) = sum(InertiaXX)   ;
   	InertiaYY_cs(i) = sum(InertiaYY) ;
   	InertiaZZ_cs(i) = sum(InertiaZZ) ;
    InertiaXZ_cs(i) = sum(InertiaXZ) ;
    
    
    % Error Checking
    if isnan(InertiaXX_cs(i))
        warning('Cross sectional Ixx is NaN')
        InertiaXX_cs(i) = 0;
    end
    if isnan(InertiaYY_cs(i))
        warning('Cross sectional Iyy is NaN')
        InertiaYY_cs(i) = 0;
    end
    if isnan(InertiaZZ_cs(i))
        warning('Cross sectional Izz is NaN')
        InertiaZZ_cs(i) = 0;
    end
    if isnan(InertiaXZ_cs(i)) 
        warning('Cross sectional Ixz is NaN')
        InertiaXZ_cs(i) = 0;
    end
    
   a=2;
end
 


Check = sum(W_cs);
     
% Moment of inertias of each cross section summed up and assigned to the body %
Inertia_XX = sum(InertiaXX_cs) ; 
Inertia_YY = sum(InertiaYY_cs) ;
Inertia_ZZ = sum(InertiaZZ_cs) ;
Inertia_XZ = sum(InertiaXZ_cs) ;
      
% Moment of inertia matrix %
Inertia = zeros(3,3) ;
Inertia(1,1) = Inertia_XX ;
Inertia(2,2) = Inertia_YY ;
Inertia(3,3) = Inertia_ZZ ;
Inertia(1,3) = Inertia_XZ ;
Inertia(3,1) = Inertia(1,3) ;
I = Inertia ;
      
 end