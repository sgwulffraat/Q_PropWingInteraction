function [MatrixA] = InfluenceMatrix(obj,AFdata)

% This function creates the spanwise Influence Matrices
% which are used by the ConstantVortex panel method.


% Input:
% - Wing section coordinates at spanwise wing location of interest

% Output:
% - Influence Matrix at spanwise location of interest




X = AFdata;             %Airfoil coordinates
xp = X(:,1);            %Airfoil X co-ordinates
yp = X(:,2);            %Airfoil Y co-ordinates
n = length(xp)-1;       %No. of Panels



% Assemble the Influence Coefficient Matrix A
ds = zeros(1,n);
    for zz = 1:n
        ds(zz) = sqrt((xp(zz+1) - xp(zz)).^2 + (yp(zz+1) - yp(zz)).^2);
    end
    
    a = zeros(n,n);     
    
    for i = 1:n

        for j = 1:n
                if i == j
                    a(i,j) = ds(j)/(2.*pi) *(log(0.5*ds(j)) - 1.0);
                else
                    xmid = 0.5*(xp(i) + xp(i+1));
                    ymid = 0.5*(yp(i) + yp(i+1));
                    
                    dx = (xp(j+1) - xp(j))/ds(j);
                    dy = (yp(j+1) - yp(j))/ds(j);
                    
                    t1 = (xp(j) - xmid).*dx + (yp(j) - ymid).*dy;
                    t2 = (xp(j+1) - xmid).*dx + (yp(j+1) - ymid).*dy;
                    t3 = (yp(j) - ymid).*dx - (xp(j) - xmid).*dy;
                    t4 = t2.*log(t2.^2 + t3.^2) - t1.*log(t1.^2 + t3.^2);

                    t5 = atan2(t3,t1) - atan2(t3,t2);
                    a(i,j) = (0.5*t4-t2+t1+t3*t5)/(2.*pi);
                end
        end

    end

    
    
    a(:,n+1) = 1.0;
    a(n+1,1) = 1.0;
    a(n+1,n) = 1.0;

MatrixA = a;

end