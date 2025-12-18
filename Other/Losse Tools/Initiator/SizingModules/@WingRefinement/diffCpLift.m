function diffCpLiftOut = diffCpLift(obj,Constants)
    %% input-output
    
    %INPUT:
    %X                  = X coordinates of airfoil
    %yc                 = spanwise position 
    %AR                 = aspect ratio
    %a0                 = zero lift angle of attack of 2D section
    %SweepSC            = semi-chord sweep angle (deg)
    %noOfSectionsChord  = number of chordwise sections
    %rootCl             = root lift coefficient
    %fracUD             = fraction of diffCpLift attributed to upper surface
    
    %OUTPUT:
    %deltaCp            = matrix with delta Cp values
    %   first column    = x values (chordwise)
    %   second column   = difference in Cp values upper surface
    %   third column    = difference in Cp values lower surface
    
    %Based on the report "A simple method of calculating
    %the spanwise and chordwise loadings on thin swept wings", Küchemann
    
    %% Effective sweep
    
    %Report equation (86), effective sweep angle [rad]
    PsiE = deg2rad(Constants.SweepSC)/(1+((Constants.alpha0*cosd(Constants.SweepSC))/(Constants.AR*pi))^2)^(1/4);
    
    %% Calculating the sectional lift slope at the root
    ycRoot = 0;
    
    %Report equation (63) (approximation of (62))
    lambdaCenter = sqrt(1+(2*pi*ycRoot)^2)-2*pi*ycRoot;
    
    %Inverse of center equation (63) starting at the tip
    lambdaTip = -(sqrt(1+(2*pi*(-ycRoot+Constants.AR/2))^2)-2*pi*(-ycRoot+Constants.AR/2)); 
    
    %Report equation (92)
    lambdaTotal = lambdaCenter + lambdaTip;
    
    %Report equation (91), shape parameter
    n = 1-((1+lambdaTotal*(PsiE/(pi/2)))/(2*(1+((Constants.alpha0*cos(PsiE))/(pi*Constants.AR))^2)^(1/(4*(1+(abs(PsiE)*pi)/2)))));
    
    %Report equation (60)
    %not sure whether to use lambdaCenter or lambdaTotal
    %n0 = (1/2)*(1-lambdaTotal*(PsiE/(pi/2)));
    
    %Report equation (77), sectional lift slope
    %a = Constants.alpha0*(cos(PsiE)/(sin(pi*n0)))*((2*n)/(1-pi*n*(cot(pi*n)-cot(pi*n0))));
    
    % Calculating delta Cp at root
    noOfSectionsChord = length(Constants.X);
    
    deltaCpRoot=zeros(noOfSectionsChord,2);
    for i=2:noOfSectionsChord
        %calculate x value
        xPos = Constants.X(i);
        %write x-coordinates in first column
        deltaCpRoot(i,1) = xPos;
        %calculate deltaCp for specific x value
        deltaCpRoot(i,2) = -(sin(pi*n)/(pi*n))*Constants.rootCl*((1-xPos)/xPos)^n;      
    end
    % Extrapolate for value at x=0
    deltaCpRoot(1,2) = interp1(deltaCpRoot(2:end,1),deltaCpRoot(2:end,2),0,'linear','extrap');

    
    %% Calculating the sectional lift slope at outboard section
    
    %Report equation (63) (approximation of (62))
    lambdaCenter = sqrt(1+(2*pi*Constants.yc)^2)-2*pi*Constants.yc;
    
    %Inverse of center equation (63) starting at the tip
    lambdaTip = -(sqrt(1+(2*pi*(-Constants.yc+Constants.AR/2))^2)-2*pi*(-Constants.yc+Constants.AR/2)); 
    
    %Report equation (92)
    lambdaTotal = lambdaCenter + lambdaTip;
    
    %Report equation (91), shape parameter
    n = 1-((1+lambdaTotal*(PsiE/(pi/2)))/(2*(1+((Constants.alpha0*cos(PsiE))/(pi*Constants.AR))^2)^(1/(4*(1+(abs(PsiE)*pi)/2)))));
    
    % Calculating delta Cp at outboard section
    % To obtain 'pure' method root effect, the lift coefficent is kept the
    % same for both spanwise positions (both cl_root)
    
    deltaCpOutboard=zeros(noOfSectionsChord,2);
    for i=2:noOfSectionsChord    
        %calculate x value
        xPos = Constants.X(i,1);
        %write x-coordinates in first column
        deltaCpOutboard(i,1)=xPos;
        %calculate deltaCp for specific x value
        deltaCpOutboard(i,2) = -(sin(pi*n)/(pi*n))*Constants.rootCl*((1-xPos)/xPos)^n;
    end
    % Extrapolate for value at x=0
    deltaCpOutboard(1,2) = interp1(deltaCpOutboard(2:end,1),deltaCpOutboard(2:end,2),0,'linear','extrap');
    
    %% Divide deltaCp over upper and lower surface according to fracUD
    
    deltaCp(:,1) = Constants.X(:,1);
    deltaCp(:,2) = deltaCpRoot(:,2)-deltaCpOutboard(:,2);
    
    diffCpLiftOut(:,1) = Constants.X(:,1);
    diffCpLiftOut(:,2) = Constants.fracUD*deltaCp(:,2);
    diffCpLiftOut(:,3) = (Constants.fracUD-1)*deltaCp(:,2);
    
%     %for the time being, to fix the NaN problem for the LE position
%     diffCpLiftOut(noOfSectionsChord,2) = 2*diffCpLiftOut(noOfSectionsChord-1,2);
%     diffCpLiftOut(noOfSectionsChord,3) = 2*diffCpLiftOut(noOfSectionsChord-1,3);
    
end