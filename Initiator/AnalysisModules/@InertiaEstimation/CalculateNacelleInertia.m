 %%% Inertia Estimation of Bodies of Revolution by Lumped Masses Method %%%
 %% Nacelle
 
function I = CalculateNacelleInertia(obj,Xnacelle,Ynacelle,Znacelle,Weight,AircraftCG)

for i = 1:length(Xnacelle(1,:))
    x(i) = Xnacelle(1,i) ;
    stoppoint = find(diff(x)<0);
end

  for i = 1:length(stoppoint)
     
      % Cross section properties %
      zbot(i) = min((Znacelle(:,i))) ;      
      ztop(i) = max((Znacelle(:,i))) ;
      zcenter(i) = (zbot(i)+ztop(i))/2;
      yout(i) = max(abs(Ynacelle(:,i))) ;
      yout2(i) = min(abs(Ynacelle(:,i))) ;
      ycenter(i) = (yout(i)+yout2(i))/2;
%       save('tilbe.mat','zbot','ztop','zcenter','yout','ycenter','yout2')
      % for calculation of area, it is assumed to be elipse
      Atop(i) = pi()*(ztop(i)-zcenter(i))*(yout(i)-ycenter(i))/2 ;  
      Abot(i) = pi()*(zcenter(i)-zbot(i))*(yout(i)-ycenter(i))/2 ;
      A_cs(i) = Atop(i)+Abot(i) ;  %area of the cross section 
      
  end
  
    TotalA_cs = sum(A_cs) ;
    
for i= 1:length(stoppoint) ;
    
     W_cs(i) = Weight*(A_cs(i)/TotalA_cs) ;  %weight at each cross section  
     
      % Calculate rho values  (B/A)
      A_12 = sqrt((yout(i)-ycenter(i))^2+(ztop(i)-zcenter(i))^2) ;
      A_23 = sqrt((yout(i)-ycenter(i))^2+(zcenter(i)-zbot(i))^2) ;
      B_12 =  sqrt((yout(i)-ycenter(i))^2+(ztop(i)-zcenter(i))^2) ; %% B ??
      B_23 = sqrt((yout(i)-ycenter(i))^2+(zcenter(i)-zbot(i))^2) ; %% B ???
%       rho_12 = B_12/A_12 ;
%       rho_23 = B_23/A_23 ;

rho_12 = 0.75;
rho_23 = 0.75;
            
      % Radial locations of point masses %
      r1(i) = ztop(i) - zcenter(i) ;
      r2(i) = rho_12*sqrt((ztop(i) - zcenter(i))^2+(yout(i) - ycenter(i))^2) ;    
      r3(i) = yout(i) - ycenter(i) ;
      r4(i) = rho_23*sqrt((zcenter(i) - zbot(i))^2+(yout(i) - ycenter(i))^2) ;    
      r5(i) = zcenter(i) - zbot(i) ;
      r6(i) = r4(i) ;
      r7(i) = r3(i) ;
      r8(i) = r2(i) ;
      
      % Angular locations of point masses %
      theta1(i) = radtodeg(atan((yout(i) - ycenter(i))/(ztop(i) - zcenter(i)))) ;
      theta2(i) = 90-theta1(i) ;
      theta3(i) = radtodeg(atan((zcenter(i) - zbot(i))/(yout(i) - ycenter(i)))) ;
      theta4(i) = 90-theta3(i) ;
      theta5(i) = theta4(i) ;
      theta6(i) = theta3(i) ;
      theta7(i) = theta2(i) ;
      theta8(i) = theta1(i) ;
      
      alpha1(i) = theta1(i) ;
      alpha2(i) = (theta1(i)+theta2(i))/2 ;
      alpha3(i) = (theta2(i)+theta3(i))/2 ;
      alpha4(i) = (theta2(i)+theta3(i))/2 ;
      alpha5(i) = theta4(i) ;
      alpha6(i) = alpha4(i) ;
      alpha7(i) = alpha3(i) ;
      alpha8(i) = alpha2(i) ;
      
      % Arc length over each point mass %
      s(i,1) = r1(i)*degtorad(alpha1(i)) ;   
      s(i,2) = r2(i)*degtorad(alpha2(i)) ;
      s(i,3) = r3(i)*degtorad(alpha3(i)) ;
      s(i,4) = r4(i)*degtorad(alpha4(i)) ;
      
      %%floor factor f is 1.0 for nose or tail, 2.0 for the center
      if i < length(x(1,:))/4  
          ffloor = 1.0 ;   
      elseif i <= 3*length(x(1,:))/4 
          ffloor = 2.0 ;
      else 
          ffloor = 1.0 ;
      end
      s(i,5) = ffloor*r5(i)*degtorad(alpha5(i)) ; 
      s(i,6) = r6(i)*degtorad(alpha6(i)) ;
      s(i,7) = r7(i)*degtorad(alpha7(i)) ;
      s(i,8) = r8(i)*degtorad(alpha8(i)) ; 
      TotalArcLength(i) = s(i,1)+s(i,2)+s(i,3)+s(i,4)+s(i,5)+s(i,6)+s(i,7)+s(i,8) ;
      
      % Center of gravity of each point mass %
      xcg(i) = x(1,i) ; %% x location of the center of gravity of point masses is the same as the x location of cross sections      
      ycg(i,1) = ycenter(i) ;
      zcg(i,1) = ztop(i)  ;
      ycg(i,2) = r2(i)*cos(degtorad(theta2(i))) ;
      zcg(i,2) = zcenter(i)+r2(i)*sin(degtorad(theta2(i))) ;
      ycg(i,3) = yout(i)-ycenter(i) ;
      zcg(i,3) = zcenter(i) ;
      ycg(i,4) = r4(i)*sin(degtorad(theta4(i))) ;
      zcg(i,4) = zcenter(i)-r4(i)*cos(degtorad(theta4(i)));
      ycg(i,5) = ycg(i,1) ;
      zcg(i,5) = zbot(i)  ;
      ycg(i,6) = -ycg(i,4) ;
      zcg(i,6) = zcg(i,4) ;
      ycg(i,7) = -ycg(i,3) ;
      zcg(i,7) = zcg(i,3)  ;
      ycg(i,8) = -ycg(i,2) ;
      zcg(i,8) = zcg(i,2)  ;
      
     
      % Weight of each point mass %
      for j = 1:8
          W(j) = W_cs(i)*(s(i,j)/TotalArcLength(i)) ;
      end
            
      % Moment of inertias of each point mass %
      for j=1:8
          InertiaXX(j) = W(j)*((ycg(i,j)-AircraftCG(2))^2+(zcg(i,j)-AircraftCG(3))^2) ;
          InertiaYY(j) = W(j)*((zcg(i,j)-AircraftCG(3))^2+(xcg(i)-AircraftCG(1))^2) ;
          InertiaZZ(j) = W(j)*((xcg(i)-AircraftCG(1))^2+(ycg(i,j)-AircraftCG(2))^2)  ;
          InertiaXZ(j) = W(j)*((xcg(i)-AircraftCG(1))*(zcg(i,j)-AircraftCG(3)))  ;
      end
      
      % Moment of inertias of each cross section %
      InertiaXX_cs(i) = sum(InertiaXX)   ;
      InertiaYY_cs(i) = sum(InertiaYY) ;
      InertiaZZ_cs(i) = sum(InertiaZZ) ;
      InertiaXZ_cs(i) = sum(InertiaXZ) ;
              
  end
  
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
%       
%       save(strcat('fuselagepoints',num2str(rere),'.mat'),'xcg','ycg','zcg')
 end