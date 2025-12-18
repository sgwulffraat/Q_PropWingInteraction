function [FCSalpha, FCSpitchrate] = GustCalc(obj,Aero,K)
Wg = 40;        % Maximum gust speed in feet per second - CS25
H = 350;        % Meters, length of the gust field
d = 500;        % Distance into the gust, for now it's 0.5
Ugust = (ft2m(Wg/2)*(1-cos((pi*ft2m(d))/ft2m(H))));
DeltaAlfaGust = rad2deg(Ugust/(Aero.Mach.Cruise*Aero.SpeedOfSound.Cruise)); % Change in angle of attack due to gust
MaxElevDefl = 25;            %Maximum Elevator Deflection in degrees
DeltaTime = ft2m(H)/(Aero.Mach.Cruise*Aero.SpeedOfSound.Cruise);  % Time to cross gust field
DeltaQ = DeltaAlfaGust/DeltaTime;                           % Change in pitch rate
FCSalpha = (abs(K(1))*1.3)/MaxElevDefl - 1;
FCSpitchrate = (abs(K(2))*1.3)/MaxElevDefl - 1;


end

