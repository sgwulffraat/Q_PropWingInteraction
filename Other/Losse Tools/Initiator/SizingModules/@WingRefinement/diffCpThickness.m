%Method to find Sv coefficient in the report of Küchemann and Weber:
%'The Subsonic Flow Past Swept Wings at Zero Lift Without and With Body'

%Method was developed by Multhopp (1938)

%The Method will calculate the dz/dx values for all point along the chord.
%However, the distribution of x values along the chord is dictated to be:
%xv = (1+cos((v*pi)/N))/2 (cosine distribution)

function [diffCp] = diffCpThickness(obj,airfoil,sweepQC)

%% Input data

%sweepQC                %sweep angle (deg)
%AirfoilData            %Array containing data point



%% Rewrite Airfoil to Thickness Distribution

%for non-symmetrical airfoils the thickness distirbution is half the
%distance between the upper and the lower surface
%thickness = (upper - lower) / 2
thicknessDist = (airfoil(:,2)-airfoil(:,3))/2;

%% Build S(mu)(v) matrix
% Found in Multhopp.

% Example of resulting matric for N = 16 found in Appendix II of 
% "The Subsonic Flow Past Swept Wings at Zero Lift Without and With Body"
% by Kücheman and Weber

N = size(airfoil,1);

sMuV2 = zeros(N-1,N-1);
sMuV1 = zeros(N-1,N-1);
for mu=1:N-1
    thetaMu = mu*pi/N;
    for v=1:N-1
        thetaV = v*pi/N;
        if mu == v
            sMuV1(mu,v) = N/sin(thetaV);
            sMuV2(mu,v) = cot(thetaV)/sin(thetaV);
        else
            sMuV1(mu,v) =  2* ((-1)^(mu-v)-1)/N * sin(thetaMu) / ((cos(thetaMu)-cos(thetaV))^2);
            sMuV2(mu,v) = -2* ((-1)^(mu-v))     * sin(thetaMu) / (sin(thetaV) * (cos(thetaMu)-cos(thetaV)));
        end
    end
end

%% Build coefficients S1 and S2

n = 1:N-1;
theta = n*pi/N; 
xp = (1-cos(theta))/2;
thickness = interp1(airfoil(:,1),thicknessDist,xp)';

S1 = sum( sMuV1 .* (thickness*ones(1,N-1)) ); % Represents velocity component in x
S2 = sum( sMuV2 .* (thickness*ones(1,N-1)) ); % Represents curvature of airfol

% figure
% subplot(1,2,1)
% plot(S1)
% subplot(1,2,2)
% plot(S2)

%% Estimating the Root effect due to thickness

diffCp = zeros(N,3);
diffCp(:,1) = airfoil(:,1);

%equation 3.13 Weber report, equation 3.3 in thesis Marten Sol.
f = (1/pi)*log((1+sind(sweepQC))/(1-sind(sweepQC)));
    
for i=1:N-1 %Leading Edge point left zero because there is no data

    %Thickness part of method developed by Küchemann and Weber in
    %report mentioned at the top

    %modified from equations 3.22 and 3.23 (Weber report) to exclude
    %effects other than root effect. Equation 3.9 from thesis Marten Sol.
    diffCp(i+1,2) = (cosd(sweepQC)*f*S2(i)* (2 + 2*S1(i)*cosd(sweepQC) - S2(i)*f*cosd(sweepQC)) )/(1+S2(i)^2);

end

diffCp(:,3) = diffCp(:,2); %The effect is assumed to be equal for the upper and lower surface

end
